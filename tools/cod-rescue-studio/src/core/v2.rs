use super::*;
use sha2::{Digest, Sha256};

#[derive(Clone, Debug)]
pub struct SmartPlan {
    pub path: PathBuf,
    pub original_sha256: String,
    pub patched: String,
    pub changes: Vec<SettingChange>,
    pub skipped: Vec<String>,
    pub profile: Profile,
}

#[derive(Clone, Serialize, Deserialize, Debug)]
pub struct LastApplication {
    pub path: PathBuf,
    pub profile: String,
    pub date_unix: u64,
    pub file_hash: String,
    pub expected: BTreeMap<String, String>,
    pub backup: PathBuf,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Persistence { NeverApplied, Stable, FileChanged, SettingsLost, FileMissing }

pub fn digest(bytes: &[u8]) -> String { format!("{:x}", Sha256::digest(bytes)) }

fn state_file(path: &Path) -> PathBuf {
    app_dir().join("states").join(format!("{}.json", digest(path.to_string_lossy().to_ascii_lowercase().as_bytes())))
}

pub fn last_application(path: &Path) -> Option<LastApplication> {
    serde_json::from_slice(&fs::read(state_file(path)).ok()?).ok()
}

pub fn persistence(path: &Path) -> (Persistence, String) {
    let Some(last) = last_application(path) else { return (Persistence::NeverApplied, "Aucun profil appliqué sur ce fichier".into()); };
    let Ok(data) = fs::read(path) else { return (Persistence::FileMissing, "Fichier MW4 introuvable depuis la dernière application".into()); };
    let hash = digest(&data);
    if hash == last.file_hash { return (Persistence::Stable, "Réglages enregistrés et fichier intact".into()); }
    let Ok(text) = String::from_utf8(data) else { return (Persistence::FileChanged, "Le fichier a changé, lecture impossible".into()); };
    let current = parse_settings(&text);
    let lost: Vec<_> = last.expected.iter()
        .filter(|(k, v)| current.get(*k).map(|s| s.as_str()) != Some(v.as_str()))
        .map(|(k, _)| k.to_owned()).collect();
    if lost.is_empty() {
        (Persistence::Stable, "Le jeu a réécrit le fichier, mais tous les réglages ciblés sont conservés".into())
    } else {
        (Persistence::SettingsLost, format!("{} réglage(s) écrasé(s) : {}", lost.len(), lost.join(", ")))
    }
}

fn allowed_by_comment(line: &str, wanted: &str) -> bool {
    let Some((_, comment)) = line.split_once("//") else { return true; };
    let comment_lower = comment.to_ascii_lowercase();
    let Some(index) = comment_lower.find("one of ") else { return true; };
    let tail = &comment[index + "one of ".len()..];
    tail.split(',').map(str::trim).any(|option| option.eq_ignore_ascii_case(wanted))
}

fn build_candidates(profile: Profile, nvidia: bool, cap: bool, fps: u32, cloud_off: bool, tune_cpu: bool, use_dlss: bool) -> Vec<(&'static str, String)> {
    // These are actual cod26 keys and valid documented literals, NOT speculative registry tweaks.
    let mut keys = vec![
        ("RecommendedSet", "true".to_owned()),
        ("CapFps", if cap { "true" } else { "false" }.into()),
        ("VSync", "disabled".into()),
        ("VSyncInMenu", "disabled".into()),
    ];
    if cap { keys.push(("MaxFpsInGame", fps.clamp(30, 300).to_string())); }
    if nvidia { keys.push(("NvidiaReflex", "Enabled".into())); }
    if matches!(profile, Profile::Competitive | Profile::Balanced) {
        keys.extend([
            ("DxrMode", "Off".into()),
            ("MotionBlur", "Off".into()),
            ("WeaponMotionBlur", "false".into()),
            ("DofEnable", "Off".into()),
            ("VideoMemoryScaleMP", "0.750000".into()),
            ("ShaderQuality", "Low".into()),
            ("ShadingQuality", "Low".into()),
            ("VolumetricQuality", "QUALITY_LOW".into()),
            ("SSRQuality", "Off".into()),
        ]);
        if matches!(profile, Profile::Competitive) {
            keys.extend([
                ("ShadowQuality", "Very_Low".into()),
                ("ShadowFilteringQuality", "Low".into()),
                ("ModelQuality", "Low Quality".into()),
                ("ParticleQuality", "very low".into()),
                ("TerrainQuality", "Very Low".into()),
                ("ScreenSpaceShadowQuality", "Off".into()),
                ("TextureQuality", "2".into()),
            ]);
        } else {
            keys.extend([
                ("ShadowQuality", "Low".into()),
                ("ShadowFilteringQuality", "Medium".into()),
                ("ModelQuality", "Medium Quality".into()),
                ("ParticleQuality", "low".into()),
                ("TerrainQuality", "Medium".into()),
                ("ScreenSpaceShadowQuality", "Low".into()),
                ("TextureQuality", "1".into()),
            ]);
        }
        if nvidia && use_dlss {
            keys.push(("DLSSModeMP", "DLSS".into()));
            keys.push(("DLSSPerfModeMP", if profile == Profile::Competitive { "Maximum Performance" } else { "Balanced" }.into()));
            keys.push(("DLSSModelUI", "TRANSFORMER".into()));
            // FG intentionally not enabled for online competitive latency.
            keys.push(("DLSSFrameGeneration", "false".into()));
        }
        if tune_cpu { keys.push(("RendererWorkerCount", "7".into())); }
    }
    if cloud_off { keys.push(("ConfigCloudStorageEnabled", "false".into())); }
    keys
}

pub fn smart_plan(path: &Path, profile: Profile, gpu: &str, cap: bool, fps: u32, cloud_off: bool, tune_cpu: bool, use_dlss: bool) -> Result<SmartPlan, String> {
    if !is_cod26_config(path) { return Err("Ce fichier n'est pas une configuration MW4 cod26".into()); }
    let original = fs::read(path).map_err(|e| format!("Impossible de lire la configuration : {e}"))?;
    if original.len() > 5_000_000 { return Err("Configuration anormalement volumineuse".into()); }
    let raw = String::from_utf8(original.clone()).map_err(|_| "Encodage de configuration non reconnu; aucun fichier modifié".to_string())?;
    if !raw.contains("RecommendedSet@") && !raw.contains("CapFps@") { return Err("Format MW4 non reconnu".into()); }
    let nvidia = gpu.to_ascii_lowercase().contains("nvidia") || gpu.to_ascii_lowercase().contains("geforce") || gpu.contains("4070");
    let candidates = build_candidates(profile, nvidia, cap, fps, cloud_off, tune_cpu, use_dlss);
    let mut validated = Vec::new();
    let mut skipped = Vec::new();
    for (name, wanted) in &candidates {
        let source_lines: Vec<&str> = raw.lines().filter(|l| l.split_once('=')
            .and_then(|(lhs, _)| lhs.trim().split_once('@'))
            .is_some_and(|(key, _)| key.eq_ignore_ascii_case(name))).collect();
        if source_lines.is_empty() { skipped.push(format!("{name} : absent de cette version du jeu")); continue; }
        if source_lines.iter().any(|line| !allowed_by_comment(line, wanted)) {
            skipped.push(format!("{name} : valeur {wanted:?} non proposée par ce fichier")); continue;
        }
        validated.push((*name, wanted.as_str()));
    }
    let (patched, changes, _) = patch_config(&raw, &validated);
    Ok(SmartPlan { path: path.into(), original_sha256: digest(&original), patched, changes, skipped, profile })
}

pub fn apply_verified(plan: &SmartPlan) -> Result<(PathBuf, String), String> {
    if game_status()? { return Err("MW4 est lancé. Ferme le jeu avant de modifier la configuration.".into()); }
    let original = fs::read(&plan.path).map_err(|e| e.to_string())?;
    if digest(&original) != plan.original_sha256 {
        return Err("Le fichier a changé depuis l'aperçu. Actualise le diagnostic puis réessaie.".into());
    }
    let meta = fs::metadata(&plan.path).map_err(|e| e.to_string())?;
    let read_only = meta.permissions().readonly();
    // Always create a restorable backup, including when a repair only removes read-only.
    let backup = new_backup(&plan.path, &original, read_only)?;
    let saved = fs::read(&backup).map_err(|e| e.to_string())?;
    if saved != original { return Err("Échec du contrôle d'intégrité de la sauvegarde. Aucun réglage modifié.".into()); }
    if read_only {
        let mut perm = meta.permissions(); perm.set_readonly(false);
        fs::set_permissions(&plan.path, perm).map_err(|e| format!("Lecture seule impossible à supprimer : {e}"))?;
    }
    if let Err(e) = atomic_write_with_backup(&plan.path, plan.patched.as_bytes()) {
        return Err(format!("{e}. Sauvegarde intacte : {}", backup.display()));
    }
    let readback = fs::read(&plan.path).map_err(|e| e.to_string())?;
    if readback != plan.patched.as_bytes() {
        let _ = atomic_write_with_backup(&plan.path, &original);
        return Err("La relecture après écriture ne correspond pas. Restauration tentée.".into());
    }
    let changed = parse_settings(&plan.patched);
    let expected = plan.changes.iter()
        .filter_map(|c| changed.get(&c.name).map(|v| (c.name.clone(), v.clone())))
        .collect();
    let rec = LastApplication {
        path: plan.path.clone(), profile: plan.profile.label().into(),
        date_unix: now_unix(), file_hash: digest(&readback), expected, backup: backup.clone(),
    };
    let state = state_file(&plan.path);
    if let Some(parent) = state.parent() { fs::create_dir_all(parent).map_err(|e| e.to_string())?; }
    let serialized = serde_json::to_vec_pretty(&rec).map_err(|e| e.to_string())?;
    fs::write(&state, &serialized).map_err(|e| format!("Fichier MW4 modifié, mais contrôle persistant non enregistré : {e}"))?;
    Ok((backup, format!("{} modification(s) sauvegardée(s), contrôle de relecture OK", plan.changes.len())))
}

pub fn manual_snapshot(path: &Path) -> Result<PathBuf, String> {
    if game_status()? { return Err("Quitte MW4 avant la sauvegarde".into()); }
    if !is_cod26_config(path) { return Err("Fichier incorrect".into()); }
    let bytes = fs::read(path).map_err(|e| e.to_string())?;
    let read_only = fs::metadata(path).map_err(|e| e.to_string())?.permissions().readonly();
    let p = new_backup(path, &bytes, read_only)?;
    if fs::read(&p).map_err(|e| e.to_string())? != bytes { return Err("Sauvegarde corrompue".into()); }
    Ok(p)
}

// NVIDIA DRS is the supported driver profile API. The binary export below is
// NOT a backup of the NVIDIA App's UI preferences or its automatic-optimize switch.
#[cfg(windows)]
pub fn backup_nvidia_profiles() -> Result<PathBuf, String> {
    use std::{ffi::c_void, ptr};
    type Query = unsafe extern "C" fn(u32) -> *const c_void;
    type Init = unsafe extern "C" fn() -> i32;
    type Create = unsafe extern "C" fn(*mut *mut c_void) -> i32;
    type Load = unsafe extern "C" fn(*mut c_void) -> i32;
    type SaveFile = unsafe extern "C" fn(*mut c_void, *const u16) -> i32;
    type Destroy = unsafe extern "C" fn(*mut c_void) -> i32;
    let dir = app_dir().join("nvidia-profiles");
    fs::create_dir_all(&dir).map_err(|e| e.to_string())?;
    let destination = dir.join(format!("nvidia-DRS-{}.nvdrs", now_unix()));
    unsafe {
        let lib = libloading::Library::new("nvapi64.dll").map_err(|e| format!("Pilote NVIDIA NVAPI indisponible : {e}"))?;
        let query = *lib.get::<Query>(b"nvapi_QueryInterface\0").map_err(|e| format!("NVAPI : {e}"))?;
        fn fnptr(query: Query, id: u32) -> Result<*const c_void, String> {
            let p = unsafe { query(id) };
            if p.is_null() { Err(format!("Fonction NVIDIA {id:08x} indisponible")) } else { Ok(p) }
        }
        let init: Init = std::mem::transmute(fnptr(query, 0x0150e828)?);
        let create: Create = std::mem::transmute(fnptr(query, 0x0694d52e)?);
        let load: Load = std::mem::transmute(fnptr(query, 0x375dbd6b)?);
        let save: SaveFile = std::mem::transmute(fnptr(query, 0x2be25df8)?);
        let destroy: Destroy = std::mem::transmute(fnptr(query, 0xdad9cff8)?);
        let status = init();
        if status != 0 { return Err(format!("Initialisation NVIDIA échouée (NVAPI {status})")); }
        let mut session: *mut c_void = ptr::null_mut();
        let status = create(&mut session);
        if status != 0 || session.is_null() { return Err(format!("Session NVIDIA impossible (NVAPI {status})")); }
        let outcome = (|| {
            let status = load(session);
            if status != 0 { return Err(format!("Lecture des profils NVIDIA refusée (NVAPI {status})")); }
            use std::os::windows::ffi::OsStrExt;
            let encoded: Vec<u16> = destination.as_os_str().encode_wide().chain(std::iter::once(0)).collect();
            if encoded.len() >= 2048 { return Err("Chemin de sauvegarde NVIDIA trop long".into()); }
            let mut filename = [0u16; 2048];
            filename[..encoded.len()].copy_from_slice(&encoded);
            let status = save(session, filename.as_ptr());
            if status != 0 { return Err(format!("Export des profils NVIDIA échoué (NVAPI {status})")); }
            let size = fs::metadata(&destination).map_err(|e| format!("L'export n'a pas créé de fichier : {e}"))?.len();
            if size == 0 { return Err("NVIDIA a créé un fichier vide : sauvegarde non validée".into()); }
            Ok(destination)
        })();
        let _ = destroy(session);
        outcome
    }
}

#[cfg(not(windows))]
pub fn backup_nvidia_profiles() -> Result<PathBuf, String> { Err("Fonction NVIDIA disponible sur Windows uniquement".into()) }

#[cfg(test)]
mod v2_tests {
    use super::*;
    #[test]
    fn known_profile_values_and_cpu_opt_in() {
        let p = build_candidates(Profile::Competitive, true, false, 250, false, false, true);
        assert!(p.contains(&("DxrMode", "Off".into())));
        assert!(!p.iter().any(|(k, _)| *k == "RendererWorkerCount"));
        assert!(!p.iter().any(|(k, _)| *k == "ConfigCloudStorageEnabled"));
    }
    #[test]
    fn parser_rejects_enums_that_do_not_exist() {
        assert!(allowed_by_comment("VSync@0;1 = 100% // one of disabled, 100%, 50%", "disabled"));
        assert!(!allowed_by_comment("ShadowQuality@0;1 = Low // one of Very_Low, Low", "ultra ultra"));
    }
    #[test]
    fn backup_digest_is_deterministic() {
        assert_eq!(digest(b"mw4"), digest(b"mw4"));
        assert_ne!(digest(b"mw4"), digest(b"mw3"));
    }
}