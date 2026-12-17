/* Curated discoveries for the VI Studio mod browser.
 * These are external projects, not bundled executable files.
 * A project being listed is NOT a compatibility guarantee.
 * Background artwork is VI Studio promotional art, NOT screenshots of each mod.
 * Add new sources only after verifying a stable public source page.
 */
const VI_MOD_PICKS = Object.freeze([
  {
    id:"homestead", title:"Homestead", category:"property",
    label:["Immobilier & décoration","Property & furnishings","Propiedades y decoración"],
    description:[
      "Achète des maisons du monde existant, personnalise les pièces et le mobilier, gère garages, places de parking et animaux. Projet récent : installation et compatibilité à valider.",
      "Buy homes in the existing game world, furnish rooms, manage garages, parking spots and pets. New project: installation and compatibility need testing.",
      "Compra casas del mundo existente, decora habitaciones y muebles y gestiona garajes, aparcamientos y mascotas. Falta validar la instalación y la compatibilidad."
    ],
    url:"https://git.gtahub.st/seven/homestead",
    gallery:"https://gta6-mods.fr/en/homestead-buy-and-customise-properties/",
    source:"GTA HUB · seven", engines:["larp"],
    compatibility:["LarpCity annoncé · non testé","LarpCity claimed · untested","LarpCity declarado · sin probar"],
    install:"review", art:1, featured:true
  },
  {
    id:"home-sweet-home", title:"Home Sweet Home", category:"property",
    label:["Résidence & intérieur","Safehouse & interior","Casa e interior"],
    description:[
      "Restaure entièrement la maison de Key Lento : façade, toit, clôture, escaliers, pièces et meubles. Fonctionnement annoncé en mode histoire sur builds compatibles.",
      "Restores the Key Lento home, including walls, roof, fence, stairs, rooms and furniture. Advertised for compatible story-mode builds.",
      "Restaura la casa de Key Lento: fachada, techo, valla, escaleras, habitaciones y muebles. Anunciado para versiones compatibles del modo historia."
    ],
    url:"https://github.com/sjackp/Home-Sweet-Home",
    gallery:"https://gta6-mods.fr/en/home-sweet-home/",
    source:"sjackp · GitHub", engines:["larp","vodka"],
    compatibility:["Port PC annoncé · version à vérifier","PC port claimed · verify version","Puerto PC declarado · verificar versión"],
    install:"check", art:2
  },
  {
    id:"dispatch-life", title:"Dispatch Life", category:"experience",
    label:["Métiers & quotidien","Jobs & everyday life","Trabajos y vida diaria"],
    description:[
      "Achète des véhicules dans une concession, utilise ton garage et effectue des activités de livraison ou des petits métiers en mode histoire.",
      "Buy dealership vehicles, use your garage, and try delivery activities and small jobs in story mode.",
      "Compra vehículos en un concesionario, utiliza el garaje y realiza repartos y pequeños trabajos en modo historia."
    ],
    url:"https://gta6-mods.fr/en/dispatch-life/",
    gallery:"https://gta6-mods.fr/en/dispatch-life/",
    source:"GTA6 Mods · Dispatch Life",engines:["larp"],
    compatibility:["Larp annoncé · non testé","Larp claimed · untested","Larp declarado · sin probar"],
    install:"review",art:3
  },
  {
    id:"bbc-mods", title:"BBC Mods", category:"experience",
    label:["Radio, musique & confort","Radio, music & quality of life","Radio, música y comodidad"],
    description:[
      "Menus de réglages directement dans le jeu, extensions de gameplay, intégration radio Spotify et fonctionnalités audio pour les ports compatibles.",
      "In-game settings menus, gameplay extensions, Spotify radio and audio features for compatible PC ports.",
      "Menús de ajustes dentro del juego, extensiones de jugabilidad, radio Spotify y funciones de audio en puertos compatibles."
    ],
    url:"https://github.com/fxceless/bbc-mods",
    gallery:"https://github.com/fxceless/bbc-mods",
    source:"fxceless · GitHub",engines:["vodka","larp"],
    compatibility:["Vodka & LarpCity annoncés","Vodka & LarpCity claimed","Vodka y LarpCity declarados"],
    install:"check",art:0
  },
  {
    id:"chiev-vi", title:"Chiev VI", category:"custom",
    label:["Véhicules, tenues & personnage","Vehicles, outfits & character","Vehículos, ropa y personaje"],
    description:[
      "Menu de personnalisation avec création de véhicules, vêtements, armes, téléportation et gestion du personnage. À utiliser séparément des autres menus qui se chevauchent.",
      "Trainer with vehicle spawning, outfits, weapons, teleportation and character controls. Keep conflicting mod menus disabled.",
      "Menú con vehículos, ropa, armas, teletransporte y opciones del personaje. Desactiva los menús incompatibles."
    ],
    url:"https://github.com/Lechefdev/chiev-vi",
    gallery:"https://gta6-mods.fr/chiev-vi-story-mode-mod-menu-trainer/",
    source:"Lechefdev · GitHub",engines:["vodka","larp"],
    compatibility:["Vodka & LarpCity Neo annoncés","Vodka & LarpCity Neo claimed","Vodka y LarpCity Neo declarados"],
    install:"check",art:3
  },
  {
    id:"open-interiors", title:"Open All Interiors", category:"property",
    label:["Bâtiments & exploration","Buildings & exploration","Edificios y exploración"],
    description:[
      "Projet permettant d'accéder à davantage d'intérieurs du monde ouvert. Vérifie la liste exacte des bâtiments et ta version avant tout essai.",
      "Project aimed at opening more interiors around the world. Check the exact building list and game version before testing.",
      "Proyecto para acceder a más interiores del mundo. Comprueba los edificios disponibles y la versión antes de probarlo."
    ],
    url:"https://gta6-mods.fr/open-all-interiors/",
    gallery:"https://gta6-mods.fr/open-all-interiors/",
    source:"GTA6 Mods",engines:["vodka","larp"],
    compatibility:["Compatibilité non confirmée","Compatibility not confirmed","Compatibilidad sin confirmar"],
    install:"review",art:0
  },
  {
    id:"vi-emotes", title:"VI-Emotes", category:"experience",
    label:["Animations & interactions","Animations & interactions","Animaciones e interacciones"],
    description:[
      "Roue d'emotes et interactions avec raccourcis clavier/manette. VI Studio possède déjà un installateur dédié : configure les touches par moteur.",
      "Emote wheel and interactions with keyboard/controller shortcuts. VI Studio already includes a dedicated installer and per-engine keybinding settings.",
      "Rueda de gestos e interacciones con atajos de teclado/mando. VI Studio ya incluye un instalador y ajustes por motor."
    ],
    url:"https://github.com/skicarver522/VI-Emotes",
    gallery:"https://github.com/skicarver522/VI-Emotes",
    source:"skicarver522 · GitHub",engines:["vodka","larp"],
    compatibility:["Intégré · à tester en jeu","Integrated · in-game test required","Integrado · falta prueba en juego"],
    install:"existing",art:2
  }
]);
const viModLocale = () => viLanguage === "en" ? 1 : viLanguage === "es" ? 2 : 0;
const viModWord = (fr,en,es) => [fr,en,es][viModLocale()];
function viModSafeOpen(url) {
  // Native Windows URL validator also restricts destination hosts.
  return api("visit",{url});
}
function viModCard(item, selectedEngine) {
  const d = document.createElement("article");
  d.className = "viCuratedMod";
  d.dataset.category = item.category;
  d.dataset.name = (item.title+" "+item.description.join(" ")+" "+item.label.join(" ")).toLowerCase();
  const compatible = item.engines.includes(selectedEngine);
  const a = viModLocale();
  const stateText = !compatible
    ? viModWord("Autre moteur","Different engine","Otro motor")
    : item.install==="existing"
      ? viModWord("Déjà dans VI Studio","Already in VI Studio","Ya incluido en VI Studio")
      : item.install==="review"
        ? viModWord("Installation à valider","Installation pending review","Instalación pendiente de revisión")
        : viModWord("Vérifier le ZIP officiel","Check official ZIP","Verificar ZIP oficial");
  d.innerHTML = \`<div class="viCuratedCover" style="background-image:linear-gradient(180deg,transparent 24%,rgba(11,9,21,.78)),url('/art/\${item.art}')">
     <span class="viCuratedTag">\${esc(item.label[a])}</span>
     <span class="viCuratedLogo">\${esc(item.title)}</span>
     <small class="viCuratedArtHint">\${viModWord("Illustration VI Studio","VI Studio illustration","Ilustración VI Studio")}</small>
   </div>
   <div class="viCuratedInfo">
      <small class="hot">\${esc(item.source)}</small>
      <h3>\${esc(item.title)}</h3>
      <p>\${esc(item.description[a])}</p>
      <div class="viCuratedCompat">\${esc(item.compatibility[a])}</div>
      <div class="viCuratedActions"></div>
   </div>\`;
  const actions = d.querySelector(".viCuratedActions");
  const source = document.createElement("button");
  source.className = "cta tiny";
  source.textContent = viModWord("Source officielle ↗","Official source ↗","Fuente oficial ↗");
  source.onclick = () => viModSafeOpen(item.url);
  actions.append(source);
  if(item.gallery && item.gallery !== item.url){
    const gallery=document.createElement("button");
    gallery.className="quiet tiny";
    gallery.textContent=viModWord("Photos du mod ↗","Mod screenshots ↗","Fotos del mod ↗");
    gallery.onclick=()=>viModSafeOpen(item.gallery);
    actions.append(gallery);
  }
  if(compatible && item.install==="check"){
    const expander = document.createElement("details");
    expander.className="viCuratedDownload";
    const summary=document.createElement("summary");
    summary.textContent=stateText;
    expander.append(summary);
    const wrapper=document.createElement("div");
    wrapper.className="viCuratedFiles";
    const mock={extra:{url:item.url}};
    wrapper.append(releasePicker(mock,"mod",selectedEngine));
    expander.append(wrapper);
    actions.append(expander);
  } else {
    const status = document.createElement("span");
    status.className="viCuratedState";
    status.textContent=stateText;
    actions.append(status);
  }
  return d;
}
function viFeaturedMods(box,selectedEngine,searchText,category){
  if(!box) return;
  box.replaceChildren();
  const query=(searchText||"").toLocaleLowerCase().trim();
  const shown=VI_MOD_PICKS.filter(x=>
    (category==="all"||x.category===category)&&
    (x.title+" "+x.description.join(" ")+" "+x.label.join(" ")).toLocaleLowerCase().includes(query)
  );
  for(const item of shown)box.append(viModCard(item,selectedEngine));
  if(!shown.length){
    const p=document.createElement("p");
    p.className="note";
    p.textContent=viModWord("Aucun mod correspondant.","No matching mods.","No se encontraron mods.");
    box.append(p);
  }
}
