/* Curated discoveries for the VI Studio mod browser.
 * These are external projects, not bundled executable files.
 * A project being listed is NOT a compatibility guarantee.
 * Background artwork is VI Studio promotional art, NOT screenshots of each mod.
 * Add new sources only after verifying a stable public source page.
 */
const VI_MOD_PICKS = Object.freeze([
  {id:"menyoodx12",title:"Menyoo DX12",category:"custom",engines:["vodka","larp"],art:3,install:"existing",
    label:["Menu et sessions","Menu and sessions","Menú y sesiones"],
    description:["Pack Menyoo et navigateur de sessions.","Menyoo pack and session browser.","Paquete Menyoo y navegador de sesiones."],
    compatibility:["Installateur intégré","Built-in installer","Instalador integrado"],source:"VI Studio",url:"https://github.com/psbtrade/VIStudio/releases"},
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
    source:"sjackp · GitHub", engines:["larp"],
    compatibility:["LarpCity · ViceHook.dll requis dans mods","LarpCity · ViceHook.dll required in mods","LarpCity · requiere ViceHook.dll en mods"],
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
  {"id":"viper","title":"VIper Framework","category":"performance","label":["Framework & marketplace","Framework & marketplace","Framework y catálogo"],"description":["Chargeur ASI et SDK Rust avec catalogue de mods, gestion des versions et intégration de scripts. À ne pas mélanger aveuglément avec d'autres chargeurs.","ASI loader and Rust SDK with mod catalog, version management and script integration. Avoid mixing multiple loaders blindly.","Cargador ASI y SDK Rust con catálogo de mods, versiones e integración de scripts. No mezcles varios cargadores sin verificar."],"url":"https://github.com/viper-community/viper","source":"viper-community · GitHub","engines":["vodka","larp"],"compatibility":["Compatibilité annoncée · chargeur alternatif","Claimed support · alternative loader","Compatibilidad anunciada · cargador alternativo"],"install":"review","art":1,"image":"https://raw.githubusercontent.com/viper-community/viper/main/media/portwatch/banner.jpg"},
  {"id":"leonida-first-response","title":"Leonida First Response","category":"police","label":["Patrouilles & police","Police career & patrols","Carrera policial y patrullas"],"description":["Carrière policière : patrouilles, interpellations, appels radio, arrestations et transfert des suspects. Dépend du chargeur VIper.","Police career with patrols, radio calls, arrests and prisoner transport. Requires VIper loader.","Carrera policial con patrullas, llamadas de radio, detenciones y traslados. Requiere VIper."],"url":"https://github.com/viper-mods/mod-leonida-first-response","source":"viper-mods · GitHub","engines":["vodka","larp"],"compatibility":["Nécessite VIper · à tester","Requires VIper · untested","Requiere VIper · sin probar"],"install":"review","art":3},
  {"id":"viduty","title":"viDuty","category":"police","label":["Interventions & missions","Police missions","Misiones policiales"],"description":["Mod de police réalisé en scripts VISE. Alternative à Leonida First Response : ne pas activer les deux simultanément sans validation.","Police mod using VISE scripts. Alternative to Leonida First Response: don't enable both without testing.","Mod policial con scripts VISE. Alternativa a Leonida First Response: no actives ambos sin probarlos."],"url":"https://github.com/keiranross/viDuty","source":"keiranross · GitHub","engines":["vodka","larp"],"compatibility":["VISE requis · non testé","Requires VISE · untested","Requiere VISE · sin probar"],"install":"review","art":3},
  {"id":"kerosene","title":"Kerosene","category":"custom","label":["Mod menu & véhicules","Trainer & vehicles","Menú de mods y vehículos"],"description":["Menu de mode histoire : véhicules et préparation, tenues, téléportation, météo et paramètres. Éviter les conflits avec Menyoo/Chiev VI.","Story-mode trainer: vehicles and customization, outfits, teleportation, weather and settings. Avoid conflicts with Menyoo/Chiev VI.","Menú de modo historia: vehículos, ropa, teletransporte, clima y ajustes. Evita conflictos con Menyoo/Chiev VI."],"url":"https://github.com/ACDevkit/Kerosene","source":"ACDevkit · GitHub","engines":["vodka","larp"],"compatibility":["Vodka & Larp annoncés · conflit possible","Vodka & Larp claimed · potential conflicts","Vodka y Larp declarados · posibles conflictos"],"install":"check","art":3,"image":"https://github.com/user-attachments/assets/aadce566-5bf6-4934-87b0-90f92bcfca14"},
  {"id":"vice-visor","title":"Vice Visor","category":"performance","label":["FPS & VRAM","FPS & VRAM","FPS y VRAM"],"description":["Overlay FPS, diagnostic des saccades, suivi VRAM et réglages de fluidité. Profils et options de confort pour les moteurs compatibles.","FPS overlay, stutter diagnostics, VRAM monitoring and performance settings for compatible engines.","Superposición FPS, diagnóstico de tirones, monitor de VRAM y ajustes de rendimiento."],"url":"https://github.com/jthmz/Vice-Visor","source":"jthmz · GitHub","engines":["vodka"],"compatibility":["Vodka · ViceHook 0.9.0 requis","Vodka · requires ViceHook 0.9.0","Vodka · requiere ViceHook 0.9.0"],"install":"check","art":0,"image":"https://raw.githubusercontent.com/jthmz/Vice-Visor/main/docs/art/vice-visor-arcade.png"},
  {"id":"grand-theft-menu","title":"GrandTheftMenu","category":"custom","label":["Menu mode histoire","Story-mode menu","Menú modo historia"],"description":["Menu de personnalisation de véhicules et personnages, téléportation et fonctionnalités de mode histoire. ScriptHook VI requis : un seul menu actif à la fois.","Story-mode trainer for vehicles, character options and teleportation. Requires ScriptHook VI; use only one overlapping trainer at once.","Menú para vehículos, personajes y teletransporte. Requiere ScriptHook VI; usa solo un menú similar a la vez."],"url":"https://github.com/APOTHEKKER/GrandTheftMenu","source":"APOTHEKKER · GitHub","engines":["vodka","larp"],"compatibility":["ScriptHook VI · build du jeu à vérifier","ScriptHook VI · check game build","ScriptHook VI · verificar versión del juego"],"install":"review","art":2,"image":"https://raw.githubusercontent.com/APOTHEKKER/GrandTheftMenu/main/assets/screenshot_en.png"},
  {"id":"hot-cofvie","title":"Hot-CofVIe","category":"adult","adult":true,"label":["Interactions adultes","Adult interactions","Interacciones para adultos"],"description":["Mod 18+ proposant des interactions entre personnages. Installation VISE et compatibilité du moteur à vérifier.","Adults-only mod with character interactions. Verify VISE requirements and engine compatibility.","Mod solo para adultos con interacciones entre personajes. Verifica los requisitos VISE y la compatibilidad."],"url":"https://git.gtahub.st/Oselot/Hot-CofVIe","source":"Oselot · GTA HUB","engines":["vodka","larp"],"compatibility":["18+ · VISE requis · non testé","18+ · requires VISE · untested","18+ · requiere VISE · sin probar"],"install":"review","art":1},
  {"id":"romance-mod","title":"Romance Mod","category":"adult","adult":true,"label":["Rencontres & romance","Dating & romance","Citas y romance"],"description":["Mod 18+ : applications de rencontre fictives et interactions sociales et romantiques. Projet signalé pour Larp.","Adults-only dating apps and romantic character interactions. Reported for Larp.","Aplicaciones de citas e interacciones románticas para adultos. Anunciado para Larp."],"url":"https://git.gtahub.st/c8swap/romance-mod","source":"c8swap · GTA HUB","engines":["larp"],"compatibility":["18+ · Larp annoncé · non testé","18+ · Larp claimed · untested","18+ · Larp declarado · sin probar"],"install":"review","art":1},
  {"id":"mandy-love","title":"Mandy Love","category":"custom","adult":false,"label":["Personnage & histoire","Character swap","Cambio de personaje"],"description":["Remplacement du personnage Lucia par Mandy en mode histoire. Ce n'est pas principalement un mod érotique : le cataloguer dans Personnalisation.","Replace Lucia with Mandy in story mode. Primarily a character swap, not an adult-only content pack.","Sustituye a Lucia por Mandy en el modo historia. Principalmente cambia el personaje, no es un paquete adulto."],"url":"https://github.com/Cosatal/Mandy-love","source":"Cosatal · GitHub","engines":["larp"],"compatibility":["VISE annoncé · versions à vérifier","VISE claimed · check versions","VISE declarado · comprobar versiones"],"install":"review","art":2},
  {"id":"vice-menu","title":"Vice Menu","category":"custom","label":["Menu mode histoire","Story-mode menu","Menú modo historia"],"description":["Alternative open source basée sur Kerosene pour les outils de mode histoire, véhicules et personnalisation.","Open-source trainer alternative based on Kerosene for story-mode vehicles and customization.","Alternativa de menú abierta basada en Kerosene para vehículos y personalización."],"url":"https://github.com/Exanety/vice-menu","source":"Exanety · GitHub","engines":["vodka","larp"],"compatibility":["Vodka & Larp annoncés · conflit possible","Vodka & Larp claimed · potential conflicts","Vodka y Larp declarados · posibles conflictos"],"install":"review","art":3},
  {"id":"vi-ultrawide","title":"VI-Ultrawide","category":"performance","label":["Écrans larges & HUD","Ultrawide display & HUD","Pantalla ultraancha y HUD"],"description":["Adaptation d'écran 21:9/32:9 et ajustement du HUD. Vérifier la build du jeu et les conflits avec ReShade/dxgi.dll.","21:9/32:9 support and HUD alignment. Verify game version and possible ReShade/dxgi.dll conflicts.","Adapta pantallas 21:9/32:9 y el HUD. Comprueba versión y conflictos con ReShade/dxgi.dll."],"url":"https://github.com/outcome/VI-Ultrawide","source":"outcome · GitHub","engines":["vodka","larp"],"compatibility":["Ports PC annoncés · dépend de dxgi.dll","PC ports claimed · uses dxgi.dll","Puertos PC anunciados · usa dxgi.dll"],"install":"review","art":0},
  {"id":"viper-vr","title":"VIper VR","category":"performance","label":["Réalité virtuelle & OpenXR","VR & OpenXR","Realidad virtual y OpenXR"],"description":["Mode VR expérimental avec OpenXR et vue à la première personne, nécessitant le framework VIper et un casque compatible.","Experimental OpenXR VR and first-person view, requiring VIper and a compatible headset.","VR experimental con OpenXR y primera persona, requiere VIper y visor compatible."],"url":"https://github.com/viper-mods/mod-viper-vr","source":"viper-mods · GitHub","engines":["vodka","larp"],"compatibility":["VIper requis · expérimental","Requires VIper · experimental","Requiere VIper · experimental"],"install":"review","art":1},
  {"id":"friendzone","title":"Friendzone","category":"experience","label":["Coop locale","Local co-op","Cooperativo local"],"description":["Projet proposant une coopération sur le même PC, avec écran partagé ou caméra commune. Fonctionnement réel et compatibilité à tester.","Local co-op and split screen/shared camera experiment. Game compatibility and behavior require testing.","Cooperativo local con pantalla dividida o cámara compartida. Requiere pruebas de compatibilidad."],"url":"https://github.com/Galacticlink/Friendzone","source":"Galacticlink · GitHub","engines":["vodka","larp"],"compatibility":["Expérimental · non testé","Experimental · untested","Experimental · sin probar"],"install":"review","art":2},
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
const viImageCache = new Map();
// No proxy or new server. GitHub public README images are discovered and loaded on demand.
function viSafeImage(url) {
  try {
    const u = new URL(url);
    const approved = ["github.com","raw.githubusercontent.com","user-images.githubusercontent.com","githubusercontent.com"].includes(u.hostname) || u.hostname.endsWith(".githubusercontent.com");
    return u.protocol === "https:" && approved && u.href.length <= 2048 &&
      !/badge|shields\.io|\.svg(\?|$)|\.gif(\?|$)/i.test(u.href);
  } catch { return false; }
}
async function viFindAuthorImage(item) {
  if(item.adult) return null;
  if(viImageCache.has(item.id)) return viImageCache.get(item.id);
  if(viSafeImage(item.image)) { viImageCache.set(item.id,item.image); return item.image; }
  let image=null;
  try {
    const repo=new URL(item.url);
    const parts=repo.hostname==="github.com" && repo.pathname.match(/^\/([\w.-]+)\/([\w.-]+)\/?$/);
    if(parts) {
      const r=await fetch("https://api.github.com/repos/"+parts[1]+"/"+parts[2]+"/readme",
        {headers:{"Accept":"application/vnd.github.raw+json"},cache:"force-cache"});
      if(r.ok) {
        const txt=await r.text();
        const images=[...txt.matchAll(/!\[[^\]]*\]\(([^)]+)\)|<img\b[^>]*src=["']([^"']+)["']/gi)];
        for(const m of images) {
          const src=(m[1]||m[2]).trim();
          const candidate=src.startsWith("https://")?src:
            (!src.startsWith("/") && !src.startsWith("#")?"https://raw.githubusercontent.com/"+parts[1]+"/"+parts[2]+"/HEAD/"+src.replace(/^\.\//,""):null);
          if(candidate && viSafeImage(candidate)){image=candidate;break;}
        }
      }
    }
  } catch { /* Local fallback remains available offline. */ }
  viImageCache.set(item.id,image);
  return image;
}
async function viLoadCoverImage(cover,item) {
  const url=await viFindAuthorImage(item);
  if(!cover.isConnected || !url) return;
  const img=document.createElement("img");
  img.className="viCuratedPhoto";
  img.alt=viModWord("Image fournie par l'auteur","Author-provided screenshot","Imagen proporcionada por el autor");
  img.loading="lazy";
  img.referrerPolicy="no-referrer";
  img.decoding="async";
  img.onerror=()=>{img.remove();cover.classList.remove("hasPhoto");};
  img.onload=()=>{
    if(!cover.isConnected)return;
    cover.classList.add("hasPhoto");
    const hint=cover.querySelector(".viCuratedArtHint");
    if(hint)hint.textContent=viModWord("Visuel du dépôt officiel","Official repository image","Imagen del repositorio oficial");
  };
  img.src=url;
  cover.prepend(img);
}
const viLazyCoverItems = new WeakMap();
const viCoverObserver = typeof IntersectionObserver === "function"
  ? new IntersectionObserver(entries => {
      for(const entry of entries){
        if(!entry.isIntersecting) continue;
        viCoverObserver.unobserve(entry.target);
        const item=viLazyCoverItems.get(entry.target);
        if(item) viLoadCoverImage(entry.target,item);
      }
    },{rootMargin:"240px"})
  : null;
function viQueueCover(el,item){
  if(viCoverObserver){
    viLazyCoverItems.set(el,item);
    viCoverObserver.observe(el);
  } else viLoadCoverImage(el,item);
}
function viInstalledModule(item, selectedEngine) {
  if(engine() !== selectedEngine || !Array.isArray(S.mods))return null;
  const keys=[item.id.replace(/[^a-z0-9]/gi,"").toLowerCase(),item.title.replace(/[^a-z0-9]/gi,"").toLowerCase()];
  if(item.id==="grand-theft-menu")keys.push("gtmhost");
  if(item.id==="chiev-vi")keys.push("shvicore");
  return S.mods.find(n=>{
    const token=n.toLowerCase().replace(/\.(asi|dll)(\.off)?$/i,"").replace(/[^a-z0-9]/g,"");
    return keys.some(k=>k.length>4 && (token===k));
  }) || null;
}
function viModCard(item, selectedEngine) {
  const d = document.createElement("article");
  d.className = "viCuratedMod" + (item.adult ? " viAdultMod" : "");
  d.dataset.category = item.category;
  d.dataset.name = (item.title+" "+item.description.join(" ")+" "+item.label.join(" ")).toLowerCase();
  const compatible = item.engines.includes(selectedEngine);
  const a = viModLocale();
  const installedModule=viInstalledModule(item,selectedEngine);
  const stateText = !compatible
    ? viModWord("Autre moteur","Different engine","Otro motor")
    : item.install==="existing"
      ? viModWord("Déjà dans VI Studio","Already in VI Studio","Ya incluido en VI Studio")
      : item.install==="review"
        ? viModWord("Installation à valider","Installation pending review","Instalación pendiente de revisión")
        : viModWord("Vérifier le ZIP officiel","Check official ZIP","Verificar ZIP oficial");
  d.innerHTML = `<div class="viCuratedCover" style="background-image:linear-gradient(180deg,transparent 24%,rgba(11,9,21,.78)),url('/art/${item.art}')">
     <span class="viCuratedTag">${esc(item.label[a])}</span>${item.adult ? '<span class="viAgeLabel">18+</span>' : ""}
     <span class="viCuratedLogo">${esc(item.title)}</span>
     <small class="viCuratedArtHint">${viModWord("Illustration VI Studio","VI Studio illustration","Ilustración VI Studio")}</small>
   </div>
   <div class="viCuratedInfo">
      <small class="hot">${esc(item.source)}</small>
      <h3>${esc(item.title)}</h3>
      <p>${esc(item.description[a])}</p>
      <div class="viCuratedCompat">${esc(item.compatibility[a])}</div>
      <div class="viCuratedEngine">${esc(item.engines.map(k => k === "larp" ? "LarpCity" : "Vodka").join(" · "))}</div><div class="viCuratedActions"></div>
   </div>`;
  const actions = d.querySelector(".viCuratedActions");
  const source = document.createElement("button");
  source.className = "quiet tiny";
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
  if(installedModule){
    const remove=document.createElement("button");
    remove.className="quiet tiny viRemoveMod";
    remove.textContent=viModWord("Désinstaller","Uninstall","Desinstalar");
    remove.onclick=async()=>{
      if(!confirm(viModWord("Désinstaller ce module du moteur ? Une sauvegarde de sécurité sera conservée.","Uninstall this mod from this engine? A backup will be kept.","¿Desinstalar este mod del motor? Se conservará una copia de seguridad.")))return;
      remove.disabled=true;
      const result=await api("uninstall-mod",{name:installedModule,engine:selectedEngine});
      if(result?.ok){await api("state");go("mods");switchModSubTab("installed",true);}
      else remove.disabled=false;
    };
    actions.append(remove);
  } else if(compatible){
    const button=document.createElement("button"), note=document.createElement("div");
    button.className="cta tiny";note.className="small break";
    const integrated=["menyoodx12","vi-emotes"].includes(item.id);
    const github=item.url.startsWith("https://github.com/");
    const external=["friendzone","vice-menu","viper"].includes(item.id);
    const guided=!integrated && (!github || (item.install==="review" && !external && item.id!=="grand-theft-menu"));
    const filters={"kerosene":/-larp\.zip$/i,"vice-visor":/^ViceVisor\.asi$/i,"grand-theft-menu":/_PC-XBOX\.zip$/i,"friendzone":/-win64\.zip$/i,"viper":/^viper-framework\.zip$/i,"bbc-mods":/^bbc-mods-universal-/i};
    button.textContent=external?viModWord("Préparer l’installation","Prepare install","Preparar instalación"):guided?viModWord("Installation guidée ↗","Install guide ↗","Guía de instalación ↗"):viModWord("Installer","Install","Instalar");
    button.onclick=async()=>{
      if(guided)return viModSafeOpen(item.url);
      if(!cfg[selectedEngine])return panel(selectedEngine);
      if(engine()!==selectedEngine || S.game || S.installing)return toast(viModWord("Ferme le jeu et vérifie le moteur.","Close the game and check the engine.","Cierra el juego y comprueba el motor."));
      if(item.id==="menyoodx12")return panel("packs");
      if(item.id==="vi-emotes"){
        switchModSubTab("installed",true);
        await refreshEmotes();
        if(engine()!==selectedEngine)return;
        $("#emoteInfo").scrollIntoView({block:"center"});
        if(!$("#emoteInstall").disabled)$("#emoteInstall").click();
        return;
      }
      button.disabled=true;
      try{
        const url=item.url;
        note.textContent=viModWord("Version stable…","Stable release…","Versión estable…");
        const list=await catalogRequest("catalog-list",{url});
        if(!list || !note.isConnected)return note.textContent=viModWord("Version introuvable.","Release unavailable.","Versión no disponible.");
        const candidates=list.assets.map((a,i)=>({...a,index:i})).filter(a=>!filters[item.id]||filters[item.id].test(a.name));
        if(candidates.length!==1){
          note.replaceChildren(releasePicker({extra:{url}},"mod",selectedEngine));
          note.querySelector("button").click();
          return;
        }
        const file=candidates[0];
        const paths=item.id==="chiev-vi"?viModWord("Installe aussi le dossier shvi dans le dossier du jeu.","Also installs shvi in the game folder.","Instala shvi también en la carpeta del juego.")+"\n":"";
        if(!confirm(paths+list.repo+" · "+list.tag+"\n"+file.name+" · "+fileSize(file.size)+"\nSHA-256 "+file.sha+"\n"+(external?viModWord("Extraire sans exécuter pour ","Extract without running for ","Extraer sin ejecutar para "):viModWord("Installer et activer ce code tiers et ses dépendances sur ","Install and enable third-party code and dependencies on ","¿Instalar y activar código externo y dependencias en "))+nameOf(selectedEngine)+" ?")){
          note.textContent="";return;
        }
        note.textContent=viModWord("Téléchargement et vérification…","Downloading and verifying…","Descargando y verificando…");
        const r=await catalogRequest("catalog-get",{url,index:file.index,kind:"mod",engine:selectedEngine});
        if(!r || r.asset.sha!==file.sha || !note.isConnected || engine()!==selectedEngine)return note.textContent=viModWord("Installation interrompue.","Installation interrupted.","Instalación interrumpida.");
        if(r.route){
          const done=await api("catalog-stage",{archive:r.archive});
          if(!done?.ok)return note.textContent=viModWord("Installation interrompue. Vérifie les dépendances et conflits.","Installation stopped. Check dependencies and conflicts.","Instalación detenida. Comprueba los requisitos.");
          if(done.manual){
            note.textContent=viModWord("Archive vérifiée et extraite. Termine avec les instructions de l’auteur dans ","Verified and extracted. Follow the author's instructions in ","Archivo verificado y extraído. Sigue las instrucciones del autor en ")+done.folder;
            await api("catalog-open",{archive:r.archive});return;
          }
          note.textContent=viModWord("Fichiers installés · ","Files installed · ","Archivos instalados · ")+nameOf(selectedEngine);
          await api("state");toast(note.textContent);return;
        }
        const module=r.modules?.find(x=>/\.(dll|asi)\.off$/i.test(x));
        if(!module){
          note.textContent=viModWord("ZIP vérifié · installation manuelle requise.","Verified ZIP · manual installation required.","ZIP verificado · instalación manual necesaria.");
          const folder=document.createElement("button");folder.className="quiet tiny";folder.textContent=viModWord("Ouvrir le dossier","Open folder","Abrir carpeta");
          folder.onclick=()=>api("catalog-open",{archive:r.archive});note.append(folder);return;
        }
        if(!await api("catalog-stage",{archive:r.archive}))return note.textContent=viModWord("Installation refusée.","Install blocked.","Instalación bloqueada.");
        if(engine()===selectedEngine)await api("toggle",{name:module,engine:selectedEngine});
        await api("state");
        if(screen==="mods")switchModSubTab("installed",true);
      }finally{button.disabled=false;}
    };
    actions.prepend(button);actions.after(note);
  } else {
    const status=document.createElement("span");status.textContent=stateText;actions.append(status);
  }
  viQueueCover(d.querySelector(".viCuratedCover"),item);
  return d;
}
function viFeaturedMods(box,selectedEngine,searchText,category,adultAllowed=false){
  if(!box) return;
  box.replaceChildren();
  const query=(searchText||"").toLocaleLowerCase().trim();
  const shown=VI_MOD_PICKS.filter(x=>
    (category==="all"||x.category===category)&& (!x.adult || adultAllowed)&&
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
