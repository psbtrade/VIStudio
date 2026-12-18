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
            || !(name.to_ascii_lowercase().ends_with(".zip")
                || (repo.eq_ignore_ascii_case("jthmz/Vice-Visor") && name=="ViceVisor.asi"))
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
        let route=if kind=="mod"{recipe(asset)}else{None};
        if route!=Some("visor") {zip::ZipArchive::new(fs::File::open(&temp)?).map_err(|_| "ZIP illisible.")?;}
        let names = if kind == "mod" && route.is_none() {
            package(&temp, asset, k)
                .ok()
                .map(|list| list.into_iter().map(|x| x.0).collect::<Vec<_>>())
        } else {
            None
        };
        fs::rename(&temp, &target)?;
        Ok(json!({"archive":target,"asset":asset,"route":route,"modules":names,"kind":kind,"engine":k}))
    })();
    if result.is_err() {
        let _ = fs::remove_file(temp);
        let _ = fs::remove_dir(dir);
    }
    result
}
// Fixed publisher routes only. Do not execute installers or community-supplied scripts.
fn recipe(asset: &V) -> Option<&'static str> {
    let url = asset["url"].as_str()?.to_ascii_lowercase();
    let (repo, file) = url.strip_prefix("https://github.com/")?.split_once("/releases/download/")?;
    let (_, name) = file.split_once('/')?;
    match repo {
        "sjackp/home-sweet-home" if name.ends_with("americaslauncher.zip") => Some("home"),
        "acdevkit/kerosene" if name.ends_with("-larp.zip") => Some("kerosene"),
        "fxceless/bbc-mods" if name.starts_with("bbc-mods-universal-") => Some("bbc"),
        "jthmz/vice-visor" if name=="vicevisor.asi" => Some("visor"),
        "apothekker/grandtheftmenu" if name.ends_with("_pc-xbox.zip") => Some("gtm"),
        "lechefdev/chiev-vi" if name.starts_with("chiev-vi-v")=>Some("chiev"),
        "galacticlink/friendzone" | "exanety/vice-menu" | "viper-community/viper" => Some("external"),
        _ => None,
    }
}
fn deploy_pack(v:&V,item:&V,kind:&str)->R<V>{
    let p=binaries(v);
    if item["engine"]!=engine(v) || item["kind"]!="mod" || !path_ok(&p){return Err("Vérifie le moteur sélectionné.".into());}
    let target=base(&p)?.canonicalize()?;
    let archive=file(item,"archive");
    checked(&archive,&item["asset"])?;
    let tmp=archive.parent().ok_or("Archive absente")?.join(secret());
    fs::create_dir(&tmp)?;
    let result=(||->R<V>{
        let src=tmp.join("source");
        let stage=tmp.join("stage");
        fs::create_dir(&stage)?;
        if kind=="visor" {
            if engine(v)!="vodka" || !fs::symlink_metadata(target.join("mods/ViceHook.dll")).is_ok_and(|m|m.is_file()) {
                return Err("Vice Visor nécessite Vodka et ViceHook 0.9.0 dans mods.".into());
            }
            fs::create_dir(stage.join("mods"))?;
            fs::copy(&archive,stage.join("mods/ViceVisor.asi"))?;
            checked(&stage.join("mods/ViceVisor.asi"),&item["asset"])?;
        } else {
            setup::extract(&archive,&src)?;
            if kind=="external"{
                return Ok(json!({"ok":true,"manual":true,"folder":src}));
            }
            let mut list=Vec::new();
            extensions::files(&src,&src,&mut list)?;
            if kind=="chiev" {
                let game=checks::game(v,engine(v))?.canonicalize()?;
                let dest=tmp.join("data");
                fs::create_dir_all(stage.join("mods"))?;
                for rel in list {
                    let Some(rest)=rel.iter().skip(1).collect::<PathBuf>().to_str().map(|s|s.replace('\\',"/")) else {continue};
                    if !matches!(rest.as_str(),"shvi/shvi_core.dll"|"shvi/plugins/trainer.asi"|"shvi/natives/1794606036.json")
                        && !(rest.starts_with("shvi/lang/") && rest.ends_with(".txt")) {continue;}
                    let dst=dest.join(&rest);
                    fs::create_dir_all(dst.parent().ok_or("Archive incorrecte")?)?;
                    if dst.exists(){return Err("Doublon Chiev VI".into());}
                    fs::rename(src.join(rel),dst)?;
                }
                for file in ["shvi/shvi_core.dll","shvi/plugins/trainer.asi","shvi/natives/1794606036.json"] {
                    if !dest.join(file).is_file(){return Err("Chiev VI incomplet".into())}
                }
                fs::copy(dest.join("shvi/shvi_core.dll"),stage.join("mods/shvi_core.dll"))?;
                extensions::merge_pairs(&[(&stage,&target),(&dest,&game)])?;
                return Ok(json!({"ok":true}));
            }
            let larp=engine(v)=="larp";
            let required:&[&str]=match kind{
                "gtm"=>&["payload/GTM_Host.dll","payload/GTM/plugins/GTM_PC.asi"],
                "home" if larp=>&["HomeSweetHome.asi","HomeSweetHome.ini","HomeSweetHome.early.ini","ViceHook.dll"],
                "kerosene"=>&["mods/Kerosene.asi","mods/ViceHook.dll","bin/xinput1_4.dll"],
                "bbc"=>&["bin/bbc_mods.dll","bin/xinput1_4.dll","bin/mods/custom_radio.dll"],
                _=>return Err("Distribution incompatible.".into())
            };
            for n in required{
                if !src.join(n).is_file(){return Err(format!("Fichier attendu absent : {n}").into());}
            }
            for rel in list{
                let name=rel.to_string_lossy().replace('\\',"/");
                let n=name.as_str();
                let dest=match kind{
                    "gtm" if required.contains(&n) || (n.starts_with("payload/GTM/") && n.ends_with("-LICENSE.txt"))=>format!("mods/{}",&n[8..]),
                    "home" if required.contains(&n)=>{
                        if n=="ViceHook.dll" && fs::symlink_metadata(target.join("mods/ViceHook.dll")).is_ok_and(|m|m.is_file()){continue}
                        format!("mods/{n}")
                    }
                    "kerosene" if n.starts_with("mods/Kerosene/") || matches!(n,"mods/Kerosene.asi"|"mods/ViceHook.dll")=>name.clone(),
                    "bbc" if n.starts_with("mods/")=>name.clone(),
                    "bbc" if n.starts_with("bin/mods/") || n=="bin/bbc_mods.dll"=>if larp{name.clone()}else{n[4..].to_string()},
                    "bbc"|"kerosene" if n=="bin/xinput1_4.dll"=>if larp{name.clone()}else{n[4..].to_string()},
                    _=>continue
                };
                let dst=stage.join(dest);
                if dst.exists() || target.join(format!("{}.off",dst.strip_prefix(&stage)?.display())).exists(){return Err("Conflit avec un module existant".into());}
                fs::create_dir_all(dst.parent().ok_or("Chemin absent")?)?;
                fs::rename(src.join(rel),dst)?;
            }
        }
        extensions::merge(&[stage],&target)?;
        Ok(json!({"ok":true}))
    })();
    if !matches!(&result,Ok(r) if r["manual"]==true){let _=fs::remove_dir_all(&tmp);}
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
            "catalog-hub" => {
                let url=q["url"].as_str().ok_or("Lien requis")?.to_owned();
                self.task=Some(std::thread::spawn(move || hub_releases(&folder,&url).map_err(|e|e.to_string())));
            }
            "catalog-homestead" => {
                let a=self.list["assets"].as_array().and_then(|list|list.iter().find(|a|a["name"]=="Homestead.exe" && a["url"]==q["url"] && a["sha"].is_string()))
                    .filter(|_|self.list["src"]=="https://git.gtahub.st/seven/homestead").ok_or("Actualise la fiche Homestead.")?.clone();
                let dest=root.join("CustomEngines").join(secret());
                self.task=Some(std::thread::spawn(move ||{
                    let result=(||->R<V>{
                        fs::create_dir_all(&dest)?;
                        let path=dest.join("Homestead.exe");
                        setup::get(a["url"].as_str().ok_or("Lien absent")?,&path,LIMIT)?;
                        checked(&path,&a)?;
                        Ok(json!({"candidates":[path]}))
                    })();
                    if result.is_err(){let _=fs::remove_dir_all(dest);}
                    result.map_err(|e|e.to_string())
                }));
            }
            "catalog-import" => {
                let request=q.clone();
                self.task=Some(std::thread::spawn(move || import_zip(&folder,&request).map_err(|e|e.to_string())));
            }
            "catalog-mod-install" => return mod_install(v,&self.item,q),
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
            "catalog-tool-folder" => {
                let root=root.join("CustomEngines").canonicalize()?;
                let path=file(q,"folder").canonicalize()?;
                if !path.is_dir() || path.parent()!=Some(root.as_path()){return Err("Dossier inconnu".into());}
                #[cfg(windows)]
                Command::new(PathBuf::from(env::var_os("SystemRoot").ok_or("Windows requis")?).join("explorer.exe")).arg(path).spawn()?;
                return Ok(json!({"ok":true}));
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
                if !q["archive"].is_string() || self.item["archive"] != q["archive"] {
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
                        if item["kind"]=="mod" {
                            let plan=mod_layout(&dest,0,"root")?;
                            let setup=dest.join("setup.cmd").is_file();

                            let files:Vec<_>=plan.iter().map(|(_,path)|path).collect();
                            return Ok(json!({"candidates":candidates,"files":files,"folder":dest,"setup":setup}));
                        }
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
                if let Some(kind)=recipe(&self.item["asset"]){
                    return deploy_pack(v,&self.item,kind);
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

#[test]
#[ignore = "Explicit network test; never execute downloaded code"]
fn official_mod_layouts() -> R<()> {
    let dir = env::temp_dir().join(secret());
    fs::create_dir(&dir)?;
    for (repo,kind,expected) in [
        ("sjackp/Home-Sweet-Home","home","mods/HomeSweetHome.asi"),
        ("ACDevkit/Kerosene","kerosene","mods/Kerosene.asi"),
        ("fxceless/bbc-mods","bbc","bbc_mods.dll"),
        ("jthmz/Vice-Visor","visor","mods/ViceVisor.asi"),
        ("Lechefdev/chiev-vi","chiev","mods/shvi_core.dll"),
        ("APOTHEKKER/GrandTheftMenu","gtm","mods/GTM/plugins/GTM_PC.asi"),
    ] {
        let list=releases(&dir,&format!("https://github.com/{repo}"))?;
        let asset=list["assets"].as_array().unwrap().iter().find(|a|recipe(a)==Some(kind)).ok_or_else(|| format!("{repo}: distribution absente"))?;
        for k in ["vodka","larp"] {
            if (kind=="home" && k=="vodka") || (kind=="visor" && k=="larp") {continue}
            let root=dir.join(secret());
            fs::create_dir_all(root.join("bin"))?;
            fs::create_dir(root.join("mods"))?;
            let runner=root.join(if k=="larp"{"bin/larp.exe"}else{"vodka.exe"});
            fs::write(&runner,b"dummy")?;
            if kind=="visor" {fs::write(root.join("mods/ViceHook.dll"),b"dummy")?;}
            if kind=="chiev" {
                let game=root.join("game");
                fs::create_dir(&game)?;
                fs::write(game.join(checks::TITLE_FILE),[])?;
                for f in ["bin/launch.ps1","series-s.cmd","vodka-launcher.exe","vodka-portable.txt"]{fs::write(root.join(f),[])?;}
                fs::write(root.join("game-dir.txt"),game.to_string_lossy().as_bytes())?;
                fs::write(root.join("launcher-config.json"),json!({"paths":{"gameDir":game}}).to_string())?;
            }
            let mut v=json!({"engine":k});
            v[k]=json!(runner);
            let item=save(&dir,asset,"mod",k)?;
            let result=deploy_pack(&v,&item,kind)?;
            assert_eq!(fs::read(&runner)?,b"dummy");
            if expected.is_empty(){
                assert!(result["manual"]==true && file(&result,"folder").is_dir());
            }else{
                let location=if k=="larp" && kind=="bbc"{root.join("bin")}else{root.clone()};
                assert!(location.join(expected).is_file(),"{repo} {k} {expected}");
                if kind=="chiev" {assert!(root.join("game/shvi/plugins/trainer.asi").is_file());}
                if kind=="home" {assert!(root.join("mods/ViceHook.dll").is_file());}
                if kind=="kerosene" || kind=="bbc"{assert!(runner.parent().unwrap().join("xinput1_4.dll").is_file());}
            }
            println!("Layout OK {repo} {} {k}", list["tag"]);
        }
    }
    fs::remove_dir_all(dir)?;
    Ok(())
}
fn import_zip(folder:&Path, q:&V)->R<V>{
    let source=q["url"].as_str().ok_or("Source absente")?.trim().trim_matches('"');
    let kind=match q["kind"].as_str(){Some("mod")=>"mod",Some("engine")=>"engine",_=>return Err("Type invalide".into())};
    let expected=q["sha"].as_str().unwrap_or("").trim().to_ascii_lowercase();
    let dir=folder.join(secret());
    fs::create_dir_all(&dir)?;
    let result=(||->R<V>{
        let archive=dir.join("package.zip");
        if source.starts_with("https://") && !source.contains(['{','}','[',']','\\']) && !source.chars().any(char::is_whitespace){
            setup::get(source,&archive,LIMIT)?;
        }else{
            let path=Path::new(source);
            if !path.is_absolute() || !source.to_lowercase().ends_with(".zip") || !path.is_file() || fs::metadata(path)?.len()>LIMIT {
                return Err("Indique un lien HTTPS direct ou le chemin complet du ZIP.".into());
            }
            fs::copy(path,&archive)?;
        }
        let mut h=Sha256::new();
        let size=std::io::copy(&mut fs::File::open(&archive)?,&mut h)?;
        let sha=format!("{:x}",h.finalize());
        if !expected.is_empty() && expected!=sha {return Err("SHA-256 différent de celui de l’auteur.".into());}
        zip::ZipArchive::new(fs::File::open(&archive)?).map_err(|_|"ZIP illisible. Utilise le lien du fichier, pas la page web.")?;
        Ok(json!({"archive":archive,"kind":kind,"engine":engine(q),"asset":{"size":size,"sha":sha,"name":"package.zip"}}))
    })();
    if result.is_err(){let _=fs::remove_dir_all(dir);}
    result
}

fn mod_layout(source:&Path,strip:usize,location:&str)->R<Vec<(PathBuf,PathBuf)>>{
    let mut list=vec![];
    extensions::files(source,source,&mut list)?;
    let mut plan=vec![];
    for rel in list{
        let path:PathBuf=rel.iter().skip(strip).collect();
        if path.as_os_str().is_empty(){continue}
        let ext=path.extension().unwrap_or_default().to_string_lossy().to_ascii_lowercase();
        if !matches!(ext.as_str(),"dll"|"asi"|"ini"|"cfg"|"xml"|"json"|"lua"|"luau"|"toml"|"txt"|"png"|"jpg"|"dds"|"dat"|"bin"|"rpf"|"ytd"|"ydr"|"ymap"|"ytyp"|"yft"|"ybn"|"wav"|"ogg"|"ttf"|"csv"|"meta"|"glb"|"fx"|"hlsl"|"pdb"|"js"|"cs"|"pak"){continue}
        let dest=match location{
            "mods"=>Path::new("mods").join(path),
            "root"=>path,
            _=>return Err("Destination inconnue".into())
        };
        plan.push((rel,dest));
    }
    Ok(plan)
}

fn mod_install(v:&V,item:&V,q:&V)->R<V>{
    let p=binaries(v);
    if !path_ok(&p)||item["engine"]!=engine(v)||item["kind"]!="mod"||item["archive"]!=q["archive"]{
        return Err("Vérifie le moteur et rouvre le ZIP.".into());
    }
    let archive=file(item,"archive");
    checked(&archive,&item["asset"])?;
    let target=base(&p)?.canonicalize()?;
    let tmp=archive.parent().ok_or("ZIP absent")?.join(secret());
    fs::create_dir(&tmp)?;
    let result=(||->R<V>{
        let src=tmp.join("src");
        setup::extract(&archive,&src)?;
        let stage=tmp.join("install");
        let plan=mod_layout(&src,usize::from(q["strip"]==true),q["location"].as_str().unwrap_or(""))?;
        if plan.is_empty(){return Err("Aucun fichier compatible avec cette destination.".into());}
        for (rel,dest) in &plan{
            if target.join(format!("{}.off",dest.display())).exists(){return Err("Module désactivé déjà présent.".into());}
            let dst=stage.join(dest);
            if dst.exists(){return Err("Doublon dans le ZIP.".into());}
            fs::create_dir_all(dst.parent().ok_or("Chemin absent")?)?;
            fs::rename(src.join(rel),dst)?;
        }
        extensions::merge(&[stage],&target)?;
        Ok(json!({"ok":true}))
    })();
    let _=fs::remove_dir_all(tmp);
    result
}

#[test]
fn mod_layout_separates_tools()->R<()>{
    let dir=env::temp_dir().join(secret());
    fs::create_dir_all(dir.join("pack"))?;
    for name in ["mod.asi","setup.exe","install.cmd"]{fs::write(dir.join("pack").join(name),[])?;}
    let plan=mod_layout(&dir,1,"mods")?;
    assert_eq!(plan.len(),1);
    assert_eq!(plan[0].1,Path::new("mods").join("mod.asi"));
    fs::remove_dir_all(dir)?;
    Ok(())
}

fn hub_releases(folder:&Path,url:&str)->R<V>{
    let repo=url.strip_prefix("https://git.gtahub.st/").ok_or("Source inconnue")?;
    if !matches!(repo,"seven/homestead"|"Oselot/Hot-CofVIe"|"c8swap/romance-mod"){return Err("Projet inconnu".into());}
    fs::create_dir_all(folder)?;
    let temp=folder.join(secret());
    let result=(||->R<V>{
        setup::get(&format!("https://git.gtahub.st/api/v1/repos/{repo}/releases?limit=5"),&temp,3_000_000)?;
        let doc:V=serde_json::from_slice(&fs::read(&temp)?)?;
        for release in doc.as_array().ok_or("Liste indisponible")?{
            if release["draft"]==true {continue}
            let Some(tag)=release["tag_name"].as_str().filter(|s|token(s)) else{continue};
            let prefix=format!("{url}/releases/download/{tag}/");
            let mut assets=vec![];
            for a in release["assets"].as_array().into_iter().flatten(){
                let Some(name)=a["name"].as_str().filter(|s|token(s)) else{continue};
                let link=format!("{prefix}{name}");
                if a["browser_download_url"]!=link || !(1..=LIMIT).contains(&a["size"].as_u64().unwrap_or(0)){continue}
                if name.to_ascii_lowercase().ends_with(".zip") || (repo=="seven/homestead" && name=="Homestead.exe"){
                    assets.push(json!({"name":name,"url":link,"size":a["size"]}));
                }
            }
            if !assets.is_empty(){
                if repo=="seven/homestead"{
                    setup::get(&format!("{prefix}SHA256SUMS.txt"),&temp,64000)?;
                    let hashes=fs::read_to_string(&temp)?;
                    for a in &mut assets{
                        for line in hashes.lines(){
                            let mut parts=line.split_whitespace();
                            let sha=parts.next().unwrap_or("");
                            if sha.len()==64 && sha.bytes().all(|c|c.is_ascii_hexdigit()) && a["name"]==parts.next().unwrap_or("").trim_start_matches('*'){
                                a["sha"]=json!(sha);
                            }
                        }
                    }
                    assets.retain(|a|a["sha"].is_string());
                }
                return Ok(json!({"src":url,"tag":tag,"assets":assets}));
            }
        }
        Err("Aucune publication compatible.".into())
    })();
    let _=fs::remove_file(temp);
    result
}

#[test]
fn import_preview_install_and_conflict()->R<()>{
    let root=env::temp_dir().join(secret());
    fs::create_dir(&root)?;
    let path=root.join("sample.zip");
    let mut zip=zip::ZipWriter::new(fs::File::create(&path)?);
    for name in ["pack/test.asi","pack/prefs/config.ini","pack/Launcher.exe"]{
        zip.start_file(name,zip::write::SimpleFileOptions::default())?;
        zip.write_all(b"sample")?;
    }
    drop(zip.finish()?);
    let mut request=json!({"kind":"mod","url":path,"engine":"vodka","sha":"bad"});
    assert!(import_zip(&root,&request).is_err());
    request["sha"]=json!("");
    let item=import_zip(&root,&request)?;
    let exe=root.join("vodka.exe");
    fs::write(&exe,[])?;
    let v=json!({"engine":"vodka","vodka":exe});
    let q=json!({"archive":item["archive"],"strip":true,"location":"mods"});
    mod_install(&v,&item,&q)?;
    assert_eq!(fs::read(root.join("mods/prefs/config.ini"))?,b"sample");
    assert!(!root.join("mods/Launcher.exe").exists());
    fs::write(root.join("mods/test.asi"),"keep")?;
    assert!(mod_install(&v,&item,&q).is_err());
    assert_eq!(fs::read(root.join("mods/test.asi"))?,b"keep");
    fs::remove_dir_all(root)?;
    Ok(())
}
