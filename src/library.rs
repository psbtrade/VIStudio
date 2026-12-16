use super::*;
use base64::{engine::general_purpose::STANDARD, Engine};
use std::io::{Seek, SeekFrom};
fn write(path: &Path, v: &V) -> R<()> {
    let p = path.with_extension("tmp");
    fs::write(&p, v.to_string())?;
    fs::rename(&p, path)?;
    Ok(())
}
pub fn run(root: &Path, q: &V) -> R<V> {
    let d = root.join("local");
    fs::create_dir_all(&d)?;
    let op = q["action"].as_str().unwrap_or("");
    let k = q["key"].as_str().unwrap_or("");
    if k.len() > 70 || !k.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-') {
        return Err("Clé locale invalide".into());
    }
    let file = d.join(format!("history-{k}.json"));
    if op == "storage-log" || op == "storage-load" {
        let mut log: Vec<V> = if file.exists() {
            serde_json::from_slice(&fs::read(&file)?)?
        } else {
            vec![]
        };
        if op == "storage-load" {
            return Ok(json!({"items":log}));
        }
        if q["item"].is_null() {
            log.clear()
        } else {
            if q["item"].to_string().len() > 36000 {
                return Err("Message trop long".into());
            }
            log.push(q["item"].clone());
            let limit = if k.starts_with("preset-") { 32 } else { 160 };
            if log.len() > limit {
                log.remove(0);
            }
        }
        write(&file, &json!(log))?;
        return Ok(json!({"ok":true}));
    }
    if op == "storage-index" {
        let mut files = vec![];
        for e in d.read_dir()?.flatten() {
            let path = e.path();
            if path.extension().is_some_and(|x| x == "offer")
                && path.with_extension("bin").is_file()
            {
                if let Ok(o) = serde_json::from_slice::<V>(&fs::read(&path)?) {
                    files.push(o)
                }
            }
        }
        return Ok(json!({"files":files}));
    }
    if op == "storage-new" {
        let id = secret();
        fs::File::create_new(d.join(format!("{id}.part")))?;
        return Ok(json!({"key":id}));
    }
    if k.len() != 24 || !k.bytes().all(|b| b.is_ascii_hexdigit()) {
        return Err("Identifiant invalide.".into());
    }
    let info = d.join(format!("{k}.offer"));
    let part = info.with_extension("part");
    let data = info.with_extension("bin");
    match op {
        "storage-write" => {
            let mut f = fs::OpenOptions::new().append(true).open(&part)?;
            if Some(f.metadata()?.len()) != q["offset"].as_u64() {
                return Err("Décalage incorrect.".into());
            }
            f.write_all(&STANDARD.decode(q["data"].as_str().ok_or("Fragment absent")?)?)?;
        }
        "storage-finish" => {
            let size = fs::metadata(&part)?.len();
            if size == 0 || Some(size) != q["size"].as_u64() {
                return Err("Copie incomplète.".into());
            }
            let name = q["name"]
                .as_str()
                .filter(|s| s.len() <= 1024)
                .ok_or("Nom invalide.")?;
            let o = json!({"name":name,"size":size,"key":k,"token":secret()});
            fs::rename(&part, &data)?;
            write(&info, &o)?;
            return Ok(o);
        }
        "storage-part" => {
            let mut f = fs::File::open(data)?;
            let mut b = vec![];
            f.seek(SeekFrom::Start(
                q["offset"].as_u64().ok_or("Position invalide")?,
            ))?;
            f.take(512 * 1024).read_to_end(&mut b)?;
            return Ok(json!({"data":STANDARD.encode(b)}));
        }
        "storage-revoke" => {
            for p in [info, data, part] {
                if p.exists() {
                    fs::remove_file(p)?
                }
            }
        }
        _ => return Err("Commande stockage inconnue".into()),
    }
    Ok(json!({"ok":true}))
}
