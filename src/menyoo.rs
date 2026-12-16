use super::*;
pub fn remap(input: &str, key: &str) -> String {
    let mut output = String::new();
    let mut active = true;
    let mut found = false;
    for line in input.split_inclusive('\n') {
        let t = line.trim_start_matches('\u{feff}').trim();
        if t.starts_with('[') {
            active = t.eq_ignore_ascii_case("[settings]");
        }
        if active
            && t.split_once('=').is_some_and(|(k, _)| {
                matches!(
                    k.trim().to_ascii_lowercase().as_str(),
                    "open_key" | "startup_key"
                )
            })
        {
            if line.starts_with('\u{feff}') {
                output.push('\u{feff}');
            }
            output.push_str(&format!("open_key = {key}\r\n"));
            found = true;
        } else {
            output.push_str(line);
        }
    }
    if !found {
        output.push_str(&format!("\r\n[settings]\r\nopen_key = {key}\r\n"));
    }
    output
}
pub fn bind(p: &Path, key: &str) -> R<()> {
    if !path_ok(p) || !key.parse::<u8>().is_ok_and(|v| (8..=254).contains(&v)) {
        return Err("Choisis un moteur installé.".into());
    }
    let d = base(p)?;
    let mut paths = Vec::new();
    for dir in [d.to_owned(), d.join("mods"), p.parent().unwrap().to_owned()] {
        let f = dir.join("menyooStuff").join("menyooConfig.ini");
        if f.is_file() && !paths.contains(&f) {
            paths.push(f);
        }
    }
    if paths.len() != 1 {
        return Err("Il faut un seul fichier menyooStuff/menyooConfig.ini dans le dossier du moteur ou de ses mods. Lance Menyoo une fois.".into());
    }
    let target = &paths[0];
    let old = fs::read_to_string(target)?;
    let new = remap(&old, key);
    if new != old {
        fs::copy(target, target.with_extension(format!("{}.bak", secret())))?;
        fs::write(target, new)?;
    }
    Ok(())
}
#[test]
fn preserves_sections() {
    let x = remap(
        "\u{feff}[settings]\r\nopen_key = 118\r\n[a]\nopen_key = 10\n",
        "107",
    );
    assert_eq!(
        x,
        "\u{feff}[settings]\r\nopen_key = 107\r\n[a]\nopen_key = 10\n"
    );
    assert_eq!(remap(&x, "107"), x);
}
fn map(p: &Path, n: &str) -> R<(PathBuf, String, usize)> {
    if !path_ok(p) || !mods(p)?.iter().any(|m| m == n) {
        return Err("Mod introuvable".into());
    }
    let stem = Path::new(n.trim_end_matches(".off"))
        .file_stem()
        .and_then(|n| n.to_str())
        .ok_or("Nom invalide")?;
    let dir = base(p)?.join("mods");
    let is_menu = stem.eq_ignore_ascii_case("MenyooDX12");
    let f = if is_menu {
        dir.join("menyooStuff/menyooConfig.ini")
    } else {
        dir.join(format!("{stem}.ini"))
    };
    if f.is_symlink() || fs::metadata(&f)?.len() > 1024 * 1024 {
        return Err("Fichier incompatible".into());
    }
    let text = fs::read_to_string(&f)?;
    let mut matching = vec![];
    for (i, line) in text.lines().enumerate() {
        if let Some((k, v)) = line.split_once('=') {
            let name = k.trim().to_ascii_lowercase();
            if (if is_menu {
                matches!(name.as_str(), "open_key" | "startup_key")
            } else {
                matches!(
                    name.as_str(),
                    "open_key" | "menukey" | "togglekey" | "toggle_key" | "hotkey"
                )
            }) && v.trim().parse::<u8>().is_ok()
            {
                matching.push(i)
            }
        }
    }
    if matching.len() != 1 {
        return Err("Aucune touche numérique unique dans le fichier INI.".into());
    }
    Ok((f, text, matching[0]))
}
pub fn keys(p: &Path) -> R<V> {
    let mut out = json!({});
    if path_ok(p) {
        for n in mods(p)? {
            if let Ok((_, s, i)) = map(p, &n) {
                out[&n] = json!(s.lines().nth(i).unwrap().split_once('=').unwrap().1.trim())
            }
        }
    }
    Ok(json!({"keys":out}))
}
pub fn custom(p: &Path, q: &V) -> R<()> {
    let name = q["name"].as_str().ok_or("Mod absent")?;
    let key = q["key"].as_str().ok_or("Touche invalide")?;
    if name.to_lowercase().starts_with("menyoodx12.dll") {
        return bind(p, key);
    }
    let code = key.parse::<u8>()?;
    if !(8..=254).contains(&code) {
        return Err("Touche invalide".into());
    }
    let (f, text, index) = map(p, name)?;
    let mut out = String::new();
    for (i, s) in text.split_inclusive('\n').enumerate() {
        if i == index {
            out.push_str(&format!("{}= {code}\r\n", s.split_once('=').unwrap().0))
        } else {
            out.push_str(s)
        }
    }
    profiles::commit(&f, out.as_bytes())
}
