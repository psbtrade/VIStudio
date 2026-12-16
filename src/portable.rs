use super::*;
use base64::{engine::general_purpose::STANDARD, Engine};
#[cfg(any(test, windows))]
const HASH: &str = "0921f22667d3be82164c4609cf17d9f098fcd86e510e23ab6c25d37272f767e8";

#[cfg(any(test, windows))]
fn stage_client(runtime: &Path, root: &Path, hash: &str) -> R<PathBuf> {
    use sha2::{Digest, Sha256};
    let verified = |p: &Path| {
        fs::symlink_metadata(p).is_ok_and(|m| m.is_file() && m.len() <= 65_000_000)
            && fs::read(p).is_ok_and(|b| format!("{:x}", Sha256::digest(&b)) == hash)
    };
    let exe = root.join("qbittorrent.exe");
    if verified(&exe) {
        return Ok(exe);
    }
    let supplied = runtime.join("qbittorrent.exe");
    if !supplied.is_file() {
        return Err("Client intégré absent. Extrais le ZIP entier, y compris le dossier Runtime, à côté de VIStudio.exe.".into());
    }
    let tmp = root.join(format!("client-{}.tmp", secret()));
    let result = (|| -> R<()> {
        if !verified(&supplied) {
            return Err("Le contrôle SHA-256 du client intégré a échoué. Extrais une nouvelle copie de VI Studio.".into());
        }
        let mut f = fs::File::create_new(&tmp)?;
        std::io::copy(&mut fs::File::open(&supplied)?, &mut f)?;
        f.sync_all()?;
        drop(f);
        if !verified(&tmp) {
            return Err("Copie de qBittorrent incomplète.".into());
        }
        fs::rename(&tmp, &exe)?;
        Ok(())
    })();
    let _ = fs::remove_file(tmp);
    result?;
    Ok(exe)
}
#[cfg(windows)]
fn client_path(root: &Path) -> R<PathBuf> {
    let program = env::current_exe()?;
    let runtime = program
        .parent()
        .ok_or("Dossier VI Studio absent")?
        .join("Runtime");
    stage_client(&runtime, root, HASH)
}
#[cfg(not(windows))]
fn client_path(_: &Path) -> R<PathBuf> {
    Ok("qbittorrent-nox".into())
}
type Client = (Child, qbit::Session);
#[derive(Default)]
pub struct Portable {
    job: Option<std::thread::JoinHandle<Result<Client, String>>>,
    client: Option<Client>,
}
fn start(root: &Path) -> R<Client> {
    fs::create_dir_all(root)?;
    let path = client_path(root)?;
    let port = std::net::TcpListener::bind("127.0.0.1:0")?
        .local_addr()?
        .port();
    let pass = secret();
    let salt = secret();
    let mut hash = [0u8; 64];
    pbkdf2::pbkdf2_hmac::<sha2::Sha512>(pass.as_bytes(), &salt.as_bytes()[..16], 100000, &mut hash);
    let auth = format!(
        "{}:{}",
        STANDARD.encode(&salt.as_bytes()[..16]),
        STANDARD.encode(hash)
    );
    let cfg = root.join("qBittorrent/config");
    fs::create_dir_all(&cfg)?;
    let settings = cfg.join(if cfg!(windows) {
        "qBittorrent.ini"
    } else {
        "qBittorrent.conf"
    });
    let text=format!("[Meta]\nMigrationVersion=12\n[LegalNotice]\nAccepted=true\n[GUI]\nStartUpWindowState=Hidden\n[WebUI]\nEnabled=true\nAddress=127.0.0.1\nPort={port}\nUsername=admin\nPassword_PBKDF2=\"@ByteArray({auth})\"\nLocalHostAuth=true\nUseUPnP=false\nSessionTimeout=0\n");
    #[cfg(not(windows))]
 let text=text+&format!("[Preferences]\nWebUI\\Enabled=true\nWebUI\\Address=127.0.0.1\nWebUI\\Port={port}\nWebUI\\Password_PBKDF2=\"@ByteArray({auth})\"\n");
    let tmp = settings.with_extension("tmp");
    fs::write(&tmp, text)?;
    fs::rename(tmp, &settings)?;
    fs::create_dir_all(root.join("qBittorrent/downloads"))?;
    let mut cmd = Command::new(path);
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        cmd.creation_flags(0x08000000);
    }
    let mut c = cmd
        .arg(format!("--profile={}", root.display()))
        .arg(format!("--webui-port={port}"))
        .current_dir(root)
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()?;
    let mut s = qbit::Session::default();
    for _ in 0..120 {
        std::thread::sleep(Duration::from_millis(220));
        if c.try_wait()?.is_some() {
            return Err(
                "qBittorrent s’est arrêté. Ferme toute instance portable existante.".into(),
            );
        }
        if std::net::TcpStream::connect(("127.0.0.1", port)).is_err() {
            continue;
        }
        let login = qbit::run(
            &mut s,
            &json!({"action":"qb-login","user":"admin","port":port.to_string(),"password":pass}),
        );
        if login.is_ok() {
            if qbit::run(&mut s, &json!({"action":"qb-info"})).is_ok() {
                return Ok((c, s));
            }
            break;
        }
        if login.unwrap_err().to_string().contains("refusée") {
            break;
        }
    }
    let _ = c.kill();
    let _ = c.wait();
    Err("Accès au client portable impossible.".into())
}
impl Portable {
    pub fn stop(&mut self) -> bool {
        if let Some(task) = self.job.take() {
            self.client = task.join().ok().and_then(Result::ok)
        }
        if let Some((mut c, mut s)) = self.client.take() {
            let _ = qbit::run(&mut s, &json!({"action":"qb-shutdown"}));
            for _ in 0..60 {
                if c.try_wait().ok().flatten().is_some() {
                    return true;
                }
                std::thread::sleep(Duration::from_millis(100));
            }
            self.client = Some((c, s));
            return false;
        }
        true
    }
}
impl App {
    pub fn client(&mut self, q: &V) -> R<V> {
        let p = &mut self.portable;
        if p.client
            .as_mut()
            .is_some_and(|(c, _)| c.try_wait().ok().flatten().is_some())
        {
            p.client = None
        }
        let folder = self.dir.join("qbit-531/qBittorrent/downloads");
        if q["action"] == "portable-folder" {
            if !folder.is_dir() {
                return Err("Le dossier de téléchargement n’existe pas encore.".into());
            }
            #[cfg(windows)]
            Command::new(
                PathBuf::from(env::var_os("SystemRoot").ok_or("Windows requis")?)
                    .join("explorer.exe"),
            )
            .arg(&folder)
            .spawn()?;
            return Ok(json!({"ok":true,"folder":folder}));
        }
        if q["action"] == "portable-stop" {
            if p.job.is_some() {
                return Err("Patiente pendant le démarrage du client.".into());
            }
            if p.client.is_some() {
                if !p.stop() {
                    return Err("qBittorrent termine ses écritures. Patiente un instant.".into());
                }
                self.qb = qbit::Session::default();
            }
            return Ok(json!({"ok":true}));
        }
        if q["action"] == "portable-start" && p.client.is_none() && p.job.is_none() {
            let root = self.dir.join("qbit-531");
            p.job = Some(std::thread::spawn(move || {
                start(&root).map_err(|e| e.to_string())
            }));
        }
        if p.job.as_ref().is_some_and(|t| t.is_finished()) {
            p.client = Some(
                p.job
                    .take()
                    .unwrap()
                    .join()
                    .map_err(|_| "Client interrompu.")??,
            );
        }
        if let Some((_, s)) = &p.client {
            self.qb = s.clone();
        }
        Ok(json!({"ok":p.client.is_some(),"pending":p.job.is_some(),"folder":folder}))
    }
}
#[test]
#[ignore]
fn real_client() {
    let d = env::temp_dir().join(secret());
    let mut c = Portable::default();
    c.client = Some(start(&d).unwrap());
    let mut s = c.client.as_ref().unwrap().1.clone();
    assert!(qbit::run(&mut s, &json!({"action":"qb-info"})).unwrap()["torrents"].is_array());
    c.stop();
    fs::remove_dir_all(&d).unwrap()
}

#[test]
fn runtime_validation() {
    use sha2::{Digest, Sha256};
    let root = env::temp_dir().join(secret());
    let runtime = root.join("Runtime");
    fs::create_dir_all(&runtime).unwrap();
    let src = runtime.join("qbittorrent.exe");
    assert!(stage_client(&runtime, &root, HASH).is_err());
    fs::write(&src, b"test").unwrap();
    assert!(stage_client(&runtime, &root, HASH).is_err());
    let hash = format!("{:x}", Sha256::digest(b"test"));
    let file = stage_client(&runtime, &root, &hash).unwrap();
    assert_eq!(fs::read(&file).unwrap(), b"test");
    fs::write(&file, b"broken").unwrap();
    stage_client(&runtime, &root, &hash).unwrap();
    fs::remove_file(src).unwrap();
    stage_client(&runtime, &root, &hash).unwrap();
    assert_eq!(fs::read(&file).unwrap(), b"test");
    fs::remove_dir_all(&root).unwrap();
}

#[test]
#[ignore]
fn official_package() {
    let root = env::temp_dir().join(secret());
    fs::create_dir(&root).unwrap();
    let runtime = PathBuf::from(env::var_os("VI_RUNTIME").unwrap());
    assert!(stage_client(&runtime, &root, HASH).unwrap().is_file());
    fs::remove_dir_all(&root).unwrap()
}
#[test]
#[ignore]
fn local_transfer() {
    // All files and a private tracker on 127.0.0.1 are supplied by test_download.py.
    let d = PathBuf::from(env::var_os("VI_TEST_ROOT").unwrap());
    let root = d.join("client");
    let dest = d.join("Réception test");
    fs::create_dir(&dest).unwrap();
    let mut portable = Portable::default();
    let result = (|| -> R<()> {
        portable.client = Some(start(&root)?);
        let mut s = portable.client.as_ref().unwrap().1.clone();
        let data = STANDARD.encode(fs::read(d.join("sample.torrent"))?);
        let expected = fs::read(d.join("payload"))?;
        let info = |s: &mut qbit::Session| qbit::run(s, &json!({"action":"qb-info"}));
        if !info(&mut s)?["torrents"].as_array().unwrap().is_empty() {
            return Err("Unexpected queue".into());
        }
        qbit::run(&mut s, &json!({"action":"qb-add","dest":dest,"data":data}))?;
        let wait_for = |s: &mut qbit::Session, state: &str, tries: usize| -> R<V> {
            for _ in 0..tries {
                std::thread::sleep(Duration::from_millis(250));
                let q = info(s)?;
                let item = &q["torrents"][0];
                if item["name"] == "sample.txt"
                    && match state {
                        "done" => {
                            item["progress"].as_f64() == Some(1.0)
                                && fs::read(dest.join("sample.txt")).ok().as_ref()
                                    == Some(&expected)
                        }
                        "paused" => item["state"]
                            .as_str()
                            .is_some_and(|s| s.starts_with("stopped") || s.starts_with("paused")),
                        _ => true,
                    }
                {
                    return Ok(item.clone());
                }
            }
            Err(format!("Waiting for {state}: {}", info(s)?).into())
        };
        let item = wait_for(&mut s, "added", 40)?;
        let hash = &item["hash"];
        qbit::run(&mut s, &json!({"action":"qb-stop","hash":hash}))?;
        wait_for(&mut s, "paused", 40)?;
        println!("Private torrent accepted and paused via WebUI OK");
        if !portable.stop() {
            return Err("First shutdown failed".into());
        }
        portable.client = Some(start(&root)?);
        s = portable.client.as_ref().unwrap().1.clone();
        let resumed = wait_for(&mut s, "paused", 40)?;
        if &resumed["hash"] != hash {
            return Err("Different entry on restart".into());
        }
        qbit::run(&mut s, &json!({"action":"qb-start","hash":hash}))?;
        let completed = wait_for(&mut s, "done", 180)?;
        assert_eq!(completed["bytes"].as_u64(), Some(expected.len() as u64));
        assert!(completed["seeds"].is_number() && completed["peers"].is_number());
        qbit::run(&mut s, &json!({"action":"qb-recheck","hash":hash}))?;
        std::thread::sleep(Duration::from_secs(2));
        wait_for(&mut s, "done", 80)?;
        println!("Local qBittorrent recheck OK");
        println!(
            "Cold restart, queue, resume and {} bytes checked via bundled qBittorrent OK",
            expected.len()
        );
        Ok(())
    })();
    let stopped = portable.stop();
    result.unwrap();
    assert!(stopped);
}
