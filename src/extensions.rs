use super::*;
use sha2::{Digest, Sha256};
const VISE: (&str,&str,&str) = ("https://github.com/letilav0/VISE/releases/download/v0.6.2/VISE-Runner-Bundle-0.6.2-windows-x64.zip","55b56d9967b983a8c5e0f09a433e051b9914887eb33e6e427603b5f421fc5cb2","VISE-Runner-Bundle-0.6.2-windows-x64");
const EMOTES: (&str, &str, &str) = (
    "https://github.com/skicarver522/VI-Emotes/releases/download/v1.2/VI-Emotes-v1.2.zip",
    "f136b309967cb37b3b211f53b458a9f1582f092223cffb7d103cce17457e4661",
    "",
);
const RP: (&str, &str, &str) = (
    "https://github.com/VI-MP/VI-MP/releases/download/v0.3.3/VI-MP-v0.3.3-windows-x64.zip",
    "d7c4f71d989c76f3fb514434cad940d987a4acdd2478981acb0b6f875acd9db4",
    "VI-MP-v0.3.3-windows-x64",
);
fn hash(p: &Path) -> R<String> {
    let mut h = Sha256::new();
    std::io::copy(&mut fs::File::open(p)?, &mut h)?;
    Ok(format!("{:x}", h.finalize()))
}
fn download(dir: &Path, spec: (&str, &str, &str), name: &str) -> R<PathBuf> {
    let zip = dir.join(format!("{name}.zip"));
    let unpack = dir.join(name);
    setup::get(spec.0, &zip, 600_000_000)?;
    if hash(&zip)? != spec.1 {
        return Err("Empreinte SHA-256 incorrecte.".into());
    }
    setup::extract(&zip, &unpack)?;
    Ok(unpack.join(spec.2))
}
fn runner(v: &V, k: &str) -> R<PathBuf> {
    let p = file(v, k);
    if !exe(&p, if k == "larp" { "larp.exe" } else { "vodka.exe" }) {
        return Err("Choisis un moteur installé.".into());
    }
    Ok(p.parent().unwrap().canonicalize()?)
}
fn emotes_root(p: &Path) -> R<PathBuf> {
    let valid = |p: &Path| {
        p.join("plugins/vi-emotes-pose.asi").is_file() && p.join("scripts/vi_emotes.luau").is_file()
    };
    if valid(p) {
        return Ok(p.into());
    }
    for e in fs::read_dir(p)? {
        let e = e?;
        if e.path().is_dir() && valid(&e.path()) {
            return Ok(e.path());
        }
    }
    Err("Structure VI-Emotes non reconnue.".into())
}
pub(super) fn files(root: &Path, dir: &Path, out: &mut Vec<PathBuf>) -> R<()> {
    for e in fs::read_dir(dir)? {
        let e = e?;
        let p = e.path();
        let t = e.file_type()?;
        if t.is_symlink() {
            return Err("Lien symbolique refusé.".into());
        }
        if t.is_dir() {
            files(root, &p, out)?
        } else if t.is_file() {
            out.push(p.strip_prefix(root)?.to_owned())
        }
    }
    Ok(())
}
// All writes stay in the selected runner, never replace unrelated modules/config.
pub(super) fn merge(sources: &[PathBuf], target: &Path) -> R<()> {
    let pairs=sources.iter().map(|p|(p.as_path(),target)).collect::<Vec<_>>();
    merge_pairs(&pairs)
}
pub(super) fn merge_pairs(pairs:&[(&Path,&Path)])->R<()>{
    let mut plan: Vec<(PathBuf, PathBuf)> = vec![];
    for &(src,target) in pairs {
        let mut list = vec![];
        files(src, src, &mut list)?;
        for rel in list {
            let lower = rel.to_string_lossy().to_ascii_lowercase();
            // The upstream bundle includes development examples and installer scripts;
            // only runtime contents are needed.
            let norm = lower.replace('\\', "/");
            if norm.starts_with("scripts/examples/")
                || norm.starts_with("docs/")
                || norm == "readme.md"
                || norm == "mods/readme.txt"
                || norm == "mods/stream/readme.txt"
                || norm == "plugins/locales/readme.txt"
            {
                continue;
            }
            if lower.ends_with(".ps1")
                || lower.ends_with(".cmd")
                || lower.ends_with(".bat")
                || lower.ends_with(".exe")
                || lower.ends_with(".msi")
            {
                continue;
            }
            let dst = target.join(&rel);
            let from = src.join(&rel);
            let mut cursor = target.to_owned();
            for component in rel.components() {
                cursor.push(component);
                if let Ok(m) = fs::symlink_metadata(&cursor) {
                    if m.file_type().is_symlink() || !cursor.canonicalize()?.starts_with(target) {
                        return Err("Dossier lié refusé.".into());
                    }
                }
            }
            if dst.exists() {
                if dst.is_file() && hash(&dst)? == hash(&from)? {
                    continue;
                }
                if lower.ends_with("vi_emotes.json") {
                    continue;
                }
                return Err(
                    format!("Conflit avec {}. Aucun fichier remplacé.", rel.display()).into(),
                );
            }
            if let Some((old, _)) = plan.iter().find(|(_, d)| d == &dst) {
                if hash(old)? == hash(&from)? {
                    continue;
                }
                return Err(format!("Conflit entre archives : {}", rel.display()).into());
            }
            plan.push((from, dst));
        }
    }
    let mut created = vec![];
    let result = (|| -> R<()> {
        for (from, dst) in plan {
            fs::create_dir_all(dst.parent().unwrap())?;
            let mut f = fs::File::create_new(&dst)?;
            created.push(dst);
            std::io::copy(&mut fs::File::open(from)?, &mut f)?;
            f.sync_all()?;
        }
        Ok(())
    })();
    if result.is_err() {
        for p in created {
            let _ = fs::remove_file(p);
        }
    }
    result
}
fn install_emotes(root: &Path, tmp: &Path) -> R<V> {
    let em = emotes_root(&download(tmp, EMOTES, "emotes")?)?;
    let mut sources = vec![];
    if !root.join("vise_core.dll").is_file() || !root.join("plugins/vise-luau.asi").is_file() {
        sources.push(download(tmp, VISE, "vise")?);
    } else {
        // Never overwrite an installed loader. Check its bundle version.
        let v: V =
            serde_json::from_slice(&fs::read(root.join("vise-bundle.json")).map_err(|_| {
                "VISE déjà présent : vérifie sa version et son installation (0.6.2 minimum)."
            })?)?;
        let version = v["version"]
            .as_str()
            .or(v["vise_version"].as_str())
            .unwrap_or("");
        let parts: Vec<u32> = version
            .trim_start_matches('v')
            .split('.')
            .filter_map(|x| x.parse().ok())
            .collect();
        if parts.len() != 3 || parts.as_slice() < &[0, 6, 2] {
            return Err(
                "Mets VISE à jour vers 0.6.2 ou ultérieur avant d’installer VI-Emotes.".into(),
            );
        }
    }
    sources.push(em);
    merge(&sources, root)?;
    Ok(json!({"ok":true,"message":"VI-Emotes installé. Vérifie la compatibilité dans le jeu."}))
}
// Uninstall VI-Emotes only, preserving the shared VISE loader and unrelated scripts.
fn remove_emotes(root: &Path, home: &Path, k: &str) -> R<V> {
    let files = ["plugins/vi-emotes-pose.asi","scripts/vi_emotes.luau","scripts/.data/vi_emotes.json"];
    let mut existing=Vec::new();
    for rel in files {
        let path=root.join(rel);
        if path.exists() {
            let meta=fs::symlink_metadata(&path)?;
            if !meta.file_type().is_file() || meta.file_type().is_symlink() || !path.canonicalize()?.starts_with(root) {
                return Err("Fichier VI-Emotes non régulier.".into());
            }
            existing.push((path,rel));
        }
    }
    if existing.is_empty(){return Err("VI-Emotes n'est pas installé.".into());}
    let backup=home.join("ModBackups").join(k).join(format!("emotes-{}",secret()));
    fs::create_dir_all(&backup)?;
    let mut moved=Vec::new();
    for (from,rel) in existing {
        let to=backup.join(rel);
        fs::create_dir_all(to.parent().ok_or("Chemin absent")?)?;
        if let Err(e)=fs::rename(&from,&to) {
            for (prev_src,prev_dest) in moved.into_iter().rev() {
                let _=fs::rename(prev_dest,prev_src);
            }
            return Err(e.into());
        }
        moved.push((from,to));
    }
    Ok(json!({"ok":true,"backup":backup,
      "message":"VI-Emotes désinstallé. Le chargeur VISE reste en place pour les autres mods."}))
}
fn key(s: &str) -> bool {
    (s.len()==1 && (s.as_bytes()[0].is_ascii_uppercase() || s.as_bytes()[0].is_ascii_digit())) ||
    (s.starts_with('F')&&s[1..].parse::<u8>().is_ok_and(|n|(1..=12).contains(&n))) ||
    "TAB CAPS LSHIFT RSHIFT LCTRL RCTRL LALT RALT MMB MOUSE4 MOUSE5 NUM0 NUM1 NUM2 NUM3 NUM4 NUM5 NUM6 NUM7 NUM8 NUM9 GRAVE MINUS EQUALS LBRACKET RBRACKET SEMICOLON APOSTROPHE COMMA PERIOD SLASH BACKSLASH HOME END DELETE PAGEUP PAGEDOWN".split_whitespace().any(|k|k==s)
}
fn pad(s: &str) -> bool {
    "DPAD_LEFT DPAD_RIGHT DPAD_UP DPAD_DOWN LB RB LT RT LS RS BACK TOUCHPAD X Y B A"
        .split_whitespace()
        .any(|k| k == s)
}
fn emote_keys(root: &Path, q: &V) -> R<V> {
    let path = root.join("scripts/.data/vi_emotes.json");
    let installed = root.join("scripts/vi_emotes.luau").is_file()
        && root.join("plugins/vi-emotes-pose.asi").is_file();
    let mut v = if path.exists() {
        if fs::metadata(&path)?.len() > 1_000_000 {
            return Err("Configuration trop grande.".into());
        }
        serde_json::from_slice::<V>(&fs::read(&path)?)?
    } else {
        json!({})
    };
    if !v.is_object() {
        return Err("Configuration invalide.".into());
    }
    if q["action"] == "ext-emote-keys" {
        if !installed {
            return Err("Installe VI-Emotes d’abord.".into());
        }
        let a = q["wheel"].as_str().unwrap_or("");
        let b = q["sync"].as_str().unwrap_or("");
        let c = q["pad"].as_str().unwrap_or("DPAD_LEFT");
        if !key(a) || !key(b) || a == b || !pad(c) {
            return Err("Choisis deux touches différentes et un bouton de manette valide.".into());
        }
        for p in [
            root.join("scripts"),
            root.join("scripts/.data"),
            path.clone(),
        ] {
            if p.exists() && !p.canonicalize()?.starts_with(root) {
                return Err("Configuration externe refusée.".into());
            }
        }
        if v["settings"].is_null() {
            v["settings"] = json!({});
        }
        if !v["settings"].is_object() {
            return Err("Paramètres VI-Emotes invalides.".into());
        }
        // VISE persists storage.get("settings") under the settings object.
        v["settings"]["version"] = json!(8);
        v["settings"]["wheel_key"] = json!(a);
        v["settings"]["sync_key"] = json!(b);
        v["settings"]["pad_button"] = json!(c);
        fs::create_dir_all(path.parent().unwrap())?;
        profiles::commit(&path, &serde_json::to_vec_pretty(&v)?)?;
    }
    Ok(
        json!({"installed":installed,"wheel":v["settings"]["wheel_key"].as_str().unwrap_or("B"),"sync":v["settings"]["sync_key"].as_str().unwrap_or("Y"),"pad":v["settings"]["pad_button"].as_str().unwrap_or("DPAD_LEFT")}),
    )
}
fn rp_root(root: &Path) -> PathBuf {
    root.join("VI-MP").join(RP.2)
}
fn rp_install(root: &Path, tmp: &Path) -> R<V> {
    let p = download(tmp, RP, "vimp")?;
    if !p.join("vimp.exe").is_file() || !p.join("vimp-server.exe").is_file() {
        return Err("Archive VI:MP incomplète.".into());
    }
    let dest = rp_root(root);
    if dest.exists() {
        return Err("VI:MP est déjà présent. Rien n’a été remplacé.".into());
    }
    fs::create_dir_all(dest.parent().unwrap())?;
    fs::rename(p, dest)?;
    Ok(json!({"ok":true,"message":"VI:MP installé."}))
}
fn server_list(v: &V) -> V {
    let mut list = vec![];
    if let Some(rows) = v["servers"].as_array() {
        for s in rows.iter().take(500) {
            let Some(ip) = s["ip"]
                .as_str()
                .and_then(|s| s.parse::<std::net::Ipv4Addr>().ok())
            else {
                continue;
            };
            let Some(port) = s["port"].as_u64().filter(|n| (1..=65535).contains(n)) else {
                continue;
            };
            let name = s["name"]
                .as_str()
                .unwrap_or("Serveur VI:MP")
                .chars()
                .take(100)
                .collect::<String>();
            list.push(json!({"address":format!("{ip}:{port}"),"name":name,"players":s["players"].as_u64().unwrap_or(0),"max":s["max_players"].as_u64().unwrap_or(0),"locked":s["locked"]==true,"verified":s["verified"]==true,"version":s["version"]}));
        }
    }
    json!({"servers":list})
}
fn directory(tmp: &Path) -> R<V> {
    let p = tmp.join("servers.json");
    setup::get("https://masterlist.vimp.app/servers", &p, 2_000_000)?;
    let v: V = serde_json::from_slice(&fs::read(p)?)?;
    if !v["servers"].is_array() {
        return Err("Réponse de la liste publique inconnue.".into());
    }
    Ok(server_list(&v))
}
fn ui(app: &mut App, p: &Path) -> R<V> {
    if !p.is_file() {
        return Err("Lanceur absent.".into());
    }
    app.game = Some(Command::new(p).current_dir(p.parent().unwrap()).spawn()?);
    app.menu_view = true;
    #[cfg(windows)]
    {
        if let Err(e) = win::attach(app) {
            return Ok(json!({"ok":true,"embedded":false,"message":e.to_string()}));
        }
    }
    Ok(json!({"ok":true,"embedded":app.dock!=0}))
}
fn custom_record(app: &App) -> R<V> {
    let p = app.dir.join("custom-engines.json");
    if p.exists() {
        Ok(serde_json::from_slice(&fs::read(p)?)?)
    } else {
        Ok(json!([]))
    }
}
pub fn candidates(root: &Path) -> R<Vec<PathBuf>> {
    let mut list = vec![];
    files(root, root, &mut list)?;
    Ok(list
        .into_iter()
        .filter(|p| p.extension().is_some_and(|s| s.eq_ignore_ascii_case("exe")))
        .map(|p| root.join(p))
        .take(100)
        .collect())
}
fn local_exe(p: &Path, root: &Path) -> R<PathBuf> {
    let p = p.canonicalize()?;
    if !p.starts_with(root.canonicalize()?)
        || !p.is_file()
        || !p.extension().is_some_and(|e| e.eq_ignore_ascii_case("exe"))
    {
        return Err("Choisis un exécutable de ce dossier.".into());
    }
    Ok(p)
}
pub fn act(app: &mut App, q: &V, running: bool, hosting: bool) -> R<V> {
    let a = q["action"].as_str().unwrap_or("");
    let k = engine(q);
    let home = app.dir.clone();
    if a == "ext-status" {
        if let Some(t) = app.extension.as_ref() {
            if !t.is_finished() {
                return Ok(json!({"busy":true}));
            }
        }
        return Ok(app
            .extension
            .take()
            .ok_or("Aucune opération.")?
            .join()
            .map_err(|_| "Opération interrompue.")??);
    }
    if a == "ext-info" {
        return Ok(
            json!({"rp":rp_root(&home).join("vimp.exe").is_file(),"custom":custom_record(app)?,"larpUi":app.v["larpUi"],"emotes":runner(&app.v,k).and_then(|p|emote_keys(&p,q)).unwrap_or(json!({"installed":false,"wheel":"B","sync":"Y"}))}),
        );
    }
    if app.extension.is_some() {
        return Err("Une opération est déjà en cours.".into());
    }
    if a != "ext-rp-list" && (running || hosting || app.installer.is_some()) {
        return Err("Ferme la session ou attends l’installation.".into());
    }
    match a {
        "ext-emote-keys" => return emote_keys(&runner(&app.v, k)?, q),
        "ext-emotes-remove" => return remove_emotes(&runner(&app.v,k)?,&home,k),
        "ext-rp-list" | "ext-rp-install" | "ext-emotes-install" => {
            let target = if a == "ext-emotes-install" {
                Some(runner(&app.v, k)?)
            } else {
                None
            };
            let op = a.to_owned();
            let tmp = home.join(format!("extension-{}", secret()));
            app.extension = Some(std::thread::spawn(move || {
                let result = (|| -> R<V> {
                    fs::create_dir_all(&tmp)?;
                    match op.as_str() {
                        "ext-rp-list" => directory(&tmp),
                        "ext-rp-install" => rp_install(&home, &tmp),
                        _ => install_emotes(target.as_ref().unwrap(), &tmp),
                    }
                })();
                let _ = fs::remove_dir_all(&tmp);
                result.map_err(|e| e.to_string())
            }));
            return Ok(json!({"busy":true}));
        }
        "ext-rp-open" => return ui(app, &rp_root(&home).join("vimp.exe")),
        "ext-rp-select" => {
            let p = rp_root(&home).join("vimp.exe");
            let address = q["address"]
                .as_str()
                .unwrap_or("")
                .parse::<std::net::SocketAddrV4>()?;
            if address.port() == 0 {
                return Err("Port invalide.".into());
            }
            if !p.is_file() {
                return Err("Installe VI:MP d’abord.".into());
            }
            app.game = Some(
                Command::new(&p)
                    .current_dir(p.parent().unwrap())
                    .arg(format!("vimp://connect/{address}"))
                    .spawn()?,
            );
            app.menu_view = true;
            #[cfg(windows)]
            {
                if let Err(e) = win::attach(app) {
                    return Ok(json!({"ok":true,"embedded":false,"message":e.to_string()}));
                }
            }
            return Ok(json!({"ok":true,"embedded":app.dock!=0}));
        }
        "ext-rp-join" => {
            let p = rp_root(&home).join("vimp.exe");
            let address = q["address"]
                .as_str()
                .unwrap_or("")
                .parse::<std::net::SocketAddrV4>()?;
            if address.port() == 0 {
                return Err("Port invalide.".into());
            }
            let game = checks::game(&app.v, k)?.join(checks::TITLE_FILE);
            let runner = file(&app.v, k);
            if mods(&runner)?.iter().any(|m| {
                m.eq_ignore_ascii_case("menyoodx12.dll") || m.eq_ignore_ascii_case("vicelink.dll")
            }) {
                return Err(
                    "Désactive Menyoo/ViceLink pour ce moteur avant de rejoindre VI:MP.".into(),
                );
            }
            let nick = app.v["nick"]
                .as_str()
                .filter(|s| !s.trim().is_empty())
                .unwrap_or("Joueur");
            let mut c = Command::new(&p);
            c.current_dir(p.parent().unwrap())
                .arg("play")
                .arg(address.to_string())
                .arg("--larp")
                .arg(runner)
                .arg("--game")
                .arg(game)
                .args(["--runtime", "larp", "--name", nick, "--wait"]);
            c.args(["--console", if app.v["series"] == "x" { "x" } else { "s" }]);
            if let Some(pass) = q["password"].as_str().filter(|s| !s.is_empty()) {
                c.arg("--password").arg(pass);
            }
            #[cfg(windows)]
            {
                use std::os::windows::process::CommandExt;
                c.creation_flags(0x10);
            }
            app.game = Some(c.spawn()?);
            return Ok(json!({"ok":true}));
        }
        "ext-larp-ui" => {
            let root = base(&file(&app.v, "larp"))?.to_owned();
            let p = local_exe(&file(q, "path"), &root)?;
            if p.file_name().is_some_and(|n| {
                n.eq_ignore_ascii_case("larp.exe") || n.eq_ignore_ascii_case(checks::TITLE_FILE)
            }) {
                return Err("Choisis le lanceur graphique, pas le moteur ni le jeu.".into());
            }
            app.v["larpUi"] = json!(p);
            fs::write(home.join("profile.json"), app.v.to_string())?;
            return Ok(json!({"ok":true}));
        }
        "ext-larp-open" => {
            let root = base(&file(&app.v, "larp"))?.to_owned();
            let p = local_exe(&file(&app.v, "larpUi"), &root)?;
            return ui(app, &p);
        }
        "ext-register" => {
            let root = home.join("CustomEngines");
            let p = local_exe(&file(q, "path"), &root)?;
            let name = q["name"]
                .as_str()
                .filter(|s| !s.trim().is_empty() && s.chars().count() <= 60)
                .ok_or("Nom invalide.")?;
            let mut rows = custom_record(app)?;
            let arr = rows.as_array_mut().ok_or("Liste invalide.")?;
            arr.push(json!({"id":secret(),"name":name,"path":p,"modTool":q["modTool"]==true,"sha":hash(&p)?}));
            fs::write(home.join("custom-engines.json"), rows.to_string())?;
            return Ok(json!({"ok":true}));
        }
        "ext-custom-open" => {
            let rows = custom_record(app)?;
            let row = rows
                .as_array()
                .and_then(|a| a.iter().find(|r| r["id"] == q["id"]))
                .ok_or("Moteur inconnu.")?;
            let p = local_exe(&file(row, "path"), &home.join("CustomEngines"))?;
            if row["sha"].is_string() && row["sha"]!=hash(&p)? {return Err("Exécutable modifié. Réimporte le ZIP.".into());}
            return ui(app, &p);
        }
        _ => Err("Commande d’extension inconnue.".into()),
    }
}
#[test]
fn extension_keys_and_directory() {
    assert!(key("F12"));
    assert!(!key("F13"));
    assert!(!key(""));
    assert!(key("A"));
    let v = server_list(
        &json!({"servers":[{"ip":"127.0.0.1","port":7788,"name":"RP"},{"ip":"invalid","port":7788},{"ip":"127.0.0.1","port":0}]}),
    );
    assert_eq!(v["servers"].as_array().unwrap().len(), 1);
    assert_eq!(v["servers"][0]["address"], "127.0.0.1:7788");
}
#[test]
fn extension_merge_preserves_conflicts() {
    let root = env::temp_dir().join(secret());
    let src = root.join("source");
    let dst = root.join("target");
    fs::create_dir_all(&src).unwrap();
    fs::create_dir(&dst).unwrap();
    fs::write(src.join("a.dll"), b"a").unwrap();
    fs::write(src.join("z.dll"), b"z").unwrap();
    fs::write(dst.join("z.dll"), b"old").unwrap();
    assert!(merge(&[src], &dst).is_err());
    assert!(!dst.join("a.dll").exists());
    assert_eq!(fs::read(dst.join("z.dll")).unwrap(), b"old");
    fs::remove_dir_all(root).unwrap();
}
#[test]
fn emote_settings_match_vise_storage() {
    let root = env::temp_dir().join(secret());
    fs::create_dir_all(root.join("scripts/.data")).unwrap();
    fs::create_dir_all(root.join("plugins")).unwrap();
    fs::write(root.join("scripts/vi_emotes.luau"), b"fixture").unwrap();
    fs::write(root.join("plugins/vi-emotes-pose.asi"), b"fixture").unwrap();
    let path = root.join("scripts/.data/vi_emotes.json");
    fs::write(
        &path,
        br#"{"settings":{"version":8,"music":false,"wheel_key":"B"},"other":true}"#,
    )
    .unwrap();
    let out = emote_keys(
        &root.canonicalize().unwrap(),
        &json!({"action":"ext-emote-keys","wheel":"F8","sync":"K","pad":"RB"}),
    )
    .unwrap();
    assert_eq!(out["wheel"], "F8");
    assert_eq!(out["pad"], "RB");
    let v: V = serde_json::from_slice(&fs::read(path).unwrap()).unwrap();
    assert_eq!(v["settings"]["sync_key"], "K");
    assert_eq!(v["settings"]["music"], false);
    assert_eq!(v["other"], true);
    fs::remove_dir_all(root).unwrap();
}

#[test]
#[ignore = "Network test; never load the downloaded modules"]
fn official_mod_layouts_emotes() -> R<()> {
    let dir = env::temp_dir().join(secret());
    fs::create_dir(&dir)?;
    let tmp = dir.join("tmp");
    fs::create_dir(&tmp)?;
    let mut profile = json!({});
    for (k,rel) in [("vodka","stable/vodka.exe"),("larp","other/bin/larp.exe")] {
        let p=dir.join(rel);
        fs::create_dir_all(p.parent().unwrap())?;
        fs::write(&p,b"test")?;
        profile[k]=json!(p);
        let root=runner(&profile,k)?;
        if k=="vodka" {
            install_emotes(&root,&tmp)?;
        } else {
            merge(&[tmp.join("vise").join(VISE.2),emotes_root(&tmp.join("emotes"))?],&root)?;
        }
        for f in ["vise_core.dll","plugins/vise-luau.asi","plugins/vi-emotes-pose.asi","scripts/vi_emotes.luau"]{
            assert!(root.join(f).is_file(),"{k}: {f}");
        }
        emote_keys(&root,&json!({"action":"ext-emote-keys","wheel":"F8","sync":"K","pad":"RB"}))?;
        println!("Layout OK VI-Emotes v1.2 and VISE 0.6.2 {k}");
    }
    fs::remove_dir_all(dir)?;
    Ok(())
}
