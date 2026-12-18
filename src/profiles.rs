use super::*;
struct Layout {
    data: PathBuf,
    config: PathBuf,
    ini: PathBuf,
    doc: V,
    larp: bool,
}
// Read the declarative override used by LarpCity. Never run a user's scripts here.
pub(crate) fn larp_data(root: &Path) -> R<PathBuf> {
    let source = root.join("user.env");
    let fallback = root.join("data");
    if !source.try_exists()? {
        return Ok(fallback);
    }
    let content = fs::read_to_string(source)?;
    let mut value = None;
    for line in content.trim_start_matches('\u{feff}').lines() {
        let Some((name, v)) = line.split_once('=') else {
            continue;
        };
        if !name.trim().eq_ignore_ascii_case("LARP_DATA_DIR") {
            continue;
        }
        let v = v.trim();
        value = Some(
            v.strip_prefix('"')
                .and_then(|v| v.strip_suffix('"'))
                .or_else(|| v.strip_prefix('\'').and_then(|v| v.strip_suffix('\'')))
                .unwrap_or(v),
        );
    }
    let Some(value) = value else {
        return Ok(fallback);
    };
    let p = PathBuf::from(value);
    if !p.is_absolute() {
        return Err("Indique un chemin absolu pour LARP_DATA_DIR dans user.env avant de gérer les sauvegardes.".into());
    }
    Ok(p)
}

fn layout(app: &App) -> R<Layout> {
    let p = binaries(&app.v);
    if !path_ok(&p) {
        return Err("Choisis un moteur installé.".into());
    }
    let d = base(&p)?;
    let larp = exe(&p, "larp.exe");
    let root = if larp
        || d.join("vodka-portable.txt").is_file()
        || d.join("launcher-config.json").is_file()
    {
        d.to_owned()
    } else if Path::new("F:/UserData/larp-launcher/launcher-config.json").exists() {
        PathBuf::from("F:/UserData/larp-launcher")
    } else {
        PathBuf::from(env::var_os("APPDATA").ok_or("APPDATA absent")?).join("app.skuza.vodka")
    };
    let config = root.join("launcher-config.json");
    let doc: V = if !larp && config.exists() {
        serde_json::from_str(fs::read_to_string(&config)?.trim_start_matches('\u{feff}'))?
    } else {
        json!({})
    };
    let custom = file(&doc["paths"], "dataDir");
    let data = if larp {
        larp_data(d)?
    } else if custom.is_absolute() {
        custom
    } else if d.join("vodka-portable.txt").is_file()
        && d.join("data/7952987A").join(SEED).is_file()
        && !config.is_file()
    {
        d.join("data")
    } else if let Some(path) = env::var_os("LARP_DATA_DIR").filter(|s| Path::new(s).is_absolute()) {
        path.into()
    } else if d.join("data").is_dir() {
        d.join("data")
    } else {
        root.join("data")
    };
    let data = data.join("7952987A");
    let ini = if larp {
        d.join("options.ini")
    } else {
        data.join("settings.ini")
    };
    Ok(Layout {
        data,
        config,
        ini,
        doc,
        larp,
    })
}
fn ok(k: &str, v: &V, larp: bool) -> bool {
    let s = v.as_str().unwrap_or("");
    if larp {
        return match k {
            "frame_rate" => matches!(s, "30" | "40" | "60"),
            "stream_budget" => {
                s == "default" || s.parse::<u16>().is_ok_and(|n| (512..=6236).contains(&n))
            }
            "series" => matches!(s, "s" | "x"),
            _ => false,
        };
    }
    match k {
        "console" => matches!(s, "series-s" | "series-x"),
        "resolution" => matches!(
            s,
            "default"
                | "1280x720"
                | "1280x800"
                | "1664x936"
                | "1680x1050"
                | "1920x1080"
                | "1920x1200"
                | "2560x1440"
                | "2560x1600"
                | "3440x1440"
                | "3840x2160"
                | "3840x2400"
        ),
        "skipIntro" | "vsync" | "allowTearing" | "ultrawide" | "asyncCompute" | "perfOverlay"
        | "hidePipelineBanner" | "autoMinimize" | "weatherFix" | "rainFix" | "lazyPipelines"
        | "dsTriggers" | "dsHaptics" => v.is_boolean(),
        "streamBudget" | "cardBudget" => {
            v.is_null() || v.as_u64().is_some_and(|n| (1..=65536).contains(&n))
        }
        "keptMipsMb" => v.is_null() || v.as_u64().is_some_and(|n| n <= 65536),
        "dlssPreset" => matches!(
            s,
            "default" | "M" | "L" | "K" | "J" | "E" | "D" | "C" | "B" | "A"
        ),
        "dlssInt8" => matches!(
            s,
            "off"
                | "auto-precision"
                | "auto-performance"
                | "m-int8"
                | "m-perf"
                | "l-int8"
                | "l-perf"
        ),
        "rt" => matches!(s, "hardware" | "off"),
        "prepareMode" => matches!(s, "fast" | "balanced" | "full"),
        "dsInput" => matches!(s, "native" | "sdl" | "auto"),
        "frame_generator" => matches!(s, "dlss" | "fsr" | "xess" | "default"),
        "mipBias" => v.is_null() || v.as_f64().is_some_and(|n| n.abs() <= 4.),
        "subrenderWorkers" => matches!(v.as_u64(), Some(0 | 5..=8)),
        "frame_rate" => matches!(s, "20" | "30" | "40" | "60" | "default"),
        "upscaler" => matches!(s, "dlss" | "fsr" | "off" | "xess" | "default"),
        "upscaler_mode" => matches!(
            s,
            "quality"
                | "balanced"
                | "performance"
                | "native"
                | "ultra quality"
                | "ultra performance"
                | "default"
        ),
        "frame_generation" => matches!(s, "2x" | "3x" | "4x" | "off" | "default"),
        "display_mode"
        | "hdr"
        | "reflex"
        | "motion_blur"
        | "texture_detail"
        | "depth_of_field"
        | "ray_reconstruction"
        | "frame_warp"
        | "traffic_density"
        | "crowd_density"
        | "draw_scale"
        | "upscaler_sharpening"
        | "vignette"
        | "taa"
        | "gamma"
        | "sync_interval" => {
            s.len() <= 32
                && !s.is_empty()
                && s.bytes()
                    .all(|b| b.is_ascii_alphanumeric() || b" ._-".contains(&b))
        }
        _ => false,
    }
}
fn entry(s: &str) -> Option<(&str, &str)> {
    let (k, v) = s.trim_start_matches('\u{feff}').split_once('=')?;
    Some((k.trim(), v.split([';', '#']).next()?.trim()))
}
fn ini_read(p: &Path) -> R<String> {
    if !p.exists() {
        return Ok(String::new());
    }
    Ok(fs::read_to_string(p)?)
}
pub fn read(app: &App) -> R<V> {
    let l = layout(app)?;
    let mut values = json!({});
    if l.larp {
        values["series"] = json!(if app.v["series"] == "x" { "x" } else { "s" })
    }
    if let Some(launch) = l.doc["launch"].as_object() {
        for (k, v) in launch {
            if ok(k, v, l.larp) {
                values[k] = v.clone()
            }
        }
    }
    for (k, s) in ini_read(&l.ini)?.lines().filter_map(entry) {
        if ok(k, &json!(s), l.larp) {
            values[k] = json!(s)
        }
    }
    let path = l.data.join("saves");
    let mut backups = vec![];
    if let Ok(files) = l.data.read_dir() {
        for dir in files.flatten() {
            if dir.file_name().to_string_lossy().starts_with("vi-backup-")
                && dir.file_type().is_ok_and(|f| f.is_dir())
            {
                let time = dir
                    .file_name()
                    .to_string_lossy()
                    .split('-')
                    .nth(2)
                    .and_then(|v| v.parse::<u64>().ok())
                    .unwrap_or_default();
                backups.push(json!({"path":dir.path(),"time":time}));
            }
        }
    }
    backups.sort_by_key(|a| std::cmp::Reverse(a["time"].as_u64()));
    Ok(
        json!({"engine":engine(&app.v),"customScript":l.larp&&l.config.parent().is_some_and(|p|p.join("user.ps1").is_file()),"values":values,"save":path,"exists":path.is_dir(),"fresh":empty_profile(&l.data).unwrap_or(false),"seeded":l.data.join(SEED).is_file(),"backups":backups,"configured":l.larp||l.config.is_file()}),
    )
}
pub fn commit(path: &Path, bytes: &[u8]) -> R<()> {
    if path.is_symlink() {
        return Err("Fichier lié refusé".into());
    }
    fs::create_dir_all(path.parent().ok_or("Dossier absent")?)?;
    let temp = path.with_extension(format!("{}.tmp", secret()));
    fs::File::create_new(&temp)?.write_all(bytes)?;
    if path.exists() {
        fs::copy(path, path.with_extension(format!("{}.bak", secret())))?;
    }
    fs::rename(temp, path)?;
    Ok(())
}
pub fn validate_profile(app: &App, values: &V) -> R<()> {
    let l = layout(app)?;
    if values["engine"] != engine(&app.v) {
        return Err("Profil d’un autre moteur".into());
    }
    let opts = values["settings"]
        .as_object()
        .filter(|x| !x.is_empty())
        .ok_or("Choisis un réglage à appliquer.")?;
    for (key, value) in opts {
        if !ok(key, value, l.larp) {
            return Err(format!(
                "Option incompatible • {key}. Décoche-la pour appliquer les autres."
            )
            .into());
        }
        if !l.larp && !ini_option(key) && !l.doc["launch"].is_object() {
            return Err("Ouvre Vodka une fois et enregistre tes dossiers.".into());
        }
    }
    Ok(())
}
fn ini_option(k: &str) -> bool {
    k.contains('_')
        || matches!(
            k,
            "upscaler" | "reflex" | "hdr" | "vignette" | "taa" | "gamma"
        )
}
pub fn apply(app: &mut App, values: &V) -> R<()> {
    validate_profile(app, values)?;
    let mut l = layout(app)?;
    let map = values["settings"].as_object().ok_or("Profil vide")?;
    let mut ini = std::collections::BTreeMap::new();
    let mut changed = false;
    for (k, v) in map {
        if k == "series" {
            continue;
        }
        if ini_option(k) {
            ini.insert(k.to_owned(), v.as_str().ok_or("Valeur absente")?.to_owned());
        } else {
            if !l.config.exists() || !l.doc["launch"].is_object() {
                return Err("Ouvre Vodka une fois et enregistre tes dossiers.".into());
            }
            l.doc["launch"][k] = v.clone();
            changed = true;
        }
    }
    let old = ini_read(&l.ini)?;
    let mut text = String::new();
    if !ini.is_empty() {
        for line in old.lines() {
            if let Some((key, _)) = entry(line) {
                if ini.contains_key(key) {
                    continue;
                }
            }
            text.push_str(line);
            text.push_str("\r\n")
        }
        for (k, v) in ini {
            text.push_str(&format!("{k} = {v}\r\n"))
        }
        commit(&l.ini, text.as_bytes())?;
    }
    let result = if changed {
        commit(&l.config, &serde_json::to_vec_pretty(&l.doc)?)
    } else if l.larp && map.contains_key("series") && map["series"] != app.v["series"] {
        let mut v = app.v.clone();
        v["series"] = map["series"].clone();
        commit(&app.dir.join("profile.json"), v.to_string().as_bytes()).map(|()| app.v = v)
    } else {
        Ok(())
    };
    if let Err(err) = result {
        if !text.is_empty() {
            commit(&l.ini, old.as_bytes())?
        }
        return Err(err);
    }
    Ok(())
}
fn copy_tree(s: &Path, t: &Path, depth: u8, left: &mut u64) -> R<()> {
    if depth > 6 || s.is_symlink() {
        return Err("Arborescence de sauvegarde invalide".into());
    }
    fs::create_dir(t)?;
    for e in s.read_dir()? {
        let e = e?;
        let n = e.file_name();
        let p = e.path();
        let to = t.join(&n);
        let valid = n.to_str().is_some_and(|v| {
            v == ".display"
                || v.bytes()
                    .all(|b| b.is_ascii_alphanumeric() || b"-_~%".contains(&b))
        });
        if !valid || e.file_type()?.is_symlink() {
            return Err("Fichier de sauvegarde inattendu.".into());
        }
        if e.file_type()?.is_dir() {
            copy_tree(&p, &to, depth + 1, left)?
        } else if e.file_type()?.is_file() {
            *left = left
                .checked_sub(e.metadata()?.len())
                .ok_or("Sauvegarde trop grande")?;
            fs::copy(p, to)?;
        } else {
            return Err("Type de fichier refusé".into());
        }
    }
    Ok(())
}
pub(super) fn validate(root: &Path) -> R<usize> {
    let mut slots = 0;
    for user in root.read_dir()?.flatten().filter(|e| e.path().is_dir()) {
        for title in user
            .path()
            .read_dir()?
            .flatten()
            .filter(|e| e.path().is_dir())
        {
            for slot in title.path().read_dir()?.flatten().filter(|e| {
                e.path().is_dir() && e.file_name().to_string_lossy().starts_with("SARC")
            }) {
                let n = slot.file_name().to_string_lossy().to_string();
                if !n.contains('~') {
                    if slot.path().read_dir()?.flatten().any(|e| {
                        e.file_name() != ".display"
                            && e.path().is_file()
                            && e.metadata().is_ok_and(|m| m.len() > 0)
                    }) {
                        slots += 1
                    }
                    continue;
                }
                let Some(v) = slot
                    .path()
                    .read_dir()?
                    .flatten()
                    .filter_map(|e| {
                        Some((
                            e.file_name()
                                .to_str()?
                                .strip_prefix('v')?
                                .parse::<u64>()
                                .ok()?,
                            e.path(),
                        ))
                    })
                    .max()
                else {
                    continue;
                };
                let b = fs::read(v.1.join("manifest"))?;
                let mut fields = vec![];
                let mut rest = &b[..];
                while !rest.is_empty() {
                    let (size, data) =
                        rest.split_first_chunk::<4>().ok_or("Manifeste incomplet")?;
                    let size = u32::from_le_bytes(*size) as usize;
                    fields.push(std::str::from_utf8(
                        data.get(..size).ok_or("Taille de champ invalide")?,
                    )?);
                    rest = &data[size..]
                }
                if fields.len() < 3
                    || !n.starts_with(&format!("{}~", fields[0]))
                    || !(0..fields.len() - 2).all(|i| {
                        fs::metadata(v.1.join(i.to_string()))
                            .is_ok_and(|m| m.is_file() && m.len() > 0)
                    })
                {
                    return Err("Emplacement incomplet.".into());
                }
                slots += 1;
            }
        }
    }
    if slots == 0 {
        return Err("Aucune sauvegarde histoire SARC valide.".into());
    }
    Ok(slots)
}
const SEED: &str = "vi-premiere-partie-v1";
const STARTER: &[u8] = include_bytes!("progression.zip");

fn linked(path: &Path) -> R<bool> {
    let m = match fs::symlink_metadata(path) {
        Ok(m) => m,
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => return Ok(false),
        Err(e) => return Err(e.into()),
    };
    #[cfg(windows)]
    {
        use std::os::windows::fs::MetadataExt;
        if m.file_attributes() & 0x400 != 0 {
            return Ok(true);
        }
    }
    Ok(m.is_symlink())
}

fn empty_profile(d: &Path) -> R<bool> {
    let saves = d.join("saves");
    for path in [
        d.parent().ok_or("Dossier data absent")?,
        d,
        &saves,
        &d.join(SEED),
    ] {
        if linked(path)? {
            return Err("Sauvegarde liée ou redirigée. Vérifie le dossier du moteur.".into());
        }
    }
    Ok(!d.join(SEED).try_exists()? && (!saves.try_exists()? || saves.read_dir()?.next().is_none()))
}

// These are the four original, unmodified XGameSave records from the supplied archive.
fn unpack_starter(work: &Path) -> R<()> {
    use sha2::{Digest, Sha256};
    if format!("{:x}", Sha256::digest(STARTER))
        != "c7ddd62a37b9417d30294746ee068c69ead7948e724ce3416e202cdaaa06743b"
    {
        return Err("Archive de progression non reconnue.".into());
    }
    zip::ZipArchive::new(std::io::Cursor::new(STARTER))?.extract(work)?;
    let title = work.join("0009000000000001/00000000-0000-0000-0000-00007952987a");
    for (record, label) in [
        ("Player~333dc56ddffd8ea0/v13", ""),
        ("SettingsProfileSettings~0b4e25fca06268d0/v2", ""),
        ("SARC0015~f3ad35e1a05a7da0/v61", "(Auto) Plomberie"),
        ("SARC0000~f3a9b4e1a0576c96/v4", "Frais de labo"),
    ] {
        let dir = title.join(record);
        let head = fs::read(dir.join("1"))?;
        let data = fs::metadata(dir.join("0"))?.len();
        let name = record.split_once('~').unwrap().0;
        let mut manifest = Vec::new();
        for field in [name, name, "Save Game Data", "Save Game Header"] {
            manifest.extend((field.len() as u32).to_le_bytes());
            manifest.extend(field.as_bytes());
        }
        if head.len() != 296
            || data == 0
            || u32::from_le_bytes(head[4..8].try_into()?) as u64 != data
            || (!label.is_empty()
                && !head[36..].starts_with(
                    &format!("{label}\0")
                        .encode_utf16()
                        .flat_map(u16::to_le_bytes)
                        .collect::<Vec<_>>(),
                ))
            || fs::read(dir.join("manifest"))? != manifest
        {
            return Err(format!("Progression incomplète • {name}").into());
        }
    }
    Ok(())
}

// Community archive: story completed, not independently certified at 100% overall.
// Never distribute the third-party ZIP inside VI Studio without its author's permission.
const COMPLETE_SHA256: &str = "d44aa08d2acce096699b69d43eff35870af4906238f9a5e1c240a44a5b5bde90";
fn unpack_complete(archive: &Path, work: &Path) -> R<()> {
    use sha2::{Digest, Sha256};
    let mut sha = Sha256::new();
    std::io::copy(&mut fs::File::open(archive)?, &mut sha)?;
    if format!("{:x}", sha.finalize()) != COMPLETE_SHA256 {
        return Err("Ce ZIP n'est pas l'archive communautaire vérifiée. Télécharge le fichier indiqué par VI Studio.".into());
    }
    let mut zip = zip::ZipArchive::new(fs::File::open(archive)?)?;
    if zip.len() > 3000 { return Err("Trop de fichiers dans l'archive.".into()); }
    let mut remaining = 128 * 1024 * 1024u64;
    for i in 0..zip.len() {
        let mut item = zip.by_index(i)?;
        if item.size() > remaining { return Err("Archive trop volumineuse.".into()); }
        remaining -= item.size();
        let name = item.enclosed_name().ok_or("Chemin de ZIP dangereux.")?;
        let path = work.join(name);
        if item.is_dir() {
            fs::create_dir_all(&path)?;
        } else {
            if item.size() == 0 { return Err("Fichier de sauvegarde vide.".into()); }
            fs::create_dir_all(path.parent().ok_or("Chemin manquant")?)?;
            let mut out = fs::File::create_new(&path)?;
            std::io::copy(&mut item, &mut out)?;
        }
    }
    let title = work.join("0009000000000001/00000000-0000-0000-0000-00007952987a");
    if !title.join("SARC0015~f3ad35e1a05a7da0").is_dir() {
        return Err("Cette archive ne contient pas la sauvegarde automatique attendue.".into());
    }
    let count = validate(work)?;
    if count < 2 { return Err("Sauvegardes de l'archive incomplètes.".into()); }
    Ok(())
}
pub fn new_install_complete(root: &Path, archive: &Path) -> R<()> {
    if root.join("launcher-config.json").is_file() {
        return Err("Ce moteur possède déjà un profil; utilise le gestionnaire de sauvegardes.".into());
    }
    let d = root.join("data/7952987A");
    if !empty_profile(&d)? { return Err("Profil existant : refus de remplacer.".into()); }
    fs::create_dir_all(&d)?;
    let work = d.join(format!("vi-complete-{}", secret()));
    let saves = d.join("saves");
    let result = (|| -> R<()> {
        unpack_complete(archive, &work)?;
        if !empty_profile(&d)? { return Err("Le profil a changé durant l'import.".into()); }
        if saves.exists() { fs::remove_dir(&saves)?; }
        let marker = d.join(SEED);
        fs::File::create_new(&marker)?;
        if let Err(e) = fs::rename(&work, &saves) {
            let _ = fs::remove_file(marker);
            return Err(e.into());
        }
        Ok(())
    })();
    if work.exists() { let _ = fs::remove_dir_all(&work); }
    result
}
pub fn complete(app: &App, q: &V) -> R<V> {
    let l = layout(app)?;
    if q["engine"] != engine(&app.v) || file(q, "save") != l.data.join("saves") {
        return Err("Le profil a changé. Rouvre le gestionnaire de sauvegardes.".into());
    }
    for p in [l.data.as_path(), l.data.join("saves").as_path()] {
        if linked(p)? { return Err("Dossier lié ou redirigé : import refusé.".into()); }
    }
    let archive = file(q, "path");
    if !archive.is_absolute() || !archive.is_file() {
        return Err("Sélectionne le fichier ZIP original.".into());
    }
    fs::create_dir_all(&l.data)?;
    let work = l.data.join(format!("vi-complete-{}", secret()));
    let saves = l.data.join("saves");
    let backup = l.data.join(format!("vi-backup-{}-{}",std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH)?.as_secs(), secret()));
    let result = (|| -> R<V> {
        unpack_complete(&archive, &work)?;
        let mode = q["mode"].as_str().ok_or("Mode manquant")?;
        if mode == "auto" {
            let exists = saves.is_dir();
            if exists && q["replace"] != true {
                return Err("Autorise explicitement l'archivage de ta progression actuelle.".into());
            }
            if exists { fs::rename(&saves, &backup)?; }
            if let Err(e) = fs::rename(&work, &saves) {
                if exists { let _ = fs::rename(&backup, &saves); }
                return Err(e.into());
            }
            fs::write(l.data.join(SEED), b"complete-story")?;
            Ok(json!({"mode":"auto","slots":validate(&saves)?,"backup":if exists{Some(backup)}else{None::<PathBuf>}}))
        } else if mode == "extra" {
            let title = "0009000000000001/00000000-0000-0000-0000-00007952987a";
            let src = work.join(title);
            let dst = saves.join(title);
            let chosen = ["SARC0002~f3a9b2e1a0576930","SARC0001~f3a9b5e1a0576e49","SARC0000~f3a9b4e1a0576c96"]
                .into_iter().find(|name| src.join(name).is_dir() && !dst.join(name).exists())
                .ok_or("Les emplacements manuels 0, 1 et 2 sont occupés. Aucune sauvegarde modifiée.")?;
            if saves.is_dir() {
                copy_tree(&saves,&backup,0,&mut (512*1024*1024u64))?;
            }
            fs::create_dir_all(&dst)?;
            let target = dst.join(chosen);
            if let Err(e) = fs::rename(src.join(chosen), &target) {
                let _ = fs::remove_dir_all(&backup);
                return Err(e.into());
            }
            Ok(json!({"mode":"extra","slot":chosen.split('~').next().unwrap_or(""),"backup":if backup.exists(){Some(backup)}else{None::<PathBuf>}}))
        } else { Err("Mode de sauvegarde inconnu.".into()) }
    })();
    if work.exists() { let _ = fs::remove_dir_all(&work); }
    result
}

pub fn new_install(root: &Path) -> R<()> {
    // Prepare the portable profile inside the staging directory, before publishing it.
    if root.join("launcher-config.json").is_file() {
        return Err(
            "Le paquet contient déjà un profil. Importe la progression depuis Sauvegarde histoire."
                .into(),
        );
    }
    seed(&root.join("data/7952987A"))?;
    Ok(())
}
fn seed(d: &Path) -> R<V> {
    if !empty_profile(d)? {
        return Err("Ce profil a déjà été utilisé. Ta progression est conservée.".into());
    }
    fs::create_dir_all(d)?;
    let work = d.join(format!("vi-start-{}", secret()));
    let saves = d.join("saves");
    let result = (|| -> R<V> {
        unpack_starter(&work)?;
        let slots = validate(&work)?;
        if slots != 2 || !empty_profile(d)? {
            return Err("Progression modifiée. Aucune sauvegarde remplacée.".into());
        }
        // remove_dir can only remove an empty directory, never a player's files.
        if saves.try_exists()? {
            fs::remove_dir(&saves)?;
        }
        let marker = d.join(SEED);
        fs::File::create_new(&marker)?;
        if let Err(e) = fs::rename(&work, &saves) {
            let _ = fs::remove_file(marker);
            return Err(e.into());
        }
        Ok(json!({"slots":slots,"save":saves}))
    })();
    let _ = fs::remove_dir_all(&work);
    result
}
pub fn first(app: &App, q: &V) -> R<V> {
    let l = layout(app)?;
    if q["engine"] != engine(&app.v) || file(q, "save") != l.data.join("saves") {
        return Err("Le profil a changé. Rouvre Sauvegarde histoire.".into());
    }
    seed(&l.data)
}
pub fn pin_portable(dir: &Path, cmd: &mut Command) {
    let data = dir.join("data");
    if dir.join("vodka-portable.txt").is_file()
        && !dir.join("launcher-config.json").is_file()
        && data.join("7952987A").join(SEED).is_file()
    {
        cmd.env("LARP_DATA_DIR", data);
    }
}

pub fn import(app: &App, q: &V) -> R<V> {
    let layout = layout(app)?;
    let d = layout.data;
    if d.is_symlink() || d.join("saves").is_symlink() {
        return Err("Dossier lié refusé".into());
    }
    fs::create_dir_all(&d)?;
    let work = d.join(format!("vi-import-{}", secret()));
    let saves = d.join("saves");
    let backup = d.join(format!(
        "vi-backup-{}-{}",
        std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)?
            .as_secs(),
        secret()
    ));
    let result = (|| -> R<V> {
        if q["starter"] == true {
            unpack_starter(&work)?;
        } else {
            let path = file(q, "path");
            if !path.is_absolute() {
                return Err("Choisis un dossier saves, 7952987A ou data.".into());
            }
            let src = [path.join("7952987A/saves"), path.join("saves"), path]
                .into_iter()
                .find(|p| p.is_dir())
                .ok_or("Source introuvable")?;
            if work.starts_with(&src) || src.canonicalize()? == d.canonicalize()? {
                return Err("Choisis le dossier de sauvegarde source.".into());
            }
            copy_tree(&src, &work, 0, &mut (512 * 1024 * 1024u64))?;
        }
        let count = validate(&work)?;
        let exists = saves.exists();
        if exists && q["replace"] != true {
            return Err("Une sauvegarde existe. Confirme son archivage.".into());
        }
        if exists {
            fs::rename(&saves, &backup)?
        }
        if let Err(e) = fs::rename(&work, &saves) {
            if exists {
                fs::rename(&backup, &saves)?
            }
            return Err(e.into());
        }
        Ok(json!({"slots":count,"backup":if exists{Some(backup)}else{None::<PathBuf>}}))
    })();
    if work.exists() {
        let _ = fs::remove_dir_all(work);
    }
    result
}
#[test]
fn progression() {
    for (k, name) in [("vodka", "vodka.exe"), ("larp", "bin/larp.exe")] {
        let d = env::temp_dir().join(secret());
        fs::create_dir_all(d.join("bin")).unwrap();
        let p = d.join(name);
        fs::write(&p, []).unwrap();
        fs::write(d.join("vodka-portable.txt"), []).unwrap();
        let mut a = App {
            dir: d.clone(),
            v: json!({"engine":k,k:p}),
            ..Default::default()
        };
        assert_eq!(import(&a, &json!({"starter":true})).unwrap()["slots"], 2);
        assert!(import(&a, &json!({"starter":true})).is_err());
        let b = import(&a, &json!({"starter":true,"replace":true})).unwrap();
        assert_eq!(validate(&file(&b, "backup")).unwrap(), 2);
        let info = read(&a).unwrap();
        assert_eq!(info["backups"][0]["path"], b["backup"]);
        assert_eq!(
            import(&a, &json!({"path":b["backup"],"replace":true})).unwrap()["slots"],
            2
        );
        apply(&mut a, &json!({"engine":k,"settings":{"frame_rate":"40"}})).unwrap();
        assert_eq!(read(&a).unwrap()["values"]["frame_rate"], "40");
        assert!(apply(&mut a, &json!({"engine":k,"settings":{"gameDir":"bad"}})).is_err());
        fs::remove_dir_all(d).unwrap()
    }
}

#[test]
fn first_story_is_opt_in_and_never_resets_progress() {
    let root = env::temp_dir().join(secret());
    fs::create_dir(&root).unwrap();
    let mut app = App {
        dir: root.clone(),
        v: json!({}),
        ..Default::default()
    };
    for (key, name) in [("vodka", "vodka.exe"), ("larp", "bin/larp.exe")] {
        let d = root.join(key);
        fs::create_dir_all(d.join("bin")).unwrap();
        for n in [
            name,
            "vodka-portable.txt",
            "vodka-launcher.exe",
            "series-s.cmd",
            "series-x.cmd",
        ] {
            fs::write(d.join(n), []).unwrap()
        }
        setup::select(&mut app, key, d.join(name)).unwrap();
        let data = d.join("data/7952987A");
        let saves = data.join("saves");
        fs::create_dir_all(&saves).unwrap();
        fs::write(data.join("settings.xml"), b"local").unwrap();
        assert_eq!(read(&app).unwrap()["fresh"], true);
        assert!(first(&app, &json!({"engine":key,"save":root.join("other")})).is_err());
        let intent = json!({"action":"first-story","engine":key,"save":saves});
        assert_eq!(app.act(intent.clone()).unwrap()["slots"], 2);
        assert_eq!(read(&app).unwrap()["fresh"], false);
        assert_eq!(fs::read(data.join("settings.xml")).unwrap(), b"local");
        assert_eq!(validate(&saves).unwrap(), 2);
        if key == "vodka" {
            let cmd = launch(&app.v, "native").unwrap();
            assert!(cmd
                .get_envs()
                .any(|(k, v)| k == "LARP_DATA_DIR" && v == Some(d.join("data").as_os_str())));
        }
        fs::write(saves.join("progression"), b"changed").unwrap();
        assert!(app.act(intent.clone()).is_err());
        assert_eq!(fs::read(saves.join("progression")).unwrap(), b"changed");
        fs::rename(&saves, data.join("moved")).unwrap();
        assert!(app.act(intent).is_err());
        assert!(!saves.exists());
        fs::remove_file(data.join(SEED)).unwrap();
        fs::rename(data.join("moved"), &saves).unwrap();
        assert!(seed(&data).is_err());
        assert_eq!(fs::read(saves.join("progression")).unwrap(), b"changed");
    }
    fs::remove_dir_all(&root).unwrap()
}

#[test]
fn preserve_custom_vodka_profile() {
    let d = env::temp_dir().join(secret());
    fs::create_dir(&d).unwrap();
    let p = d.join("vodka.exe");
    fs::write(&p, []).unwrap();
    fs::write(d.join("vodka-launcher.exe"), []).unwrap();
    fs::write(d.join("vodka-portable.txt"), []).unwrap();
    new_install(&d).unwrap();
    let other = d.join("custom");
    fs::write(
        d.join("launcher-config.json"),
        json!({"paths":{"dataDir":other}}).to_string(),
    )
    .unwrap();
    let app = App {
        dir: d.clone(),
        v: json!({"engine":"vodka","vodka":p}),
        ..Default::default()
    };
    assert_eq!(
        read(&app).unwrap()["save"],
        json!(other.join("7952987A").join("saves"))
    );
    assert!(!launch(&app.v, "native")
        .unwrap()
        .get_envs()
        .any(|(k, _)| k == "LARP_DATA_DIR"));
    assert!(!other.exists());
    fs::remove_dir_all(d).unwrap()
}
