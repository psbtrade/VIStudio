/* VI Studio changelog and suggestions. Public GitHub API for releases, existing community
   gateway for proposals and votes. No added hosting or secret key in this app. */
let viNotesLoaded=false, viNotesTab="releases";
const viNotesLabel=(fr,en,es)=>viLanguage==="en"?en:viLanguage==="es"?es:fr;
const bundledNotes="/*HISTORY_BASE64*/";
let viHistory=bundledNotes.startsWith("/")?[]:JSON.parse(atob(bundledNotes));
let notesBusy=false;
async function viReadReleaseNotes(force=false){
  const root=$("#releaseNotesList"), status=$("#historyStatus");
  if(!root || notesBusy || (viNotesLoaded && !force))return;
  notesBusy=true;
  const t=viNotesLabel;
  $("#refreshNotes").disabled=true;
  if(!root.children.length && viHistory.length)renderNotes(viHistory);
  status.textContent=t("Synchronisation GitHub…","Syncing GitHub…","Sincronizando GitHub…");
  try{
    const rows=[];
    for(let page=1;;page++){
      const r=await fetch("https://api.github.com/repos/psbtrade/VIStudio/releases?per_page=100&page="+page,{signal:AbortSignal.timeout(15000),cache:"no-cache",credentials:"omit",referrerPolicy:"no-referrer"});
      if(!r.ok)throw Error("GitHub HTTP "+r.status);
      const slice=await r.json();
      if(!Array.isArray(slice))throw Error("GitHub JSON");
      rows.push(...slice.filter(x=>!x.draft));
      if(slice.length<100)break;
    }
    viHistory=Array.from(new Map(rows.map(x=>[x.tag_name,x])).values());
    renderNotes(viHistory);
    viNotesLoaded=true;
    status.textContent=viHistory.length+t(" versions sur GitHub"," GitHub releases"," versiones en GitHub");
  }catch(e){
    status.textContent=(viHistory.length?t("Archive locale","Local archive","Archivo local")+" · "+viHistory.length+" · ":"")+t("Échec de synchronisation","Sync failed","Error de sincronización")+" · "+e.message;
    const link=document.createElement("button");
    link.className="quiet tiny";link.textContent="GitHub ↗";
    link.onclick=()=>api("visit",{url:"https://github.com/psbtrade/VIStudio/releases"});
    status.append(" ",link);
  }finally{notesBusy=false;$("#refreshNotes").disabled=false;}
  function renderNotes(rows){
    root.replaceChildren();
    if(!rows.length){
      root.textContent=viNotesLabel("Aucune release publiée.","No published releases.","No hay versiones publicadas.");
      return;
    }
    for(const release of rows){
      const card=document.createElement("article");
      card.className="viNoteItem";
      const title=document.createElement("h3");
      title.textContent=release.name||release.tag_name;
      const date=document.createElement("small");
      date.className="hot";
      date.textContent=new Date(release.published_at||release.created_at).toLocaleDateString(viLanguage==="en"?"en-US":viLanguage==="es"?"es-ES":"fr-FR");
      const body=document.createElement("div");
      body.className="viNoteBody";
      body.dataset.noI18n="";
      body.textContent=(release.body?.trim()||release.name||viNotesLabel("Notes non renseignées pour cette version.","No notes were provided for this release.","No se incluyeron notas de esta versión."));
      const actions=document.createElement("div");
      actions.className="row space";
      const gh=document.createElement("button");
      gh.className="quiet tiny";
      gh.textContent=viNotesLabel("Voir la release GitHub ↗","View GitHub release ↗","Ver versión en GitHub ↗");
      gh.onclick=()=>api("visit",{url:release.html_url});
      actions.append(gh);
      card.append(date,title,body,actions);
      root.append(card);
    }
  }
}
function viIdeaCard(item,admin=false){
  const card=document.createElement("article");
  card.className="viIdeaItem";
  const info=document.createElement("small");
  info.className="hot";
  info.textContent=(item.author_name||"VI Studio")+" · "+new Date(item.created_at).toLocaleDateString(viLanguage==="en"?"en-US":"fr-FR")+" · "+item.state;
  const title=document.createElement("h3");
  title.textContent=item.title;
  const desc=document.createElement("p");
  desc.textContent=item.description;
  const votes=document.createElement("div");
  votes.className="viIdeaVotes";
  for(const [choice,sign,num] of [["yes",viNotesLabel("✓ Oui, on veut !","✓ Yes, please!","✓ ¡Sí, lo queremos!"),item.yes],["no",viNotesLabel("✕ Non, pas besoin","✕ No, thanks","✕ No hace falta"),item.no]]){
    const button=document.createElement("button");
    button.className="quiet"+(item.my_vote===(choice==="yes"?1:-1)?" selected":"");
    button.textContent=sign+" ("+Number(num||0)+")";
    button.onclick=async()=>{
      button.disabled=true;
      const r=await cloud("idea-vote",{id:item.id,choice});
      if(r?.ok) viLoadIdeas(admin);
      else button.disabled=false;
    };
    votes.append(button);
  }
  card.append(info,title,desc,votes);
  if(admin){
    const row=document.createElement("div");row.className="row";
    const select=document.createElement("select");
    for(const [v,n] of [["open","Visible"],["planned","Prévue"],["done","Réalisée"],["hidden","Masquée"]]){
      const option=document.createElement("option");option.value=v;option.textContent=n;
      option.selected=item.state===v;select.append(option);
    }
    const save=document.createElement("button");save.className="cta tiny";save.textContent="Enregistrer l'état";
    save.onclick=async()=>{save.disabled=true;const r=await cloud("idea-state",{id:item.id,state:select.value});
      if(r?.ok)viLoadIdeas(true);else save.disabled=false;};
    row.append(select,save);card.append(row);
  }
  return card;
}
async function viLoadIdeas(admin=false){
  const node=document.querySelector(admin?"#adminIdeas":"#ideaList");
  if(!node || !node.isConnected)return;
  node.textContent=viNotesLabel("Chargement des propositions…","Loading proposals…","Cargando propuestas…");
  const r=await cloud(admin?"idea-admin":"idea-list",{},true);
  if(!node.isConnected)return;
  if(!r?.rows){
    node.textContent=viNotesLabel("Propositions indisponibles. Vérifie ta connexion.","Suggestions unavailable. Check your connection.","Propuestas no disponibles. Comprueba tu conexión.");
    return;
  }
  node.replaceChildren();
  if(!r.rows.length){
    node.textContent=viNotesLabel("Aucune proposition pour l'instant.","No suggestions yet.","Todavía no hay propuestas.");
    return;
  }
  for(const item of r.rows)node.append(viIdeaCard(item,admin));
}
function viImprovementsOpen(){
  document.querySelectorAll("[data-note-tab]").forEach(b=>b.onclick=()=>viNoteTab(b.dataset.noteTab));
  document.querySelector("#refreshNotes").onclick=()=>viNotesTab==="ideas"?viLoadIdeas():viReadReleaseNotes(true);
  const form=document.querySelector("#ideaSubmit");
  form.onsubmit=async ev=>{
    ev.preventDefault();
    const title=document.querySelector("#ideaTitle").value.trim();
    const description=document.querySelector("#ideaDesc").value.trim();
    if(title.length<8 || description.length<15)return toast(viNotesLabel("Décris ton idée plus précisément.","Please add more detail.","Añade más detalles."));
    const button=form.querySelector("button");
    button.disabled=true;
    const r=await cloud("idea-new",{name:(cfg.nick||nick||"Joueur").slice(0,24),title,description});
    button.disabled=false;
    if(r?.ok){form.reset();viLoadIdeas();toast(viNotesLabel("Proposition publiée.","Suggestion submitted.","Propuesta publicada."));}
  };
  viNoteTab(viNotesTab);
}
function viNoteTab(t){
  viNotesTab=t==="ideas"?"ideas":"releases";
  document.querySelector("#releaseNotesView").hidden=viNotesTab!=="releases";
  document.querySelector("#communityIdeasView").hidden=viNotesTab!=="ideas";
  document.querySelectorAll("[data-note-tab]").forEach(b=>b.classList.toggle("active",b.dataset.noteTab===viNotesTab));
  if(viNotesTab==="releases")viReadReleaseNotes();
  else viLoadIdeas();
}
async function viAdminIdeas(root){
  root.innerHTML='<small class="hot">Propositions communautaires</small><h3 class="space">Idées & votes</h3><p>Modère les propositions, marque celles qui sont prévues ou réalisées. Les votes sont liés à chaque installation.</p><div id="adminIdeas"></div>';
  await viLoadIdeas(true);
}

async function viRenderPinnedLegal(){
  const target=document.querySelector("#pinnedLegalTorrents");
  if(!target)return;
  const r=await cloud("pinned-download",{},true);
  if(!target.isConnected)return;
  target.replaceChildren();
  if(!r?.enabled || typeof r.magnet!=="string" || !/^magnet:\?xt=urn:btih:[a-zA-Z0-9]{32,40}/.test(r.magnet))return;
  const container=document.createElement("div");container.className="viPinnedLegal";
  const label=document.createElement("small");label.className="hot";
  label.textContent=viNotesLabel("📌 Téléchargement épinglé","📌 Pinned download","📌 Descarga fijada");
  const title=document.createElement("h3");title.textContent=r.title||"";
  const description=document.createElement("p");description.className="small";
  description.textContent=viNotesLabel("Fichier partagé par la communauté. Télécharge uniquement ce que tu es autorisé à utiliser et redistribuer.","Community-shared torrent. Download only files you have rights to use or share.","Torrent compartido por la comunidad. Descarga solo archivos que puedas usar y compartir legalmente.");
  const button=document.createElement("button");button.className="cta";button.textContent=viNotesLabel("Télécharger dans VI Studio","Download in VI Studio","Descargar en VI Studio");
  button.onclick=()=>{
    document.querySelector("#clearTorrent").click();
    document.querySelector("#magnet").value=r.magnet;
    document.querySelector("#addTorrent").click();
  };
  container.append(label,title,description,button);target.append(container);
}
// Hash the exact bencoded info slice. No file contents or tracker tokens leave this PC.
async function viPublicMagnet(file){
  if(!file || file.size>6291456 || !/\.torrent$/i.test(file.name))throw Error("Fichier .torrent attendu (6 Mo maximum).");
  const b=new Uint8Array(await file.arrayBuffer()), decode=new TextDecoder();
  let i=0,info=null,privateFlag=false,v1=false,entries=0;
  function expect(ok){if(!ok)throw Error("Torrent v1 public non reconnu.")}
  function string(){
    const a=i;
    while(b[i]>=48&&b[i]<=57)i++;
    expect(i>a&&i-a<9&&b[i]===58);
    const n=Number(decode.decode(b.subarray(a,i++))),s=i;
    i+=n;expect(i<=b.length);return b.subarray(s,i);
  }
  function parse(depth,inside=false){
    expect(depth<=48 && ++entries<250000);
    const tag=b[i];
    if(tag===100||tag===108){
      i++;
      while(b[i]!==101){
        expect(i<b.length);
        const key=tag===100?decode.decode(string().subarray(0,32)):"";
        const start=i,rootInfo=depth===0&&key==="info";
        if(rootInfo)expect(!info&&b[i]===100);
        parse(depth+1,rootInfo);
        if(rootInfo)info=b.slice(start,i);
        if(inside&&key==="private"&&decode.decode(b.subarray(start,i))!=="i0e")privateFlag=true;
        if(inside&&key==="pieces"&&b[start]>=48&&b[start]<=57)v1=true;
      }
      i++;
    }else if(tag===105){
      const end=b.indexOf(101,++i);
      expect(end>i&&end-i<24&&/^-?\d+$/.test(decode.decode(b.subarray(i,end))));
      i=end+1;
    }else string();
  }
  parse(0);
  expect(info&&v1&&i===b.length&&!privateFlag);
  const bytes=new Uint8Array(await crypto.subtle.digest("SHA-1",info));
  return "magnet:?xt=urn:btih:"+Array.from(bytes,x=>x.toString(16).padStart(2,"0")).join("");
}
async function viPinnedAdmin(root){
  const r=await cloud("pinned-download",{},true);
  root.innerHTML=`<small class="hot">Téléchargements communautaires</small><h3 class="space">Téléchargement épinglé</h3>
    <p>Épingle un téléchargement librement redistribuable pour tous les utilisateurs. Seules les références magnet sont enregistrées, aucun contenu protégé n'est hébergé par VI Studio.</p>
    <form id="pinnedForm">
      <label>Titre visible</label><input id="pinnedName" class="fill" maxlength="100" required value="${esc(r?.title||"")}" placeholder="Exemple : démo open source">
      <label>Torrent public redistribuable · optionnel</label><input id="publicSeed" type="file" accept=".torrent" class="fill">
      <p class="small">Seule l’empreinte publique est partagée. Une source disponible et la découverte DHT sont nécessaires.</p>
      <label>Lien magnet autorisé</label><input id="pinnedMagnet" class="fill" maxlength="600" value="${esc(r?.magnet||"")}" placeholder="magnet:?xt=urn:btih:...">
      <label class="choice"><input id="pinEnabled" type="checkbox" ${r?.enabled?"checked":""}> Afficher ce téléchargement à tous</label>
      <button class="cta fill space" type="submit">Enregistrer le téléchargement épinglé</button>
    </form>`;
  root.querySelector("#publicSeed").onchange=async e=>{
    const f=e.target.files[0];if(!f)return;
    const field=root.querySelector("#pinnedMagnet");
    field.value="";
    try{
      field.value=await viPublicMagnet(f);
      root.querySelector("#pinnedName").value=f.name.replace(/\.torrent$/i,"").slice(0,100);
    }catch(error){toast(error.message)}
  };
  root.querySelector("#pinnedForm").onsubmit=async ev=>{
    ev.preventDefault();
    const title=root.querySelector("#pinnedName").value.trim();
    const magnet=root.querySelector("#pinnedMagnet").value.trim();
    const enabled=root.querySelector("#pinEnabled").checked;
    if(enabled && !/^magnet:\?xt=urn:btih:[a-zA-Z0-9]{32,40}/.test(magnet))
      return toast("Lien magnet incorrect.");
    const saved=await cloud("pinned-save",{title,magnet,enabled});
    if(saved?.ok){
      const verify=await cloud("pinned-download",{},true);
      if(!verify||!!verify.enabled!==enabled||(enabled && verify.magnet!==magnet))return toast("Publication non confirmée. Actualise le panneau.");
      toast(enabled?"Épinglage public confirmé.":"Épinglage désactivé.");
      viRenderPinnedLegal();
    }
  };
}

$("#pinLocal").onclick=async()=>{
  if(files.length!==1)return toast(viNotesLabel("Sélectionne un seul .torrent.","Select one .torrent.","Elige un .torrent."));
  const file=files[0];
  if(await api("pin-local",{name:file.name,data:await b64(file)}))viLocalPin();
};
async function viLocalPin(){
  const target=$("#localPin"), pin=await api("read-local-pin");
  target.replaceChildren();
  if(!pin?.data)return;
  const box=document.createElement("div");
  box.className="viPinnedLegal space";
  box.innerHTML='<small class="hot"></small><h3 class="break" data-no-i18n></h3><button class="cta"></button> <button class="quiet tiny"></button>';
  box.firstChild.textContent=viNotesLabel("ÉPINGLÉ · CE PC","PINNED · THIS PC","FIJADO · ESTE PC");
  box.children[1].textContent=pin.name;
  const get=box.children[2], remove=box.children[3];
  get.textContent=viNotesLabel("Télécharger","Download","Descargar");
  get.onclick=async()=>{
    get.disabled=true;
    try{
      if(!onlineQ && !(await portable()))return;
      if(await api("qb-add",{data:pin.data,dest:$("#qdest").value.trim()}))setTimeout(refreshQ,1200);
    }finally{get.disabled=false;}
  };
  remove.textContent=viNotesLabel("Détacher","Unpin","Desfijar");
  remove.onclick=async()=>{if(await api("pin-local",{remove:true}))box.remove()};
  target.append(box);
}
function viBetaPanel(el){
  const t=viNotesLabel;
  const box=document.createElement("div");
  box.className="note space";
  box.innerHTML=`<small class="hot">VI STUDIO ENGINE · BÊTA 1</small><p class="small break" id="progress"></p>`;
  if(S.beta){
    const installed=document.createElement("p");
    installed.textContent=t("Dossier bêta sélectionné · Vodka 0.7.7","Beta folder selected · Vodka 0.7.7","Carpeta beta seleccionada · Vodka 0.7.7");
    box.append(installed);
  }else{
    const panel=document.createElement("details");
    panel.innerHTML=`<summary>${t("Installer le moteur bêta","Install beta engine","Instalar motor beta")}</summary><p>${t("Nouvelle copie sur le Bureau avec les sources GPL. Configure ensuite le jeu dans Vodka. Installe tes mods séparément. Les performances restent à mesurer.","New desktop copy with GPL sources. Configure the game in Vodka, then install mods separately. Performance is unmeasured.","Copia nueva en el escritorio con fuentes GPL. Configura el juego en Vodka e instala los mods aparte. Rendimiento sin medir.")}</p><input class="fill" maxlength="48" value="VI Studio Beta" aria-label="Dossier"><button class="cta fill space">${t("Installer sur le Bureau","Install on desktop","Instalar en el escritorio")}</button>`;
    const b=panel.querySelector("button");
    b.disabled=!!S.installing || !!S.game;
    b.onclick=async()=>{
      b.disabled=true;
      const r=await api("install",{engine:"vodka",gpu:"vi-beta",name:panel.querySelector("input").value.trim()});
      b.disabled=!!r?.installing;
    };
    box.append(panel);
  }
  el.prepend(box);
}
async function viLauncher(el){
  const t=viNotesLabel;
  el.replaceChildren();
  if(!S.installed[0] || !S.playable?.[0]){
    el.innerHTML='<p>'+t("Installe Vodka et configure le dossier du jeu pour commencer.","Install Vodka and configure the game directory first.","Instala Vodka y configura la carpeta del juego.")+'</p><button class="cta fill" data-pane="vodka">Vodka →</button>';
    viBetaPanel(el);return;
  }
  if(engine()!=="vodka" && !(await api("select",{engine:"vodka",path:cfg.vodka})))return;
  const r=await api("profiles");
  if(pane!=="viStudio" || !r || r.engine!=="vodka")return;
  const v=r.values;
  el.innerHTML=`<div class="viLaunchCard"><small class="hot viBeta">BÊTA</small>
    <h2>${t("Profil de jeu","Game profile","Perfil del juego")}</h2>
    <div class="row viModes"><button class="chip">${t("Léger","Light","Ligero")}</button><button class="chip">${t("Équilibre","Balanced","Equilibrado")}</button><button class="chip">${t("Qualité","Quality","Calidad")}</button></div></div>
    <div class="viOptions"><label>${t("Résolution","Resolution","Resolución")}<select id="viRes" class="fill"></select></label>
    <label>CPU · ${t("Threads de compilation en jeu","In-game pipeline workers","Hilos de compilación en juego")}<select id="viCpu" class="fill"><option value="0">Auto</option><option>2</option><option>4</option></select></label></div>
    <label class="choice"><input type="checkbox" id="viAdaptive" ${S.beta?"checked":"disabled"}> ${t("Compilation adaptative · nécessite le moteur VI Studio Bêta","Adaptive compilation · requires VI Studio Beta engine","Compilación adaptativa · requiere el motor VI Studio Beta")}</label>
    <label class="choice"><input type="checkbox" id="viLean"> ${t("Limiter la rétention RAM / VRAM","Limit RAM / VRAM retention","Limitar retención RAM / VRAM")}</label>
    <label class="choice"><input type="checkbox" id="viLazy"> ${t("Compilation à la demande · saccades possibles","On-demand compilation · possible stutter","Compilación bajo demanda · posibles tirones")}</label>
    <label class="choice"><input type="checkbox" id="viMeter"> ${t("Afficher les performances","Show performance","Mostrar rendimiento")}</label>
    <p class="small">${t("Résolution, compilation et compteur partagés avec Vodka. Les limites CPU et mémoire ne concernent que ce lancement. Les gains dépendent du PC.","Resolution, compilation and counter are shared with Vodka. CPU and memory hints apply to this run only. Results vary by PC.","Resolución, compilación y contador compartidos con Vodka. Los ajustes de CPU y memoria solo se aplican a esta sesión. El resultado depende del PC.")}</p>
    <button id="viRun" class="playNow fill">▶ ${t("Appliquer et jouer","Apply and play","Aplicar y jugar")}</button><button data-pane="vodka" class="quiet fill space">Vodka ↗</button>`;
  viBetaPanel(el);
  const resolution=$("#viRes"), cpu=$("#viCpu"), lean=$("#viLean"), lazy=$("#viLazy"), meter=$("#viMeter"), run=$("#viRun");
  for(const x of new Set([v.resolution||"default","default","1280x720","1920x1080","2560x1440","3840x2160"]))resolution.add(new Option(x==="default"?"Auto":x,x));
  lazy.checked=!!v.lazyPipelines;meter.checked=!!v.perfOverlay;
  const modes=el.querySelectorAll(".viModes button");
  modes.forEach((b,i)=>b.onclick=()=>{
    modes.forEach(x=>x.classList.toggle("active",x===b));
    resolution.value=["1280x720","1920x1080","2560x1440"][i];
    cpu.value=["2","4","0"][i];lazy.checked=lean.checked=i===0;
  });
  el.onchange=()=>modes.forEach(x=>x.classList.remove("active"));
  run.onclick=async()=>{
    if(engine()!=="vodka"||S.game||S.installing)return toast(t("Vérifie le moteur et ferme le jeu.","Check the engine and close the game.","Comprueba el motor y cierra el juego."));
    run.disabled=true;
    try{
      const settings={resolution:resolution.value,lazyPipelines:lazy.checked,perfOverlay:meter.checked};
      if(!await api("apply",{values:{engine:"vodka",settings}}))return;
      if(await api("play",{engine:"vodka",studio:true,adaptive:$("#viAdaptive").checked,workers:Number(cpu.value),lean:lean.checked}))closePane();
    }finally{run.disabled=false;}
  };
}
