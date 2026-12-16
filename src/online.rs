use super::*;
use menyoo_mp_proto::{query_master_list, RoomCode};
const RELAYS: [(&str, &str); 3] = [
    ("Europe", "130.61.47.123:27019"),
    ("Amérique Nord", "147.224.15.4:27019"),
    ("Brésil", "152.67.61.235:27019"),
];
pub fn directory() -> V {
    let jobs = RELAYS.map(|(region, addr)| {
        std::thread::spawn(move || {
            (
                region,
                addr,
                query_master_list(addr, Duration::from_secs(3)),
            )
        })
    });
    let mut rows = vec![];
    let mut count = 0;
    let mut seen = std::collections::HashSet::new();
    for job in jobs {
        if let Ok((region, addr, Ok(list))) = job.join() {
            count += 1;
            for x in list.into_iter().filter(|x| x.is_public()).take(300) {
                let code = if x.room_code == RoomCode::ZERO {
                    String::new()
                } else {
                    x.room_code.format_string()
                };
                let mode = if x.is_dedicated() && !x.server_addr.is_empty() {
                    "dedicated"
                } else if !code.is_empty() {
                    "room_code"
                } else {
                    "direct"
                };
                let target = if mode == "room_code" {
                    &code
                } else {
                    &x.server_addr
                };
                if target.is_empty() || !seen.insert((mode, target.clone())) {
                    continue;
                }
                let name = if x.name.is_empty() {
                    &x.host_name
                } else {
                    &x.name
                };
                rows.push(json!({"name":name,"region":region,"mode":mode,"code":code,"addr":x.server_addr,"relay":addr,"version":x.version,"players":x.player_count,"max":x.max_players,"password":x.has_password()}))
            }
        }
    }
    rows.sort_by_key(|x| std::cmp::Reverse(x["players"].as_u64()));
    json!({"relays":count,"items":rows})
}
fn payload(q: &V, nick: &str, uid: &str) -> R<V> {
    let arg = |k: &str| q[k].as_str().unwrap_or("").trim();
    let mode = arg("mode");
    let addr = arg("addr");
    let code = arg("code").to_ascii_uppercase();
    let relay = arg("relay");
    if !(relay.is_empty() || RELAYS.iter().any(|r| r.1 == relay)) {
        return Err("Relais inconnu.".into());
    }
    match mode {
        "room_code" if code.len() == 6 && code.bytes().all(|c| c.is_ascii_alphanumeric()) => {}
        "direct" | "dedicated"
            if addr.parse::<std::net::SocketAddr>().is_ok_and(|a| {
                a.port() > 0 && !a.ip().is_unspecified() && !a.ip().is_multicast()
            }) => {}
        _ => return Err("Code Menyoo de 6 caractères ou adresse IP:port attendus.".into()),
    }
    let nick = if nick.trim().is_empty() {
        "Player"
    } else {
        nick
    };
    let pass = q["pass"].as_str().unwrap_or("");
    if pass.len() > 64 || pass.chars().any(char::is_control) {
        return Err("Mot de passe invalide.".into());
    }
    Ok(
        json!({"schema":1,"mode":mode,"server_name":arg("name").chars().filter(|x|!x.is_control()).take(64).collect::<String>(),"address":if mode=="room_code"{""}else{addr},"room_code":code,"password":pass,"display_name":nick.chars().filter(|x|!x.is_control()).take(20).collect::<String>(),"player_uid":uid,"character_model_hash":"","relay_addr":relay,"created_unix":std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH)?.as_secs()}),
    )
}
impl App {
    pub fn cancel_join(&mut self) -> R<()> {
        if let Some(p) = self.pending.take() {
            if p.is_file() {
                fs::remove_file(p)?
            }
        }
        Ok(())
    }
    fn spawn_host(&mut self, q: &V, p: &Path) -> R<V> {
        let d = base(p)?.join("VI-Menyoo");
        let h = d.join("menyoo-server.exe");
        if !h.is_file() {
            return Err("Installe Menyoo depuis Mods avant d’héberger.".into());
        }
        let name = q["name"].as_str().unwrap_or("").trim();
        if name.is_empty()
            || name.len() > 48
            || !name
                .chars()
                .all(|c| c.is_alphanumeric() || " ._-".contains(c))
        {
            return Err("Nom de salon invalide.".into());
        }
        let public = q["public"] == true;
        let max = q["max"].as_u64().unwrap_or(8).clamp(2, 64);
        let socket =
            UdpSocket::bind("0.0.0.0:27025").map_err(|_| "Le port UDP 27025 est déjà utilisé.")?;
        let pass = if public {
            String::new()
        } else {
            secret()[..12].to_string()
        };
        let relays = if public {
            RELAYS.map(|r| r.1).to_vec()
        } else {
            vec![]
        };
        let config = d.join("vi-session.toml");
        fs::write(&config,format!("name = \"{name}\"\nbind_addr = \"0.0.0.0:27025\"\npublic = {public}\nmax_players = {max}\npassword = \"{pass}\"\nmaster_relays = {relays:?}\ndb_path = \"data/vi-studio.db\"\nresources_dir = \"resources\"\n"))?;
        let mut cmd = Command::new(h);
        #[cfg(windows)]
        {
            use std::os::windows::process::CommandExt;
            cmd.creation_flags(0x08000000);
        }
        let f = fs::File::create(d.join("vi-server.log"))?;
        drop(socket);
        self.host = Some(
            cmd.current_dir(&d)
                .args(["--config", "vi-session.toml"])
                .stdin(Stdio::piped())
                .stdout(f.try_clone()?)
                .stderr(f)
                .spawn()?,
        );
        std::thread::sleep(Duration::from_millis(650));
        if !alive(&mut self.host)? {
            return Err("Échec du serveur. Consulte VI-Menyoo/vi-server.log.".into());
        }
        self.mode = if public { "public" } else { "private" }.into();
        self.pass = pass;
        Ok(json!({"name":name,"mode":"dedicated","addr":"127.0.0.1:27025","pass":self.pass}))
    }
    pub fn play(&mut self, q: &V, host: bool) -> R<()> {
        let p = binaries(&self.v);
        if !path_ok(&p) {
            return Err("Installe un moteur.".into());
        }
        let stuff = base(&p)?.join("mods/menyooStuff");
        if !stuff.is_dir() || !base(&p)?.join("mods/MenyooDX12.dll").is_file() {
            return Err("Active Menyoo DX12 dans Mods.".into());
        }
        let mut command = if q["live"] == true {
            None
        } else if engine(&self.v) == "larp" {
            Some(larp(&self.v, "online")?)
        } else {
            let mut c = launch(&self.v, "online")?;
            c.arg("--play");
            Some(c)
        };
        let file = stuff.join("auto_join.json");
        if self
            .pending
            .as_ref()
            .is_some_and(|p| p.exists() && *p != file)
        {
            return Err(
                "Une connexion attend déjà sur un autre moteur. Annule-la dans Serveurs.".into(),
            );
        }

        if file.exists() {
            return Err("Une connexion attend déjà dans auto_join.json. Charge le jeu ou annule la demande.".into());
        }
        let id = self.dir.join("menyoo.uid");
        if !id.exists() {
            fs::write(&id, format!("{}{}", secret(), &secret()[..8]))?
        }
        let uid = fs::read_to_string(id)?;
        let h;
        if host {
            h = self.spawn_host(q, &p)?
        } else {
            h = q.clone()
        }
        let res = (|| -> R<()> {
            let data = payload(&h, self.v["nick"].as_str().unwrap_or("Player"), uid.trim())?;
            let tmp = stuff.join(format!("join-{}.tmp", secret()));
            fs::write(&tmp, serde_json::to_vec_pretty(&data)?)?;
            fs::rename(tmp, &file)?;
            self.pending = Some(file);
            if let Some(mut c) = command.take() {
                c.env("MENYOO_DX12_DIR", &stuff);
                if engine(&self.v) == "larp" {
                    c.env("LARP_MODS_DIR", base(&p)?.join("mods"));
                }
                self.game = Some(c.spawn()?);
            }
            Ok(())
        })();
        if res.is_err() {
            let _ = self.cancel_join();
            if host {
                if let Some(c) = self.host.as_mut().and_then(|x| x.stdin.as_mut()) {
                    let _ = c.write_all(b"stop\n");
                }
            }
        }
        res
    }
}
#[test]
fn targets() {
    assert!(payload(&json!({"mode":"room_code","code":"ABC123"}), "Bob", "").is_ok());
    assert!(payload(
        &json!({"mode":"dedicated","addr":"127.0.0.1:27025"}),
        "Bob",
        ""
    )
    .is_ok());
    assert!(payload(&json!({"mode":"direct","addr":"file:///xyz"}), "", "").is_err())
}

#[test]
fn mock_master() {
    use menyoo_mp_proto::*;
    let s = UdpSocket::bind("127.0.0.1:0").unwrap();
    s.set_read_timeout(Some(Duration::from_secs(2))).unwrap();
    let addr = s.local_addr().unwrap().to_string();
    let worker = std::thread::spawn(move || {
        let mut b = [0u8; 1400];
        let (n, peer) = s.recv_from(&mut b).unwrap();
        let Some(RelayMessage::ListMasterServers { nonce }) = RelayMessage::decode(&b[..n]) else {
            panic!("Query")
        };
        let x = MasterServerEntry {
            server_id: 1,
            flags: RLY_FLAG_PUBLIC | RLY_FLAG_DEDICATED,
            server_addr: "127.0.0.1:27025".into(),
            name: "Sample".into(),
            max_players: 8,
            ..Default::default()
        };
        for reply in pack_master_server_chunks(nonce, &[x]) {
            s.send_to(&reply.encode(), peer).unwrap();
        }
    });
    let data = query_master_list(&addr, Duration::from_secs(2)).unwrap();
    worker.join().unwrap();
    assert!(data[0].is_public() && data[0].is_dedicated());
    assert_eq!(data[0].name, "Sample")
}

#[cfg(windows)]
#[test]
#[ignore = "requires pinned Menyoo server on an isolated Windows runner"]
fn dedicated_windows() {
    assert_eq!(env::var("GITHUB_ACTIONS").unwrap(), "true");
    let root = PathBuf::from(env::var_os("VI_TEST_VODKA").unwrap());
    assert!(root.starts_with(env::var_os("RUNNER_TEMP").unwrap()));
    let mut app = App::default();
    let dir = root.join("VI-Menyoo");
    let join = app
        .spawn_host(
            &json!({"public":false,"max":4,"name":"VI Studio QA"}),
            &root.join("vodka.exe"),
        )
        .unwrap();
    assert_eq!(join["addr"], "127.0.0.1:27025");
    assert!(!app.pass.is_empty());
    let cfg = fs::read_to_string(dir.join("vi-session.toml")).unwrap();
    assert!(cfg.contains("public = false") && cfg.contains("master_relays = []"));
    std::thread::sleep(Duration::from_secs(2));
    assert!(alive(&mut app.host).unwrap());
    assert!(dir.join("data/vi-studio.db").is_file());
    app.act(json!({"action":"stop"})).unwrap();
    for _ in 0..50 {
        if !alive(&mut app.host).unwrap() {
            break;
        }
        std::thread::sleep(Duration::from_millis(100));
    }
    assert!(app.host.is_none());
    println!("Menyoo 4.3.1 private session, database and clean shutdown OK");
    let result = directory();
    println!(
        "Official directory: {} responding relays, {} public entries",
        result["relays"],
        result["items"].as_array().unwrap().len()
    );
}
