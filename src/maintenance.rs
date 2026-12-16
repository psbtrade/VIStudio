use super::*;
use sha2::{Digest, Sha256};
const API: &str = "https://api.github.com/repos/psbtrade/VIStudio/releases/latest";
const DOWNLOAD: &str = "https://github.com/psbtrade/VIStudio/releases/download";
const VERSION: &str = env!("CARGO_PKG_VERSION");
const ASSET: &str = "VIStudio-Windows-x64.zip";

pub fn identity(dir: &Path) -> R<String> {
    let f = dir.join("community.key");
    if !f.try_exists()? {
        let mut b = [0u8; 32];
        getrandom::fill(&mut b).map_err(|_| "Identité indisponible")?;
        fs::File::create_new(&f)?.write_all(&b)?;
    }
    let bytes = fs::read(f)?;
    if bytes.len() != 32 {
        return Err("Identité de l’installation endommagée".into());
    }
    Ok(bytes.iter().map(|b| format!("{b:02x}")).collect())
}
pub fn ready(v: &V, k: &str) -> bool {
    let p = file(v, k);
    if !path_ok(&p) {
        return false;
    }
    let Ok(root) = base(&p) else { return false };
    if k == "larp" {
        return fs::read_to_string(root.join("game-dir.txt")).is_ok_and(|s| {
            !s.trim_matches(['\u{feff}', '\n', '\r', ' ', '"'])
                .is_empty()
        }) && root
            .join(if v["series"] == "x" {
                "series-x.cmd"
            } else {
                "series-s.cmd"
            })
            .is_file();
    }
    let mut cfg = root.join("launcher-config.json");
    if !cfg.is_file() && !root.join("vodka-portable.txt").is_file() {
        let old = PathBuf::from("F:/UserData/larp-launcher/launcher-config.json");
        cfg = if old.exists() {
            old
        } else {
            PathBuf::from(env::var_os("APPDATA").unwrap_or_default())
                .join("app.skuza.vodka/launcher-config.json")
        };
    }
    let doc: V = fs::read(cfg)
        .ok()
        .and_then(|b| serde_json::from_slice(&b).ok())
        .unwrap_or(V::Null);
    let d = file(&doc["paths"], "gameDir");
    root.join("vodka-launcher.exe").is_file() && d.is_absolute() && d.is_dir()
}
fn version(s: &str) -> R<[u32; 3]> {
    let mut it = s.split('.');
    let mut v = [0; 3];
    for n in &mut v {
        let part = it.next().ok_or("Version incomplète")?;
        *n = part.parse()?;
        if n.to_string() != part {
            return Err("Version invalide".into());
        }
    }
    if it.next().is_some() {
        return Err("Version invalide".into());
    }
    Ok(v)
}
fn release(doc: &V) -> R<V> {
    let tag = doc["tag_name"]
        .as_str()
        .ok_or("Publication indisponible.")?;
    let ver = tag
        .strip_prefix("rust-v")
        .ok_or("Aucune mise à jour Rust publiée pour le moment.")?;
    let newer = version(ver)? > version(VERSION)?;
    if doc["draft"] != false || doc["prerelease"] != false {
        return Err("Publication de test ignorée.".into());
    }
    let item = doc["assets"]
        .as_array()
        .and_then(|a| a.iter().find(|f| f["name"] == ASSET))
        .ok_or("ZIP Windows absent de la publication.")?;
    let url = format!("{DOWNLOAD}/{tag}/{ASSET}");
    if item["browser_download_url"] != url {
        return Err("Adresse de la mise à jour inattendue.".into());
    }
    let hash = item["digest"]
        .as_str()
        .and_then(|v| v.strip_prefix("sha256:"))
        .filter(|v| v.len() == 64 && v.bytes().all(|c| c.is_ascii_hexdigit()))
        .ok_or("Empreinte SHA-256 absente.")?;
    Ok(json!({"newer":newer,"version":ver,"url":url,"sha":hash,"current":VERSION}))
}
pub type Task = std::thread::JoinHandle<Result<V, String>>;
pub fn fetch(home: &Path, expected: Option<String>) -> R<V> {
    let dir = home.join(format!("update-{}", secret()));
    fs::create_dir(&dir)?;
    let result = (|| -> R<V> {
        let index = dir.join("latest.json");
        setup::get(API, &index, 1_000_000)?;
        let mut meta = release(&serde_json::from_slice(&fs::read(index)?)?)?;
        let Some(target) = expected else {
            return Ok(meta);
        };
        if meta["newer"] != true || meta["version"] != target {
            return Err("Publication modifiée. Vérifie à nouveau.".into());
        }
        let archive = dir.join("update.zip");
        setup::get(meta["url"].as_str().unwrap(), &archive, 180_000_000)?;
        if meta["sha"] != format!("{:x}", Sha256::digest(fs::read(&archive)?)) {
            return Err("Intégrité de la mise à jour non confirmée.".into());
        }
        let mut zip = zip::ZipArchive::new(fs::File::open(&archive)?)?;
        let mut parts = json!({});
        for name in [
            "VIStudio.exe",
            "WebView2Loader.dll",
            "Runtime/qbittorrent.exe",
            "DEMARRER.txt",
            "SHA256.txt",
        ] {
            let mut entry = zip.by_name(&format!("VIStudio/{name}"))?;
            if entry.size() > 80_000_000
                || entry.size() == 0
                || entry.is_symlink()
                || !entry.is_file()
            {
                return Err("Composant invalide.".into());
            }
            let path = dir.join(name);
            fs::create_dir_all(path.parent().unwrap())?;
            let mut f = fs::File::create_new(&path)?;
            if std::io::copy(&mut entry.by_ref().take(80_000_001), &mut f)? != entry.size() {
                return Err("Mise à jour incomplète.".into());
            }
            parts[name] = json!(format!("{:x}", Sha256::digest(fs::read(path)?)));
        }
        drop(zip);
        fs::remove_file(archive)?;
        meta["stage"] = json!(dir);
        meta["hashes"] = parts;
        Ok(meta)
    })();
    if !result.as_ref().is_ok_and(|v| v["stage"].is_string()) {
        let _ = fs::remove_dir_all(&dir);
    }
    result
}
#[cfg(windows)]
pub fn finish(app: &mut App, stage: Option<&V>) -> R<()> {
    use std::os::windows::process::CommandExt;
    let root = env::current_exe()?
        .parent()
        .ok_or("Dossier d’installation introuvable.")?
        .to_owned();
    if !root.join("VIStudio.exe").is_file() || !root.join("WebView2Loader.dll").is_file() {
        return Err("Extrais d’abord VI Studio dans un dossier complet.".into());
    }
    let mut c = Command::new(
        PathBuf::from(env::var_os("SystemRoot").ok_or("Windows requis")?)
            .join("System32/WindowsPowerShell/v1.0/powershell.exe"),
    );
    c.creation_flags(0x08000000)
        .args([
            "-NoProfile",
            "-NonInteractive",
            "-Command",
            include_str!("maintain.ps1"),
        ])
        .current_dir(&app.dir)
        .env("VI_OWNER", std::process::id().to_string())
        .env("VI_HOME", root)
        .env("VI_STAGE", "")
        .env("VI_METRIC", "")
        .env("VI_VERSION", VERSION);
    if let Some(data) = stage {
        c.env("VI_STAGE", file(data, "stage"))
            .env("VI_DIGESTS", data["hashes"].to_string());
    } else if app.v["metrics"] == true {
        c.env("VI_METRIC", identity(&app.dir)?);
    }
    c.spawn()?;
    QUIT.store(true, Ordering::SeqCst);
    Ok(())
}
#[cfg(not(windows))]
pub fn finish(_app: &mut App, _stage: Option<&V>) -> R<()> {
    Err("Installation disponible sur Windows uniquement.".into())
}
pub fn visit(s: &str) -> R<()> {
    let path = s
        .strip_prefix("https://github.com/")
        .ok_or("Lien non autorisé")?;
    if path.len() > 500
        || !path
            .bytes()
            .all(|c| c.is_ascii_alphanumeric() || b"/-._".contains(&c))
        || path.split('/').any(|s| s == ".." || s == ".")
    {
        return Err("Lien GitHub invalide.".into());
    }
    #[cfg(windows)]
    Command::new(
        PathBuf::from(env::var_os("SystemRoot").ok_or("Windows requis")?).join("explorer.exe"),
    )
    .arg(s)
    .spawn()?;
    Ok(())
}
#[test]
fn validate_releases() {
    let mut d = json!({"tag_name":"rust-v60.0.1","prerelease":false,"draft":false,"assets":[{"name":ASSET,"browser_download_url":format!("{DOWNLOAD}/rust-v60.0.1/{ASSET}"),"digest":format!("sha256:{}","a".repeat(64))}]});
    assert_eq!(
        release(&d).unwrap()["newer"],
        version(VERSION).unwrap() < [60, 0, 1]
    );
    d["assets"][0]["digest"] = V::Null;
    assert!(release(&d).is_err());
    d["tag_name"] = json!("studio-v59.0.29");
    assert!(release(&d).is_err());
    assert!(version("60.0.1/../").is_err());
    assert!(visit("https://github.com.example.net/bad").is_err());
}
