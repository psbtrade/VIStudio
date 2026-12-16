use super::*;

pub const TITLE_FILE: &str = "game_scarlett_master.exe";

fn local_dir(s: &str) -> Option<PathBuf> {
    let d = PathBuf::from(s);
    if !d.is_absolute() {
        return None;
    }
    #[cfg(windows)]
    if !matches!(d.components().next(),Some(std::path::Component::Prefix(x)) if matches!(x.kind(),std::path::Prefix::Disk(_) | std::path::Prefix::VerbatimDisk(_)))
    {
        return None;
    }
    Some(d)
}
fn config_file(root: &Path, k: &str) -> PathBuf {
    if k == "larp" {
        return root.join("game-dir.txt");
    }
    let cfg = root.join("launcher-config.json");
    if cfg.is_file() || root.join("vodka-portable.txt").is_file() {
        return cfg;
    }
    let old = PathBuf::from("F:/UserData/larp-launcher/launcher-config.json");
    if old.is_file() {
        return old;
    }
    PathBuf::from(env::var_os("APPDATA").unwrap_or_default())
        .join("app.skuza.vodka/launcher-config.json")
}
fn configured(root: &Path, k: &str) -> R<PathBuf> {
    let config = config_file(root, k);
    if !config.is_file() {
        return Err("Choisis le dossier du jeu dans le lanceur.".into());
    }
    if fs::metadata(&config)?.len() > 2_000_000 {
        return Err("Fichier de configuration trop volumineux.".into());
    }
    let text = fs::read_to_string(&config)?;
    let raw = text.trim_start_matches('\u{feff}');
    let path = if k == "larp" {
        raw.lines().next().unwrap_or("").trim().to_owned()
    } else {
        let d: V = serde_json::from_str(raw).map_err(|_| {
            "Le profil Vodka est illisible. Ouvre le lanceur pour vérifier les dossiers."
        })?;
        if let Some(core) = d["paths"]["larpExe"]
            .as_str()
            .filter(|s| !s.trim().is_empty())
        {
            if !local_dir(core).is_some_and(|p| p.is_file()) {
                return Err("Le moteur indiqué dans le profil Vodka est introuvable.".into());
            }
        }
        d["paths"]["gameDir"]
            .as_str()
            .unwrap_or("")
            .trim()
            .to_owned()
    };
    local_dir(&path).ok_or_else(|| "Sélectionne un dossier de jeu local dans le lanceur.".into())
}

pub fn game(v: &V, k: &str) -> R<PathBuf> {
    let p = file(v, k);
    if !exe(&p, if k == "larp" { "larp.exe" } else { "vodka.exe" }) {
        return Err("Choisis une installation valide.".into());
    }
    let root = base(&p)?;
    if k == "larp" {
        let script = if v["series"] == "x" {
            "series-x.cmd"
        } else {
            "series-s.cmd"
        };
        if !root.join(script).is_file() || !root.join("bin/launch.ps1").is_file() {
            return Err("Les scripts de lancement LarpCity sont incomplets.".into());
        }
    } else if !root.join("vodka-launcher.exe").is_file() {
        return Err("Le lanceur Vodka est absent de cette installation.".into());
    }
    let dir = configured(root, k)?;
    if !dir.is_dir() {
        return Err("Le dossier du jeu a été déplacé ou le disque est déconnecté.".into());
    }
    if !dir.join(TITLE_FILE).is_file() {
        return Err(format!("Le dossier sélectionné ne contient pas {TITLE_FILE}.").into());
    }
    Ok(dir)
}
pub fn report(app: &App, k: &str) -> R<V> {
    let p = file(&app.v, k);
    let root = base(&p)?;
    let mut local = App {
        dir: app.dir.clone(),
        v: app.v.clone(),
        ..Default::default()
    };
    local.v["engine"] = json!(k);
    let game = game(&app.v, k);
    let profile = profiles::read(&local);
    let (save, story, slots) = match profile {
        Ok(r) => {
            let s = file(&r, "save");
            let check = if r["fresh"] == true {
                Ok(0)
            } else {
                profiles::validate(&s)
            };
            let text = match &check {
                Ok(0) => "Aucune partie enregistrée".to_owned(),
                Ok(n) => format!(
                    "{} emplacement{} histoire détecté{}",
                    n,
                    if *n == 1 { "" } else { "s" },
                    if *n == 1 { "" } else { "s" }
                ),
                Err(e) => e.to_string(),
            };
            (json!(s), text, check.ok())
        }
        Err(e) => (V::Null, e.to_string(), None),
    };
    let menu = root.join("mods");
    let online = menu.join("MenyooDX12.dll").is_file() && menu.join("menyooStuff").is_dir();
    Ok(json!({
        "engine":k,"path":root,"configured":configured(root,k).ok(),
        "game":game.is_ok(),"reason":game.err().map(|e|e.to_string()),
        "story":story,"slots":slots,"save":save,
        "custom":k=="larp"&&root.join("user.ps1").is_file(),
        "menu":online,"host":root.join("VI-Menyoo/menyoo-server.exe").is_file(),
        "pending":menu.join("menyooStuff/auto_join.json").is_file()
    }))
}

#[test]
fn readiness_tracks_moved_game_and_local_profiles() {
    let root = env::temp_dir().join(secret());
    fs::create_dir_all(root.join("bin")).unwrap();
    let game_dir = root.join("Jeu avec espaces");
    fs::create_dir(&game_dir).unwrap();
    for file in [
        "vodka.exe",
        "vodka-launcher.exe",
        "bin/larp.exe",
        "series-s.cmd",
        "series-x.cmd",
        "bin/launch.ps1",
        "vodka-portable.txt",
    ] {
        fs::write(root.join(file), []).unwrap()
    }
    let mut app = App {
        dir: root.clone(),
        v: json!({"vodka":root.join("vodka.exe"),"larp":root.join("bin/larp.exe"),"engine":"vodka"}),
        ..Default::default()
    };
    fs::write(
        root.join("launcher-config.json"),
        json!({"paths":{"gameDir":game_dir,"dataDir":root.join("vodka data")}}).to_string(),
    )
    .unwrap();
    fs::write(
        root.join("game-dir.txt"),
        format!("\u{feff}{}\r\n", game_dir.display()),
    )
    .unwrap();
    for k in ["vodka", "larp"] {
        assert!(!maintenance::ready(&app.v, k));
        assert!(app.act(json!({"action":"play","engine":k})).is_err());
    }
    fs::write(game_dir.join(TITLE_FILE), []).unwrap();
    fs::write(
        root.join("user.env"),
        format!(
            "# profile\nLARP_DATA_DIR = \"{}\"\n",
            root.join("shared").display()
        ),
    )
    .unwrap();
    for k in ["vodka", "larp"] {
        assert!(maintenance::ready(&app.v, k));
        let info = report(&app, k).unwrap();
        assert_eq!(info["game"], true);
        assert_eq!(info["slots"], 0);
        let path = if k == "larp" { "shared" } else { "vodka data" };
        assert_eq!(
            file(&info, "save"),
            root.join(path).join("7952987A").join("saves")
        );
        assert!(!root.join(path).exists());
    }
    assert_eq!(app.v["engine"], "vodka");
    fs::remove_file(game_dir.join(TITLE_FILE)).unwrap();
    assert!(app
        .act(json!({"action":"host","name":"Test","public":false}))
        .is_err());
    assert!(app.host.is_none() && app.pending.is_none());
    fs::write(root.join("user.env"), "LARP_DATA_DIR=relative").unwrap();
    assert!(report(&app, "larp").unwrap()["save"].is_null());
    fs::remove_dir_all(&root).unwrap()
}

// Same one-line UTF-8 file as LarpCity's configure.ps1 on Windows PowerShell.
pub fn set_larp_folder(v: &V, folder: &Path) -> R<()> {
    let p = file(v, "larp");
    if engine(v) != "larp" || !exe(&p, "larp.exe") {
        return Err("Choisis LarpCity avant de configurer le jeu.".into());
    }
    let root = base(&p)?;
    if !root.join("bin/launch.ps1").is_file() {
        return Err("Le script de lancement de LarpCity est absent.".into());
    }
    let name = folder.to_str().ok_or("Chemin invalide.")?;
    if local_dir(name).is_none()
        || name.contains(['\n', '\r'])
        || name.trim() != name
        || !folder.join(TITLE_FILE).is_file()
    {
        return Err(format!(
            "Choisis le dossier contenant {TITLE_FILE}. L’ancienne configuration est conservée."
        )
        .into());
    }
    let path = config_file(root, "larp");
    if configured(root, "larp").ok().as_deref() != Some(folder) {
        profiles::commit(&path, format!("\u{feff}{name}\r\n").as_bytes())?;
    }
    Ok(())
}

#[test]
fn configure_larp_keeps_previous_folder_on_failure() {
    let root = env::temp_dir().join(secret());
    fs::create_dir_all(root.join("bin")).unwrap();
    let dir = root.join("Données & essais");
    fs::create_dir(&dir).unwrap();
    let v = json!({"engine":"larp","larp":root.join("bin/larp.exe")});
    for f in [
        "bin/larp.exe",
        "bin/launch.ps1",
        "series-s.cmd",
        "series-x.cmd",
    ] {
        fs::write(root.join(f), []).unwrap()
    }
    let cfg = root.join("game-dir.txt");
    fs::write(&cfg, "previous").unwrap();
    assert!(set_larp_folder(&v, &dir).is_err());
    assert_eq!(fs::read_to_string(&cfg).unwrap(), "previous");
    fs::write(dir.join(TITLE_FILE), []).unwrap();
    set_larp_folder(&v, &dir).unwrap();
    set_larp_folder(&v, &dir).unwrap();
    assert_eq!(game(&v, "larp").unwrap(), dir);
    assert_eq!(
        fs::read_to_string(&cfg).unwrap(),
        format!("\u{feff}{}\r\n", dir.display())
    );
    let backups: Vec<_> = root
        .read_dir()
        .unwrap()
        .flatten()
        .map(|d| d.path())
        .filter(|p| p.extension().is_some_and(|s| s == "bak"))
        .collect();
    assert_eq!(backups.len(), 1);
    assert_eq!(fs::read_to_string(&backups[0]).unwrap(), "previous");
    #[cfg(windows)]
    {
        let out=Command::new("powershell.exe").args(["-NoProfile","-NonInteractive","-Command",
        "$d=(Get-Content -LiteralPath 'game-dir.txt' -TotalCount 1).Trim(); if (!(Test-Path -LiteralPath (Join-Path $d 'game_scarlett_master.exe'))) {exit 1}"]).current_dir(&root).status().unwrap();
        assert!(out.success())
    }
    fs::remove_dir_all(&root).unwrap()
}
