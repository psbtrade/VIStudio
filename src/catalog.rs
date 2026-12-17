//! Public catalogue entries are untrusted. Resolve the release again on GitHub,
//! keep the digest in Rust, and never run anything from a community download.
use super::*;
use sha2::{Digest, Sha256};
const LIMIT: u64 = 500_000_000;
const MOD_LIMIT: u64 = 48 * 1024 * 1024;
fn token(t: &str) -> bool {
    !t.is_empty()
        && t.len() <= 150
        && !t.starts_with('.')
        && !t.ends_with('.')
        && t.bytes()
            .all(|c| c.is_ascii_alphanumeric() || b"_-.".contains(&c))
        && !matches!(
            t.split('.').next().unwrap().to_uppercase().as_str(),
            "AUX"
                | "PRN"
                | "NUL"
                | "CON"
                | "COM1"
                | "COM2"
                | "COM3"
                | "COM4"
                | "COM5"
                | "COM6"
                | "COM7"
                | "COM8"
                | "COM9"
                | "LPT1"
                | "LPT2"
                | "LPT3"
                | "LPT4"
                | "LPT5"
                | "LPT6"
                | "LPT7"
                | "LPT8"
                | "LPT9"
        )
}
fn origin(url: &str) -> R<(String, String, Option<String>)> {
    let parts: Vec<_> = url
        .strip_prefix("https://github.com/")
        .ok_or("Source GitHub requise.")?
        .trim_end_matches('/')
        .split('/')
        .collect();
    if parts.len() < 2 || !parts.iter().all(|s| token(s)) {
        return Err("Lien GitHub incorrect.".into());
    }
    let repo = format!("{}/{}", parts[0], parts[1]);
    let (release, asset) = match &parts[2..] {
        [] | ["releases"] | ["releases", "latest"] => ("latest".to_owned(), None),
        ["releases", "tag", tag] => (format!("tags/{tag}"), None),
        ["releases", "download", tag, asset] => (format!("tags/{tag}"), Some(asset.to_string())),
        _ => return Err("Utilise un dépôt GitHub ou une version publiée.".into()),
    };
    Ok((repo, release, asset))
}
fn parse(url: &str, doc: &V) -> R<V> {
    let (repo, release, chosen) = origin(url)?;
    let tag = doc["tag_name"]
        .as_str()
        .filter(|s| token(s))
        .ok_or("Version invalide.")?;
    if doc["draft"] != false
        || doc["prerelease"] != false
        || (release != "latest" && release != format!("tags/{tag}"))
    {
        return Err("Seules les publications stables sont proposées.".into());
    }
    let mut list = vec![];
    for asset in doc["assets"].as_array().ok_or("Aucune archive.")? {
        let name = asset["name"].as_str().unwrap_or("");
        let size = asset["size"].as_u64().unwrap_or(0);
        let hash = asset["digest"]
            .as_str()
            .unwrap_or("")
            .strip_prefix("sha256:")
            .unwrap_or("");
        let link = format!("https://github.com/{repo}/releases/download/{tag}/{name}");
        if !token(name)
            || !name.to_ascii_lowercase().ends_with(".zip")
            || chosen.as_deref().is_some_and(|s| s != name)
            || !(1..=LIMIT).contains(&size)
            || hash.len() != 64
            || !hash.bytes().all(|b| b.is_ascii_hexdigit())
            || !asset["browser_download_url"]
                .as_str()
                .is_some_and(|s| s.eq_ignore_ascii_case(&link))
        {
            continue;
        }
        list.push(json!({"name":name,"size":size,"sha":hash.to_ascii_lowercase(),"url":link}));
    }
    Ok(json!({"src":url,"repo":repo,"tag":tag,"assets":list}))
}
fn releases(folder: &Path, url: &str) -> R<V> {
    let (repo, release, _) = origin(url)?;
    fs::create_dir_all(folder)?;
    let target = folder.join(format!("{}.json", secret()));
    let result = (|| -> R<V> {
        setup::get(
            &format!("https://api.github.com/repos/{repo}/releases/{release}"),
            &target,
            3_000_000,
        )
        .map_err(|_| {
            "Publication introuvable ou limite GitHub atteinte. Utilise le lien du projet."
        })?;
        parse(url, &serde_json::from_slice(&fs::read(&target)?)?)
    })();
    let _ = fs::remove_file(target);
    result
}
fn checked(file: &Path, asset: &V) -> R<()> {
    let meta = fs::symlink_metadata(file)?;
    if !meta.is_file() || meta.len() > LIMIT || Some(meta.len()) != asset["size"].as_u64() {
        return Err("Taille de l’archive incorrecte.".into());
    }
    let mut h = Sha256::new();
    std::io::copy(&mut fs::File::open(file)?, &mut h)?;
    if asset["sha"] != format!("{:x}", h.finalize()) {
        return Err("Empreinte de l’archive incorrecte.".into());
    }
    Ok(())
}
// Only support a single flat DLL/ASI and its optional matching INI. No
// extraction of folders, dependencies, scripts or installer programs.
fn simple(zip: &Path) -> R<Vec<(String, Vec<u8>)>> {
    let mut z = zip::ZipArchive::new(fs::File::open(zip)?)?;
    if z.len() > 15 {
        return Err("Paquet complexe".into());
    }
    let mut module = None;
    let mut config = None;
    for i in 0..z.len() {
        let mut f = z.by_index(i)?;
        let name = f.name().to_owned();
        if !token(&name) || !f.is_file() || f.is_symlink() || f.enclosed_name().is_none() {
            return Err("Chemin incompatible".into());
        }
        let ext = name.rsplit('.').next().unwrap().to_ascii_lowercase();
        let (slot, limit) = match ext.as_str() {
            "dll" | "asi" => (&mut module, MOD_LIMIT),
            "ini" => (&mut config, 1_048_576),
            "md" | "txt" => continue,
            _ => return Err("Format complexe".into()),
        };
        let size = f.size();
        if slot.is_some() || size == 0 || size > limit {
            return Err("Contenu incompatible".into());
        }
        let mut b = Vec::new();
        (&mut f).take(limit + 1).read_to_end(&mut b)?;
        if b.len() as u64 != size {
            return Err("Contenu incomplet".into());
        }
        *slot = Some((name, b));
    }
    let m = module.ok_or("Aucun module simple.")?;
    let mut parts = vec![];
    if let Some((ini, bytes)) = config {
        if !ini.eq_ignore_ascii_case(&format!("{}.ini", m.0.rsplit_once('.').unwrap().0))
            || std::str::from_utf8(&bytes).is_err()
        {
            return Err("Configuration incompatible".into());
        }
        parts.push((ini, bytes));
    }
    parts.push((format!("{}.off", m.0), m.1));
    Ok(parts)
}
// Reviewed layouts. Never extract arbitrary paths, hook proxies or setup scripts.
fn package(zip: &Path, asset: &V, k: &str) -> R<Vec<(String, Vec<u8>)>> {
    let url = asset["url"].as_str().unwrap_or("").to_ascii_lowercase();
    let home = url.starts_with("https://github.com/sjackp/home-sweet-home/releases/download/");
    let visor = url.starts_with("https://github.com/jthmz/vice-visor/releases/download/");
    if !home && !visor { return simple(zip); }
    if (home && k != "larp") || (visor && k != "vodka") {
        return Err("Moteur non documenté pour cette distribution".into());
    }
    let wanted: &[&str] = if home {
        &["HomeSweetHome.asi","HomeSweetHome.ini","HomeSweetHome.early.ini"]
    } else { &["ViceVisor.asi"] };
    let mut parts = Vec::new();
    let mut z = zip::ZipArchive::new(fs::File::open(zip)?)?;
    if z.len() > 150 { return Err("Paquet complexe".into()); }
    for name in wanted {
        let mut found = None;
        for i in 0..z.len() {
            let mut f = z.by_index(i)?;
            let path = f.enclosed_name().ok_or("Chemin incompatible")?;
            if !path.file_name().and_then(|n| n.to_str()).is_some_and(|n| n.eq_ignore_ascii_case(name)) { continue; }
            if found.is_some() || !f.is_file() || f.is_symlink() || !(1..=MOD_LIMIT).contains(&f.size()) {
                return Err("Module ambigu ou invalide".into());
            }
            let mut buf = Vec::new();
            (&mut f).take(MOD_LIMIT+1).read_to_end(&mut buf)?;
            if buf.len() as u64 != f.size() { return Err("Module incomplet".into()); }
            found = Some(buf);
        }
        let dest = if name.ends_with(".asi") { format!("{name}.off") } else { name.to_string() };
        parts.push((dest,found.ok_or("Fichier requis absent")?));
    }
    Ok(parts)
}
fn save(folder: &Path, asset: &V, kind: &str, k: &str) -> R<V> {
    let dir = folder.join(secret());
    fs::create_dir(&dir)?;
    let temp = dir.join("archive.part");
    let result = (|| -> R<V> {
        let target = dir.join(asset["name"].as_str().ok_or("Nom absent")?);
        setup::get(asset["url"].as_str().ok_or("Lien absent")?, &temp, LIMIT)?;
        checked(&temp, asset)?;
        zip::ZipArchive::new(fs::File::open(&temp)?).map_err(|_| "ZIP illisible.")?;
        let names = if kind == "mod" {
            package(&temp, asset, k)
                .ok()
                .map(|list| list.into_iter().map(|x| x.0).collect::<Vec<_>>())
        } else {
            None
        };
        fs::rename(&temp, &target)?;
        Ok(json!({"archive":target,"asset":asset,"modules":names,"kind":kind,"engine":k}))
    })();
    if result.is_err() {
        let _ = fs::remove_file(temp);
        let _ = fs::remove_dir(dir);
    }
    result
}
fn stage(v: &V, item: &V) -> R<()> {
    let p = binaries(v);
    if !path_ok(&p)
        || item["kind"] != "mod"
        || item["engine"] != engine(v)
        || !item["modules"].is_array()
    {
        return Err("Sélectionne le moteur correspondant au mod.".into());
    }
    let archive = file(item, "archive");
    checked(&archive, &item["asset"])?;
    let parts = package(&archive, &item["asset"], engine(v))?;
    let dir = base(&p)?.join("mods");
    if dir.is_symlink() {
        return Err("Dossier de mods lié refusé.".into());
    }
    if parts.iter().any(|(name,_)| matches!(name.as_str(),"HomeSweetHome.asi.off" | "ViceVisor.asi.off"))
        && !fs::symlink_metadata(dir.join("ViceHook.dll")).is_ok_and(|m| m.is_file()) {
        return Err("ViceHook.dll requis dans mods. Installe la version indiquée par l’auteur puis réessaie.".into());
    }
    fs::create_dir_all(&dir)?;
    let mut created = Vec::new();
    let result = (|| -> R<()> {
        for (name, data) in parts {
            let path = dir.join(&name);
            if path.try_exists()? || dir.join(name.trim_end_matches(".off")).try_exists()? {
                return Err("Un fichier existe déjà. Aucun remplacement.".into());
            }
            let mut dest = fs::File::create_new(&path)?;
            created.push(path);
            dest.write_all(&data)?;
            dest.sync_all()?;
        }
        Ok(())
    })();
    if result.is_err() {
        for path in created {
            let _ = fs::remove_file(path);
        }
    }
    result
}
#[derive(Default)]
pub struct Catalog {
    task: Option<maintenance::Task>,
    list: V,
    item: V,
}
impl Catalog {
    pub fn busy(&self) -> bool {
        self.task.is_some()
    }
    pub fn run(&mut self, root: &Path, v: &V, q: &V) -> R<V> {
        let folder = root.join("Catalogue");
        let op = q["action"].as_str().unwrap_or("");
        if let Some(t) = self.task.as_ref() {
            if op != "catalog-status" {
                return Err("Un autre téléchargement du catalogue est en cours.".into());
            }
            if !t.is_finished() {
                return Ok(json!({"busy":true}));
            }
            let r = self
                .task
                .take()
                .unwrap()
                .join()
                .map_err(|_| "Interruption du téléchargement.")??;
            if r["candidates"].is_array() {
                // Extraction completed; preserve the verified download record.
            } else if r["archive"].is_string() {
                self.item = r.clone()
            } else {
                self.list = r.clone()
            }
            return Ok(r);
        }
        match op {
            "catalog-list" => {
                let url = q["url"].as_str().ok_or("Adresse requise")?.to_owned();
                self.list = V::Null;
                self.task = Some(std::thread::spawn(move || {
                    releases(&folder, &url).map_err(|e| e.to_string())
                }));
            }
            "catalog-get" => {
                let kind = match q["kind"].as_str() {
                    Some("mod") => "mod",
                    Some("engine") => "engine",
                    _ => return Err("Type invalide".into()),
                };
                let k = engine(q).to_owned();
                let idx = q["index"].as_u64().ok_or("Archive absente.")? as usize;
                if self.list["src"] != q["url"] || !self.list["assets"][idx].is_object() {
                    return Err("Actualise la liste des fichiers.".into());
                }
                let asset = self.list["assets"][idx].clone();
                self.task = Some(std::thread::spawn(move || {
                    save(&folder, &asset, kind, &k).map_err(|e| e.to_string())
                }));
            }
            "catalog-open" => {
                let path = if q["archive"].is_string() && self.item["archive"] == q["archive"] {
                    file(&self.item, "archive")
                        .parent()
                        .ok_or("Dossier absent.")?
                        .to_owned()
                } else {
                    folder
                };
                fs::create_dir_all(&path)?;
                #[cfg(windows)]
                Command::new(
                    PathBuf::from(env::var_os("SystemRoot").ok_or("Windows requis")?)
                        .join("explorer.exe"),
                )
                .arg(path)
                .spawn()?;
                return Ok(json!({"ok":true}));
            }
            "catalog-unpack" => {
                if self.item["kind"] != "engine" || self.item["archive"] != q["archive"] {
                    return Err("Choisis un ZIP moteur vérifié.".into());
                }
                let item = self.item.clone();
                let root = root.join("CustomEngines");
                self.task = Some(std::thread::spawn(move || {
                    let dest = root.join(secret());
                    let result = (|| -> R<V> {
                        fs::create_dir_all(&root)?;
                        let archive = file(&item, "archive");
                        checked(&archive, &item["asset"])?;
                        setup::extract(&archive, &dest)?;
                        let candidates = extensions::candidates(&dest)?;
                        if candidates.is_empty() {
                            return Err("Aucun exécutable dans le ZIP.".into());
                        }
                        Ok(json!({"candidates":candidates,"folder":dest}))
                    })();
                    if result.is_err() {
                        let _ = fs::remove_dir_all(&dest);
                    }
                    result.map_err(|e| e.to_string())
                }));
            }
            "catalog-stage" => {
                if !q["archive"].is_string() || self.item["archive"] != q["archive"] {
                    return Err("Rouvre la fiche du mod.".into());
                }
                stage(v, &self.item)?;
                return Ok(json!({"ok":true}));
            }
            _ => return Err("Commande du catalogue inconnue.".into()),
        }
        Ok(json!({"busy":true}))
    }
}

#[test]
fn filters_sources_and_unverified_assets() {
    for url in [
        "https://github.com.evil/a/b",
        "https://github.com/owner/../target",
        "https://github.com/a/b/releases/download/v1/../../bin",
        "https://github.com/a/b?fallback=1",
    ] {
        assert!(origin(url).is_err())
    }
    let link = "https://github.com/org/project";
    let good = json!({"name":"project.zip","size":1000,"digest":format!("sha256:{}","b".repeat(64)),"browser_download_url":"https://github.com/org/project/releases/download/v1/project.zip"});
    let mut doc =
        json!({"tag_name":"v1","draft":false,"prerelease":false,"assets":[good,good,good,good]});
    doc["assets"][1]["digest"] = V::Null;
    doc["assets"][2]["size"] = json!(LIMIT + 1);
    doc["assets"][3]["browser_download_url"] = json!("https://example.org/project.zip");
    assert_eq!(
        parse(link, &doc).unwrap()["assets"]
            .as_array()
            .unwrap()
            .len(),
        1
    );
    assert!(parse(&format!("{link}/releases/tag/v2"), &doc).is_err());
    assert_eq!(
        parse(&format!("{link}/releases/download/v1/other.zip"), &doc).unwrap()["assets"],
        json!([])
    );
}
#[test]
fn simple_mod_stays_disabled_and_conflicts_are_rolled_back() {
    let root = env::temp_dir().join(secret());
    fs::create_dir(&root).unwrap();
    let path = root.join("sample.zip");
    let make = |names: &[&str]| {
        let mut z = zip::ZipWriter::new(fs::File::create(&path).unwrap());
        for name in names {
            z.start_file(*name, zip::write::SimpleFileOptions::default())
                .unwrap();
            z.write_all(b"HotKey=119").unwrap()
        }
        z.finish().unwrap();
    };
    for bad in [
        &["../escape.dll", "escape.ini"],
        &["test.asi", "other.dll"],
        &["test.asi", "autorun.cmd"],
        &["test.asi", "other.ini"],
        &["NUL.dll", "NUL.ini"],
    ] {
        make(bad);
        assert!(simple(&path).is_err())
    }
    let home = json!({"url":"https://github.com/sjackp/Home-Sweet-Home/releases/download/test/test.zip"});
    make(&["mods/HomeSweetHome.asi","HomeSweetHome.ini","HomeSweetHome.early.ini","setup.cmd"]);
    assert_eq!(package(&path,&home,"larp").unwrap().len(),3);
    assert!(package(&path,&home,"vodka").is_err());
    make(&["HomeSweetHome.asi","HomeSweetHome.ini"]);
    assert!(package(&path,&home,"larp").is_err());
    make(&["readme.md", "Test.asi", "Test.ini"]);
    let p = root.join("vodka.exe");
    fs::write(&p, []).unwrap();
    let v = json!({"engine":"vodka","vodka":p});
    let mut item = json!({"kind":"mod","engine":"larp","modules":["Test.asi.off"],"archive":path,
        "asset":{"sha":format!("{:x}",Sha256::digest(fs::read(&path).unwrap())),"size":fs::metadata(&path).unwrap().len()}});
    assert!(stage(&v, &item).is_err());
    item["engine"] = json!("vodka");
    let dir = root.join("mods");
    fs::create_dir(&dir).unwrap();
    fs::write(dir.join("Test.asi"), "keep").unwrap();
    assert!(stage(&v, &item).is_err());
    assert!(!dir.join("Test.ini").exists());
    assert_eq!(fs::read_to_string(dir.join("Test.asi")).unwrap(), "keep");
    fs::remove_file(dir.join("Test.asi")).unwrap();
    stage(&v, &item).unwrap();
    assert_eq!(mods(&p).unwrap(), vec!["Test.asi.off"]);
    assert_eq!(menyoo::keys(&p).unwrap()["keys"]["Test.asi.off"], "119");
    let mut corrupt = fs::read(&path).unwrap();
    corrupt[4] ^= 1;
    fs::write(&path, corrupt).unwrap();
    assert!(checked(&path, &item["asset"]).is_err());
    fs::remove_dir_all(&root).unwrap();
}
