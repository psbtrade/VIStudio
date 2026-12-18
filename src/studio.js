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
const pendingStats=[];
let sendingStats=false, statsRetry=0;
function metric(body,channel="general"){
  if(body==="withdraw")pendingStats.length=0;
  else if(!cfg.metrics)return;
  if(pendingStats.length<100)pendingStats.push({body,channel});
  sendStats();
}
async function sendStats(){
  if(sendingStats||!installation)return;
  clearTimeout(statsRetry);
  sendingStats=true;
  try{
    while(pendingStats.length){
      const event=pendingStats[0];
      if(!cfg.metrics && event.body!=="withdraw"){pendingStats.shift();continue}
      const ack=await cloud("event",event,true);
      if(event!==pendingStats[0])continue;
      if(!ack?.ok){statsRetry=setTimeout(sendStats,30000);break}
      pendingStats.shift();
    }
  }finally{sendingStats=false}
}
async function downloadCounts(host){
  const count=host.querySelector("#zipCount");
  const detail=host.querySelector("#zipDetail");
  const sizes=new Map();
  try{
    for(let page=1;;page++){
      const res=await fetch("https://api.github.com/repos/psbtrade/VIStudio/releases?per_page=100&page="+page,{signal:AbortSignal.timeout(14000),referrerPolicy:"no-referrer",cache:"no-cache",credentials:"omit"});
      if(!res.ok)throw Error("GitHub HTTP "+res.status);
      const data=await res.json();
      if(!Array.isArray(data))throw Error("GitHub");
      for(const row of data){
        if(row.draft || row.prerelease)continue;
        const zip=row.assets?.find(a=>a.name==="VIStudio-Windows-x64.zip");
        if(zip && Number.isSafeInteger(zip.download_count))sizes.set(row.tag_name,zip.download_count);
      }
      if(data.length<100)break;
    }
    if(!sizes.size)throw Error("Aucun ZIP reconnu");
    count.textContent=[...sizes.values()].reduce((a,b)=>a+b,0).toLocaleString("fr-FR");
    detail.textContent=Array.from(sizes).slice(0,6).map(([v,n])=>v+" · "+n).join("   /   ");
  }catch(e){count.textContent="—";detail.textContent="Compteur GitHub indisponible · "+e.message}
}
function syncProfile() {
  nick = cfg.nick || "";
  $("#nick").value = nick;
  $("#forumNick").textContent = nick;
  face($("#forumFace"), nick, cfg.avatar);
}
window.addEventListener("online", () => {
  if (installation) {
    sendStats();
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
  viApplyLanguage(cfg.language || "fr");
  syncProfile();
  if (!cfg.welcome || !cfg.nick) panel("welcome");
  else viApplyLanguage(cfg.language || "fr");
  installation = await api("identity");
  if (cfg.welcome) metric("open");
  sendStats();
  checkAccess();
  enginesCatalog();
  if (cfg.welcome) viCheckReleaseFromHome();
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
  let chosenLanguage = VI_LOCALES[cfg.language] ? cfg.language : "fr";
  const chooseLanguage = () => {
    el.innerHTML = `<div class="introArt"><small>VI STUDIO · 01 / 03</small><h1>${viTranslatePhrase("Langue",chosenLanguage)} / Language / Idioma</h1></div>
      <p class="space">Choisis ta langue • Choose your language • Elige tu idioma</p>
      <div class="localeWelcome">
        <button class="localeChoice ${chosenLanguage === "fr" ? "selected" : ""}" data-first-language="fr"><span>🇫🇷</span><strong>Français</strong><small>France</small></button>
        <button class="localeChoice ${chosenLanguage === "en" ? "selected" : ""}" data-first-language="en"><span>🇬🇧</span><strong>English</strong><small>English</small></button>
        <button class="localeChoice ${chosenLanguage === "es" ? "selected" : ""}" data-first-language="es"><span>🇪🇸</span><strong>Español</strong><small>España</small></button>
      </div>
      <button id="localeContinue" class="cta fill space">Continuer / Continue / Continuar →</button>`;
    el.querySelectorAll("[data-first-language]").forEach(b=>b.onclick=()=>{
      chosenLanguage=b.dataset.firstLanguage;
      el.querySelectorAll("[data-first-language]").forEach(x=>x.classList.toggle("selected",x.dataset.firstLanguage===chosenLanguage));
    });
    el.querySelector("#localeContinue").onclick=()=>{
      viApplyLanguage(chosenLanguage);
      first();
    };
  };
  const first = () => {
    el.innerHTML = `<div class="introArt"><small>Bienvenue · 02 / 03</small><h1>Ton profil</h1></div>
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
      el.innerHTML = `<div class="introArt"><small>Bienvenue · 03 / 03</small><h1>Salut, ${esc(name)}</h1></div>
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
            language: chosenLanguage,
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
  chooseLanguage();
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
let viUpdateProbeStarted = false;
async function viCheckReleaseFromHome() {
  if(viUpdateProbeStarted || updateBusy || prepared || !cfg.welcome) return;
  viUpdateProbeStarted = true;
  updateBusy = true;
  try {
    let result = await api("update-check");
    for(let i=0;result?.busy && i<120;i++) {
      await pause(500);
      result = await api("update-status");
    }
    if(result && !result.busy && !result.error) {
      lastCheck = result;
      refreshHomeUpdate();
    }
  } finally { updateBusy = false; }
}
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
    refreshHomeUpdate();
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
  $("#talkSend").disabled = chatBusy || !res || res.blocked;
  attach.hidden=!session||!res?.admin;
  if(!session)clearAttachment();
  if (!res) return;
  mutedByAdmin = res.blocked;
  $("#talkText").disabled = mutedByAdmin;
  $("#talkText").placeholder = mutedByAdmin
    ? "Tu ne peux plus publier dans la communauté."
    : "Écris un message public…";
  const hash = JSON.stringify([
    roomId,
    !!session,
    res.rows.map((m) => [m.id, m.pinned,m.body,m.extra]),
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
    chatActions(m,card,roomId);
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
const chatBar=document.createElement("div");
chatBar.className="row flexwrap";
$("#talkForm").before(chatBar);
let chatBusy=false;
const emojiButton=document.createElement("button"),emojiRow=document.createElement("div");
emojiButton.className="quiet tiny";
emojiButton.textContent="😊 Emoji";
emojiRow.hidden=true;
emojiButton.onclick=()=>emojiRow.hidden=!emojiRow.hidden;
for(const emoji of "😀 😂 😅 🤩 🥳 😍 😭 😎 🤔 🙏 👀 👍 👎 👏 ❤️ 🔥 ✅ 🚀 🎮 🏁 🚗 💯".split(" ")){
  const b=document.createElement("button");
  b.className="tiny quiet";
  b.textContent=emoji;
  b.onclick=()=>{
    const input=$("#talkText");
    if(input.disabled||input.value.length+emoji.length-(input.selectionEnd-input.selectionStart)>400)return;
    input.setRangeText(emoji,input.selectionStart,input.selectionEnd,"end");
    input.focus();
  };
  emojiRow.append(b);
}
const attach=document.createElement("button"),chatFile=document.createElement("input"),fileLabel=document.createElement("button");
attach.textContent="📎 5 Mo max.";
attach.className=fileLabel.className="tiny quiet";
attach.hidden=fileLabel.hidden=true;
chatFile.type="file";
attach.onclick=()=>chatFile.click();
function clearAttachment(){
  chatFile.value="";
  fileLabel.hidden=true;
  $("#talkText").required=true;
}
fileLabel.onclick=clearAttachment;
chatFile.onchange=()=>{
  const f=chatFile.files[0];
  if(!f)return clearAttachment();
  if(!f.size||f.size>5242880){toast("Fichier vide ou supérieur à 5 Mo.");return clearAttachment();}
  $("#talkText").required=false;
  fileLabel.hidden=false;
  fileLabel.textContent=f.name+" ×";
};
chatBar.append(emojiButton,attach,fileLabel,emojiRow);
function chatActions(m,card,channel){
  if(m.extra?.edited)card.append(document.createTextNode(" · "+viModWord("modifié","edited","editado")));
  if(m.extra?.filename){
    const download=document.createElement("button");
    download.className="quiet tiny";
    download.textContent="↓ "+m.extra.filename+" · "+fileSize(m.extra.bytes);
    download.onclick=async()=>{
      download.disabled=true;
      try{
        const result=await cloud("chat-file",{id:m.id,channel});
        if(!result?.data)return toast("Fichier indisponible.");
        const bytes=Uint8Array.from(atob(result.data),c=>c.charCodeAt(0));
        if(bytes.length!==m.extra.bytes)return toast("Fichier incomplet.");
        const a=document.createElement("a");
        a.download=m.extra.filename;
        a.href=URL.createObjectURL(new Blob([bytes],{type:"application/octet-stream"}));
        document.body.append(a);a.click();a.remove();
        setTimeout(()=>URL.revokeObjectURL(a.href),60000);
      }finally{download.disabled=false;}
    };
    card.append(download);
  }
  if(!session||!m.mine)return;
  const edit=document.createElement("button");
  edit.className="quiet tiny";
  edit.textContent=viModWord("Modifier","Edit","Editar");
  edit.onclick=()=>{
    const input=document.createElement("textarea"),save=document.createElement("button"),cancel=document.createElement("button");
    input.value=m.body;input.maxLength=400;input.className="fill";
    save.textContent=viModWord("Enregistrer","Save","Guardar");
    cancel.textContent=viModWord("Annuler","Cancel","Cancelar");
    edit.hidden=true;
    card.append(input,save,cancel);input.focus();
    cancel.onclick=()=>{edit.hidden=false;input.remove();save.remove();cancel.remove();};
    save.onclick=async()=>{
      if(!input.value.trim())return;
      if(await cloud("chat-edit",{channel,id:m.id,body:input.value.trim()}))await pollChat(true);
    };
  };
  card.append(edit);
}
$("#talkForm").onsubmit=async e=>{
  e.preventDefault();
  const input=$("#talkText"),value=input.value.trim(),f=session&&chatFile.files[0],channel=roomId;
  if((!f&&!value)||mutedByAdmin||chatBusy)return;
  chatBusy=attach.disabled=fileLabel.disabled=$("#talkSend").disabled=true;
  try{
    const meta={};
    if(f){
      meta.upload=crypto.randomUUID();
      meta.filename=f.name.replace(/[^a-zA-Z0-9._ -]/g,"_").replace(/^[. -]+/,"_").slice(-110);
      if(!/\.[a-z0-9]{1,10}$/i.test(meta.filename))meta.filename+=".bin";
      meta.bytes=f.size;
      for(let offset=0;offset<f.size;offset+=30000){
        $("#talkSend").textContent=Math.floor(100*offset/f.size)+" %";
        const data=btoa(String.fromCharCode(...new Uint8Array(await f.slice(offset,offset+30000).arrayBuffer())));
        if(!await cloud("chat-part",{upload:meta.upload,part:offset/30000,data,channel}))return;
      }
    }
    if(await cloud("post",{...profileFields(),kind:"chat",channel,body:value||meta.filename,...meta})){
      if(input.value.trim()===value&&channel===roomId)input.value="";
      clearAttachment();emojiRow.hidden=true;
      await pollChat(true);
    }
  }finally{
    chatBusy=attach.disabled=fileLabel.disabled=false;
    $("#talkSend").disabled=mutedByAdmin;
    $("#talkSend").textContent=viModWord("Envoyer","Send","Enviar");
  }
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
      clearAttachment();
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
        if (!r.modules?.length && r.asset.name.toLowerCase().endsWith(".zip"))return zipPreview(content,r,m.body,k);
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
        const moduleName = r.modules.find(x => /\.(?:dll|asi)\.off$/i.test(x));
        const add = document.createElement("button");
        add.className = "quiet tiny";
        add.textContent = "Installer sans activer";
        const activate = document.createElement("button");
        activate.className = "cta tiny";
        activate.textContent = "Installer et activer";
        const controls = document.createElement("div");
        controls.className = "row flexwrap space";
        controls.append(add);
        if(moduleName)controls.append(activate);
        content.append(controls);
        async function doInstall(enable) {
          if (!confirm("Installer "+moduleName+" sur "+nameOf(k)+" ? Ce mod tiers pourra exécuter du code dans le jeu. Vérifie le développeur et effectue une sauvegarde au préalable.")) return;
          add.disabled=true;
          activate.disabled=true;
          const installed = await api("catalog-stage",{archive:r.archive});
          if(!installed){add.disabled=false;activate.disabled=false;return;}
          if(enable && moduleName){
            const toggled=await api("toggle",{name:moduleName});
            if(!toggled)toast("Le mod est installé mais reste désactivé : active-le depuis Mods installés.");
          }
          await api("state");
          go("mods");
          switchModSubTab("installed",true);
          toast("Mod installé sur "+nameOf(k)+". Vérifie son comportement en jeu.");
        }
        add.onclick=()=>doInstall(false);
        activate.onclick=()=>doInstall(true);
      };
    }
  };
  box.append(open, content);
  return box;
}

$("#catalogFolder").onclick = () => api("catalog-open");
const VI_DONATION_URL = "https://whop.com/checkout/plan_4jYD5B3JuUneZ";
async function donationPanel(el) {
  const t=viNotesLabel;
  el.innerHTML=`<div id="donationCard">
    <div class="giftCover"><small>VI STUDIO &nbsp; / &nbsp; COMMUNITY</small>
      <h2>${t("Soutenir le studio","Support the studio","Apoya al estudio")}</h2>
      <p>${t("Ton don contribue au développement de VI Studio. Toutes les fonctions restent gratuites.","Your gift helps develop VI Studio. All features stay free.","Tu donación ayuda a desarrollar VI Studio. Todas las funciones siguen siendo gratuitas.")}</p>
    </div>
    <div class="giftMain">
      <div class="row between"><b>${t("Choisis un montant","Choose an amount","Elige el importe")}</b><small class="hot">${t("Don unique","One-time gift","Donación única")}</small></div>
      <div class="donationChoices">${[1,5,15].map(n=>`<button data-donation-amount="${n}">${n} €</button>`).join("")}
      <label class="giftOther"><input id="donationAmount" type="number" min="1" max="500" step="0.01" value="5" inputmode="decimal" aria-label="${t("Montant libre","Other amount","Otro importe")}"><span>€</span></label></div>
      <div class="row between"><small class="muted">1 – 500 €</small><small id="donationTotal" class="hot"></small></div>
      <div class="donationProviders">
      <button id="supportWhop" disabled><span aria-hidden="true">▤</span><b>${t("Carte bancaire","Card","Tarjeta")}</b><small>Whop ↗</small></button>
      <button id="supportCrypto" disabled><span aria-hidden="true">₿</span><b>Crypto</b><small>NOWPayments ↗</small></button></div>
      <p id="donationStatus" role="status">${t("Confirme le montant sur la page du prestataire. Aucun abonnement.","Confirm the amount on the provider’s page. No subscription.","Confirma el importe en la página del proveedor. Sin suscripción.")}</p>
    </div></div>`;
  const input=$("#donationAmount"),status=$("#donationStatus");
  const buttons=all("#donationCard [data-donation-amount]");
  const providers=[$("#supportWhop"),$("#supportCrypto")];
  let ready=false,busy=false;
  function refresh(){
    const valid=input.value!=="" && input.validity.valid;
    buttons.forEach(b=>{
      const selected=Number(b.dataset.donationAmount)===Number(input.value);
      b.classList.toggle("active",selected);b.setAttribute("aria-pressed",String(selected));b.disabled=busy;
    });
    input.disabled=busy;
    el.querySelector("#donationTotal").textContent=valid ? new Intl.NumberFormat(viLanguage,{style:"currency",currency:"EUR"}).format(+input.value) : t("Montant invalide","Invalid amount","Importe inválido");
    providers.forEach(b=>b.disabled=busy || !ready || !valid);
  }
  buttons.forEach(b=>b.onclick=()=>{input.value=b.dataset.donationAmount;refresh()});
  input.oninput=refresh;
  input.onfocus=()=>input.select();
  refresh();
  const config=await cloud("support-config",{},true);
  if(!input.isConnected)return;
  ready=!!config && config.enabled!==false;
  refresh();
  if (!config || config.enabled === false) {
    providers.forEach(b => b.disabled = true);
    status.textContent = config?.enabled === false ? "Les dons sont actuellement désactivés." : "Service de paiement temporairement indisponible.";
    return;
  }
  for(const [provider,button] of [["whop",providers[0]],["crypto",providers[1]]]) {
    button.onclick = async () => {
      const amount = input.value.trim().replace(",", ".");
      if (!/^(?:[1-9][0-9]{0,2})(?:\.[0-9]{1,2})?$/.test(amount) || +amount < 1 || +amount > 500) {
        status.textContent = "Saisis un montant entre 1 € et 500 € (deux décimales maximum).";
        return;
      }
      busy=true;refresh();
      status.textContent = "Création du paiement sécurisé…";
      try {
        const result = await cloud("support-checkout", {provider, amount});
        if (!result?.url) throw Error("Le lien de paiement n'a pas pu être créé.");
        if(result.currency !== "eur" || Number(result.amount) !== Number(amount)) throw Error("Le prestataire n'a pas confirmé le montant.");
        const trusted = new URL(result.url);
        const hosts = provider === "whop" ? ["whop.com", "www.whop.com"] : ["nowpayments.io","www.nowpayments.io","payment.nowpayments.io"];
        if(trusted.protocol !== "https:" || !hosts.includes(trusted.hostname)) throw Error("Destination de paiement non autorisée.");
        const opened = await api("visit", {url: result.url});
        if(!opened) throw Error("Impossible d'ouvrir la page de paiement.");
        status.textContent = "Paiement préparé. Vérifie le montant et confirme sur la page du prestataire.";
      } catch(e) { status.textContent = e.message || "Paiement indisponible."; }
      finally { if(input.isConnected){busy=false;refresh();} }
    };
  }
}
function publication(m, remove, k = null) {
  const d = document.createElement("div");
  d.className = "entry";
  d.innerHTML = `<div class="fit"><b class="break">${esc(m.body)}</b><div class="small break muted">${esc(m.extra.description || "")}</div><div class="small hot break">${esc(m.extra.url)}</div></div>`;
  d.classList.add("releaseEntry");
  if(k && m.extra?.image && /^data:image\/webp;base64,[A-Za-z0-9+/=]{1,4500}$/.test(m.extra.image)) {
    const img = document.createElement("img");
    img.className = "communityModImage";
    img.src = m.extra.image;
    img.alt = "Aperçu de " + m.body;
    img.loading = "lazy";
    d.prepend(img);
  }
  if(k && m.extra?.video && /^https:\/\/(?:www\.)?(?:youtube\.com\/watch\?v=[\w-]{11}|youtu\.be\/[\w-]{11}|[\w.-]+\/[\w%/.-]+\.mp4(?:\?[\w=&%-]+)?)$/.test(m.extra.video)) {
    const video = document.createElement("a");
    video.className = "quiet tiny";
    video.textContent = "Voir la vidéo ↗";
    video.href = m.extra.video;
    video.target = "_blank";
    video.rel = "noopener noreferrer";
    d.append(video);
  }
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
  if(kind === "mod") {
    const form = el.querySelector("form");
    const add = document.createElement("div");
    add.innerHTML = `<label>Photo du mod (PNG, JPEG ou WebP, publication miniature)</label><input type="file" name="photo" accept="image/png,image/jpeg,image/webp" class="fill">
    <label>Vidéo de démonstration (YouTube ou fichier MP4 hébergé)</label><input type="url" name="video" class="fill" maxlength="400" placeholder="https://youtu.be/...">
    <p class="small">La photo choisie sur ton PC devient une miniature WebP publiée pour tous. Les vidéos doivent disposer d'une URL accessible : un fichier vidéo local n'est pas partageable à distance sans transfert.</p>`;
    form.querySelector("button.cta").before(add);
  }
  el.querySelector("form").onsubmit = async (e) => {
    e.preventDefault();
    const f = new FormData(e.target);
    let image = "";
    if (kind === "mod" && f.get("photo")?.size) {
      const photo = f.get("photo");
      if (photo.size > 8000000 || !/^image\/(png|jpeg|webp)$/.test(photo.type))
        return toast("Photo invalide (maximum 8 Mo, JPG, PNG ou WebP).");
      try {
        const bitmap = await createImageBitmap(photo);
        const ratio = Math.min(1, 200 / bitmap.width, 120 / bitmap.height);
        const canvas = document.createElement("canvas");
        canvas.width = Math.max(1, Math.round(bitmap.width * ratio));
        canvas.height = Math.max(1, Math.round(bitmap.height * ratio));
        canvas.getContext("2d").drawImage(bitmap, 0, 0, canvas.width, canvas.height);
        bitmap.close();
        for (const quality of [0.55,0.35,0.2,0.1]) {
          image = canvas.toDataURL("image/webp", quality);
          if(image.length <= 4200) break;
        }
        if (image.length > 4200) return toast("Image trop complexe pour une miniature. Utilise une photo plus simple.");
      } catch {
        return toast("Impossible de lire la photo sélectionnée.");
      }
    }
    const video = kind === "mod" ? String(f.get("video") || "").trim() : "";
    if(video && !/^https:\/\//.test(video)) return toast("Utilise un lien vidéo HTTPS.");
    const v = await cloud("post", {
      ...profileFields(),
      kind,
      channel,
      body: f.get("title").trim(),
      extra: {
        url: f.get("url").trim(),
        description: f.get("description").trim(),
        ...(kind === "mod" && image ? {image} : {}),
        ...(kind === "mod" && video ? {video} : {}),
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
  const localize = (fr,en,es) => viModWord(fr,en,es);
  el.innerHTML = `    <div class="viModHero"><div><small>${localize("PERSONNALISE TON EXPÉRIENCE","CUSTOMIZE YOUR EXPERIENCE","PERSONALIZA TU EXPERIENCIA")}</small><h2 class="space">${localize("Découvrir les mods","Discover mods","Descubrir mods")}</h2></div><div class="viModHeroCount"><strong>${VI_MOD_PICKS.length}</strong><span>${localize("mods sélectionnés","curated mods","mods seleccionados")}</span></div></div>
    <p>${localize("Projets indépendants : leurs versions et leur compatibilité sont indiquées séparément. N'installe pas un mod tiers sans vérifier sa provenance et sauvegarder tes réglages.","Independent projects: release and compatibility status is shown separately. Review the source and back up your settings before installing third-party mods.","Proyectos independientes: la versión y compatibilidad se muestran por separado. Comprueba la fuente y guarda tus ajustes antes de instalar mods de terceros.")}</p>
    <input id="findMod" class="fill" placeholder="${localize("Rechercher un mod ou une catégorie","Search mod or category","Buscar mod o categoría")}">
    <div class="viCuratedFilters row space">
      <button class="chip active" data-featured-filter="all">${localize("Tout découvrir","Explore all","Ver todo")}</button>
      <button class="chip" data-featured-filter="property">${localize("Immobilier","Properties","Propiedades")}</button>
      <button class="chip" data-featured-filter="experience">${localize("Expériences","Experiences","Experiencias")}</button>
      <button class="chip" data-featured-filter="custom">${localize("Personnalisation","Customization","Personalización")}</button><button class="chip" data-featured-filter="police">${localize("Police & missions","Police & missions","Policía y misiones")}</button><button class="chip" data-featured-filter="performance">${localize("Performance","Performance","Rendimiento")}</button><button class="chip viAdultFilter" data-featured-filter="adult">🔞 ${localize("18+","18+","18+")}</button>
    </div>
    <div class="viFeaturedHead row between"><h3>${localize("Sélection VI Studio","VI Studio picks","Selección VI Studio")}</h3><span class="viCuratedNote">${localize("Photos des auteurs chargées via GitHub lorsque disponibles · illustrations de remplacement","Author images loaded from GitHub when available · fallback artwork","Fotos de autores cargadas desde GitHub cuando están disponibles · imágenes de respaldo")}</span></div>
    <div id="viFeaturedModGrid" class="viCuratedGrid"></div>
    <div class="line space"></div>
    <h3>${localize("Publications de la communauté","Community submissions","Publicaciones de la comunidad")}</h3>
    <div id="modForm"></div><div id="communityMods" class="space">${localize("Chargement…","Loading…","Cargando…")}</div>`;
  $("#modForm").append(publishForm("mod", k, () => catalog(el, k)));
  const out = $("#communityMods"), search = $("#findMod");
  let kindFilter = "all";
  let adultAllowed = false;
  function redrawFeatured(){
    viFeaturedMods($("#viFeaturedModGrid"),k,search.value,kindFilter,adultAllowed);
  }
  el.querySelectorAll("[data-featured-filter]").forEach(b=>b.onclick=()=>{
    if(b.dataset.featuredFilter === "adult" && !adultAllowed) {
      const confirmed=window.confirm(localize("Cette section contient des mods réservés aux adultes. Confirmes-tu avoir au moins 18 ans ?","This section contains adults-only mods. Are you at least 18?","Esta sección contiene mods solo para adultos. ¿Tienes al menos 18 años?"));
      if(!confirmed) return;
      adultAllowed=true;
    }
    kindFilter=b.dataset.featuredFilter;
    el.querySelectorAll("[data-featured-filter]").forEach(x=>x.classList.toggle("active",x===b));
    redrawFeatured();
  });
  redrawFeatured();
  // Curated discoveries work even when the optional public community service is offline.
  const res = await cloud("list", { kind: "mod", channel: k }, true);
  if (!out.isConnected) return;
  if (!res?.rows) {
    out.textContent = localize("Publications communautaires momentanément indisponibles. La sélection de mods reste accessible.",
      "Community submissions are temporarily unavailable. Curated mods remain accessible.",
      "Las publicaciones comunitarias no están disponibles temporalmente. La selección de mods sigue accesible.");
    search.oninput=redrawFeatured;
    return;
  }
  function show() {
    redrawFeatured();
    out.replaceChildren();
    for (const m of res.rows) {
      if (![m.name,m.body,m.extra?.description].join(" ").toLowerCase().includes(search.value.trim().toLowerCase())) continue;
      const d = publication(m, !!session, k);
      d.querySelector(".fit").prepend(authorCard(m));
      out.append(d);
    }
    if (!out.children.length)
      out.innerHTML = `<p class="note">${search.value ? localize("Aucun résultat.","No results.","Sin resultados.") : localize("Aucune publication communautaire pour cet environnement.","No community submissions for this engine.","No hay publicaciones comunitarias para este motor.")}</p>`;
  }
  search.oninput=show;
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
  el.innerHTML = `<div class="row between adminNav"><div class="row"><button class="chip" data-a="summary">Accueil</button><button class="chip" data-a="journal">Activité</button><button class="chip" data-a="bans">Modération</button><button class="chip" data-a="engines">Moteurs</button><button class="chip" data-a="donations">Dons Whop</button><button class="chip" data-a="ideas">Propositions</button><button class="chip" data-a="pinned">Téléchargements</button></div><button id="logout" class="quiet tiny">Déconnexion</button></div><div id="adminBody" class="space">Chargement…</div>`;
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
  if (tab === "ideas") return viAdminIdeas(t);
  if (tab === "pinned") return viPinnedAdmin(t);
  if (tab === "donations") {
    const [config, keys] = await Promise.all([cloud("support-config"),cloud("support-keys-info")]);
    if (!config || !keys || !t.isConnected) return;
    t.innerHTML = `<small class="hot">Administration / Prestataires</small>
      <h3 class="space">Paiements Whop & NOWPayments</h3>
      <p>Les paiements à montant libre sont créés par la fonction sécurisée du projet Supabase existant. Les identifiants sont conservés dans le coffre chiffré du service et ne sont jamais renvoyés au logiciel.</p>
      <form id="supportSettings">
        <label class="choice"><input id="supportEnabled" type="checkbox" ${config.enabled !== false ? "checked" : ""}> Accepter les dons</label>
        <label>URL Whop de secours (lien fixe uniquement)</label>
        <input id="supportUrl" class="fill" type="url" required value="${esc(config.url || VI_DONATION_URL)}">
        <button class="cta fill space">Enregistrer les préférences</button>
      </form>
      <div class="line space"></div>
      <h3>Identifiants des prestataires</h3>
      <p class="small">Les clés existantes ne sont jamais affichées. Laisse un champ vide pour le conserver.</p>
      <form id="paymentCredentials" autocomplete="off">
        <label>Clé API Whop ${keys.whop_key ? "· configurée" : "· absente"}</label>
        <input class="fill" name="whop_key" type="password" maxlength="320" placeholder="Conserver la clé existante" autocomplete="new-password">
        <label>Identifiant de l'entreprise Whop ${keys.whop_account ? "· configuré" : "· absent"}</label>
        <input class="fill" name="whop_account" type="text" maxlength="320" placeholder="biz_…" autocomplete="off">
        <label>Clé API NOWPayments ${keys.crypto_key ? "· configurée" : "· absente"}</label>
        <input class="fill" name="crypto_key" type="password" maxlength="320" placeholder="Conserver la clé existante" autocomplete="new-password">
        <button class="cta fill space">Enregistrer les clés dans le coffre sécurisé</button>
      </form>
      <div id="paymentAdminStatus" role="status" class="small space"></div>`;
    t.querySelector("#supportSettings").onsubmit = async ev => {
      ev.preventDefault();
      const url = t.querySelector("#supportUrl").value.trim();
      const enabled = t.querySelector("#supportEnabled").checked;
      if (!/^https:\/\/whop\.com\/checkout\/plan_[A-Za-z0-9]+$/.test(url)) return toast("Lien de checkout Whop non valide.");
      const r = await cloud("support-save",{url,enabled});
      if(r?.ok) toast("Préférences des dons enregistrées.");
    };
    t.querySelector("#paymentCredentials").onsubmit = async ev => {
      ev.preventDefault();
      const form = ev.currentTarget;
      const fields = Object.fromEntries(new FormData(form));
      if(!Object.values(fields).some(v => String(v).trim())) return toast("Aucune clé à modifier.");
      const button = form.querySelector("button");
      button.disabled = true;
      const result = await cloud("support-keys-save",fields);
      button.disabled = false;
      t.querySelector("#paymentAdminStatus").textContent = result?.ok ? "Clés chiffrées et enregistrées. Les anciens identifiants non renseignés sont conservés." : "Impossible d'enregistrer les identifiants.";
      if(result?.ok) {form.reset(); const updated=await cloud("support-keys-info",{},true); if(updated) {keys.whop_key=updated.whop_key; keys.whop_account=updated.whop_account; keys.crypto_key=updated.crypto_key;}}
    };
    return;
  }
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
    t.innerHTML = `<div class="viLaunchCard"><div class="row between"><small class="hot">GITHUB / WINDOWS X64</small><button class="quiet tiny" id="adminReload">↻ Actualiser</button></div>
      <h2 id="zipCount">…</h2><b>ZIP téléchargés</b><p id="zipDetail" class="small break"></p><p class="small">Total des ZIP VIStudio-Windows-x64.zip, mises à jour et téléchargements répétés inclus.</p></div>
      <div class="space"></div><small class="hot">Installations participantes</small><div class="numbers">${[
      ["Profils distincts", r.total],
      ["Actifs sur 30 jours", r.active],
      ["Lancements", r.plays],
      ["Retraits assistés", r.removed],
    ]
      .map(([label, v]) => `<div class="note"><h1>${v}</h1>${label}</div>`)
      .join(
        "",
      )}</div><p>Les mesures sont facultatives. Un profil désigne une installation locale. Une suppression manuelle du dossier reste invisible.</p><div class="line"></div><h3>Lancements depuis VI Studio</h3><div class="row space"><span>Vodka · ${r.vodka}</span><span>LarpCity · ${r.larp}</span></div><p class="small">Le bouton Jouer et les lancements de session sont comptés. L’ouverture d’un lanceur seul est exclue.</p>`;
    $("#adminReload").onclick=()=>adminPanel(el,"summary");
    downloadCounts(t);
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
      ids.map((id) => [
        id,
        members.get(id)?.name,
        members.get(id)?.avatar,
        !!calls.get(id),
        !!mic,
      ]),
    );
  if (hash !== prevMix) {
    prevMix = hash;
    $("#voiceCount").textContent = ids.length + " / 8";
    $("#mix").replaceChildren();
    ids.forEach((id) => {
      const row = document.createElement("div");
      row.className = "speaker";
      row.dataset.speaker = id;
      row.innerHTML = `<div class="row"><span class="portrait voiceAvatar"></span><b class="fit break">${esc(members.get(id)?.name || "Invité")}${id === me ? " · toi" : ""}</b>${id === me ? "" : '<input type="range" min="0" max="100" aria-label="Volume individuel">'}</div><div class="signal"><i></i></div>`;
      face(
        row.querySelector(".voiceAvatar"),
        members.get(id)?.name,
        members.get(id)?.avatar,
      );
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

// Extension manager · all third-party downloads go through Rust verification.
let extensionBusy = false,
  lastEmoteEngine = "",
  rpServers = [];
async function extensionRequest(action, data = {}) {
  if (extensionBusy) {
    toast("Une opération est déjà en cours.");
    return null;
  }
  extensionBusy = true;
  try {
    let v = await api(action, data);
    while (v?.busy) {
      await pause(500);
      v = await api("ext-status");
    }
    return v;
  } finally {
    extensionBusy = false;
  }
}
async function loadLarpLog() {
  if (!$("#larpLog")) return;
  const r = await api("larp-status");
  if (!r || !$("#larpLog")) return;
  $("#larpLog").textContent =
    r.log || "Le script n’a pas encore écrit de journal.";
  $("#larpExit").textContent = r.active
    ? "Script officiel en cours…"
    : r.exit === null
      ? "Aucun lancement en cours."
      : "Script terminé · code " +
        r.exit +
        (r.exit !== 0
          ? " · vérifie le journal."
          : " · vérifie si le jeu s’est ouvert.");
}
const hotkeys = [
  ..."ABCDEFGHIJKLMNOPQRSTUVWXYZ",
  ...Array.from({ length: 12 }, (_, i) => "F" + (i + 1)),
  ..."0123456789",
  ..."TAB CAPS LSHIFT RSHIFT LCTRL RCTRL LALT RALT MMB MOUSE4 MOUSE5 NUM0 NUM1 NUM2 NUM3 NUM4 NUM5 NUM6 NUM7 NUM8 NUM9 GRAVE MINUS EQUALS LBRACKET RBRACKET SEMICOLON APOSTROPHE COMMA PERIOD SLASH BACKSLASH HOME END DELETE PAGEUP PAGEDOWN".split(
    " ",
  ),
];
for (const id of ["#emoteWheel", "#emoteSync"])
  $(id).replaceChildren(...hotkeys.map((k) => new Option(k, k)));
const padKeys =
  "DPAD_LEFT DPAD_RIGHT DPAD_UP DPAD_DOWN LB RB LT RT LS RS BACK TOUCHPAD X Y B A".split(
    " ",
  );
$("#emotePad").replaceChildren(...padKeys.map((k) => new Option(k, k)));
async function refreshEmotes() {
  const k = engine();
  lastEmoteEngine = k;
  const r = await api("ext-info", { engine: k });
  if (!r || k !== engine()) return;
  $("#emoteStatus").textContent = r.emotes.installed
    ? "Installé"
    : "Non installé";
  $("#emoteWheel").value = hotkeys.includes(r.emotes.wheel)
    ? r.emotes.wheel
    : "B";
  $("#emoteSync").value = hotkeys.includes(r.emotes.sync) ? r.emotes.sync : "Y";
  $("#emotePad").value = padKeys.includes(r.emotes.pad)
    ? r.emotes.pad
    : "DPAD_LEFT";
  $("#emoteInstall").disabled = r.emotes.installed || !cfg[k] || extensionBusy;
  $("#emoteSave").disabled = !r.emotes.installed;
  $("#emoteRemove").hidden = !r.emotes.installed;
  $("#emoteRemove").disabled = !r.emotes.installed || !!S.game;
}
$("#emoteInstall").onclick = async () => {
  if (
    !confirm(
      "Installer VI-Emotes v1.2 et, si nécessaire, VISE v0.6.2 depuis leurs publications GitHub officielles ? Téléchargement d’environ 550 Mo. Le code tiers sera chargé au prochain lancement du jeu. Les fichiers existants ne sont pas écrasés.",
    )
  )
    return;
  const k = engine();
  $("#emoteInstall").disabled = true;
  $("#emoteInfo").textContent =
    "Téléchargement, vérification SHA-256 et installation…";
  const r = await extensionRequest("ext-emotes-install", { engine: k });
  $("#emoteInfo").textContent =
    r?.message || "Installation non terminée. Consulte le message d’erreur.";
  await refreshEmotes();
};
$("#emoteRemove").onclick = async () => {
  if(!confirm("Désinstaller VI-Emotes pour "+nameOf(engine())+" ? Les scripts et la configuration seront sauvegardés. VISE sera conservé."))return;
  $("#emoteRemove").disabled=true;
  const r=await api("ext-emotes-remove",{engine:engine()});
  if(r?.ok)toast("VI-Emotes désinstallé. Sauvegarde : "+r.backup);
  await refreshEmotes();
};
$("#emoteSave").onclick = async () => {
  if (
    await api("ext-emote-keys", {
      engine: engine(),
      wheel: $("#emoteWheel").value,
      sync: $("#emoteSync").value,
      pad: $("#emotePad").value,
    })
  )
    toast("Touches enregistrées pour " + nameOf(engine()) + ".");
};
async function refreshExtras() {
  const r = await api("ext-info", { engine: engine() });
  if (!r) return;
  const box = $("#localEngines");
  const tools=$("#modTools");
  tools.replaceChildren();
  tools.hidden=!r.custom.some(e=>e.modTool);
  box.hidden = !r.custom.some(e=>!e.modTool);
  box.replaceChildren();
  r.custom.forEach((e) => {
    const card = document.createElement("div");
    card.className = "card tile";
    card.innerHTML =
      '<div class="row between"><span class="mark">＋</span><span class="pill">Personnel</span></div><div><h2>' +
      esc(e.name) +
      '</h2><small class="muted">Lanceur Windows</small></div><button class="quiet">Ouvrir le lanceur →</button>';
    card.querySelector("button").onclick = async () => {
      if(!confirm("Ouvrir ce programme tiers ?\n"+e.path))return;
      const r = await api("ext-custom-open", { id: e.id });
      if (r) {
        await api("state");
        if (!r.embedded) toast(r.message || "Lanceur ouvert séparément.");
      }
    };
    (e.modTool?tools:box).append(card);
  });
  $("#rpInstall").disabled = r.rp;
  $("#rpInstall").textContent = r.rp ? "✓ VI:MP installé" : "Installer VI:MP";
  $("#rpOpen").disabled = !r.rp;
}
function zipSource(item,k){
  panel("modImport");
  $("#paneTitle").textContent=item.title;
  const el=$("#pane");
  el.innerHTML=`<div class="row between"><b>${esc(nameOf(k))}</b><button class="quiet" id="zipAuthor">Site de l’auteur ↗</button></div>
    <p>Colle le lien HTTPS du fichier ZIP ou son chemin Windows (clic droit → Copier en tant que chemin). Si le site demande une connexion, télécharge le ZIP chez l’auteur.</p>
    <input class="fill" id="zipLink" placeholder="https://…/mod.zip"><input class="fill space" id="zipHash" placeholder="SHA-256 de l’auteur (facultatif)">
    <button class="cta fill space" id="zipRead">Examiner le ZIP · 500 Mo max.</button><div class="space" id="zipResult"></div>`;
  $("#zipAuthor").onclick=()=>viModSafeOpen(item.url);
  const out=$("#zipResult"),read=$("#zipRead");
  if(item.url.startsWith("https://git.gtahub.st/")){
    const assets=document.createElement("div");
    el.prepend(assets);
    assets.textContent="GTA HUB · Recherche des téléchargements…";
    catalogRequest("catalog-hub",{url:item.url}).then(list=>{
      if(!assets.isConnected)return;
      assets.textContent=list?.assets?.length?"GTA HUB · "+list.tag:"Utilise le ZIP de l’auteur.";
      for(const asset of list?.assets||[]){
        const b=document.createElement("button");
        b.className="quiet fill space";
        b.textContent="↓ "+asset.name+" · "+fileSize(asset.size);
        assets.append(b);
        b.onclick=async()=>{
          if(asset.name==="Homestead.exe"){
            if(!confirm("Ajouter le configurateur officiel Homestead aux outils de mods ?\nSHA-256 "+asset.sha))return;
            const r=await catalogRequest("catalog-homestead",{url:asset.url});
            if(r?.candidates?.length && await api("ext-register",{path:r.candidates[0],name:"Homestead",modTool:true})){
              await refreshExtras();toast("Homestead ajouté dans Mods installés.");
            }
            return;
          }
          $("#zipLink").value=asset.url;$("#zipHash").value=asset.sha||"";
          read.click();
        };
      }
    });
  }
  read.onclick=async()=>{
    read.disabled=true;
    out.textContent="Lecture du ZIP…";
    try{
      const data=await catalogRequest("catalog-import",{kind:"mod",engine:k,url:$("#zipLink").value.trim(),sha:$("#zipHash").value.trim()});
      if(!data){out.textContent="Vérifie le lien ou le chemin du fichier.";return;}
      if(out.isConnected)await zipPreview(out,data,item.title,k);
    }finally{read.disabled=false;}
  };
}
async function zipPreview(out,data,name,k){
  const mod=data.kind==="mod",archive=data.archive;
  out.innerHTML=`<small class="break">SHA-256 · ${esc(data.asset.sha)}</small><button class="quiet tiny space">Ouvrir le dossier du ZIP</button><p>Extraction…</p>`;
  out.querySelector("button").onclick=()=>api("catalog-open",{archive});
  const pack=await catalogRequest("catalog-unpack",{archive});
  if(!out.isConnected)return;
  out.querySelector("p").textContent=pack?"Vérifie la source et les instructions de l’auteur avant d’installer du code tiers.":"Extraction impossible.";
  if(!pack)return;
  const folder=document.createElement("button");
  folder.className="quiet tiny";folder.textContent=viModWord("Dossier extrait","Extracted folder","Carpeta extraída");
  folder.onclick=()=>api("catalog-tool-folder",{folder:pack.folder});
  out.append(folder);
  if(pack.setup||name==="Hot-CofVIe"){
    const note=document.createElement("p");
    note.textContent=name==="Hot-CofVIe"?"Python 3.12+, outils de compilation et VISE requis. Consulte la procédure de l’auteur pour setup.cmd dans le dossier extrait.":"Cet installateur demande une configuration. Suis la procédure de l’auteur dans le dossier extrait.";
    out.append(note);return;
  }
  if(pack.candidates.length){
    const tools=document.createElement("section");
    tools.className="note space";
    tools.innerHTML=`<b>Lanceur Windows</b><select class="fill space"></select><p class="small">Choisis le lanceur ou le configurateur, jamais un programme d’installation.</p><button class="quiet fill">${mod?viModWord("Ajouter aux outils de mods","Add to mod tools","Añadir a herramientas"):viModWord("Ajouter à mes moteurs","Add to engines","Añadir a motores")}</button>`;
    const sel=tools.querySelector("select"),add=tools.querySelector("button");
    sel.add(new Option("Sélectionner un exécutable…",""));
    for(const path of pack.candidates)sel.add(new Option(path.slice(pack.folder.length+1),path));
    add.onclick=async()=>{
      if(!sel.value)return toast("Sélectionne le lanceur.");
      if(await api("ext-register",{path:sel.value,name:name.slice(0,60),modTool:mod})){
        add.disabled=true;
        await refreshExtras();
        if(!mod)closePane();
        toast(mod?"Configurateur ajouté dans Mods installés.":"Moteur ajouté.");
      }
    };
    out.append(tools);
  }
  if(!mod || !pack.files?.length)return;
  const dest=document.createElement("section");
  dest.innerHTML=`<h3 class="space">Installer sur ${esc(nameOf(k))}</h3>
    <select class="fill"><option value="mods">Dossier mods</option><option value="root">Racine du moteur (structure fournie par l’auteur)</option></select>
    <label class="choice"><input type="checkbox"> Retirer le premier dossier commun</label>
    <pre class="viPlan"></pre><button class="cta fill">Installer les fichiers affichés</button>`;
  out.append(dest);
  const strip=dest.querySelector("input"),location=dest.querySelector("select"),install=dest.querySelector("button");
  const files=pack.files.map(f=>f.replaceAll("\\","/"));
  strip.disabled=!files.every(f=>f.includes("/")&&f.split("/")[0]===files[0].split("/")[0]);
  dest.onchange=()=>dest.querySelector("pre").textContent=files.map(f=>(location.value==="mods"?"mods/":"")+(strip.checked?f.slice(f.indexOf("/")+1):f)).join("\n");
  if(files.some(f=>/^mods\//i.test(f)))location.value="root";
  dest.onchange();
  install.onclick=async()=>{
    if(!cfg[k]||engine()!==k||S.game||S.installing)return toast("Ferme le jeu et sélectionne "+nameOf(k));
    if(!confirm("Installer ces fichiers sur "+nameOf(k)+" ? Les modules peuvent exécuter du code au prochain lancement."))return;
    install.disabled=true;
    const r=await api("catalog-mod-install",{archive,location:location.value,strip:strip.checked});
    install.disabled=!!r?.ok;
    if(r?.ok){install.textContent="✓ Fichiers installés";await api("state");}
  };
}
$("#addEngine").onclick = () => {
  panel("addEngine");
  $("#paneTitle").textContent = "Ajouter un moteur";
  $("#pane").innerHTML = `<label>Nom du moteur</label><input id="customName" class="fill" maxlength="60" placeholder="Mon moteur">
    <select id="customType" class="fill space"><option value="github">GitHub · Versions stables</option><option value="zip">ZIP · HTTPS ou chemin Windows</option></select>
    <input id="customUrl" class="fill space" placeholder="https://github.com/auteur/projet">
    <input id="customHash" class="fill space" hidden placeholder="SHA-256 de l’auteur (facultatif)">
    <button class="cta fill space" id="customSearch">Rechercher les versions</button><div id="customResult" class="space"></div>`;
  $("#customType").onchange=()=>{
    const direct=$("#customType").value==="zip";
    $("#customHash").hidden=!direct;
    $("#customSearch").textContent=direct?"Examiner le ZIP · 500 Mo max.":"Rechercher les versions";
    $("#customUrl").placeholder=direct?"https://…/launcher.zip":"https://github.com/auteur/projet";
    $("#customResult").replaceChildren();
  };
  $("#customUrl").oninput=()=>{
    const source=$("#customUrl").value.trim();
    if(/^(?:https:\/\/(?!github\.com\/)[^/]+\/|"?[a-z]:[\\/])/i.test(source)&&$("#customType").value!=="zip"){
      $("#customType").value="zip";
      $("#customType").onchange();
    }
  };
  $("#customSearch").onclick = async () => {
    const name = $("#customName").value.trim(),
      url = $("#customUrl").value.trim(),
      out = $("#customResult");
    if (!name || !url) return toast("Renseigne le nom et la source.");
    if($("#customType").value==="zip"){
      out.textContent="Lecture du ZIP…";
      const d=await catalogRequest("catalog-import",{kind:"engine",url,sha:$("#customHash").value.trim()});
      if(!d)return out.textContent="ZIP indisponible.";
      if(out.isConnected)await zipPreview(out,d,name);
      return;
    }
    out.textContent = "Recherche de la version stable…";
    const r = await catalogRequest("catalog-list", { url });
    if (!out.isConnected) return;
    out.replaceChildren();
    if (!r?.assets?.length) {
      out.textContent = "Aucun ZIP vérifiable (500 Mo maximum) disponible.";
      return;
    }
    r.assets.forEach((a, index) => {
      const row = document.createElement("div");
      row.className = "row entry";
      row.innerHTML =
        '<span class="fit break">' +
        esc(a.name) +
        '<br><small class="muted">' +
        fileSize(a.size) +
        '</small></span><button class="quiet tiny">Installer</button>';
      out.append(row);
      row.querySelector("button").onclick = async () => {
        if (
          !confirm(
            "Télécharger et extraire " +
              a.name +
              " ? Vérifie l’auteur. Aucun exécutable ne sera ouvert sans ton choix.",
          )
        )
          return;
        out.textContent = "Téléchargement et vérification…";
        const d = await catalogRequest("catalog-get", {
          url,
          index,
          kind: "engine",
          engine: engine(),
        });
        if (!d) return;
        await zipPreview(out,d,name);
      };
    });
  };
};
function rpRows() {
  const box = $("#rpRows");
  box.replaceChildren();
  const query = $("#rpSearch").value.toLowerCase();
  const rows = rpServers.filter(
    (r) => r.name.toLowerCase().includes(query) || r.address.includes(query),
  );
  if (!rows.length) {
    box.textContent = "Aucun serveur correspondant dans la liste reçue.";
    return;
  }
  rows.forEach((s) => {
    const row = document.createElement("div");
    row.className = "rpRow entry";
    row.innerHTML =
      '<div class="rpIcon">RP</div><div class="fit"><b>' +
      esc(s.name) +
      '</b><div class="small muted">' +
      esc(s.address) +
      " · " +
      s.players +
      " / " +
      s.max +
      " joueurs · " +
      esc(s.version || "version inconnue") +
      (s.verified ? " · Vérifié" : "") +
      (s.locked ? " · Privé" : "") +
      '</div></div><button class="cta tiny">Rejoindre</button>';
    row.querySelector("button").onclick = async () => {
      if (s.version && s.version !== "0.3.3") {
        if (
          confirm(
            "Ce serveur demande VI:MP " +
              s.version +
              ". Ouvrir sa fiche dans le lanceur officiel pour choisir la version compatible ?",
          )
        ) {
          const r = await api("ext-rp-select", { address: s.address });
          if (r) await api("state");
        }
        return;
      }
      if (
        !confirm(
          "Rejoindre " +
            s.name +
            " avec " +
            nameOf($("#rpEngine").value) +
            " ? Utilise VI:MP uniquement pour cette session.",
        )
      )
        return;
      const password = s.locked ? prompt("Mot de passe du serveur", "") : null;
      if (s.locked && password === null) return;
      if (
        await api("ext-rp-join", {
          engine: $("#rpEngine").value,
          address: s.address,
          password: password || "",
        })
      ) {
        toast("Connexion demandée à VI:MP.");
        await api("state");
      }
    };
    box.append(row);
  });
}
async function refreshRp() {
  await refreshExtras();
  if (extensionBusy) return;
  $("#rpRows").textContent = "Lecture de la liste publique officielle…";
  const r = await extensionRequest("ext-rp-list");
  if (r) {
    rpServers = r.servers;
    rpRows();
  } else {
    $("#rpRows").textContent =
      "Liste officielle indisponible. Réessaie ou ouvre VI:MP.";
  }
}
$("#rpRefresh").onclick = refreshRp;
$("#rpSearch").oninput = rpRows;
$("#rpSite").onclick = () => api("visit", { url: "https://vimp.app/" });
$("#rpOpen").onclick = async () => {
  const r = await api("ext-rp-open");
  if (r) {
    await api("state");
    if (!r.embedded) toast(r.message || "VI:MP ouvert séparément.");
  }
};
$("#rpInstall").onclick = async () => {
  if (
    !confirm(
      "Installer le client et le serveur VI:MP v0.3.3 officiels ? Aucun jeu fourni. Le ZIP sera contrôlé par SHA-256.",
    )
  )
    return;
  $("#rpInstall").disabled = true;
  $("#rpState").textContent = "Téléchargement et installation…";
  const r = await extensionRequest("ext-rp-install");
  $("#rpState").textContent = r?.message || "Installation non terminée.";
  await refreshExtras();
};
const rooms = [
  ["general", "Général"],
  ["racing", "Courses"],
  ["mods", "Mods"],
  ["custom", "Sur invitation"],
];
for (const [id, label] of rooms) {
  const b = document.createElement("button");
  b.className = "voiceChannel quiet";
  b.dataset.roomId = id;
  b.textContent = "◖))  " + label;
  b.onclick = () => {
    if ($("#room").disabled)
      return toast("Quitte le salon actuel pour en changer.");
    $("#room").value = id;
    $("#room").onchange();
    if (id !== "custom") $("#connect").click();
  };
  $("#voiceChannels").append(b);
}
$("#voiceReturn").onclick = () => {
  go("community");
  voiceView(true);
};
$("#voiceDockMute").onclick = () => $("#mute").click();
$("#voiceDockDeaf").onclick = () => $("#deafen").click();
$("#voiceDockLeave").onclick = () => $("#mic").click();
setInterval(() => {
  const connected = !!mic;
  $("#voiceDock").hidden = !connected;
  $("#voiceDockTitle").textContent = $("#roomTitle").textContent;
  $("#voiceDockStatus").textContent = $("#ptt").checked
    ? "PTT dans VI Studio"
    : mic?.getAudioTracks()[0]?.enabled
      ? "Micro actif · même en jeu"
      : "Micro coupé";
  $("#voiceDockMute").disabled = $("#ptt").checked;
  $("#voiceDockMute").textContent = mic?.getAudioTracks()[0]?.enabled
    ? "Couper micro"
    : "Activer micro";
  $("#voiceDockDeaf").textContent = deaf ? "Rétablir écoute" : "Couper écoute";
  all("[data-room-id]").forEach((b) =>
    b.classList.toggle("active", b.dataset.roomId === $("#room").value),
  );
}, 350);
