use super::*;
use sha2::{Digest, Sha256};
use std::sync::{Arc, Mutex};
type Status = Arc<Mutex<String>>;
pub struct Job {
    pub task: std::thread::JoinHandle<Result<(PathBuf, String), String>>,
    pub status: Status,
    pub key: String,
}
fn stage(s: &Status, msg: &str) {
    *s.lock().unwrap() = msg.into()
}
pub fn get(url: &str, dest: &Path, limit: u64) -> R<()> {
    #[cfg(windows)]
    let mut c = {
        use std::os::windows::process::CommandExt;
        let mut c = Command::new(
            PathBuf::from(env::var_os("SystemRoot").ok_or("Windows absent")?)
                .join("System32/curl.exe"),
        );
        c.creation_flags(0x08000000);
        c
    };
    #[cfg(not(windows))]
    let mut c = Command::new("curl");
    let stat = c
        .args([
            "-q",
            "--proto",
            "=https",
            "--proto-redir",
            "=https",
            "-fsSL",
            "--connect-timeout",
            "12",
            "--max-time",
            if limit < 3000000 { "24" } else { "600" },
            "--max-filesize",
            &limit.to_string(),
            "-A",
            concat!("VIStudio/", env!("CARGO_PKG_VERSION")),
            "-o",
        ])
        .arg(dest)
        .arg(url)
        .status()?;
    if !stat.success() || fs::metadata(dest)?.len() > limit {
        return Err(format!("Téléchargement impossible • {url}").into());
    }
    Ok(())
}
fn obtain(dir: &Path, key: &str, gpu: &str, status: &Status) -> R<(PathBuf, String)> {
    let origins: &[(&str, &str)] = match key {
        "vodka" => &[
            ("github.com", "skuza-oss/vodka"),
            ("git.gtahub.st", "skuza/vodka"),
        ],
        "larp" => &[
            ("github.com", "larpcity/larp"),
            ("git.larpcity.xyz", "larpcity/larp"),
        ],
        "menu" | "desktop" => &[("github.com", "joeplenty/menyoo-dx12")],

        _ => return Err("Source inconnue".into()),
    };
    let mut failure = String::new();
    for &(site, repo) in origins {
        let r = (|| -> R<(PathBuf, String)> {
            stage(status, &format!("Version stable • {repo} • {site}"));
            let api = if site == "github.com" {
                "https://api.github.com".to_owned()
            } else {
                format!("https://{site}/api/v1")
            };
            let json_path = dir.join(format!("{key}.json"));
            let path=if key=="vodka" && gpu=="vi-beta" {"tags/v0.7.7"}else{"latest"};
            get(
                &format!("{api}/repos/{repo}/releases/{path}"),
                &json_path,
                2_000_000,
            )?;
            let v: V = serde_json::from_slice(&fs::read(json_path)?)?;
            let tag = v["tag_name"].as_str().ok_or("Version introuvable")?;
            if tag.len() > 45
                || !tag.starts_with('v')
                || !tag
                    .bytes()
                    .all(|b| b.is_ascii_alphanumeric() || b".-_".contains(&b))
                || v["prerelease"] == true
                || v["draft"] == true
            {
                return Err("Version instable".into());
            }
            let names = match key {
                "vodka" => vec!["vodka-win64.zip".into()],
                "larp" => match gpu {
                    "amd" => vec![
                        format!("larp-{tag}-amd-windows-amd-FULL.zip"),
                        format!("larp-{tag}-windows-amd-FULL.zip"),
                    ],
                    "arc" => vec![format!("larp-{tag}-arc-windows-arc-FULL.zip")],
                    _ => vec![
                        format!("larp-{tag}-windows-FULL.zip"),
                        format!("larp-{tag}-windows-nvidia-FULL.zip"),
                    ],
                },
                "desktop" => vec![format!("Menyoo-Online-{tag}-Windows-x64.zip")],
                "menu" => vec![format!("Menyoo-DX12-{tag}-Windows-x64.zip")],
                _ => unreachable!(),
            };
            let assets = v["assets"].as_array().ok_or("Aucun fichier")?;
            let a = assets
                .iter()
                .find(|a| names.iter().any(|n| a["name"] == *n))
                .ok_or("ZIP portable absent. Aucun installateur .exe ne sera utilisé.")?;
            let file = a["name"].as_str().unwrap();
            let origin = format!("https://{site}/{repo}/releases/download/{tag}");
            let url = format!("{origin}/{file}");
            if a["browser_download_url"] != url {
                return Err("Origine du ZIP inattendue".into());
            }
            let sums = dir.join(format!("{key}.sha"));
            get(&format!("{origin}/SHA256SUMS.txt"), &sums, 512000)?;
            let sums = fs::read_to_string(sums)?;
            let hash = sums
                .lines()
                .find_map(|s| {
                    let mut p = s.trim_start_matches('\u{feff}').split_whitespace();
                    let h = p.next()?;
                    (p.next()?.trim_start_matches('*') == file
                        && h.len() == 64
                        && p.next().is_none())
                    .then_some(h.to_ascii_lowercase())
                })
                .ok_or("Empreinte SHA-256 indisponible")?;
            if let Some(digest) = a["digest"].as_str() {
                if digest != format!("sha256:{hash}") {
                    return Err("Empreintes contradictoires".into());
                }
            }
            let archive = dir.join(format!("{key}.zip"));
            stage(
                status,
                &format!(
                    "Téléchargement • {file} • {} Mo",
                    a["size"].as_u64().unwrap_or(0) / 1_000_000
                ),
            );
            get(&url, &archive, 600_000_000)?;
            let mut hasher = Sha256::new();
            std::io::copy(&mut fs::File::open(&archive)?, &mut hasher)?;
            if format!("{:x}", hasher.finalize()) != hash {
                return Err("Échec du contrôle SHA-256".into());
            }
            stage(status, &format!("Extraction • {file}"));
            let dst = dir.join(key);
            extract(&archive, &dst)?;
            Ok((dst, tag.to_owned()))
        })();
        match r {
            Ok(data) => return Ok(data),
            Err(e) => {
                failure = e.to_string();
                if !failure.starts_with("Téléchargement impossible")
                    && !failure.starts_with("ZIP portable absent")
                {
                    break;
                }
            }
        }
    }
    Err(format!("{key} • {failure}").into())
}
pub(crate) fn extract(path: &Path, dst: &Path) -> R<()> {
    fs::create_dir(dst)?;
    let mut z = zip::ZipArchive::new(fs::File::open(path)?)?;
    if z.len() > 30000 {
        return Err("Archive trop grande".into());
    }
    let mut left = 3_000_000_000u64;
    for i in 0..z.len() {
        let mut f = z.by_index(i)?;
        let n = f.name().replace('\\', "/");
        if n.starts_with('/')
            || n.contains(':')
            || n.split('/').any(|s| {
                let stem = s.split('.').next().unwrap_or("").to_ascii_uppercase();
                s == ".."
                    || s == "."
                    || s.ends_with(' ')
                    || s.ends_with('.')
                    || s.contains(['<', '>', '"', '|', '?', '*'])
                    || s.chars().any(|c| c.is_control())
                    || [
                        "CON", "PRN", "AUX", "NUL", "COM1", "COM2", "COM3", "COM4", "COM5", "COM6",
                        "COM7", "COM8", "COM9", "LPT1", "LPT2", "LPT3", "LPT4", "LPT5", "LPT6",
                        "LPT7", "LPT8", "LPT9",
                    ]
                    .contains(&stem.as_str())
            })
            || f.is_symlink()
            || f.enclosed_name().is_none()
        {
            return Err("Entrée ZIP non valide".into());
        }
        if n.to_ascii_lowercase().contains("defender-exclusion") {
            continue;
        }
        let out = dst.join(n);
        if f.is_dir() {
            fs::create_dir_all(out)?;
            continue;
        }
        if f.size() > left {
            return Err("Taille décompressée excessive".into());
        }
        fs::create_dir_all(out.parent().unwrap())?;
        let mut file = fs::File::create_new(out)?;
        let size = f.size();
        if std::io::copy(&mut f.by_ref().take(size + 1), &mut file)? != size {
            return Err("Entrée ZIP tronquée".into());
        }
        left -= size;
    }
    Ok(())
}
pub fn detect(k: &str, path: &Path) -> R<PathBuf> {
    let root = if path.is_file() {
        path.parent().unwrap()
    } else {
        path
    };
    if !root.is_absolute() || !root.is_dir() {
        return Err("Sélectionne le dossier du moteur.".into());
    }
    let valid = |p: &Path| {
        if k == "vodka" {
            p.join("vodka.exe").is_file() && p.join("vodka-launcher.exe").is_file()
        } else {
            p.join("bin/larp.exe").is_file()
                && p.join("series-s.cmd").is_file()
                && p.join("series-x.cmd").is_file()
        }
    };
    let mut candidates = vec![root.to_owned()];
    if k == "larp"
        && root
            .file_name()
            .is_some_and(|s| s.eq_ignore_ascii_case("bin"))
    {
        if let Some(d) = root.parent() {
            candidates.push(d.into())
        }
    }
    let mut matches = vec![];
    for d in candidates {
        if valid(&d) {
            matches.push(d);
            break;
        }
    }
    if matches.is_empty() {
        for f in fs::read_dir(root)?.take(1000).flatten() {
            if f.path().is_dir() && valid(&f.path()) {
                matches.push(f.path())
            }
        }
    }
    if matches.len() > 1 {
        return Err("Plusieurs moteurs présents. Sélectionne le sous-dossier voulu.".into());
    }
    let d = matches.pop().ok_or(if k == "vodka" {
        "Dossier incomplet. Il faut vodka.exe et vodka-launcher.exe côte à côte."
    } else {
        "Choisis le dossier contenant bin/larp.exe et les scripts Series S et X."
    })?;
    Ok(d.join(if k == "vodka" {
        "vodka.exe"
    } else {
        "bin/larp.exe"
    }))
}
fn modules(work: &Path, root: &Path, status: &Status) -> R<()> {
    let dst = root.join("mods");
    if dst.is_symlink() {
        return Err("Le dossier mods est un lien.".into());
    }
    let mut plan: Vec<(PathBuf, PathBuf)> = vec![];
    let existing = |name: &str| dst.join(name).exists() || dst.join(format!("{name}.off")).exists();
    if !root.join("VI-Menyoo/menyoo-online-launcher.exe").is_file() {
        let (m, _) = obtain(work, "desktop", "", status)?;
        let pkg = fs::read_dir(&m)?
            .flatten()
            .map(|x| x.path())
            .chain([m])
            .find(|p| p.join("menyoo-online-launcher.exe").is_file())
            .ok_or("Navigateur Menyoo Online absent")?;
        plan.push((pkg, root.join("VI-Menyoo")));
    }
    if !existing("MenyooDX12.dll") {
        let (m, _) = obtain(work, "menu", "", status)?;
        let pkg = fs::read_dir(&m)?
            .flatten()
            .map(|x| x.path())
            .chain([m])
            .find(|p| p.join("bins/both/MenyooDX12.dll").is_file())
            .ok_or("Paquet Menyoo incompatible")?;
        let stuff = pkg.join("menyooStuff");
        let mut conf = fs::read_to_string(stuff.join("menyooConfig.example.ini"))?;
        conf = super::menyoo::remap(&conf, "107");
        fs::write(stuff.join("menyooConfig.ini"), conf)?;
        if root.join("menyooStuff").exists() {
            return Err("menyooStuff existe déjà. Tes données sont conservées.".into());
        }
        plan.push((stuff, dst.join("menyooStuff")));
        plan.push((
            pkg.join("bins/both/MenyooDX12.dll"),
            dst.join("MenyooDX12.dll"),
        ));
    }
    if dst.join("ViceLink.dll").exists() {
        plan.push((dst.join("ViceLink.dll"), dst.join("ViceLink.dll.off")));
    }
    if dst.join("MenyooDX12.dll.off").exists() {
        plan.push((dst.join("MenyooDX12.dll.off"), dst.join("MenyooDX12.dll")));
    }
    if plan.iter().any(|(s, d)| !s.exists() || d.exists()) {
        return Err("Un dossier de mod est déjà présent. Aucun remplacement.".into());
    }
    fs::create_dir_all(dst)?;
    for (i, (s, d)) in plan.iter().enumerate() {
        if let Err(e) = fs::rename(s, d) {
            for (a, b) in plan[..i].iter().rev() {
                let _ = fs::rename(b, a);
            }
            return Err(e.into());
        }
    }
    Ok(())
}
// Download the complete GPL bundle. Only operate in a new, uncommitted installation.
const BETA_DIGEST: &str = "60083b08497d685d70c370b2b4afb570c931054b98a89ce2682b85e6a1948b81";
pub fn verify_engine(p:&Path) -> R<()> {
    let mut sha=Sha256::new();
    std::io::copy(&mut fs::File::open(p)?,&mut sha)?;
    if format!("{:x}",sha.finalize())!="d5fd093df64c9955a1e0020fa19927b35c8e4f4422bc88e9100ae2a0a482c54b" {
        return Err("Le moteur bêta a changé. Désactive la compilation adaptative ou réinstalle la bêta.".into());
    }
    Ok(())
}
fn install_beta(work:&Path, p:&Path, status:&Status) -> R<()> {
    stage(status,"VI Studio Engine bêta · vérification du moteur et de ses sources…");
    let archive=work.join("engine-beta.zip");
    get("https://github.com/psbtrade/VIStudio/releases/download/engine-beta-0.7.7.1/VI-Studio-Engine-Beta.zip",&archive,600_000_000)?;
    let mut sha=Sha256::new();
    std::io::copy(&mut fs::File::open(&archive)?,&mut sha)?;
    if format!("{:x}",sha.finalize())!=BETA_DIGEST { return Err("Empreinte du moteur bêta incorrecte".into()); }
    let dir=base(p)?.join("VI-Engine-Beta");
    extract(&archive,&dir)?;
    if !dir.join("source.zip").is_file() || !dir.join("vodka.exe").is_file(){return Err("Moteur bêta incomplet".into())}
    verify_engine(&dir.join("vodka.exe"))?;
    fs::rename(p,dir.join("vodka-original.exe"))?;
    fs::rename(dir.join("vodka.exe"),p)?;
    Ok(())
}
fn install(
    parent: &Path,
    k: &str,
    gpu: &str,
    name: &str,
    local: Option<PathBuf>,
    first_story: bool,
    complete_zip: Option<PathBuf>,
    status: &Status,
) -> R<(PathBuf, String)> {
    if !parent.is_absolute() {
        return Err("Choisis un dossier absolu.".into());
    }
    if local.is_none() {
        validate_name(name)?;
        if parent.join(name).exists() {
            return Err("Ce dossier existe déjà sur le Bureau. Choisis un autre nom.".into());
        }
    }
    fs::create_dir_all(parent)?;
    let suffix = &secret()[..10];
    let work = parent.join(format!(".VI-Temp-{suffix}"));
    fs::create_dir(&work)?;
    let result = (|| -> R<(PathBuf, String)> {
        if let Some(p) = local {
            let p = detect(k, &p)?;
            modules(&work, base(&p)?, status)?;
            return Ok((p, "Mods vérifiés et profil conservé".into()));
        }
        let (bundle, tag) = obtain(&work, k, gpu, status)?;
        let p = detect(k, &bundle)?;
        let root = base(&p)?;
        if k == "vodka" {
            fs::File::create_new(root.join("vodka-portable.txt")).or_else(|e| {
                if e.kind() == std::io::ErrorKind::AlreadyExists {
                    fs::File::open(root.join("vodka-portable.txt"))
                } else {
                    Err(e)
                }
            })?;
        }
        let beta=k=="vodka" && gpu=="vi-beta";
        if beta {
            if tag!="v0.7.7"{return Err("Vodka 0.7.7 requis.".into())}
            install_beta(&work,&p,status)?;
        } else { modules(&work, root, status)?; }
        if let Some(ref archive) = complete_zip {
            stage(status, "Vérification de la sauvegarde histoire terminée…");
            profiles::new_install_complete(root, archive)?;
        } else if first_story {
            stage(status, "Vérification de la progression histoire…");
            profiles::new_install(root)?;
        }
        let out = parent.join(name);
        if out.exists() {
            return Err("Dossier existant".into());
        }
        fs::rename(root, &out)?;
        Ok((
            detect(k, &out)?,
            format!(
                "Installation terminée • {}{tag}{}",
                if beta {"VI Studio Engine Bêta • "}else{""},
                if complete_zip.is_some() {
                    " • Progression histoire terminée installée"
                } else if first_story {
                    " • Progression prête · Plomberie"
                } else {
                    ""
                }
            ),
        ))
    })();
    let _ = fs::remove_dir_all(&work);
    result
}
pub fn begin(app: &mut App, q: &V) -> R<()> {
    if app.installer.is_some() {
        return Err("Une installation est en cours.".into());
    }
    let key = engine(q).to_owned();
    let k = key.clone();
    let mut gpu = q["gpu"].as_str().unwrap_or("").to_string();
    let name = q["name"].as_str().unwrap_or("").trim().to_owned();
    let local = if q["action"] == "modules" {
        Some(detect(&k, &file(&app.v, &k))?)
    } else {
        None
    };
    let parent = if let Some(p) = &local {
        base(p)?.to_owned()
    } else {
        validate_name(&name)?;
        desktop()?
    };
    let status = Status::default();
    stage(&status, "Préparation…");
    let first_story = local.is_none() && q["skipPrologue"] == true;
    let complete_zip = if local.is_none() && q["completeSaveZip"].as_str().is_some_and(|s| !s.is_empty()) {
        let path = file(q, "completeSaveZip");
        if !path.is_absolute() || !path.is_file() { return Err("Sélectionne le fichier ZIP de la sauvegarde complète.".into()); }
        Some(path)
    } else { None };
    if first_story && complete_zip.is_some() { return Err("Choisis un seul point de départ.".into()); }
    let st = status.clone();
    let task = std::thread::spawn(move || {
        if gpu.is_empty() && k == "larp" {
            gpu = detect_gpu();
        }
        install(&parent, &k, &gpu, &name, local, first_story, complete_zip, &st).map_err(|e| e.to_string())
    });
    app.installer = Some(Job { task, status, key });
    Ok(())
}
pub fn select(app: &mut App, k: &str, p: PathBuf) -> R<()> {
    let d = base(&p)?;
    let mut saved = app.v["engines"].as_array().cloned().unwrap_or_default();
    for e in ["vodka", "larp"] {
        let old = file(&app.v, e);
        if old.is_file() && !saved.iter().any(|v| file(v, "path") == old) {
            saved.push(json!({"key":e,"path":old}))
        }
    }
    saved.retain(|v| file(v, "path") != p);
    saved.insert(0, json!({"key":k,"path":p}));
    saved.truncate(20);
    app.v["engines"] = json!(saved);
    app.v["engine"] = json!(k);
    app.v[k] = json!(p);
    let m = d.join("VI-Menyoo/menyoo-online-launcher.exe");
    if m.is_file() {
        app.v["menyoo"] = json!(m);
    } else if file(&app.v, "menyoo").ends_with("VI-Menyoo/menyoo-online-launcher.exe") {
        app.v["menyoo"] = V::Null
    }
    fs::write(app.dir.join("profile.json"), app.v.to_string())?;
    Ok(())
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn rejects_fake() {
        let d = env::temp_dir().join(secret());
        fs::create_dir(&d).unwrap();
        fs::write(d.join("VODKA-x64.exe"), []).unwrap();
        assert!(detect("vodka", &d).is_err());
        fs::remove_dir_all(d).unwrap();
    }
    #[test]
    #[ignore]
    fn live_packages() {
        let d = env::temp_dir().join(secret());
        let s = Status::default();
        let a = install(&d, "vodka", "", "Vodka", None, true, None, &s).unwrap().0;
        assert!(base(&a).unwrap().join("mods/MenyooDX12.dll").is_file());
        assert!(!base(&a).unwrap().join("mods/ViceLink.dll").exists());
        assert!(install(&d, "vodka", "", "Vodka", None, true, None, &s).is_err());
        let b = install(&d, "vodka", "", "Vodka 2", None, false, None, &s)
            .unwrap()
            .0;
        assert!(base(&a)
            .unwrap()
            .join("VI-Menyoo/menyoo-online-launcher.exe")
            .is_file());
        assert_ne!(a, b);
        assert!(base(&a).unwrap().join("data/7952987A/saves").is_dir());
        assert!(!base(&b).unwrap().join("data/7952987A/saves").exists());
        assert!(a.is_file() && b.is_file());
        let c = install(&d, "larp", "", "LarpCity", None, true, None, &s)
            .unwrap()
            .0;
        assert!(base(&c).unwrap().join("data/7952987A/saves").is_dir());
        assert!(base(&c)
            .unwrap()
            .join("VI-Menyoo/menyoo-server.exe")
            .is_file());
        fs::remove_dir_all(&d).unwrap();
    }
}

fn validate_name(s: &str) -> R<()> {
    let f = s.split('.').next().unwrap_or("").trim().to_uppercase();
    if s.trim().is_empty()
        || s.chars().count() > 64
        || s.ends_with(['.', ' '])
        || s.chars()
            .any(|c| c.is_control() || r#"\/:*?"<>|"#.contains(c))
        || matches!(
            f.as_str(),
            "CON" | "PRN" | "AUX" | "NUL" | "CONIN$" | "CONOUT$"
        )
        || ((f.starts_with("COM") || f.starts_with("LPT"))
            && f.chars().count() == 4
            && f.ends_with(|c: char| c.is_numeric()))
    {
        return Err(
            "Donne un nom de dossier Windows valide (1 à 64 caractères), sans chemin.".into(),
        );
    }
    Ok(())
}
#[cfg(windows)]
fn desktop() -> R<PathBuf> {
    use std::os::windows::process::CommandExt;
    let p = PathBuf::from(env::var_os("SystemRoot").ok_or("Windows absent")?)
        .join("System32/WindowsPowerShell/v1.0/powershell.exe");
    let o=Command::new(p).creation_flags(0x08000000).args(["-NoProfile","-Command","[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false);[Console]::Write([Environment]::GetFolderPath('DesktopDirectory'))"]).output()?;
    let d = PathBuf::from(String::from_utf8(o.stdout)?);
    if !o.status.success() || !d.is_absolute() || !d.is_dir() {
        return Err("Bureau Windows introuvable.".into());
    }
    Ok(d)
}
#[cfg(not(windows))]
fn desktop() -> R<PathBuf> {
    Ok(PathBuf::from(env::var_os("HOME").ok_or("HOME absent")?).join("Desktop"))
}
#[test]
fn desktop_names() {
    for s in [
        "..", "..\\else", "C:/test", "NUL.exe", "COM1", "a.", "con", "<x>",
    ] {
        assert!(validate_name(s).is_err())
    }
    assert!(validate_name("Vodka été 02").is_ok())
}

fn detect_gpu() -> String {
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        let pwsh = PathBuf::from(env::var_os("SystemRoot").unwrap_or_default())
            .join("System32/WindowsPowerShell/v1.0/powershell.exe");
        if let Ok(o) = Command::new(pwsh)
            .creation_flags(0x08000000)
            .args([
                "-NoProfile",
                "-Command",
                "(Get-CimInstance Win32_VideoController).Name",
            ])
            .output()
        {
            let s = String::from_utf8_lossy(&o.stdout).to_lowercase();
            if !s.contains("nvidia") {
                if s.contains("arc") {
                    return "arc".into();
                }
                if s.contains("radeon") {
                    return "amd".into();
                }
            }
        }
    }
    "nv".into()
}

#[test]
#[ignore = "Network smoke test for beta distribution"]
fn beta_fresh() -> R<()> {
    let root=env::temp_dir().join(secret());
    fs::create_dir(&root)?;
    let st=Status::default();
    let (p,_)=install(&root,"vodka","vi-beta","VI Beta",None,false,None,&st)?;
    let d=base(&p)?;
    assert!(d.join("vodka-launcher.exe").is_file());
    assert!(d.join("VI-Engine-Beta/source.zip").is_file());
    assert!(d.join("vodka-portable.txt").is_file());
    let original=d.join("VI-Engine-Beta/vodka-original.exe");
    assert_ne!(fs::read(original)?,fs::read(&p)?);
    assert!(install(&root,"vodka","vi-beta","VI Beta",None,false,None,&st).is_err());
    fs::remove_dir_all(&root)?;
    Ok(())
}
