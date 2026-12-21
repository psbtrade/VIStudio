//! Local and intentionally conservative Call of Duty configuration repair engine.
//! No process injection, anti-cheat hooks, driver modifications or unverified registry writes.
use serde::{Deserialize, Serialize};
use std::{
    collections::{hash_map::DefaultHasher, BTreeMap, HashSet},
    env, fs,
    hash::{Hash, Hasher},
    io::{self, Write},
    path::{Path, PathBuf},
    process::{Command, Stdio},
    time::{SystemTime, UNIX_EPOCH},
};

#[derive(Clone, Debug, Default)]
pub struct SystemInfo {
    pub cpu: String,
    pub gpu: String,
    pub display: String,
    pub power: String,
    pub game_running: bool,
    pub process_check_ok: bool,
    pub hint: String,
}

#[derive(Clone, Debug)]
pub struct Configuration {
    pub path: PathBuf,
    pub read_only: bool,
    pub modified_unix: u64,
    pub settings: BTreeMap<String, String>,
    pub content_error: Option<String>,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Profile {
    Repair,
    Competitive,
    Balanced,
}

impl Profile {
    pub fn label(self) -> &'static str {
        match self {
            Profile::Repair => "Réparer sans sacrifier la qualité",
            Profile::Competitive => "FPS compétitif",
            Profile::Balanced => "Équilibré 1440p",
        }
    }
}

#[derive(Clone, Debug)]
pub struct SettingChange {
    pub name: String,
    pub before: String,
    pub after: String,
}

#[derive(Clone, Serialize, Deserialize, Debug)]
pub struct Backup {
    pub original: PathBuf,
    pub backup: PathBuf,
    pub date_unix: u64,
    pub was_read_only: bool,
}

#[derive(Clone, Debug)]
pub struct ApplyResult {
    pub changes: Vec<SettingChange>,
    pub backup: Option<PathBuf>,
    pub missing_keys: Vec<String>,
    pub cleared_read_only: bool,
}

pub fn app_dir() -> PathBuf {
    env::var_os("LOCALAPPDATA")
        .map(PathBuf::from)
        .unwrap_or_else(env::temp_dir)
        .join("COD-Rescue-Studio")
}

fn now_unix() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_secs()
}

fn run_output(program: &str, args: &[&str]) -> Option<String> {
    let output = Command::new(program)
        .args(args)
        .stdin(Stdio::null())
        .output()
        .ok()?;
    if !output.status.success() {
        return None;
    }
    let s = String::from_utf8_lossy(&output.stdout).trim().to_owned();
    if s.is_empty() { None } else { Some(s) }
}

fn is_game_process(s: &str) -> bool {
    // tasklist /FO CSV /NH, use full quoted executable names to avoid matching unrelated processes.
    let lower = s.to_ascii_lowercase();
    ["cod.exe", "cod26.exe", "codmw4.exe", "codhq.exe", "callofduty.exe", "modernwarfare4.exe"]
        .iter()
        .any(|name| lower.lines().any(|l| l.trim_start().starts_with(&format!("\"{name}\""))))
}

pub fn game_status() -> Result<bool, String> {
    let output = run_output("tasklist.exe", &["/FO", "CSV", "/NH"])
        .ok_or_else(|| "Impossible de vérifier les processus Windows (tasklist).".to_string())?;
    Ok(is_game_process(&output))
}

pub fn inspect_system() -> SystemInfo {
    let (game_running, process_check_ok) = match game_status() {
        Ok(b) => (b, true),
        Err(_) => (false, false),
    };
    let gpu = run_output(
        "nvidia-smi.exe",
        &["--query-gpu=name,driver_version,temperature.gpu,utilization.gpu,memory.used", "--format=csv,noheader,nounits"],
    )
    .or_else(|| run_output("powershell.exe", &["-NoProfile", "-NonInteractive", "-Command", "(Get-CimInstance Win32_VideoController | Select-Object -First 1 -ExpandProperty Name)"]))
    .unwrap_or_else(|| "GPU non détecté (commande indisponible)".into());
    let cpu = run_output("powershell.exe", &["-NoProfile", "-NonInteractive", "-Command", "(Get-CimInstance Win32_Processor | Select-Object -First 1 -ExpandProperty Name)"])
        .unwrap_or_else(|| "CPU non détecté".into());
    let display = run_output("powershell.exe", &["-NoProfile", "-NonInteractive", "-Command", "Get-CimInstance Win32_VideoController | Select-Object -First 1 | ForEach-Object { \"$($_.CurrentHorizontalResolution)x$($_.CurrentVerticalResolution) @ $($_.CurrentRefreshRate) Hz\" }"])
        .unwrap_or_else(|| "Fréquence non disponible".into());
    let power = run_output("powercfg.exe", &["/getactivescheme"])
        .unwrap_or_else(|| "Plan Windows non disponible".into());
    SystemInfo {
        cpu,
        gpu,
        display,
        power,
        game_running,
        process_check_ok,
        hint: "Désactive l'optimisation automatique du jeu dans NVIDIA App. Vérifie aussi DLSS et la compilation des shaders dans MW4.".into(),
    }
}

fn unique_roots() -> Vec<PathBuf> {
    let mut dirs = Vec::new();
    let mut push = |p: PathBuf| {
        if !dirs.iter().any(|r: &PathBuf| r.to_string_lossy().eq_ignore_ascii_case(&p.to_string_lossy())) {
            dirs.push(p);
        }
    };
    if let Some(local) = env::var_os("LOCALAPPDATA") {
        let local = PathBuf::from(local);
        push(local.join("Activision").join("Call of Duty").join("players"));
        let packages = local.join("Packages");
        if let Ok(entries) = fs::read_dir(packages) {
            for e in entries.flatten() {
                if e.file_type().map(|t| t.is_dir()).unwrap_or(false) {
                    push(e.path().join("LocalCache").join("Local").join("Activision").join("Call of Duty").join("players"));
                }
            }
        }
    }
    if let Some(home) = env::var_os("USERPROFILE") {
        let home = PathBuf::from(home);
        push(home.join("Documents").join("Call of Duty").join("players"));
        push(home.join("OneDrive").join("Documents").join("Call of Duty").join("players"));
        push(home.join("OneDrive").join("Dokumente").join("Call of Duty").join("players"));
        push(home.join("OneDrive").join("Documentos").join("Call of Duty").join("players"));
    }
    for key in ["OneDrive", "OneDriveCommercial", "OneDriveConsumer"] {
        if let Some(root) = env::var_os(key) {
            push(PathBuf::from(root).join("Documents").join("Call of Duty").join("players"));
        }
    }
    dirs
}

pub fn default_players_dir() -> PathBuf {
    env::var_os("LOCALAPPDATA").map(PathBuf::from).unwrap_or_else(env::temp_dir)
        .join("Activision").join("Call of Duty").join("players")
}

pub fn inspect_manual_config(path: PathBuf) -> Result<Configuration, String> {
    if !is_cod26_config(&path) {
        return Err("Choisis un fichier s.*cod26.txt de MW4, pas un ancien jeu COD.".into());
    }
    let metadata = fs::metadata(&path).map_err(|e| format!("Fichier inaccessible : {e}"))?;
    if !metadata.is_file() { return Err("Ce chemin ne pointe pas vers un fichier.".into()); }
    let text = read_text(&path)?;
    if !text.contains("CapFps@") && !text.contains("RecommendedSet@") {
        return Err("Format MW4 non reconnu.".into());
    }
    let modified_unix = metadata.modified().ok().and_then(|t| t.duration_since(UNIX_EPOCH).ok())
        .map(|d| d.as_secs()).unwrap_or_default();
    Ok(Configuration {
        path,
        read_only: metadata.permissions().readonly(),
        modified_unix,
        settings: parse_settings(&text),
        content_error: None,
    })
}

pub fn is_cod26_config(path: &Path) -> bool {
    let Some(name) = path.file_name().and_then(|n| n.to_str()) else { return false; };
    let name = name.to_ascii_lowercase();
    name.starts_with("s.") && name.contains("cod26") &&
        (name.ends_with(".txt") || name.ends_with(".txt0") || name.ends_with(".txt1"))
}

pub fn scan_configs() -> Vec<Configuration> {
    let mut matches = Vec::new();
    let mut seen = HashSet::new();
    for root in unique_roots() {
        // Scan only players/ and one account-ID level; never traverse the entire disk.
        for dir in [root.clone()].into_iter().chain(
            fs::read_dir(&root)
                .ok()
                .into_iter()
                .flat_map(|it| it.flatten())
                .filter(|e| e.file_type().map(|t| t.is_dir()).unwrap_or(false))
                .map(|e| e.path()),
        ) {
            let Ok(entries) = fs::read_dir(&dir) else { continue; };
            for entry in entries.flatten() {
                let path = entry.path();
                if !path.is_file() || !is_cod26_config(&path) {
                    continue;
                }
                let key = path.to_string_lossy().to_ascii_lowercase();
                if seen.insert(key) {
                    let metadata = fs::metadata(&path).ok();
                    let read_only = metadata.as_ref().map(|m| m.permissions().readonly()).unwrap_or(false);
                    let modified_unix = metadata
                        .as_ref()
                        .and_then(|m| m.modified().ok())
                        .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                        .map(|d| d.as_secs())
                        .unwrap_or(0);
                    let (settings, content_error) = match read_text(&path) {
                        Ok(s) => (parse_settings(&s), None),
                        Err(e) => (BTreeMap::new(), Some(e)),
                    };
                    matches.push(Configuration { path, read_only, modified_unix, settings, content_error });
                }
            }
        }
    }
    matches.sort_by(|a, b| b.modified_unix.cmp(&a.modified_unix));
    matches
}

fn read_text(path: &Path) -> Result<String, String> {
    let raw = fs::read(path).map_err(|e| format!("Lecture impossible : {e}"))?;
    if raw.len() > 5_000_000 {
        return Err("Fichier de configuration anormalement volumineux (> 5 Mo).".into());
    }
    String::from_utf8(raw).map_err(|_| "Encodage non UTF-8 : modification bloquée pour éviter la corruption.".into())
}

pub fn parse_settings(content: &str) -> BTreeMap<String, String> {
    let mut out = BTreeMap::new();
    for line in content.lines() {
        let Some((head, rawval)) = line.split_once('=') else { continue; };
        let Some((key, _suffix)) = head.trim().split_once('@') else { continue; };
        if key.is_empty() { continue; }
        let v = rawval.split_once("//").map(|(before, _)| before).unwrap_or(rawval).trim();
        out.insert(key.to_string(), v.to_string());
    }
    out
}

pub fn proposed_changes(profile: Profile, cpu: &str, gpu: &str, cloud_off: bool) -> Vec<(&'static str, &'static str)> {
    let mut changes = vec![
        ("RecommendedSet", "true"),
        ("CapFps", "false"),
        ("VSync", "disabled"),
        ("VSyncInMenu", "disabled"),
        ("MotionBlur", "Off"),
        ("WeaponMotionBlur", "false"),
        ("MaxFpsInGame", "300"),
    ];
    if gpu.to_ascii_lowercase().contains("nvidia") || gpu.to_ascii_lowercase().contains("geforce") || gpu.contains("4070") {
        changes.push(("NvidiaReflex", "Enabled"));
    }
    if matches!(profile, Profile::Competitive | Profile::Balanced) {
        changes.push(("GraphicsQuality", "Balanced"));
        changes.push(("VideoMemoryScaleMP", "0.750000"));
        changes.push(("DxrMode", "Off"));
        changes.push(("DofEnable", "Off"));
        changes.push(("ShaderQuality", "Low"));
        if cpu.to_ascii_lowercase().contains("5700x") {
            changes.push(("RendererWorkerCount", "7"));
        }
    }
    if profile == Profile::Competitive {
        changes.extend_from_slice(&[
            ("ShadowQuality", "Very_Low"),
            ("ShadowFilteringQuality", "Low"),
            ("TerrainQuality", "Very Low"),
            ("ScreenSpaceShadowQuality", "Off"),
            ("VolumetricQuality", "QUALITY_LOW"),
            ("SSRQuality", "Off"),
            ("ShowFPSCounter", "true"),
        ]);
    } else if profile == Profile::Balanced {
        changes.extend_from_slice(&[
            ("ShadowQuality", "Low"),
            ("ShadowFilteringQuality", "Medium"),
            ("TerrainQuality", "Medium"),
            ("ScreenSpaceShadowQuality", "Low"),
            ("ShowFPSCounter", "true"),
        ]);
    }
    if cloud_off {
        changes.push(("ConfigCloudStorageEnabled", "false"));
    }
    changes
}

pub fn patch_config(content: &str, changes: &[(&str, &str)]) -> (String, Vec<SettingChange>, Vec<String>) {
    let mut seen = HashSet::new();
    let mut updated = Vec::new();
    let mut result = String::with_capacity(content.len() + 100);
    // split_inclusive preserves exact LF/CRLF and a potentially unterminated last line.
    for line in content.split_inclusive('\n') {
        let body = line.trim_end_matches(['\r', '\n']);
        let terminator = &line[body.len()..];
        if let Some((lhs, rhs)) = body.split_once('=') {
            if let Some((name, _)) = lhs.trim().split_once('@') {
                if let Some((_, new)) = changes.iter().find(|(key, _)| key.eq_ignore_ascii_case(name)) {
                    seen.insert(name.to_ascii_lowercase());
                    let (old, comment) = rhs.split_once("//").map(|(v, c)| (v, Some(c))).unwrap_or((rhs, None));
                    let old_value = old.trim();
                    if old_value != *new {
                        result.push_str(lhs);
                        result.push_str("= ");
                        result.push_str(new);
                        if let Some(comment) = comment {
                            result.push_str(" //");
                            result.push_str(comment);
                        }
                        result.push_str(terminator);
                        updated.push(SettingChange {
                            name: name.to_string(),
                            before: old_value.to_string(),
                            after: (*new).to_owned(),
                        });
                        continue;
                    }
                }
            }
        }
        result.push_str(line);
    }
    let missing = changes.iter().filter(|(k, _)| !seen.contains(&k.to_ascii_lowercase()))
        .map(|(k, _)| (*k).to_owned()).collect();
    (result, updated, missing)
}

fn new_backup(original: &Path, bytes: &[u8], was_read_only: bool) -> Result<PathBuf, String> {
    let backup_dir = app_dir().join("backups");
    fs::create_dir_all(&backup_dir).map_err(|e| format!("Création dossier de sauvegarde : {e}"))?;
    let mut hasher = DefaultHasher::new();
    original.hash(&mut hasher);
    let hash = hasher.finish();
    let nanos = SystemTime::now().duration_since(UNIX_EPOCH).unwrap_or_default().as_nanos();
    let id = format!("{nanos}-{hash:016x}");
    let backup_path = backup_dir.join(format!("{id}.bak"));
    let manifest = backup_dir.join(format!("{id}.json"));
    let mut file = fs::OpenOptions::new().create_new(true).write(true).open(&backup_path)
        .map_err(|e| format!("Sauvegarde impossible : {e}"))?;
    file.write_all(bytes).and_then(|_| file.sync_all())
        .map_err(|e| format!("Sauvegarde incomplète : {e}"))?;
    let rec = Backup {
        original: original.to_owned(),
        backup: backup_path.clone(),
        date_unix: now_unix(),
        was_read_only,
    };
    let json = serde_json::to_vec_pretty(&rec).map_err(|e| e.to_string())?;
    fs::write(manifest, json).map_err(|e| format!("Manifeste impossible : {e}"))?;
    Ok(backup_path)
}

pub fn list_backups() -> Vec<Backup> {
    let mut records: Vec<Backup> = fs::read_dir(app_dir().join("backups"))
        .ok()
        .into_iter()
        .flat_map(|it| it.flatten())
        .filter(|e| e.path().extension().is_some_and(|s| s == "json"))
        .filter_map(|e| fs::read(e.path()).ok())
        .filter_map(|data| serde_json::from_slice::<Backup>(&data).ok())
        .filter(|b| b.backup.is_file())
        .collect();
    records.sort_by(|a, b| b.date_unix.cmp(&a.date_unix));
    records
}

// MoveFileExW replaces only our targeted config, after an intact backup is written.
// This is safer than truncating the live settings file in place.
#[cfg(windows)]
fn replace_file(temp: &Path, dest: &Path) -> io::Result<()> {
    use std::os::windows::ffi::OsStrExt;
    #[link(name = "kernel32")]
    extern "system" {
        fn MoveFileExW(from: *const u16, to: *const u16, flags: u32) -> i32;
    }
    let src: Vec<u16> = temp.as_os_str().encode_wide().chain(std::iter::once(0)).collect();
    let dst: Vec<u16> = dest.as_os_str().encode_wide().chain(std::iter::once(0)).collect();
    let ok = unsafe { MoveFileExW(src.as_ptr(), dst.as_ptr(), 0x1 | 0x8) };
    if ok != 0 { Ok(()) } else { Err(io::Error::last_os_error()) }
}

#[cfg(not(windows))]
fn replace_file(temp: &Path, dest: &Path) -> io::Result<()> {
    fs::rename(temp, dest)
}

fn atomic_write_with_backup(path: &Path, content: &[u8]) -> Result<(), String> {
    let file_name = path.file_name().and_then(|f| f.to_str()).ok_or("Nom de fichier invalide")?;
    let nanos = SystemTime::now().duration_since(UNIX_EPOCH).unwrap_or_default().as_nanos();
    let temp_path = path.with_file_name(format!("{file_name}.{nanos}.rescue.tmp"));
    let mut file = fs::OpenOptions::new().create_new(true).write(true).open(&temp_path)
        .map_err(|e| format!("Écriture temporaire impossible : {e}"))?;
    let write = file.write_all(content).and_then(|_| file.sync_all());
    drop(file);
    if let Err(e) = write {
        let _ = fs::remove_file(&temp_path);
        return Err(format!("Écriture impossible : {e}"));
    }
    if let Err(e) = replace_file(&temp_path, path) {
        let _ = fs::remove_file(&temp_path);
        return Err(format!("Remplacement impossible (fichier utilisé ?) : {e}"));
    }
    Ok(())
}

pub fn apply_profile(path: &Path, profile: Profile, system: &SystemInfo, cloud_off: bool) -> Result<ApplyResult, String> {
    if !is_cod26_config(path) { return Err("Le fichier sélectionné n'est pas une configuration MW4 cod26 reconnue.".into()); }
    if game_status()? { return Err("MW4 est lancé. Ferme le jeu avant toute correction.".into()); }
    let orig = fs::read(path).map_err(|e| format!("Lecture impossible : {e}"))?;
    let text = String::from_utf8(orig.clone()).map_err(|_| "Encodage inconnu : pas de modification.".to_string())?;
    if !text.contains("RecommendedSet@") && !text.contains("CapFps@") {
        return Err("Contenu non reconnu comme configuration MW4 : réparation annulée.".into());
    }
    let updates = proposed_changes(profile, &system.cpu, &system.gpu, cloud_off);
    let (patched, changes, missing_keys) = patch_config(&text, &updates);
    let metadata = fs::metadata(path).map_err(|e| e.to_string())?;
    let was_read_only = metadata.permissions().readonly();
    if changes.is_empty() && !was_read_only {
        return Ok(ApplyResult { changes, backup: None, missing_keys, cleared_read_only: false });
    }
    let backup = new_backup(path, &orig, was_read_only)?;
    if was_read_only {
        let mut perm = metadata.permissions();
        perm.set_readonly(false);
        fs::set_permissions(path, perm).map_err(|e| format!("Sauvegarde créée, mais lecture seule impossible à enlever : {e}"))?;
    }
    if let Err(e) = atomic_write_with_backup(path, patched.as_bytes()) {
        // Attempt immediate rollback, while retaining the persistent backup for manual restoration.
        let _ = fs::write(path, &orig);
        return Err(format!("{e}. Une sauvegarde de sécurité existe : {}", backup.display()));
    }
    Ok(ApplyResult { changes, backup: Some(backup), missing_keys, cleared_read_only: was_read_only })
}

pub fn restore_backup(record: &Backup) -> Result<(), String> {
    if game_status()? { return Err("Ferme MW4 avant une restauration.".into()); }
    if !is_cod26_config(&record.original) { return Err("Fichier cible invalide.".into()); }
    let backup = fs::read(&record.backup).map_err(|e| format!("Sauvegarde introuvable : {e}"))?;
    // Preserve current settings before rollback, so restore is itself reversible.
    if let Ok(current) = fs::read(&record.original) {
        let was_read_only = fs::metadata(&record.original).map(|m| m.permissions().readonly()).unwrap_or(false);
        new_backup(&record.original, &current, was_read_only)?;
        if was_read_only {
            let mut p = fs::metadata(&record.original).map_err(|e| e.to_string())?.permissions();
            p.set_readonly(false);
            fs::set_permissions(&record.original, p).map_err(|e| e.to_string())?;
        }
    }
    atomic_write_with_backup(&record.original, &backup)?;
    let mut perm = fs::metadata(&record.original).map_err(|e| e.to_string())?.permissions();
    perm.set_readonly(record.was_read_only);
    fs::set_permissions(&record.original, perm).map_err(|e| e.to_string())?;
    Ok(())
}

pub fn save_report(configs: &[Configuration], system: &SystemInfo, logs: &[String]) -> Result<PathBuf, String> {
    let reports = app_dir().join("reports");
    fs::create_dir_all(&reports).map_err(|e| e.to_string())?;
    let file = reports.join(format!("MW4-diagnostic-{}.txt", now_unix()));
    let mut txt = String::from("COD RESCUE STUDIO - diagnostic local\n\n");
    txt.push_str(&format!("CPU: {}\nGPU: {}\nÉcran: {}\nPlan: {}\nJeu en cours: {}\n\n", system.cpu, system.gpu, system.display, system.power, system.game_running));
    for c in configs {
        txt.push_str(&format!("\nFichier: {}\nLecture seule: {}\nErreur: {:?}\n", c.path.display(), c.read_only, c.content_error));
        for key in ["RecommendedSet", "CapFps", "MaxFpsInGame", "VSync", "VSyncInMenu", "NvidiaReflex", "RendererWorkerCount", "VideoMemoryScaleMP", "GraphicsQuality", "ConfigCloudStorageEnabled"] {
            txt.push_str(&format!("  {key}: {}\n", c.settings.get(key).map(|v| v.as_str()).unwrap_or("absent")));
        }
    }
    txt.push_str("\nJOURNAL\n");
    for line in logs { txt.push_str(line); txt.push('\n'); }
    txt.push_str("\nAucun fichier n'est envoyé sur Internet par l'application.\n");
    fs::write(&file, txt.as_bytes()).map_err(|e| e.to_string())?;
    Ok(file)
}

pub fn open_path(path: &Path) -> Result<(), String> {
    Command::new("explorer.exe")
        .arg(path)
        .spawn()
        .map(|_| ())
        .map_err(|e| format!("Ouverture impossible : {e}"))
}

pub fn open_settings(uri: &str) -> Result<(), String> {
    // Only call with application-owned fixed settings URIs, never with external user input.
    Command::new("explorer.exe")
        .arg(uri)
        .spawn()
        .map(|_| ())
        .map_err(|e| format!("Ouverture impossible : {e}"))
}

#[cfg(test)]
mod tests {
    use super::*;

    const FIXTURE: &str = "1\r\nRecommendedSet@0;1 = false\r\nCapFps@0;1 = true // true/false\r\nVSync@0;1 = 100% // disabled, 100%\r\nMaxFpsInGame@0;1 = 70\r\nResolution@0;1 = Auto:2560x1440\r\n";

    #[test]
    fn edits_exact_keys_and_preserves_crlf_and_unrelated_values() {
        let updates = proposed_changes(Profile::Repair, "Ryzen 7 5700X", "NVIDIA RTX 4070", false);
        let (patched, changes, missing) = patch_config(FIXTURE, &updates);
        assert!(patched.contains("CapFps@0;1 = false // true/false\r\n"));
        assert!(patched.contains("VSync@0;1 = disabled // disabled, 100%\r\n"));
        assert!(patched.contains("Resolution@0;1 = Auto:2560x1440\r\n"));
        assert_eq!(changes.len(), 4);
        assert!(missing.contains(&"VSyncInMenu".to_owned()));
    }

    #[test]
    fn only_known_cpu_gets_worker_override() {
        let known = proposed_changes(Profile::Competitive, "AMD Ryzen 7 5700X", "RTX 4070", false);
        assert!(known.contains(&("RendererWorkerCount", "7")));
        let other = proposed_changes(Profile::Competitive, "Unknown CPU", "Unknown", false);
        assert!(!other.iter().any(|(key, _)| *key == "RendererWorkerCount"));
    }

    #[test]
    fn cloud_disabled_only_when_explicit() {
        assert!(!proposed_changes(Profile::Repair, "", "", false).iter().any(|(k, _)| *k == "ConfigCloudStorageEnabled"));
        assert!(proposed_changes(Profile::Repair, "", "", true).contains(&("ConfigCloudStorageEnabled", "false")));
    }

    #[test]
    fn recognizes_mw4_configs_not_older_cod() {
        assert!(is_cod26_config(Path::new("s.1.0.cod26.txt")));
        assert!(is_cod26_config(Path::new("s.1.0.cod26.txt1")));
        assert!(!is_cod26_config(Path::new("options.3.cod22.cst")));
        assert!(!is_cod26_config(Path::new("g.cod26.1.0.l.txt")));
    }

    #[test]
    fn tasklist_process_detection_is_exact() {
        assert!(is_game_process("\"cod.exe\",\"1852\",\"Console\",\"1\",\"432,000 K\""));
        assert!(!is_game_process("\"discord.exe\",\"1852\",\"Console\",\"1\",\"432,000 K\""));
    }
}

// Smart optimizations, verified persistence and NVIDIA driver-profile export (V2).
#[path = "core/v2.rs"]
mod v2;
pub use v2::*;
