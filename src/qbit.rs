use super::*;
use base64::{engine::general_purpose::STANDARD, Engine as _};
#[derive(Default, Clone)]
pub struct Session {
    port: u16,
    cookie: String,
}
fn encode(v: &str) -> String {
    v.bytes().map(|b| format!("%{b:02X}")).collect()
}
pub fn run(s: &mut Session, q: &V) -> R<V> {
    let op = q["action"].as_str().unwrap_or("");
    let arg = |k: &str| q[k].as_str().unwrap_or("");
    if op == "qb-out" {
        *s = Session::default();
        return Ok(json!({"ok":true}));
    }
    if op == "qb-login" {
        *s = Session::default();
        s.port = arg("port").parse::<u16>().map_err(|_| "Port invalide")?;
    }
    if s.port == 0 {
        return Err("Connecte qBittorrent.".into());
    }
    let base = format!("http://127.0.0.1:{}", s.port);
    let config = ureq::Agent::config_builder()
        .proxy(None)
        .timeout_global(Some(Duration::from_secs(6)))
        .http_status_as_error(false)
        .max_redirects(0)
        .build();
    let a: ureq::Agent = config.into();
    let mut ty = String::from("application/x-www-form-urlencoded");
    let (path, body) = match op {
        "qb-login" => (
            "auth/login",
            format!(
                "username={}&password={}",
                encode(arg("user")),
                encode(arg("password"))
            )
            .into_bytes(),
        ),
        "qb-info" => ("torrents/info", vec![]),
        "qb-shutdown" => ("app/shutdown", vec![]),
        "qb-stop" | "qb-start" | "qb-recheck" => {
            let h = arg("hash");
            if !matches!(h.len(), 40 | 64) || !h.bytes().all(|b| b.is_ascii_hexdigit()) {
                return Err("Identifiant invalide".into());
            }
            (
                match op {
                    "qb-stop" => "torrents/stop",
                    "qb-recheck" => "torrents/recheck",
                    _ => "torrents/start",
                },
                format!("hashes={h}").into_bytes(),
            )
        }
        "qb-add" => {
            let bound = format!("VIStudio{}", secret());
            ty = format!("multipart/form-data; boundary={bound}");
            let mut b = Vec::new();
            let dst = arg("dest");
            if !dst.is_empty() {
                if !Path::new(dst).is_absolute() || dst.contains(['\n', '\r']) {
                    return Err("Destination invalide".into());
                }
                write!(b,"--{bound}\r\nContent-Disposition: form-data; name=\"savepath\"\r\n\r\n{dst}\r\n")?;
            }
            let m = arg("magnet");
            if !m.is_empty() {
                if !m.starts_with("magnet:?xt=urn:bt")
                    || m.chars().any(|c| c.is_control())
                    || m.len() > 6000
                {
                    return Err("Lien magnet invalide".into());
                }
                write!(
                    b,
                    "--{bound}\r\nContent-Disposition: form-data; name=\"urls\"\r\n\r\n{m}"
                )?;
            } else {
                let torrent = if q["pin"] == true {
                    include_bytes!("epingle.torrent").to_vec()
                } else {
                    STANDARD.decode(arg("data"))?
                };
                if torrent.first() != Some(&b'd') || torrent.len() > 6 * 1024 * 1024 {
                    return Err("Fichier .torrent non valide ou supérieur à 6 Mo.".into());
                }
                write!(b,"--{bound}\r\nContent-Disposition: form-data; name=\"torrents\"; filename=\"VIStudio.torrent\"\r\nContent-Type: application/x-bittorrent\r\n\r\n")?;
                b.extend(torrent);
            }
            write!(b, "\r\n--{bound}--\r\n")?;
            ("torrents/add", b)
        }
        _ => return Err("Commande inconnue".into()),
    };
    if op != "qb-login" && s.cookie.is_empty() {
        return Err("Reconnecte qBittorrent.".into());
    }
    let uri = format!("{base}/api/v2/{path}");
    let response = if op == "qb-info" {
        a.get(uri)
            .header("Referer", format!("{base}/"))
            .header("Cookie", &s.cookie)
            .call()
    } else {
        let mut req = a
            .post(uri)
            .header("Referer", format!("{base}/"))
            .header("Content-Type", ty);
        if !s.cookie.is_empty() {
            req = req.header("Cookie", &s.cookie)
        }
        req.send(body.as_slice())
    };
    let mut r = response
        .map_err(|_| "WebUI inaccessible. Vérifie qBittorrent, le port et l’accès local HTTP.")?;
    if op == "qb-add" {
        match r.status().as_u16() {
            409 => {
                return Err("Ajout refusé. Vérifie si ce torrent figure déjà dans ta file.".into())
            }
            400 | 415 => return Err("Fichier torrent ou lien magnet non valide.".into()),
            _ => {}
        }
    }
    if !r.status().is_success() {
        return Err(format!(
            "qBittorrent • HTTP {}. Vérifie ta session et la version 5.x.",
            r.status()
        )
        .into());
    }
    let data = r
        .body_mut()
        .with_config()
        .limit(8 * 1024 * 1024)
        .read_to_string()?;
    if op == "qb-login" {
        if !matches!(data.trim(), "Ok." | "") {
            return Err(
                "Connexion refusée. Vérifie ton identifiant et ton mot de passe WebUI.".into(),
            );
        }
        s.cookie = r
            .headers()
            .get_all("set-cookie")
            .iter()
            .filter_map(|h| h.to_str().ok()?.split(';').next())
            .find(|x| x.starts_with("SID=") || x.starts_with(&format!("QBT_SID_{}=", s.port)))
            .ok_or("Session WebUI absente.")?
            .to_owned();
    }
    if op == "qb-add" && data.trim_start().starts_with('{') {
        let added: V = serde_json::from_str(&data)?;
        if added["success_count"].as_u64().unwrap_or(0) == 0
            && added["pending_count"].as_u64().unwrap_or(0) == 0
        {
            return Err(
                "Le client n’a ajouté aucun téléchargement. Vérifie le fichier et la file.".into(),
            );
        }
    }
    if data.trim() == "Fails." {
        return Err("qBittorrent a refusé la demande.".into());
    }
    if op == "qb-info" {
        let items: Vec<V> = serde_json::from_str(&data)?;
        return Ok(
            json!({"torrents":items.into_iter().map(|x|json!({"name":x["name"],"hash":x["hash"],"progress":x["progress"],"state":x["state"],"speed":x["dlspeed"],"size":x["size"],"bytes":x["completed"],"eta":x["eta"],"seeds":x["num_seeds"],"peers":x["num_leechs"],"path":x["save_path"],"up":x["upspeed"]})).collect::<Vec<_>>()}),
        );
    }
    Ok(json!({"ok":true}))
}
#[test]
fn new_session() {
    let srv = Server::http("127.0.0.1:0").unwrap();
    let port = srv.server_addr().to_ip().unwrap().port();
    let job = std::thread::spawn(move || {
        let r = srv.recv_timeout(Duration::from_secs(3)).unwrap().unwrap();
        r.respond(
            Response::empty(204).with_header(
                Header::from_bytes(
                    "Set-Cookie",
                    format!("QBT_SID_{port}=session-test; HttpOnly"),
                )
                .unwrap(),
            ),
        )
        .unwrap();
        let r = srv.recv_timeout(Duration::from_secs(3)).unwrap().unwrap();
        assert!(r.headers().iter().any(|h| h.field.equiv("Cookie")
            && h.value.as_str() == format!("QBT_SID_{port}=session-test")));
        r.respond(Response::from_string("[]")).unwrap();
    });
    let mut s = Session::default();
    run(
        &mut s,
        &json!({"action":"qb-login","port":port.to_string(),"user":"test","password":"test"}),
    )
    .unwrap();
    assert_eq!(
        run(&mut s, &json!({"action":"qb-info"})).unwrap()["torrents"],
        json!([])
    );
    job.join().unwrap();
}
