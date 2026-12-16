// Community access and the local installation identity are separate from the profile.
const endpoint =
  "https://xteacriwezjievvxikuy.supabase.co/functions/v1/vi-studio";
let installation = null,
  eligible = false,
  session = "",
  roomId = "general",
  feedStamp = "",
  mutedByAdmin = false,
  forumRequest = 0;
const roomLabels = { general: "Général", racing: "Courses", mods: "Mods" };
const profileFields = () => ({
  name: cfg.nick || nick,
  avatar: validPic(cfg.avatar) ? cfg.avatar : "",
});
async function cloud(op, args = {}, silent = false) {
  try {
    if (!installation) throw Error("Identité en préparation.");
    const response = await fetch(endpoint, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        apikey: "sb_publishable_3QQjlp7dmBh5PRqzEhFosg_9gqjgNnk",
      },
      body: JSON.stringify({ ...args, ...installation, op, token: session }),
      signal: AbortSignal.timeout(op === "list" ? 8400 : 18000),
    });
    const result = await response.json();
    if (result.error || !response.ok)
      throw Error(result.error || "Communauté indisponible.");
    if (result.admin === false && session && op === "list") {
      session = "";
      $("#adminBadge").hidden = true;
    }
    return result;
  } catch (e) {
    if (!silent)
      toast(
        e.message === "Failed to fetch"
          ? "Communauté hors ligne. Réessaie dans un instant."
          : e.message,
      );
    return null;
  }
}
function metric(body, channel = "general") {
  if (installation && (cfg.metrics || body === "withdraw"))
    cloud("event", { body, channel }, true);
}
function syncProfile() {
  nick = cfg.nick || "";
  $("#nick").value = nick;
  $("#forumNick").textContent = nick;
  face($("#forumFace"), nick, cfg.avatar);
}
window.addEventListener("online", () => {
  if (installation) {
    checkAccess();
    enginesCatalog();
    pollChat(true);
  }
});
document.addEventListener("visibilitychange", () => {
  if (!document.hidden && installation) checkAccess();
});
async function boot() {
  $("#releaseLink").textContent = "VI STUDIO   /   " + S.version + "   ↻";
  syncProfile();
  if (!cfg.welcome || !cfg.nick) panel("welcome");
  installation = await api("identity");
  if (cfg.welcome) metric("open");
  checkAccess();
  enginesCatalog();
}
async function checkAccess() {
  const state = await cloud("access", {}, true);
  if (!state) return;
  eligible = !!state.eligible;
  if (!state?.admin) session = "";
  $("#accessAdmin").hidden = !eligible;
  $("#adminBadge").hidden = !session;
}
function reporting() {
  return `<label class="choice"><input id="reporting" type="checkbox" ${cfg.metrics ? "checked" : ""}><span>Partager des statistiques facultatives<span class="small muted block">Identifiant aléatoire du profil Windows, version, ouvertures, lancements et désinstallation assistée. Décoche pour supprimer ces statistiques.</span></span></label>`;
}
function welcome(el) {
  let name = cfg.nick || "",
    photo = cfg.avatar || "",
    stats = !!cfg.metrics;
  const first = () => {
    el.innerHTML = `<div class="introArt"><small>Bienvenue · 01 / 02</small><h1>Ton profil</h1></div>
 <p>Un seul profil pour le chat, le vocal, les mods et tes réglages.</p>
 <div class="row"><button id="introFace" title="Choisir un avatar" class="portrait"></button><div class="fit"><label for="introName">Pseudo</label>
 <input id="introName" class="fill" maxlength="20" placeholder="Choisis ton pseudo" autocomplete="off" value="${esc(name)}"></div></div>
 <input type="file" accept="image/png,image/jpeg,image/webp" hidden id="introUpload"><button id="chooseIntro" class="tiny quiet space">Choisir un avatar · facultatif</button>
 <button id="dropIntro" class="tiny">Retirer</button>
 <p class="small">Le profil reste sur ce PC. Ton pseudo et ton avatar sont visibles lorsque tu publies ou rejoins un salon.</p>
 ${reporting()}<button id="introNext" class="cta fill space">Continuer →</button>`;
    $("#reporting").checked = stats;
    const preview = () => face($("#introFace"), $("#introName").value, photo);
    preview();
    $("#introName").oninput = preview;
    $("#introName").onkeydown = (e) => {
      if (e.key === "Enter") $("#introNext").click();
    };
    $("#introName").focus();
    $("#dropIntro").onclick = () => {
      photo = "";
      preview();
    };
    $("#introFace").onclick = $("#chooseIntro").onclick = () =>
      $("#introUpload").click();
    $("#introUpload").onchange = async (e) => {
      let f = e.target.files[0];
      if (!f) return;
      if (f.size > 8000000 || !/^image\/(png|jpeg|webp)$/.test(f.type))
        return toast("Choisis un PNG, JPEG ou WebP de moins de 8 Mo.");
      try {
        const img = await createImageBitmap(f),
          c = document.createElement("canvas"),
          w = Math.min(img.width, img.height);
        c.width = c.height = 96;
        c.getContext("2d").drawImage(
          img,
          (img.width - w) / 2,
          (img.height - w) / 2,
          w,
          w,
          0,
          0,
          96,
          96,
        );
        img.close();
        photo = c.toDataURL("image/webp", 0.74);
        if ($("#introFace")) preview();
      } catch {
        toast("Image illisible.");
      }
    };
    $("#introNext").onclick = () => {
      name = $("#introName").value.trim();
      stats = $("#reporting").checked;
      if (!name) return toast("Choisis un pseudo pour continuer.");
      el.innerHTML = `<div class="introArt"><small>Bienvenue · 02 / 02</small><h1>Salut, ${esc(name)}</h1></div>
     <h2 class="space">Tu as déjà GTA VI sur ce PC ?</h2><p>Tu pourras retrouver le guide à tout moment dans le menu.</p>
     <button id="hasGame" class="cta fill">Oui, aller à l’accueil →</button>
     <button id="needGuide" class="quiet space fill">Non, ouvrir le guide</button>
     <button class="tiny space" id="backIntro">← Mon profil</button>`;
      $("#backIntro").onclick = first;
      async function finish(owned) {
        if (
          !(await save({
            nick: name,
            avatar: photo,
            metrics: stats,
            welcome: true,
            ownsGame: owned,
          }))
        )
          return;
        syncProfile();
        metric("open");
        go("home");
        if (!owned) panel("setup");
      }
      $("#hasGame").onclick = () => finish(true);
      $("#needGuide").onclick = () => finish(false);
    };
  };
  first();
}
function profileExtras(el) {
  el.insertAdjacentHTML(
    "beforeend",
    `<div class="line"></div><h3>Confidentialité</h3>${reporting()}<div class="line"></div><div class="row between"><b>VI Studio ${esc(S.version)}</b><button class="quiet tiny" data-pane="updates">Vérifier les mises à jour</button></div><button id="removeApp" class="tiny muted space">Désinstaller VI Studio</button>`,
  );
  const opt = $("#reporting");
  $("#commit").before(
    opt.parentElement.previousElementSibling,
    opt.parentElement,
  );
  $("#removeApp").onclick = () => {
    if (
      confirm(
        "Fermer VI Studio et retirer les trois exécutables de cette copie ? Tes profils, parties, moteurs, téléchargements et documents resteront sur le PC.",
      )
    )
      api("remove-app");
  };
}
let updateBusy = false,
  prepared = "",
  lastCheck = null;
function updatePanel(el) {
  el.innerHTML = `<div class="note"><small>Windows x64 · Version actuelle</small><h2 class="space">VI Studio ${esc(S.version)}</h2></div>
 <p id="updateStatus" role="status">Recherche sur GitHub…</p><button id="doUpdate" class="cta fill">Vérifier maintenant</button>
 <p class="small">Version stable du dépôt psbtrade/VIStudio. L’empreinte SHA-256 est vérifiée avant le remplacement. Une copie précédente reste dans le dossier du logiciel.</p>`;
  function draw() {
    if (pane !== "updates") return;
    const b = $("#doUpdate"),
      t = $("#updateStatus");
    b.disabled = updateBusy;
    if (updateBusy) {
      b.textContent = "Patiente…";
      t.textContent = "Vérification en cours…";
      return;
    }
    if (prepared) {
      t.textContent =
        "Version " + prepared + " vérifiée. Le logiciel va redémarrer.";
      b.textContent = "Installer et redémarrer";
      b.onclick = () => api("update-apply");
      return;
    }
    if (lastCheck?.newer) {
      t.textContent = "La version " + lastCheck.version + " est disponible.";
      b.textContent = "Télécharger la mise à jour";
      b.onclick = () => check(true);
    } else {
      t.textContent = lastCheck
        ? "Tu as la dernière version de VI Studio."
        : "Vérification indisponible. Réessaie plus tard.";
      b.textContent = "Vérifier à nouveau";
      b.onclick = () => check(false);
    }
  }
  async function check(download) {
    if (updateBusy) return;
    updateBusy = true;
    draw();
    if (download)
      $("#updateStatus").textContent =
        "Téléchargement de la version " + lastCheck.version + "…";
    let r = await api(download ? "update-fetch" : "update-check", {
      version: lastCheck?.version,
    });
    while (r?.busy) {
      await pause(600);
      r = await api("update-status");
    }
    if (r?.stage) prepared = r.version;
    updateBusy = false;
    lastCheck = r;
    draw();
  }
  if (prepared || updateBusy) draw();
  else check(false);
}
function authorCard(m) {
  const el = document.createElement("div");
  el.className = "byline";
  const p = document.createElement("span");
  p.className = "portrait";
  face(p, m.name, m.avatar);
  el.append(p);
  const n = document.createElement("strong");
  n.textContent = m.name;
  el.append(n);
  const stamp = document.createElement("span");
  stamp.className = "muted small";
  stamp.textContent = new Date(m.at).toLocaleString("fr-FR", {
    day: "2-digit",
    month: "short",
    hour: "2-digit",
    minute: "2-digit",
  });
  el.append(stamp);
  return el;
}
async function pollChat(force = false) {
  if (
    screen !== "community" ||
    $("#forum").hidden ||
    document.hidden ||
    !installation
  )
    return;
  const seq = ++forumRequest;
  const res = await cloud("list", { kind: "chat", channel: roomId }, true);
  if (seq !== forumRequest) return;
  $("#forumStatus").textContent = res
    ? "Synchronisé"
    : "Hors ligne · nouvelle tentative automatique";
  $("#talkSend").disabled = !res || res.blocked;
  if (!res) return;
  mutedByAdmin = res.blocked;
  $("#talkText").disabled = mutedByAdmin;
  $("#talkText").placeholder = mutedByAdmin
    ? "Tu ne peux plus publier dans la communauté."
    : "Écris un message public…";
  const hash = JSON.stringify([
    roomId,
    !!session,
    res.rows.map((m) => [m.id, m.pinned]),
  ]);
  if (!force && hash === feedStamp) return;
  const entries = $("#timeline"),
    top = $("#pinned"),
    bottom =
      entries.scrollHeight - entries.clientHeight - entries.scrollTop < 52,
    old = entries.scrollTop;
  entries.replaceChildren();
  top.replaceChildren();
  top.hidden = true;
  feedStamp = hash;
  for (const m of res.rows.reverse()) {
    const card = document.createElement("article");
    card.append(authorCard(m));
    const content = document.createElement("div");
    content.className = "break";
    content.textContent = m.body;
    card.append(content);
    if (m.pinned) {
      top.hidden = false;
      card.insertAdjacentHTML(
        "afterbegin",
        '<small class="hot">Message épinglé</small>',
      );
    }
    (m.pinned ? top : entries).append(card);
    if (session) {
      const bar = document.createElement("div");
      bar.className = "row controls";
      bar.innerHTML = `<button data-act="pin">${m.pinned ? "Désépingler" : "Épingler"}</button><button data-act="delete">Supprimer</button>${m.mine ? "" : '<select aria-label="Durée"><option value="1">1 h</option><option value="24">24 h</option><option value="168">7 jours</option><option value="forever">À vie</option></select><button data-act="ban">Bannir</button>'}`;
      bar.onclick = async (e) => {
        const op = e.target.dataset.act;
        if (!op) return;
        if (
          op !== "pin" &&
          !confirm(
            op === "delete"
              ? "Supprimer ce message pour tout le monde ?"
              : "Bannir ce profil de la communauté pour la durée sélectionnée ?",
          )
        )
          return;
        if (
          await cloud(op, {
            id: m.id,
            body: bar.querySelector("select")?.value,
          })
        )
          pollChat(true);
      };
      card.append(bar);
    }
  }
  if (!res.rows.length)
    entries.innerHTML =
      '<div class="emptyTalk"><small class="hot">Début du salon</small><h2 class="space">Lance la discussion</h2><p>Publie le premier message de ce salon.</p></div>';
  entries.scrollTop = bottom || force ? entries.scrollHeight : old;
}
setInterval(() => pollChat(), 9000);
$("#talkForm").onsubmit = async (e) => {
  e.preventDefault();
  const input = $("#talkText"),
    value = input.value.trim();
  if (!value || mutedByAdmin) return;
  $("#talkSend").disabled = true;
  if (
    await cloud("post", {
      ...profileFields(),
      kind: "chat",
      channel: roomId,
      body: value,
    })
  ) {
    if (input.value.trim() === value) input.value = "";
    await pollChat(true);
  }
  $("#talkSend").disabled = mutedByAdmin;
};
all("[data-channel]").forEach(
  (b) =>
    (b.onclick = () => {
      roomId = b.dataset.channel;
      $("#forumTitle").textContent = roomLabels[roomId];
      all("[data-channel]").forEach((c) =>
        c.classList.toggle("chosen", c === b),
      );
      $("#timeline").replaceChildren();
      $("#pinned").hidden = true;
      $("#talkText").value = "";
      pollChat(true);
    }),
);
function voiceView(on) {
  $("#voiceView").hidden = !on;
  $("#forum").hidden = on;
  $("#forumTab").classList.toggle("active", !on);
  $("#voiceTab").classList.toggle("active", on);
  if (on) {
    if (!peer) {
      $("#room").value = roomId;
      $("#room").onchange();
    }
    listAudio();
  } else pollChat(true);
}
$("#forumTab").onclick = () => voiceView(false);
$("#voiceTab").onclick = $("#publicVoice").onclick = () => voiceView(true);

function linkButton(m) {
  const b = document.createElement("button");
  b.className = "quiet tiny";
  b.textContent = "Voir sur GitHub ↗";
  b.title = m.extra.url;
  b.onclick = () => api("visit", { url: m.extra.url });
  return b;
}
async function enginesCatalog() {
  const res = await cloud("list", { kind: "engine", channel: "all" }, true);
  const box = $("#extraEngines");
  box.hidden = !res?.rows?.length;
  if (!box.hidden) {
    box.innerHTML = '<div class="row title"><h2>Autres moteurs</h2></div>';
    for (const m of res.rows) box.append(publication(m, false));
  }
}
let fetchingFile = false;
async function catalogRequest(action, data) {
  if (fetchingFile) {
    toast("Un transfert du catalogue est déjà en cours.");
    return null;
  }
  fetchingFile = true;
  try {
    let v = await api(action, data);
    while (v?.busy) {
      await pause(450);
      v = await api("catalog-status");
    }
    return v;
  } finally {
    fetchingFile = false;
  }
}
function releasePicker(m, kind, k) {
  const box = document.createElement("div");
  box.className = "releasePicker";
  const open = document.createElement("button");
  open.className = "tiny cta";
  open.textContent = "Fichiers";
  const content = document.createElement("div");
  content.className = "releaseFiles";
  content.hidden = true;
  const url = m.extra.url;
  open.onclick = async () => {
    if (!content.hidden) {
      content.hidden = true;
      open.textContent = "Fichiers";
      return;
    }
    open.disabled = true;
    open.textContent = "Fermer";
    content.hidden = false;
    content.textContent = "Recherche de la version stable sur GitHub…";
    const v = await catalogRequest("catalog-list", { url });
    open.disabled = false;
    if (!v || !content.isConnected) {
      content.textContent =
        "Liste indisponible. Réessaie ou consulte le projet sur GitHub.";
      return;
    }
    content.innerHTML = `<div class="row between"><b class="break">${esc(v.repo)}</b><small class="hot">${esc(v.tag)}</small></div>`;
    if (!v.assets.length) {
      content.insertAdjacentHTML(
        "beforeend",
        "<p>Aucun ZIP compatible avec empreinte SHA-256, jusqu’à 500 Mo. Consulte la publication sur GitHub.</p>",
      );
      return;
    }
    content.insertAdjacentHTML(
      "beforeend",
      "<p>Le contrôle SHA-256 vérifie la copie. Vérifie aussi la réputation de l’auteur et le contenu avant utilisation.</p>",
    );
    for (const [index, a] of v.assets.entries()) {
      const option = document.createElement("div");
      option.className = "row entry";
      option.innerHTML = `<div class="fit"><b class="break">${esc(a.name)}</b><div class="small muted">${fileSize(a.size)} · ZIP</div></div><button class="tiny quiet">Télécharger</button>`;
      content.append(option);
      const get = option.querySelector("button");
      get.onclick = async () => {
        for (const x of content.querySelectorAll("button")) x.disabled = true;
        open.disabled = true;
        get.textContent = "En cours…";
        const r = await catalogRequest("catalog-get", {
          url,
          index,
          kind,
          engine: k,
        });
        for (const x of content.querySelectorAll("button")) x.disabled = false;
        get.textContent = "Télécharger";
        open.disabled = false;
        if (!r) return;
        if (!content.isConnected) {
          toast(
            "ZIP vérifié et enregistré. Retrouve-le dans Mods → Mes fichiers.",
          );
          return;
        }
        content.innerHTML = `<small class="hot">ZIP téléchargé · SHA-256 vérifié</small>
        <h3 class="break space">${esc(a.name)}</h3><div class="checkPath small muted break">${esc(r.archive)}</div>
        <details class="space"><summary>Empreinte du fichier</summary><div class="checkPath small break">${esc(r.asset.sha)}</div></details><div class="row space"><button class="quiet tiny" data-show>Ouvrir le dossier</button></div>`;
        content.querySelector("[data-show]").onclick = () =>
          api("catalog-open", { archive: r.archive });
        const note = document.createElement("p");
        content.append(note);
        if (!r.modules?.length) {
          note.textContent =
            kind === "mod"
              ? "Ce paquet nécessite une installation manuelle. Consulte les instructions de son auteur."
              : "Le moteur est téléchargé. Suis les instructions de son auteur pour l’installer. Seuls Vodka et LarpCity ont un lanceur intégré.";
          return;
        }
        note.textContent =
          "Fichiers pour " + nameOf(k) + " · " + r.modules.join(" · ");
        if (!cfg[k] || engine() !== k) {
          note.textContent +=
            ". Sélectionne ce moteur dans Mods pour y ajouter le module.";
          return;
        }
        const add = document.createElement("button");
        add.className = "cta tiny";
        add.textContent = "Ajouter à " + nameOf(k) + " sans activer";
        content.append(add);
        add.onclick = async () => {
          if (
            !confirm(
              "Copier ce module désactivé dans les mods de " +
                nameOf(k) +
                " ? À l’activation, ce code tiers pourra s’exécuter avec les droits du jeu. Vérifie son origine avant de l’activer.",
            )
          )
            return;
          add.disabled = true;
          if (await api("catalog-stage", { archive: r.archive })) {
            await api("state");
            go("mods");
            toast("Mod ajouté et désactivé. Vérifie-le avant de l’activer.");
          } else add.disabled = false;
        };
      };
    }
  };
  box.append(open, content);
  return box;
}

$("#catalogFolder").onclick = () => api("catalog-open");
function publication(m, remove, k = null) {
  const d = document.createElement("div");
  d.className = "entry";
  d.innerHTML = `<div class="fit"><b class="break">${esc(m.body)}</b><div class="small break muted">${esc(m.extra.description || "")}</div><div class="small hot break">${esc(m.extra.url)}</div></div>`;
  d.classList.add("releaseEntry");
  d.append(releasePicker(m, k ? "mod" : "engine", k), linkButton(m));
  if (remove) {
    const b = document.createElement("button");
    b.className = "tiny";
    b.textContent = "Retirer";
    b.onclick = async () => {
      if (
        confirm("Retirer cette publication pour tout le monde ?") &&
        (await cloud("delete", { id: m.id }))
      ) {
        d.remove();
        enginesCatalog();
      }
    };
    d.append(b);
  }
  return d;
}
function publishForm(kind, channel, show) {
  const el = document.createElement("details");
  el.className = "note space";
  el.innerHTML = `<summary>${kind === "mod" ? "Publier un mod" : "Ajouter un moteur au catalogue"}</summary><form><label>Nom</label><input class="fill" required maxlength="60" name="title" placeholder="Nom et version"><label>Lien GitHub</label><input class="fill" required type="url" name="url" placeholder="https://github.com/auteur/projet/releases"><label>Description</label><textarea class="fill" maxlength="240" required name="description" rows="2" placeholder="Compatibilité, usage et instructions"></textarea><p>Partage uniquement des fichiers que tu peux diffuser. La fiche propose les ZIP vérifiables des versions stables GitHub. Aucun exécutable ne sera lancé automatiquement.</p><button class="cta fill">Publier pour tous</button></form>`;
  el.querySelector("form").onsubmit = async (e) => {
    e.preventDefault();
    const f = new FormData(e.target);
    const v = await cloud("post", {
      ...profileFields(),
      kind,
      channel,
      body: f.get("title").trim(),
      extra: {
        url: f.get("url").trim(),
        description: f.get("description").trim(),
      },
    });
    if (v) {
      toast("Publication disponible.");
      show();
    }
  };
  return el;
}
async function catalog(el, k = engine()) {
  el.innerHTML = `<div class="row between"><small class="hot">Créations de la communauté</small><div class="row"><button id="modV" class="chip ${k === "vodka" ? "active" : ""}">Vodka</button><button id="modL" class="chip ${k === "larp" ? "active" : ""}">LarpCity</button></div></div>
 <p>Découvre les mods pour ${nameOf(k)}. Vérifie le code, l’auteur et la version avant d’installer un mod tiers.</p>
 <input id="findMod" class="fill" placeholder="Rechercher un mod ou un auteur"><div id="modForm"></div><div id="communityMods" class="space">Chargement…</div>`;
  $("#modV").onclick = () => catalog(el, "vodka");
  $("#modL").onclick = () => catalog(el, "larp");
  $("#modForm").append(publishForm("mod", k, () => catalog(el, k)));
  const out = $("#communityMods"),
    search = $("#findMod");
  const res = await cloud("list", { kind: "mod", channel: k });
  if (!out.isConnected) return;
  if (!res) {
    out.textContent =
      "Catalogue indisponible. Tes mods installés restent accessibles.";
    return;
  }
  function show() {
    out.replaceChildren();
    for (const m of res.rows) {
      if (
        ![m.name, m.body, m.extra.description]
          .join(" ")
          .toLowerCase()
          .includes(search.value.trim().toLowerCase())
      )
        continue;
      const d = publication(m, !!session, k);
      d.querySelector(".fit").prepend(authorCard(m));
      out.append(d);
    }
    if (!out.children.length)
      out.innerHTML = `<p class="note">${search.value ? "Aucun résultat." : "Aucun mod publié pour " + nameOf(k) + ". Ajoute le premier via « Publier un mod »."}</p>`;
  }
  search.oninput = show;
  show();
}
async function adminPanel(el, tab = "summary") {
  if (!eligible) {
    closePane();
    return;
  }
  if (!session) {
    el.innerHTML = `<small class="hot">Connexion réservée</small><h2 class="space">Administration</h2><form id="login"><label>Mot de passe</label><input id="adminPw" class="fill" type="password" required autocomplete="off" maxlength="72"><button class="cta fill space">Se connecter</button></form><p class="small">Vérification sur le service VI Studio. La session expire après deux heures ou à la fermeture du logiciel.</p>`;
    $("#login").onsubmit = async (e) => {
      e.preventDefault();
      const password = $("#adminPw").value;
      $("#adminPw").value = "";
      const r = await cloud("login", { password });
      if (!r?.token) return;
      session = r.token;
      $("#adminBadge").hidden = false;
      if (pane === "admin") adminPanel(el);
    };
    return;
  }
  el.innerHTML = `<div class="row between adminNav"><div class="row"><button class="chip" data-a="summary">Accueil</button><button class="chip" data-a="journal">Activité</button><button class="chip" data-a="bans">Modération</button><button class="chip" data-a="engines">Moteurs</button></div><button id="logout" class="quiet tiny">Déconnexion</button></div><div id="adminBody" class="space">Chargement…</div>`;
  all("[data-a]").forEach((b) => {
    b.classList.toggle("active", b.dataset.a === tab);
    b.onclick = () => adminPanel(el, b.dataset.a);
  });
  $("#logout").onclick = async () => {
    await cloud("logout");
    session = "";
    $("#adminBadge").hidden = true;
    closePane();
    pollChat(true);
  };
  const t = $("#adminBody");
  if (tab === "engines") {
    const c = await cloud("list", { kind: "engine", channel: "all" });
    if (!c || !t.isConnected) return;
    t.innerHTML =
      "<p>Chaque moteur ajouté apparaît sur l’accueil avec ses archives ZIP publiées sur GitHub. L’intégration du lanceur et des scripts demande un adaptateur propre au moteur.</p>";
    t.append(
      publishForm("engine", "all", () => {
        enginesCatalog();
        adminPanel(el, tab);
      }),
    );
    for (const m of c.rows) t.append(publication(m, true));
    return;
  }
  const r = await cloud("summary");
  if (!t.isConnected) return;
  if (!r) {
    t.textContent = "Données indisponibles. Vérifie ta session.";
    return;
  }
  if (tab === "summary") {
    t.innerHTML = `<small class="hot">Installations participantes</small><div class="numbers">${[
      ["Profils distincts", r.total],
      ["Actifs sur 30 jours", r.active],
      ["Lancements", r.plays],
      ["Retraits assistés", r.removed],
    ]
      .map(([label, v]) => `<div class="note"><h1>${v}</h1>${label}</div>`)
      .join(
        "",
      )}</div><p>Les mesures sont facultatives. Un profil désigne une installation locale. Une suppression manuelle du dossier reste invisible.</p><div class="line"></div><h3>Lancements depuis VI Studio</h3><div class="row space"><span>Vodka · ${r.vodka}</span><span>LarpCity · ${r.larp}</span></div><p class="small">Le bouton Jouer et les lancements de session sont comptés. L’ouverture d’un lanceur seul est exclue.</p>`;
  } else if (tab === "journal") {
    t.innerHTML =
      `<small>35 derniers événements</small>` +
      r.logs
        .map(
          (l) =>
            `<div class="row entry between"><b>${{ open: "Ouverture", remove: "Désinstallation assistée", play: "Lancement" }[l.action]} ${l.engine ? nameOf(l.engine) : ""}</b><span>${new Date(l.at).toLocaleString("fr-FR")}</span></div>`,
        )
        .join("");
  } else {
    t.innerHTML = `<button id="manageChat" class="cta">Modérer le chat public →</button><p>Utilise les commandes sous chaque message. Le blocage s’applique à l’identité de l’installation, même si le pseudo change. Les conversations privées entre pairs ne sont pas collectées.</p><h3>Profils bannis · ${r.bans.length}</h3>`;
    $("#manageChat").onclick = () => {
      go("community");
      voiceView(false);
    };
    for (const m of r.bans) {
      let row = document.createElement("div");
      row.className = "entry";
      row.innerHTML = `<b class="fit break">${esc(m.name)}</b><span>${m.until_at ? new Date(m.until_at).toLocaleString("fr-FR") : "À vie"}</span><button class="quiet tiny">Lever le blocage</button>`;
      row.querySelector("button").onclick = async () => {
        if (await cloud("unban", { device: m.device })) adminPanel(el, tab);
      };
      t.append(row);
    }
  }
}
const prettyKeys = {
  series: "Console",
  console: "Console",
  frame_rate: "Images/s",
  vsync: "Synchro verticale",
  resolution: "Résolution",
  frame_generation: "Génération d’images",
  stream_budget: "Budget de streaming",
  upscaler: "Mise à l’échelle",
  upscaler_mode: "Mode de rendu",
  motion_blur: "Flou de mouvement",
  skipIntro: "Passer les cinématiques",
  streamBudget: "Budget de streaming",
  cardBudget: "Budget vidéo",
  keptMipsMb: "Textures conservées",
  dsInput: "Manette",
  dsTriggers: "Gâchettes",
  dsHaptics: "Vibrations",
  autoMinimize: "Réduction automatique",
  prepareMode: "Préparation des shaders",
  lazyPipelines: "Compilation différée",
  perfOverlay: "Indicateurs de performance",
  hidePipelineBanner: "Masquer la compilation",
  ultrawide: "Écran ultralarge",
  weatherFix: "Correction météo",
  rainFix: "Correction pluie",
  allowTearing: "Déchirement autorisé",
  subrenderWorkers: "Threads de rendu",
  mipBias: "Biais des textures",
  rt: "Ray tracing",
  dlssPreset: "Profil DLSS",
  dlssInt8: "Mode DLSS INT8",
  frame_generator: "Générateur",
  asyncCompute: "Calcul asynchrone",
};

function displayOption(k, v) {
  if (v === undefined) return "Non défini";
  if (v === null || v === "default" || v === "auto") return "Auto";
  if (typeof v === "boolean") return v ? "Oui" : "Non";
  if (k === "series" || k === "console")
    return ["x", "series-x"].includes(v) ? "Series X" : "Series S";
  if (["stream_budget", "streamBudget", "cardBudget", "keptMipsMb"].includes(k))
    return v + " Mo";
  if (k === "subrenderWorkers" && v === 0) return "Auto";
  const terms = {
    balanced: "Équilibré",
    quality: "Qualité",
    performance: "Performance",
    native: "Natif",
    off: "Désactivé",
    on: "Activé",
    fast: "Rapide",
    full: "Complète",
    hardware: "Matériel",
    dlss: "DLSS",
    fsr: "FSR",
    xess: "XeSS",
  };
  return Object.hasOwn(terms, v) ? terms[v] : v;
}
function settingsList(o, current = null) {
  return `<dl class="settingsList">${Object.entries(o)
    .map(([k, v]) => {
      const same = current && current[k] === v;
      const name = Object.hasOwn(prettyKeys, k)
        ? prettyKeys[k]
        : k.replaceAll("_", " ");
      return `<div class="${same ? "same" : ""}"><dt>${current ? `<label class="optLabel"><input type="checkbox" data-option="${esc(k)}" ${same ? "disabled" : "checked"}> ${esc(name)}</label>` : esc(name)}</dt><dd>${current && !same ? `<span class="muted">${esc(displayOption(k, current[k]))} → </span>` : ""}${esc(displayOption(k, v))}</dd></div>`;
    })
    .join("")}</dl>`;
}
async function renderPresets(el, k, r, saved, defaults) {
  const name = nameOf(k),
    docked = backToLaunch && S.dock;
  el.innerHTML = `<div class="row between"><small class="hot">${name} · Profil actif</small><button class="quiet tiny" id="reopen">${docked ? "Retour au lanceur" : "Ouvrir " + name}</button></div>
 <p>${docked ? "Le lanceur reste ouvert pendant la consultation. Pour appliquer un profil, VI Studio le relancera avec les nouveaux réglages." : "Compare les profils et applique uniquement les options affichées. Les réglages précédents sont sauvegardés."}</p>
 <details class="note"><summary>Mes réglages enregistrés · ${Object.keys(r.values).length} valeurs</summary>${settingsList(r.values)}</details>
 <div class="row space shareBar"><input id="presetTitle" maxlength="60" placeholder="Nom de mon profil"><button class="quiet tiny" id="personal">Enregistrer</button><button class="cta tiny" id="publish">Partager</button></div>
 <p class="small">Le partage publie les réglages enregistrés pour ${name}. Les chemins et identifiants restent sur ton PC.</p>
 <div class="row"><button data-filter="official" class="chip active">VI Studio</button><button data-filter="mine" class="chip">Mes profils</button><button data-filter="community" class="chip">Communauté</button></div>
 <p class="small">Valeur actuelle → valeur proposée. Décoche une option pour conserver ton réglage.</p><div id="presetCards" class="space"></div>`;
  const cards = $("#presetCards");
  $("#reopen").onclick = () =>
    docked ? closePane() : pickEngine(k, cfg[k], true);
  async function filter(category) {
    all("[data-filter]").forEach((b) =>
      b.classList.toggle("active", b.dataset.filter === category),
    );
    cards.dataset.mode = category;
    let list = category === "mine" ? saved : defaults;
    if (category === "community") {
      cards.textContent = "Recherche de profils…";
      const reply = await cloud("list", { kind: "preset", channel: k });
      if (!cards.isConnected || cards.dataset.mode !== category) return;
      if (!reply) {
        cards.textContent = "Profils indisponibles.";
        return;
      }
      list = reply.rows
        .map((m) => ({
          author: m.name,
          engine: k,
          title: m.body,
          settings: m.extra.settings,
          id: m.id,
        }))
        .filter(validPreset);
    }
    cards.replaceChildren();
    if (!list.length)
      cards.innerHTML =
        '<p class="note">Aucun profil pour ce moteur dans cette catégorie.</p>';
    list.forEach((o, i) => {
      const card = document.createElement("div");
      card.className = "optionCard";
      card.innerHTML = `<h3 class="break">${esc(o.title)}</h3><p class="small break">Par ${esc(o.author)}</p>${settingsList(o.settings, r.values)}
     <button class="cta fill" data-apply="${i}">${docked ? "Appliquer et relancer Vodka" : "Appliquer"}</button>`;
      const applyBtn = card.querySelector("[data-apply]");
      const selected = () =>
        Object.fromEntries(
          [...card.querySelectorAll("input[data-option]:checked")].map((x) => [
            x.dataset.option,
            o.settings[x.dataset.option],
          ]),
        );
      const updateCount = () => {
        const count = Object.keys(selected()).length;
        applyBtn.disabled = count === 0;
        applyBtn.textContent = count
          ? (docked ? "Appliquer et relancer Vodka" : "Appliquer") +
            " · " +
            count
          : card.querySelector("input[data-option]:enabled")
            ? "Sélectionne une option"
            : "Déjà appliqué";
      };
      card.onchange = updateCount;
      updateCount();
      applyBtn.onclick = async (e) => {
        e.currentTarget.disabled = true;
        const values = { ...o, settings: selected() };
        if (!(await api("validate-profile", { values }))) {
          updateCount();
          return;
        }
        if (!card.isConnected || pane !== "presets") return;
        if (engine() !== k) return toast("Le moteur a changé.");
        if (docked) {
          await api("undock");
          for (let i = 0; i < 45; i++) {
            await pause(200);
            await api("state");
            if (!S.game && !S.dock) break;
          }
          if (S.game || S.dock) {
            toast("Le lanceur est occupé. Aucun changement appliqué.");
            return filter(category);
          }
        }
        if (await api("apply", { values })) {
          toast("Profil appliqué à " + name);
          if (docked) {
            closePane();
            await api("native");
          } else presets(el);
        } else filter(category);
      };
      if (session && o.id) {
        const del = document.createElement("button");
        del.className = "tiny";
        del.textContent = "Retirer";
        del.onclick = async () => {
          if (
            confirm("Retirer le profil public ?") &&
            (await cloud("delete", { id: o.id }))
          )
            filter(category);
        };
        card.append(del);
      }
      cards.append(card);
    });
  }
  all("[data-filter]").forEach(
    (b) => (b.onclick = () => filter(b.dataset.filter)),
  );
  filter("official");
  for (const id of ["personal", "publish"])
    $("#" + id).onclick = async () => {
      const title =
        $("#presetTitle").value.trim() ||
        name + " · " + new Date().toLocaleDateString("fr-FR");
      const item = {
        title,
        engine: k,
        settings: r.values,
        author: cfg.nick || "Invité",
      };
      if (!validPreset(item))
        return toast("Enregistre tes options dans le lanceur.");
      if (id === "publish") {
        if (
          !(await cloud("post", {
            ...profileFields(),
            kind: "preset",
            channel: k,
            body: title,
            extra: { settings: r.values },
          }))
        )
          return;
        toast("Réglages publiés pour " + name);
      }
      await api("storage-log", { key: "preset-" + k, item });
      saved.unshift(item);
      filter(id === "personal" ? "mine" : "community");
    };
}

let deaf = false,
  audioCtx = null;
const levels = new Map(),
  gains = new Map();
async function listAudio() {
  const select = $("#deviceList");
  select.disabled = !!mic;
  try {
    let current = select.value;
    const devices = (await navigator.mediaDevices.enumerateDevices()).filter(
      (d) => d.kind === "audioinput" && d.deviceId && d.deviceId !== "default",
    );
    select.replaceChildren(new Option("Microphone par défaut", ""));
    devices.forEach((d, i) =>
      select.append(new Option(d.label || "Microphone " + (i + 1), d.deviceId)),
    );
    if (devices.some((d) => d.deviceId === current)) select.value = current;
  } catch {}
}
function monitor(id, stream) {
  try {
    unmeter(id);
    audioCtx ??= new AudioContext();
    audioCtx.resume().catch(() => {});
    const input = audioCtx.createMediaStreamSource(stream),
      meter = audioCtx.createAnalyser();
    meter.fftSize = 512;
    input.connect(meter);
    levels.set(id, { input, meter, buffer: new Uint8Array(512) });
  } catch {}
}
function unmeter(id) {
  levels.get(id)?.input.disconnect();
  levels.delete(id);
  gains.delete(id);
  if (!levels.size && audioCtx) {
    audioCtx.close().catch(() => {});
    audioCtx = null;
  }
}
function mixLevels() {
  for (const [id, p] of calls) {
    p.audio.volume = (Number($("#volume").value) / 100) * (gains.get(id) ?? 1);
    p.audio.muted = deaf;
  }
}
$("#deafen").onclick = () => {
  deaf = !deaf;
  mixLevels();
  $("#deafen").textContent = deaf ? "Rétablir l’écoute" : "Couper l’écoute";
};
let prevMix = "";
setInterval(() => {
  if (screen !== "community" || $("#voiceView").hidden || document.hidden)
    return;
  const ids = [...voices],
    hash = JSON.stringify(
      ids.map((id) => [id, members.get(id)?.name, !!calls.get(id), !!mic]),
    );
  if (hash !== prevMix) {
    prevMix = hash;
    $("#voiceCount").textContent = ids.length + " / 8";
    $("#mix").replaceChildren();
    ids.forEach((id) => {
      const row = document.createElement("div");
      row.className = "speaker";
      row.dataset.speaker = id;
      row.innerHTML = `<div class="row"><b class="fit break">${esc(members.get(id)?.name || "Invité")}${id === me ? " · toi" : ""}</b>${id === me ? "" : '<input type="range" min="0" max="100" aria-label="Volume individuel">'}</div><div class="signal"><i></i></div>`;
      const gain = row.querySelector("input");
      if (gain) {
        gain.value = 100 * (gains.get(id) ?? 1);
        gain.oninput = () => {
          gains.set(id, Number(gain.value) / 100);
          mixLevels();
        };
      }
      $("#mix").append(row);
    });
  }
  all("[data-speaker]").forEach((row) => {
    const level = levels.get(row.dataset.speaker);
    let power = 0;
    if (level) {
      level.meter.getByteTimeDomainData(level.buffer);
      power = Math.min(
        1,
        Math.sqrt(
          level.buffer.reduce((n, x) => n + (x - 128) ** 2, 0) /
            level.buffer.length,
        ) / 28,
      );
    }
    row.classList.toggle("speaking", power > 0.08);
    row.querySelector("i").style.width = Math.round(power * 100) + "%";
  });
}, 120);

let checkEngine = "vodka",
  checkRequest = 0;
function inspectEngine(k) {
  checkEngine = k;
  panel("diagnostic");
}
async function diagnostics(el) {
  const request = ++checkRequest,
    k = checkEngine,
    name = nameOf(k);
  el.innerHTML = '<p role="status">Vérification de l’installation…</p>';
  const d = await api("diagnostic", { engine: k });
  if (request !== checkRequest || pane !== "diagnostic") return;
  if (!d) {
    el.innerHTML =
      '<p>Cette installation est introuvable. Sélectionne à nouveau son dossier.</p><button class="cta fill" data-pane="' +
      k +
      '">Choisir le moteur</button>';
    return;
  }
  const row = (ok, title, body, path = "") =>
    `<div class="checkRow"><span aria-hidden="true" class="checkMark ${ok ? "ok" : "muted"}">${ok ? "✓" : "·"}</span><div class="fit"><b>${esc(title)}</b><div class="small break">${esc(body)}</div>${path ? `<div class="small muted break checkPath">${esc(path)}</div>` : ""}</div></div>`;
  el.innerHTML = `<div class="row between"><small class="hot">${esc(name)} · Sur ce PC</small><button class="quiet tiny" id="recheck">Actualiser</button></div>
  <h2 class="space">${d.game ? "Jeu détecté" : "Configuration à terminer"}</h2>
  ${row(d.game, "Dossier du jeu", d.game ? "Le fichier game_scarlett_master.exe est présent." : d.reason, d.configured)}
  ${row(d.slots > 0, "Sauvegardes", d.story, d.save)}
  ${d.custom ? '<p class="note small">Un script user.ps1 est présent. Il peut changer le dossier de données au lancement. Vérifie le chemin avant un import.</p>' : ""}
  ${row(d.menu, "Menyoo Online", d.menu ? (d.host ? "Mod et serveur dédié présents." : "Mod présent. Ajoute le serveur pour héberger.") : "Le mod est absent ou désactivé. Il reste facultatif pour le mode histoire.")}
  ${d.pending ? '<p class="note">Une demande de connexion est déjà en attente dans Menyoo.</p>' : ""}
  <details class="space"><summary>Emplacement du moteur</summary><p class="small break">${esc(d.path)}</p></details>
  <div class="row space checkActions"><button id="checkSave" class="quiet tiny">Gérer la progression</button><button id="checkMods" class="quiet tiny">Voir les mods</button></div>
  <button class="cta fill space" id="checkOpen">Ouvrir ${esc(name)} →</button>`;
  $("#recheck").onclick = () => diagnostics(el);
  $("#checkOpen").onclick = () => pickEngine(k, cfg[k], true);
  async function active() {
    if (engine() === k) return true;
    return !!(await api("select", { engine: k, path: cfg[k] }));
  }
  $("#checkSave").onclick = async () => {
    if (await active()) panel("saves");
  };
  $("#checkMods").onclick = async () => {
    if (await active()) go("mods");
  };
}
