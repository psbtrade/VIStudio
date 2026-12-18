#![cfg_attr(windows, windows_subsystem = "windows")]
mod catalog;
mod checks;
mod extensions;
mod library;
mod maintenance;
mod menyoo;
mod online;
mod portable;
mod profiles;
mod qbit;
mod setup;
#[cfg(windows)]
mod win;
use std::sync::atomic::{AtomicBool, Ordering};
static QUIT: AtomicBool = AtomicBool::new(false);
use serde_json::{json, Value as V};
use std::{
    env, fs,
    io::{Read, Write},
    net::UdpSocket,
    path::{Path, PathBuf},
    process::{Child, Command, Stdio},
    time::{Duration, Instant},
};
use tiny_http::{Header, Method, Response, Server};
type R<T> = Result<T, Box<dyn std::error::Error>>;
fn secret() -> String {
    let mut b = [0; 12];
    getrandom::fill(&mut b).unwrap();
    b.iter().map(|x| format!("{x:02x}")).collect()
}
fn file(v: &V, k: &str) -> PathBuf {
    PathBuf::from(v[k].as_str().unwrap_or("").trim().trim_matches('"'))
}
fn exe(p: &Path, name: &str) -> bool {
    p.is_absolute()
        && p.is_file()
        && p.file_name()
            .unwrap()
            .to_string_lossy()
            .eq_ignore_ascii_case(name)
}
fn base(p: &Path) -> R<&Path> {
    let d = p.parent().ok_or("Chemin absent")?;
    if exe(p, "larp.exe") {
        Ok(d.parent().ok_or("Dossier Larp absent")?)
    } else {
        Ok(d)
    }
}
fn mods(p: &Path) -> R<Vec<String>> {
    let dir = base(p)?.join("mods");
    let mut out = vec![];
    if dir.exists() {
        for e in fs::read_dir(dir)? {
            let e = e?;
            let s = e.file_name().to_string_lossy().to_string();
            let l = s.to_lowercase();
            if e.path().is_file()
                && [".dll", ".asi", ".dll.off", ".asi.off"]
                    .iter()
                    .any(|x| l.ends_with(x))
            {
                out.push(s)
            }
        }
    }
    out.sort();
    Ok(out)
}
// Uninstall only a selected DLL/ASI already present in the chosen engine's mods directory.
// Files are moved into a timestamp-free random recovery folder, never silently deleted.
fn uninstall_mod_backup(home: &Path, v: &V, name: &str) -> R<V> {
    let binary = binaries(v);
    if !path_ok(&binary) || !mods(&binary)?.iter().any(|n| n == name) {
        return Err("Module introuvable dans ce moteur.".into());
    }
    if Path::new(name).file_name().and_then(|x| x.to_str()) != Some(name) {
        return Err("Nom de module incorrect.".into());
    }
    let dir = base(&binary)?.join("mods");
    if fs::symlink_metadata(&dir)?.file_type().is_symlink() {
        return Err("Dossier de mods lié refusé.".into());
    }
    let source = dir.join(name);
    let meta = fs::symlink_metadata(&source)?;
    if !meta.file_type().is_file() || meta.file_type().is_symlink() {
        return Err("Fichier du module non régulier.".into());
    }
    let stem = name.strip_suffix(".off").unwrap_or(name);
    let stem = stem.rsplit_once('.').ok_or("Extension du mod incorrecte.")?.0;
    let ini = dir.join(format!("{stem}.ini"));
    let has_ini = if ini.exists() {
        let m = fs::symlink_metadata(&ini)?;
        if !m.file_type().is_file() || m.file_type().is_symlink() {
            return Err("Configuration du mod non régulière.".into());
        }
        true
    } else { false };
    let early = dir.join("HomeSweetHome.early.ini");
    let move_early = stem.eq_ignore_ascii_case("HomeSweetHome")
        && fs::symlink_metadata(&early).is_ok_and(|m| m.is_file());
    let backup = home.join("ModBackups").join(engine(v)).join(secret());
    fs::create_dir_all(&backup)?;
    let dest = backup.join(name);
    if let Err(e) = fs::rename(&source, &dest) {
        let _ = fs::remove_dir(&backup);
        return Err(e.into());
    }
    if has_ini {
        if let Err(e) = fs::rename(&ini, backup.join(format!("{stem}.ini"))) {
            let _ = fs::rename(&dest, &source);
            let _ = fs::remove_dir(&backup);
            return Err(e.into());
        }
    }
    if move_early {
        if let Err(e) = fs::rename(&early, backup.join("HomeSweetHome.early.ini")) {
            if has_ini { let _ = fs::rename(backup.join(format!("{stem}.ini")), &ini); }
            let _ = fs::rename(&dest, &source);
            return Err(e.into());
        }
    }
    Ok(json!({"ok":true,"backup":backup,"name":name}))
}
#[test]
fn uninstall_only_selected_engine_mod_with_recovery_copy() {
    let dir = env::temp_dir().join(format!("vi-mod-uninstall-{}", secret()));
    let engine_dir = dir.join("runner");
    let mod_dir = engine_dir.join("mods");
    fs::create_dir_all(&mod_dir).unwrap();
    let exe_path = engine_dir.join("vodka.exe");
    fs::write(&exe_path, b"runner").unwrap();
    fs::write(mod_dir.join("sample.dll.off"), b"module").unwrap();
    fs::write(mod_dir.join("sample.ini"), b"HotKey=119").unwrap();
    fs::write(mod_dir.join("unrelated.asi"), b"keep").unwrap();
    let profile = json!({"engine":"vodka","vodka":exe_path});
    assert!(uninstall_mod_backup(&dir, &profile, "../sample.dll.off").is_err());
    let result=uninstall_mod_backup(&dir, &profile, "sample.dll.off").unwrap();
    let backup=PathBuf::from(result["backup"].as_str().unwrap());
    assert_eq!(fs::read(backup.join("sample.dll.off")).unwrap(), b"module");
    assert_eq!(fs::read(backup.join("sample.ini")).unwrap(), b"HotKey=119");
    assert!(mod_dir.join("unrelated.asi").is_file());
    assert!(!mod_dir.join("sample.dll.off").exists());
    fs::remove_dir_all(dir).unwrap();
}
// Process-local hints for Vodka only. The standard launch path inherits no Studio changes.
fn tune_studio(c: &mut Command, q: &V) {
    if q["adaptive"] == true { c.env("VI_STUDIO_ADAPTIVE","1"); }
    if q["workers"] == 2 || q["workers"] == 4 {
        c.env("LARP_IN_WORLD_PIPELINE_WORKERS", q["workers"].to_string());
    }
    if q["lean"] == true {
        c.env_remove("LARP_KEEP_GRAPHICS_PIPELINES")
            .env("LARP_DLSS_KEEP_SR", "0")
            .env("LARP_RR_PREWARM_SR", "0");
    }
}
#[test]
fn studio_limits_are_opt_in() {
    let mut c = Command::new("vodka-launcher.exe");
    tune_studio(&mut c, &json!({"workers":99}));
    assert_eq!(c.get_envs().count(), 0);
    tune_studio(&mut c, &json!({"workers":2,"lean":true}));
    assert_eq!(c.get_envs().count(), 4);
    assert!(c.get_envs().any(|(k,v)| k=="LARP_IN_WORLD_PIPELINE_WORKERS" && v==Some(std::ffi::OsStr::new("2"))));
}
fn launch(v: &V, mode: &str) -> R<Command> {
    let p = file(v, "vodka");

    if !exe(&p, "vodka.exe") {
        return Err("Choisis vodka.exe dans Réglages.".into());
    }
    let dir = p.parent().unwrap();
    let d = dir;
    let l = dir.join("vodka-launcher.exe");
    if !l.is_file() {
        return Err("vodka-launcher.exe absent du dossier.".into());
    }
    let mut c = Command::new(l);
    profiles::pin_portable(dir, &mut c);
    c.current_dir(dir)
        .env_remove("LARP_MODS_DIR")
        .env_remove("LARP_NO_MODS");
    if mode != "clean" && d.join("mods/menyooStuff/menyooConfig.ini").is_file() {
        c.env("MENYOO_DX12_DIR", d.join("mods/menyooStuff"));
        if exe(&p, "larp.exe") {
            c.env("LARP_MODS_DIR", d.join("mods"));
        }
    }
    if mode == "clean" {
        c.env("LARP_NO_MODS", "1");
    }
    Ok(c)
}
fn pick(folder: bool, archive: bool) -> R<String> {
    #[cfg(not(windows))]
    let _ = (folder, archive);
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        let p = PathBuf::from(env::var_os("SystemRoot").ok_or("Windows absent")?)
            .join("System32/WindowsPowerShell/v1.0/powershell.exe");
        let o=Command::new(p).env("VI_FOLDER",if folder{"yes"}else{"no"}).env("VI_ARCHIVE",if archive{"yes"}else{"no"}).creation_flags(0x08000000).args(["-NoProfile","-STA","-Command",r#"[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false); Add-Type -AssemblyName System.Windows.Forms; if ($env:VI_FOLDER -eq 'yes'){$d=New-Object Windows.Forms.FolderBrowserDialog;if($d.ShowDialog() -eq 'OK'){[Console]::Write($d.SelectedPath)};exit};$d=New-Object Windows.Forms.OpenFileDialog; $d.Filter=if($env:VI_ARCHIVE -eq 'yes'){'Archives ZIP|*.zip'}else{'Application|*.exe'}; if($d.ShowDialog() -eq 'OK'){[Console]::Write($d.FileName)}"#]).output()?;
        if o.status.success() {
            return Ok(String::from_utf8(o.stdout)?);
        }
    }
    Err("Saisis le chemin à la main.".into())
}
fn ip() -> String {
    (move || -> Option<String> {
        let s = UdpSocket::bind("0.0.0.0:0").ok()?;
        s.connect("192.168.1.1:27025").ok()?;
        Some(s.local_addr().ok()?.ip().to_string())
    })()
    .unwrap_or("127.0.0.1".into())
}
#[derive(Default)]
struct App {
    catalog: catalog::Catalog,
    extension: Option<maintenance::Task>,
    larp_exit: Option<i32>,
    larp_log: bool,
    qb: qbit::Session,
    portable: portable::Portable,
    listing: Option<std::thread::JoinHandle<V>>,
    directory: V,
    pending: Option<PathBuf>,
    #[cfg(windows)]
    handle: isize,
    dock: isize,
    overlay: bool,
    updater: Option<maintenance::Task>,
    staged: Option<V>,
    progress: String,
    installer: Option<setup::Job>,
    mode: String,
    menu_view: bool,
    dir: PathBuf,
    v: V,
    game: Option<Child>,
    host: Option<Child>,
    pass: String,
}
fn alive(c: &mut Option<Child>) -> R<bool> {
    if let Some(h) = c {
        if h.try_wait()?.is_none() {
            return Ok(true);
        }
        *c = None;
    }
    Ok(false)
}
fn engine(v: &V) -> &str {
    if v["engine"] == "larp" {
        "larp"
    } else {
        "vodka"
    }
}
fn binaries(v: &V) -> PathBuf {
    file(v, engine(v))
}
fn path_ok(p: &Path) -> bool {
    exe(p, "vodka.exe") || exe(p, "larp.exe")
}
fn larp(v: &V, mode: &str) -> R<Command> {
    let p = file(v, "larp");
    if !exe(&p, "larp.exe") {
        return Err("Indique bin/larp.exe".into());
    }
    let d = base(&p)?;
    let script = if v["series"] == "x" {
        "series-x.cmd"
    } else {
        "series-s.cmd"
    };
    if !d.join(script).is_file() {
        return Err("Script officiel absent du dossier Larp.".into());
    }
    checks::game(v, "larp")?;
    let mut c = Command::new(
        PathBuf::from(env::var_os("SystemRoot").ok_or("Windows requis")?).join("System32/cmd.exe"),
    );
    c.current_dir(d)
        .args(["/d", "/c", "call", script])
        .env_remove("LARP_MODS_DIR")
        .env_remove("LARP_NO_MODS");
    if mode != "clean" && d.join("mods/menyooStuff/menyooConfig.ini").is_file() {
        c.env("MENYOO_DX12_DIR", d.join("mods/menyooStuff"));
        if exe(&p, "larp.exe") {
            c.env("LARP_MODS_DIR", d.join("mods"));
        }
    }
    if mode == "clean" {
        c.env("LARP_NO_MODS", "1");
    }
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        c.creation_flags(0x10);
    }
    Ok(c)
}
impl App {
    fn refresh(&mut self) -> R<()> {
        if let Some(job) = self.installer.take() {
            self.progress = job.status.lock().unwrap().clone();
            if job.task.is_finished() {
                match job.task.join() {
                    Ok(Ok((p, t))) => {
                        self.progress = t;
                        setup::select(self, &job.key, p)?;
                    }
                    Ok(Err(e)) => self.progress = format!("Échec • {e}"),
                    Err(_) => self.progress = "Installation interrompue".into(),
                }
            } else {
                self.installer = Some(job)
            }
        }
        Ok(())
    }
    fn game_running(&mut self) -> R<bool> {
        if self.larp_log {
            if let Some(child) = self.game.as_mut() {
                if let Some(status) = child.try_wait()? {
                    self.larp_exit = Some(status.code().unwrap_or(-1));
                    self.larp_log = false;
                    self.game = None;
                    return Ok(false);
                }
                return Ok(true);
            }
        }
        alive(&mut self.game)
    }
    fn start_larp(&mut self, mode: &str) -> R<()> {
        let mut c = if mode == "direct" {
            let p = file(&self.v, "larp");
            let root = base(&p)?;
            let game = checks::game(&self.v, "larp")?.join(checks::TITLE_FILE);
            let mut c = Command::new(&p);
            c.current_dir(root).arg("run").arg(game).args([
                "--execute",
                "--console",
                if self.v["series"] == "x" {
                    "series-x"
                } else {
                    "series-s"
                },
            ]);
            c.env("LARP_DATA_DIR", profiles::larp_data(root)?)
                .env("LARP_CACHE_DIR", root.join("cache"))
                .env("LARP_MODS_DIR", root.join("mods"))
                .env_remove("LARP_NO_MODS");
            if root.join("user.env").is_file() {
                return Err("Réglages user.env personnalisés : utilise le script officiel pour préserver ta configuration.".into());
            }
            if root.join("mods/menyooStuff/menyooConfig.ini").is_file() {
                c.env("MENYOO_DX12_DIR", root.join("mods/menyooStuff"));
            }
            #[cfg(windows)]
            {
                use std::os::windows::process::CommandExt;
                c.creation_flags(0x10);
            }
            c
        } else {
            larp(&self.v, mode)?
        };
        self.larp_exit = None;
        let f = fs::File::create(self.dir.join("larp-launch.log"))?;
        c.stdout(f.try_clone()?).stderr(f);
        self.game = Some(c.spawn()?);
        self.larp_log = true;
        Ok(())
    }
    fn act(&mut self, q: V) -> R<V> {
        self.refresh()?;
        let a = q["action"].as_str().ok_or("Commande absente")?;
        if self.installer.is_some()
            && matches!(
                a,
                "menyoo"
                    | "configure"
                    | "host"
                    | "native"
                    | "play"
                    | "solo"
                    | "online"
                    | "clean"
                    | "preset"
                    | "toggle"
                    | "bind"
                    | "select"
            )
        {
            return Err("Patiente jusqu’à la fin de l’installation.".into());
        }
        if a.starts_with("storage-") {
            return library::run(&self.dir, &q);
        }
        if a.starts_with("portable-") {
            return self.client(&q);
        }
        if a.starts_with("qb-") {
            return qbit::run(&mut self.qb, &q);
        }
        let running = self.game_running()?;
        let hosting = alive(&mut self.host)?;
        if a.starts_with("ext-") {
            return extensions::act(self, &q, running, hosting);
        }
        if self.extension.is_some()
            && a != "state"
            && matches!(
                a,
                "play"
                    | "native"
                    | "solo"
                    | "online"
                    | "clean"
                    | "install"
                    | "modules"
                    | "host"
                    | "join"
                    | "select"
                    | "apply"
                    | "toggle"
                    | "bind-mod"
                    | "catalog-mod-install" | "catalog-stage"
                    | "update-apply"
                    | "remove-app"
                    | "configure"
                    | "import-save"
                    | "complete-save"
                    | "first-story"
                    | "bind"
                    | "preset"
                    | "larp-direct"
            )
        {
            return Err("Patiente jusqu’à la fin de l’opération d’extension.".into());
        }
        let p = binaries(&self.v);
        if matches!(
            a,
            "first-story" | "import-save" | "complete-save" | "apply" | "catalog-mod-install" | "catalog-stage" | "bind-mod" | "select"
        ) && (running || self.installer.is_some())
        {
            return Err("Ferme le lanceur et attends la fin de l’installation.".into());
        }
        if a.starts_with("catalog-") {
            return self.catalog.run(&self.dir, &self.v, &q);
        }
        match a {
            "identity" => {
                return Ok(
                    json!({"key":maintenance::identity(&self.dir)?,"version":env!("CARGO_PKG_VERSION")}),
                )
            }
            "visit" => {
                maintenance::visit(q["url"].as_str().ok_or("Lien manquant")?)?;
                return Ok(json!({"ok":true}));
            }
            "update-check" | "update-fetch" => {
                if self.updater.is_some() {
                    return Err("Une vérification est déjà en cours.".into());
                }
                let version = if a == "update-fetch" {
                    Some(q["version"].as_str().ok_or("Version absente")?.to_owned())
                } else {
                    None
                };
                let home = self.dir.clone();
                self.updater = Some(std::thread::spawn(move || {
                    maintenance::fetch(&home, version).map_err(|e| e.to_string())
                }));
                return Ok(json!({"busy":true}));
            }
            "update-status" => {
                if self.updater.as_ref().is_some_and(|j| !j.is_finished()) {
                    return Ok(json!({"busy":true}));
                }
                let v = self
                    .updater
                    .take()
                    .ok_or("Vérification terminée.")?
                    .join()
                    .map_err(|_| "Téléchargement interrompu.")??;
                if v["stage"].is_string() {
                    self.staged = Some(v.clone());
                }
                return Ok(v);
            }
            "update-apply" | "remove-app" => {
                if running
                    || hosting
                    || self.installer.is_some()
                    || self.updater.is_some()
                    || self.catalog.busy()
                {
                    return Err("Ferme les moteurs et termine les transferts en cours.".into());
                }
                let v = if a == "update-apply" {
                    Some(self.staged.clone().ok_or("Mise à jour non préparée.")?)
                } else {
                    None
                };
                if !self.portable.stop() {
                    return Err("Le client torrent termine ses écritures.".into());
                }
                maintenance::finish(self, v.as_ref())?;
                return Ok(json!({"ok":true}));
            }
            "overlay" => {
                self.overlay = q["visible"] == true && self.dock != 0;
            }
            "larp-direct" => {
                if running || hosting || self.installer.is_some() {
                    return Err("Ferme la session en cours.".into());
                }
                self.start_larp("direct")?;
            }
            "larp-status" => {
                let log = self.dir.join("larp-launch.log");
                let tail = (|| -> R<String> {
                    use std::io::{Seek, SeekFrom};
                    let mut f = fs::File::open(log)?;
                    let len = f.metadata()?.len();
                    f.seek(SeekFrom::Start(len.saturating_sub(12000)))?;
                    let mut b = vec![];
                    f.take(12000).read_to_end(&mut b)?;
                    Ok(String::from_utf8_lossy(&b).into_owned())
                })()
                .unwrap_or_default();
                return Ok(json!({"active":self.larp_log,"exit":self.larp_exit,"log":tail}));
            }
            "diagnostic" => return checks::report(self, engine(&q)),
            "pin-local" | "read-local-pin" => {
                let path = self.dir.join("local-torrent.json");
                if path.is_symlink() { return Err("Fichier lié refusé".into()); }
                if a == "pin-local" {
                    if q["remove"] == true {
                        if path.exists() { fs::remove_file(path)?; }
                        return Ok(json!({"ok":true}));
                    }
                    let name = q["name"].as_str().filter(|n| n.len() <= 512 && n.to_ascii_lowercase().ends_with(".torrent")).ok_or("Nom invalide")?;
                    let data = q["data"].as_str().filter(|s| s.len() <= 8388608 && s.starts_with("ZD") && s.bytes().all(|b| b.is_ascii_alphanumeric() || b"+/=".contains(&b))).ok_or("Torrent invalide")?;
                    fs::write(path, json!({"name":name,"data":data}).to_string())?;
                    return Ok(json!({"ok":true}));
                }
                if !path.exists() { return Ok(json!({})); }
                if fs::metadata(&path)?.len()>9*1024*1024 { return Err("Torrent trop volumineux".into()); }
                return Ok(serde_json::from_slice(&fs::read(path)?)?);
            }
            "profiles" => return profiles::read(self),
            "validate-profile" => {
                profiles::validate_profile(self, &q["values"])?;
                return Ok(json!({"ok":true}));
            }
            "apply" => {
                profiles::apply(self, &q["values"])?;
            }
            "first-story" => return profiles::first(self, &q),
            "import-save" => return profiles::import(self, &q),
            "complete-save" => return profiles::complete(self, &q),
            "keymap" => return menyoo::keys(&p),
            "bind-mod" => {
                menyoo::custom(&p, &q)?;
            }
            "uninstall-mod" => {
                if running || hosting || self.installer.is_some() {
                    return Err("Ferme le jeu, le serveur et les installations avant de désinstaller.".into());
                }
                if q["engine"] != engine(&self.v) {
                    return Err("Sélectionne le moteur correspondant au module.".into());
                }
                return uninstall_mod_backup(&self.dir, &self.v,
                    q["name"].as_str().ok_or("Module absent.")?);
            }

            "bind" => {
                if running {
                    return Err("Ferme le jeu.".into());
                }
                menyoo::bind(&p, q["key"].as_str().unwrap_or(""))?;
            }
            "menyoo" => {
                if running {
                    return Err("Ferme le jeu.".into());
                }
                let l = file(&self.v, "menyoo");
                if !exe(&l, "menyoo-online-launcher.exe") {
                    return Err("Choisis menyoo-online-launcher.exe.".into());
                }
                self.game = Some(Command::new(&l).current_dir(l.parent().unwrap()).spawn()?);
                self.menu_view = true;
                #[cfg(windows)]
                win::attach(self)?;
            }
            "list" => {
                if self.listing.is_none() {
                    self.listing = Some(std::thread::spawn(online::directory));
                }
            }
            "cancel-join" => {
                self.cancel_join()?;
            }
            "larp-folder" => {
                if running || hosting || self.installer.is_some() {
                    return Err(
                        "Termine la session ou l’installation avant de changer de dossier.".into(),
                    );
                }
                checks::set_larp_folder(&self.v, &file(&q, "path"))?;
            }
            "configure" => {
                if running || !exe(&p, "larp.exe") {
                    return Err("Ferme la session et sélectionne LarpCity.".into());
                }
                let d = base(&p)?;
                if !d.join("configure.cmd").is_file() {
                    return Err("Assistant configure.cmd absent.".into());
                }
                if d.join("game-dir.txt").is_file() {
                    fs::copy(
                        d.join("game-dir.txt"),
                        d.join(format!("game-dir-{}.bak", secret())),
                    )?;
                }
                let mut c = Command::new(
                    PathBuf::from(env::var_os("SystemRoot").ok_or("Windows requis")?)
                        .join("System32/cmd.exe"),
                );
                c.current_dir(d).args(["/d", "/c", "configure.cmd"]);
                #[cfg(windows)]
                {
                    use std::os::windows::process::CommandExt;
                    c.creation_flags(0x10);
                }
                self.game = Some(c.spawn()?);
            }
            "preset" => {
                if running || !path_ok(&p) {
                    return Err("Ferme le jeu et choisis le moteur.".into());
                }
                let target = match q["preset"].as_str() {
                    Some("menu") => "menyoodx12.dll",

                    Some("clean") => "",
                    _ => return Err("Profil inconnu".into()),
                };
                let names = mods(&p)?;
                if !target.is_empty()
                    && !names
                        .iter()
                        .any(|n| n.to_lowercase().trim_end_matches(".off") == target)
                {
                    return Err("Installe d’abord ce module.".into());
                }
                let d = base(&p)?.join("mods");
                let mut changes = vec![];
                for n in names {
                    let low = n.to_lowercase();
                    let off = low.ends_with(".off");
                    let wanted = low.trim_end_matches(".off") == target;
                    if off == wanted {
                        let to = d.join(if off {
                            n[..n.len() - 4].to_string()
                        } else {
                            format!("{n}.off")
                        });
                        if to.exists() {
                            return Err("Deux versions du même fichier sont présentes.".into());
                        }
                        changes.push((d.join(n), to));
                    }
                }
                for (i, (a, b)) in changes.iter().enumerate() {
                    if let Err(err) = fs::rename(a, b) {
                        for (s, t) in changes[..i].iter().rev() {
                            let _ = fs::rename(t, s);
                        }
                        return Err(err.into());
                    }
                }
            }

            "install" | "modules" => {
                if running || hosting {
                    return Err("Ferme la session avant de modifier les moteurs.".into());
                }
                setup::begin(self, &q)?;
            }
            "select" => {
                let k = engine(&q);
                let p = setup::detect(k, &file(&q, "path"))?;
                setup::select(self, k, p)?;
            }
            "undock" => {
                #[cfg(windows)]
                win::close(self);
            }
            "pick" => return Ok(json!({"path":pick(q["folder"]==true,q["archive"]==true)?})),
            "save" => {
                if !q["config"].is_object() {
                    return Err("Profil invalide".into());
                }
                fs::write(self.dir.join("profile.json"), q["config"].to_string())?;
                self.v = q["config"].clone();
            }
            "play" => {
                let k = engine(&q);
                if running || self.installer.is_some() {
                    return Err("Ferme la session en cours.".into());
                }
                checks::game(&self.v, k)?;
                let target = file(&self.v, k);
                setup::select(self, k, target)?;
                if k == "larp" {
                    self.start_larp(a)?;
                } else {
                    let mut c = launch(&self.v, a)?;
                    if q["studio"] == true {
                        if q["adaptive"]==true { setup::verify_engine(&file(&self.v,"vodka"))?; }
                        tune_studio(&mut c, &q);
                    }
                    c.arg("--play");
                    self.game = Some(c.spawn()?);
                }
            }
            "clean" | "online" | "solo" | "native" => {
                if running {
                    return Err("Ferme la session en cours.".into());
                }
                if engine(&self.v) == "larp" {
                    self.start_larp(a)?;
                } else {
                    self.game = Some(launch(&self.v, a)?.spawn()?);
                    self.menu_view = false;
                    #[cfg(windows)]
                    {
                        win::attach(self)?;
                    }
                }
            }
            "toggle" => {
                if q["engine"].is_string() && engine(&q) != engine(&self.v) {
                    return Err("Le moteur sélectionné a changé.".into());
                }
                if running || !path_ok(&p) {
                    return Err("Sélectionne un moteur et ferme le jeu.".into());
                }
                let n = q["name"].as_str().ok_or("Mod absent")?;
                if !mods(&p)?.iter().any(|s| s == n) {
                    return Err("Mod introuvable".into());
                }
                let d = base(&p)?.join("mods");
                let dest = d.join(if n.to_lowercase().ends_with(".off") {
                    n[..n.len() - 4].to_string()
                } else {
                    format!("{n}.off")
                });
                if dest.exists() {
                    return Err("Fichier cible déjà présent".into());
                }
                fs::rename(d.join(n), dest)?;
            }
            "host" | "join" => {
                if self.installer.is_some() {
                    return Err("Installation en cours.".into());
                }
                if running && q["live"] != true {
                    return Err("Ferme le lanceur ou envoie la demande au jeu ouvert.".into());
                }
                if q["live"] == true && !running {
                    return Err("La session est terminée. Relance la partie.".into());
                }
                if !running {
                    checks::game(&self.v, engine(&self.v))?;
                }
                if !running
                    && q["live"] != true
                    && mods(&p)?.iter().any(|n| {
                        n.eq_ignore_ascii_case("vicelink.dll")
                            || n.eq_ignore_ascii_case("menyoodx12.dll.off")
                    })
                {
                    self.act(json!({"action":"preset","preset":"menu"}))?;
                }
                if a == "host" && hosting {
                    return Err("Serveur déjà lancé.".into());
                }
                self.play(&q, a == "host")?;
            }
            "stop" => {
                if let Some(c) = &mut self.host {
                    c.stdin
                        .as_mut()
                        .ok_or("Console indisponible")?
                        .write_all(b"stop\n")?;
                }
            }
            "state" => {}
            _ => return Err("Action inconnue".into()),
        }
        let p = binaries(&self.v);
        let ok = path_ok(&p);
        #[cfg(windows)]
        win::fit(self);
        if self.pending.as_ref().is_some_and(|p| !p.is_file()) {
            self.pending = None
        }
        if self.listing.as_ref().is_some_and(|j| j.is_finished()) {
            self.directory = self.listing.take().unwrap().join().unwrap_or_default();
        }
        let on = alive(&mut self.host)?;
        let game_running = self.game_running()?;
        Ok(
            json!({"version":env!("CARGO_PKG_VERSION"),"beta":file(&self.v,"vodka").parent().is_some_and(|p|p.join("VI-Engine-Beta/vodka-original.exe").is_file()),"playable":[maintenance::ready(&self.v,"vodka"),maintenance::ready(&self.v,"larp")],"root":self.dir.join("Engines"),"dock":self.dock!=0,"menuView":self.menu_view,"mode":self.mode,"directory":self.directory,"listing":self.listing.is_some(),"pending":self.pending.is_some(),"installed":[exe(&file(&self.v,"vodka"),"vodka.exe"),exe(&file(&self.v,"larp"),"larp.exe")],"installing":self.installer.is_some(),"progress":self.progress,"config":self.v,"game":game_running,"host":on,"pass":if on{&self.pass}else{""},"ip":ip(),"vodka":ok,"ready":ok,"larpConfigured":base(&file(&self.v,"larp")).is_ok_and(|d|d.join("game-dir.txt").is_file()),"mods":if ok{mods(&p)?}else{vec![]}}),
        )
    }
}
fn main() -> R<()> {
    let dir = env::var_os("LOCALAPPDATA")
        .map(PathBuf::from)
        .unwrap_or(env::current_dir()?)
        .join("VIStudioNext");
    fs::create_dir_all(&dir)?;
    let app = App {
        v: serde_json::from_slice(&fs::read(dir.join("profile.json")).unwrap_or_default())
            .unwrap_or(json!({})),
        dir,
        ..Default::default()
    };
    let srv = Server::http("127.0.0.1:0").map_err(|e| e.to_string())?;
    let host = srv.server_addr().to_string();
    let key = secret();
    let url = format!("http://{host}/#{key}");
    #[cfg(windows)]
    {
        win::run(srv, app, url, key, host)
    }
    #[cfg(not(windows))]
    {
        println!("{url}");
        serve(srv, app, key, host)
    }
}
fn serve(srv: Server, mut app: App, key: String, host: String) -> R<()> {
    let mut last = Instant::now();
    loop {
        if QUIT.load(Ordering::SeqCst) && app.installer.is_some() {
            let _ = app.refresh();
        }
        if (QUIT.load(Ordering::SeqCst) && app.installer.is_none())
            || (!cfg!(windows) && last.elapsed().as_secs() > 180)
        {
            #[cfg(windows)]
            win::close(&mut app);
            app.portable.stop();
            let _ = app.cancel_join();
            if let Some(h) = app.host.as_mut() {
                if let Some(mut input) = h.stdin.take() {
                    let _ = input.write_all(b"stop\n");
                }
            }
            break;
        }
        let Some(mut req) = srv.recv_timeout(Duration::from_millis(150))? else {
            continue;
        };
        let header = |k: &'static str| {
            req.headers()
                .iter()
                .find(|h| h.field.equiv(k))
                .map(|h| h.value.as_str())
                .unwrap_or("")
        };
        if req.method() == &Method::Get && header("Host") == host && req.url().starts_with("/art/")
        {
            let imgs: &[&[u8]] = &[
                include_bytes!("art/11.12.2026_21.03.07_REC.webp"),
                include_bytes!("art/10.12.2026_01.20.31_REC.webp"),
                include_bytes!("art/10.12.2026_01.20.05_REC.webp"),
                include_bytes!("art/10.12.2026_01.19.07_REC.webp"),
            ];
            if let Some(data) = req.url()[5..]
                .parse::<usize>()
                .ok()
                .and_then(|i| imgs.get(i))
            {
                let _ = req.respond(
                    Response::from_data(data.to_vec())
                        .with_header(Header::from_bytes("Content-Type", "image/webp").unwrap()),
                );
            } else {
                let _ = req.respond(Response::empty(404));
            }
            continue;
        }
        if req.method() == &Method::Get && req.url() == "/display.ttf" && header("Host") == host {
            let _ = req.respond(
                Response::from_data(include_bytes!("Display.ttf").to_vec())
                    .with_header(Header::from_bytes("Content-Type", "font/ttf").unwrap()),
            );
            continue;
        }
        if req.method() == &Method::Get && req.url() == "/guide.webm" && header("Host") == host {
            let _ = req.respond(
                Response::from_data(include_bytes!("guide.webm").to_vec())
                    .with_header(Header::from_bytes("Content-Type", "video/webm").unwrap()),
            );
            continue;
        }
        let (body, ty) = if header("Host") != host {
            continue;
        } else if req.method() == &Method::Get && req.url() == "/icon.svg" {
            (r##"<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><defs><linearGradient id="a" x2="1" y2="1"><stop stop-color="#51286e"/><stop offset="1" stop-color="#e25595"/></linearGradient></defs><rect x="3" y="3" width="58" height="58" rx="14" fill="url(#a)"/><text x="32" y="44" text-anchor="middle" fill="#fff" font-size="29" font-family="Arial,sans-serif" font-weight="900">VI</text></svg>"##.to_string(), "image/svg+xml")
        } else if req.method() == &Method::Get && req.url() == "/peer.js" {
            (
                include_str!("peer.js").to_string(),
                "application/javascript",
            )
        } else if req.method() == &Method::Get && req.url() == "/" {
            (
                include_str!("index.html")
                    .replace("/*STUDIO_CSS*/", include_str!("studio.css"))
                    .replace("/*STUDIO_JS*/", include_str!("studio.js"))
                    .replace("/*VI_I18N*/", include_str!("i18n.js"))
                    .replace("/*VI_FEATURED*/", include_str!("featured-mods.js"))
                    .replace("/*VI_IMPROVEMENTS*/", include_str!("improvements.js")),
                "text/html; charset=utf-8",
            )
        } else if req.method() == &Method::Post
            && req.url() == "/api"
            && header("X-Club") == key
            && header("Origin") == format!("http://{host}")
            && req.body_length().is_some_and(|n| n <= 9 * 1024 * 1024)
        {
            last = Instant::now();
            let mut b = String::new();
            if req
                .as_reader()
                .take(9 * 1024 * 1024)
                .read_to_string(&mut b)
                .is_err()
            {
                continue;
            }
            let r = app
                .act(serde_json::from_str(&b).unwrap_or(V::Null))
                .unwrap_or_else(|e| json!({"error":e.to_string()}));
            (r.to_string(), "application/json")
        } else {
            let _ = req.respond(Response::empty(403));
            continue;
        };
        let mut r = Response::from_string(body);
        for(k,v)in[("Content-Type",ty),("Cache-Control","no-store"),("Content-Security-Policy","default-src 'none'; script-src 'self' 'unsafe-inline'; style-src 'unsafe-inline'; font-src 'self'; img-src 'self' data: blob: https://raw.githubusercontent.com https://user-images.githubusercontent.com https://github.com/user-attachments/ https://private-user-images.githubusercontent.com; media-src 'self' blob:; connect-src 'self' https://api.github.com https://xteacriwezjievvxikuy.supabase.co https://0.peerjs.com wss://0.peerjs.com; frame-ancestors 'none'; base-uri 'none'; form-action 'none'"),("Referrer-Policy","no-referrer")]{r.add_header(Header::from_bytes(k,v).unwrap());}
        let _ = req.respond(r);
    }
    Ok(())
}
