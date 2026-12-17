/* VI Studio changelog and suggestions. Public GitHub API for releases, existing community
   gateway for proposals and votes. No added hosting or secret key in this app. */
let viNotesLoaded=false, viNotesTab="releases";
const viNotesLabel=(fr,en,es)=>viLanguage==="en"?en:viLanguage==="es"?es:fr;
async function viReadReleaseNotes(force=false){
  const root=document.querySelector("#releaseNotesList");
  if(!root || !root.isConnected)return;
  if(viNotesLoaded && !force)return;
  root.textContent=viNotesLabel("Chargement de l'historique GitHub…","Loading GitHub release history…","Cargando historial de GitHub…");
  try{
    const rows=[];
    for(let page=1;page<=5;page++){
      const r=await fetch("https://api.github.com/repos/psbtrade/VIStudio/releases?per_page=100&page="+page,{headers:{"Accept":"application/vnd.github+json"},cache:"no-cache"});
      if(!r.ok)throw Error("GitHub "+r.status);
      const slice=await r.json();
      if(!Array.isArray(slice))throw Error("Réponse GitHub incorrecte.");
      rows.push(...slice.filter(x=>!x.draft));
      if(slice.length<100)break;
    }
    viNotesLoaded=true;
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
      body.textContent=(release.body||viNotesLabel("Notes non renseignées pour cette version.","No notes were provided for this release.","No se incluyeron notas de esta versión.")).slice(0,6000);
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
  }catch(e){
    root.textContent=viNotesLabel("Historique indisponible hors ligne. Les versions restent consultables sur GitHub.","History unavailable offline. See releases on GitHub.","Historial no disponible sin conexión. Consulta las versiones en GitHub.");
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
async function viPinnedAdmin(root){
  const r=await cloud("pinned-download",{},true);
  root.innerHTML=`<small class="hot">Téléchargements communautaires</small><h3 class="space">Téléchargement épinglé</h3>
    <p>Épingle un téléchargement librement redistribuable pour tous les utilisateurs. Seules les références magnet sont enregistrées, aucun contenu protégé n'est hébergé par VI Studio.</p>
    <form id="pinnedForm">
      <label>Titre visible</label><input id="pinnedName" class="fill" maxlength="100" required value="${esc(r?.title||"")}" placeholder="Exemple : démo open source">
      <label>Lien magnet autorisé</label><input id="pinnedMagnet" class="fill" maxlength="600" value="${esc(r?.magnet||"")}" placeholder="magnet:?xt=urn:btih:...">
      <label class="choice"><input id="pinEnabled" type="checkbox" ${r?.enabled?"checked":""}> Afficher ce téléchargement à tous</label>
      <button class="cta fill space" type="submit">Enregistrer le téléchargement épinglé</button>
    </form>`;
  root.querySelector("#pinnedForm").onsubmit=async ev=>{
    ev.preventDefault();
    const title=root.querySelector("#pinnedName").value.trim();
    const magnet=root.querySelector("#pinnedMagnet").value.trim();
    const enabled=root.querySelector("#pinEnabled").checked;
    if(enabled && !/^magnet:\?xt=urn:btih:[a-zA-Z0-9]{32,40}/.test(magnet))
      return toast("Lien magnet incorrect.");
    const saved=await cloud("pinned-save",{title,magnet,enabled});
    if(saved?.ok)toast("Configuration épinglée et synchronisée.");
  };
}
