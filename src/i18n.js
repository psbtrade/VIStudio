/* VI Studio localization foundation – add every new UI phrase to this catalog.
   Original language FR. Dynamic/user content (names, messages, file paths) is never translated.
   All dictionaries are bundled locally: no translation API or remote call is needed. */
const VI_LOCALES = Object.freeze({fr:"Français",en:"English",es:"Español"});
const VI_MESSAGES = Object.freeze({
  "Bienvenue": ["Welcome","Bienvenido"],
  "Ton profil": ["Your profile","Tu perfil"],
  "Un seul profil pour le chat, le vocal, les mods et tes réglages.": ["One profile for chat, voice, mods, and settings.","Un único perfil para el chat, la voz, los mods y tus ajustes."],
  "Pseudo": ["Username","Nombre de usuario"],
  "Choisis ton pseudo": ["Choose your username","Elige tu nombre"],
  "Choisir un avatar": ["Choose an avatar","Elegir un avatar"],
  "Choisir un avatar · facultatif": ["Choose an avatar · optional","Elegir avatar · opcional"],
  "Retirer": ["Remove","Quitar"],
  "Le profil reste sur ce PC. Ton pseudo et ton avatar sont visibles lorsque tu publies ou rejoins un salon.": ["Your profile stays on this PC. Your username and avatar appear when you post or join a room.","Tu perfil permanece en este PC. Tu nombre y avatar se muestran al publicar o entrar en una sala."],
  "Continuer →": ["Continue →","Continuar →"],
  "Tu as déjà GTA VI sur ce PC ?": ["Do you already have GTA VI on this PC?","¿Ya tienes GTA VI en este PC?"],
  "Tu pourras retrouver le guide à tout moment dans le menu.": ["You can reopen the guide anytime from the menu.","Puedes abrir la guía en cualquier momento desde el menú."],
  "Oui, aller à l’accueil →": ["Yes, go to home →","Sí, ir al inicio →"],
  "Non, ouvrir le guide": ["No, open the guide","No, abrir la guía"],
  "← Mon profil": ["← My profile","← Mi perfil"],
  "Choisis un pseudo pour continuer.": ["Choose a username to continue.","Elige un nombre para continuar."],
  "Mon Studio": ["My Studio","Mi Studio"],
  "Faire un don": ["Donate","Donar"],
  "Soutenir le projet": ["Support the project","Apoyar el proyecto"],
  "Vérifier les mises à jour": ["Check for updates","Buscar actualizaciones"],
  "Nouvelle mise à jour disponible au téléchargement !": ["New update available to download!","¡Nueva actualización disponible para descargar!"],
  "Télécharger la mise à jour": ["Download the update","Descargar actualización"],
  "Mises à jour": ["Updates","Actualizaciones"],
  "Vérifier maintenant": ["Check now","Comprobar ahora"],
  "Installer et redémarrer": ["Install and restart","Instalar y reiniciar"],
  "Vérifier à nouveau": ["Check again","Volver a comprobar"],
  "Tu as la dernière version de VI Studio.": ["VI Studio is up to date.","VI Studio está actualizado."],
  "Recherche sur GitHub…": ["Checking GitHub…","Buscando en GitHub…"],
  "Vérification indisponible. Réessaie plus tard.": ["Update check unavailable. Try again later.","No se puede comprobar. Inténtalo más tarde."],
  "Mise à jour disponible": ["Update available","Actualización disponible"],
  "Accueil": ["Home","Inicio"],
  "Mes moteurs": ["My engines","Mis motores"],
  "Ajouter un moteur": ["Add an engine","Añadir un motor"],
  "Installation guidée": ["Installation guide","Guía de instalación"],
  "Configurer VI Studio": ["Set up VI Studio","Configurar VI Studio"],
  "Choisis ton moteur et prépare ta première partie.": ["Choose your engine and get ready to play.","Elige tu motor y prepárate para jugar."],
  "Ouvrir": ["Open","Abrir"],
  "Configurer": ["Configure","Configurar"],
  "Jouer": ["Play","Jugar"],
  "Serveurs publics": ["Public servers","Servidores públicos"],
  "Parcourir les serveurs": ["Browse servers","Explorar servidores"],
  "Héberger": ["Host","Alojar"],
  "Héberger une partie": ["Host a game","Crear una partida"],
  "Rejoindre une partie": ["Join a game","Unirse a una partida"],
  "Communauté": ["Community","Comunidad"],
  "Salons vocaux": ["Voice channels","Canales de voz"],
  "Général": ["General","General"],
  "Courses": ["Races","Carreras"],
  "Mods": ["Mods","Mods"],
  "Téléchargements": ["Downloads","Descargas"],
  "Bibliothèque de mods": ["Mod library","Biblioteca de mods"],
  "Publier un mod": ["Publish a mod","Publicar un mod"],
  "Réglages": ["Settings","Ajustes"],
  "Mon profil": ["My profile","Mi perfil"],
  "Confidentialité": ["Privacy","Privacidad"],
  "Apparence": ["Appearance","Apariencia"],
  "Vice": ["Vice","Vice"],
  "Blanc": ["Light","Claro"],
  "Sombre": ["Dark","Oscuro"],
  "Langue": ["Language","Idioma"],
  "Français": ["French","Francés"],
  "Anglais": ["English","Inglés"],
  "Espagnol": ["Spanish","Español"],
  "Enregistrer mon profil": ["Save my profile","Guardar mi perfil"],
  "Profil enregistré.": ["Profile saved.","Perfil guardado."],
  "Administration": ["Administration","Administración"],
  "Admin": ["Admin","Admin"],
  "Connexion réservée": ["Restricted login","Acceso restringido"],
  "Mot de passe": ["Password","Contraseña"],
  "Se connecter": ["Sign in","Iniciar sesión"],
  "Déconnexion": ["Log out","Cerrar sesión"],
  "Activité": ["Activity","Actividad"],
  "Modération": ["Moderation","Moderación"],
  "Moteurs": ["Engines","Motores"],
  "Dons Whop": ["Whop donations","Donaciones Whop"],
  "Paiements Whop & NOWPayments": ["Whop & NOWPayments payments","Pagos Whop y NOWPayments"],
  "Enregistrer les préférences": ["Save preferences","Guardar preferencias"],
  "Accepter les dons": ["Accept donations","Aceptar donaciones"],
  "Soutenir VI Studio": ["Support VI Studio","Apoyar VI Studio"],
  "Choisir un montant": ["Choose an amount","Elegir un importe"],
  "Ou saisir mon montant libre (€)": ["Or enter a custom amount (€)","O introduce otro importe (€)"],
  "Carte bancaire · Whop": ["Bank card · Whop","Tarjeta bancaria · Whop"],
  "Cryptomonnaie · NOWPayments": ["Cryptocurrency · NOWPayments","Criptomoneda · NOWPayments"],
  "De 1 € à 500 €. Maximum deux chiffres après la virgule.": ["From €1 to €500. Up to two decimal places.","De 1 € a 500 €. Máximo dos decimales."],
  "Le paiement sécurisé est généré pour le montant sélectionné.": ["A secure payment link is generated for your chosen amount.","Se genera un enlace de pago seguro para el importe elegido."],
  "Création du paiement sécurisé…": ["Creating secure checkout…","Creando pago seguro…"],
  "Paiement indisponible.": ["Payment unavailable.","Pago no disponible."],
  "Les dons sont actuellement désactivés.": ["Donations are currently disabled.","Las donaciones están desactivadas."],
  "Service de paiement temporairement indisponible.": ["Payment service temporarily unavailable.","Servicio de pago no disponible temporalmente."],
  "Aucune clé à modifier.": ["No key to update.","No hay claves que cambiar."],
  "Enregistrer les clés dans le coffre sécurisé": ["Save keys in secure vault","Guardar claves en la caja fuerte segura"],
  "Étape": ["Step","Paso"],
  "Terminer": ["Finish","Finalizar"],
  "Retour": ["Back","Atrás"],
  "Suivant →": ["Next →","Siguiente →"],
  "Installe un moteur": ["Install an engine","Instala un motor"],
  "Télécharge la build du jeu": ["Download your game build","Descarga la versión del juego"],
  "Ouvre ton moteur": ["Open your engine","Abre tu motor"],
  "Choisis tes réglages": ["Choose your settings","Elige tus ajustes"],
  "Joue et profite": ["Enjoy playing","Disfruta jugando"],
  "Nouvelle installation": ["New installation","Nueva instalación"],
  "Installation locale": ["Local installation","Instalación local"],
  "Sauvegarde histoire": ["Story save","Partida guardada"],
  "Réglages communautaires": ["Community settings","Ajustes comunitarios"],
  "Fermer le lanceur": ["Close launcher","Cerrar lanzador"],
  "Lanceur": ["Launcher","Lanzador"],
  "Avant de jouer": ["Before playing","Antes de jugar"],
  "Aucun moteur sélectionné": ["No engine selected","Ningún motor seleccionado"],
  "À configurer": ["Set up required","Pendiente de configurar"],
  "À vérifier": ["Check required","Pendiente de verificar"],
  "Jeu détecté": ["Game detected","Juego detectado"],
  "Micro actif": ["Micro on","Micrófono activo"],
  "Micro coupé": ["Micro muted","Micrófono silenciado"],
  "En cours": ["Running","En curso"],
  "Rafraîchir": ["Refresh","Actualizar"],
  "Actualiser": ["Refresh","Actualizar"],
  "Fermer": ["Close","Cerrar"],
  "Annuler": ["Cancel","Cancelar"],
  "Appliquer": ["Apply","Aplicar"],
  "Enregistrer": ["Save","Guardar"],
  "Supprimer": ["Delete","Eliminar"],
  "Épingler": ["Pin","Fijar"],
  "Bannir": ["Ban","Expulsar"],
  "Aucun message": ["No messages","Sin mensajes"],
  "Envoyer": ["Send","Enviar"],
  "Écris un message public…": ["Write a public message…","Escribe un mensaje público…"],
  "Synchronisé": ["Synced","Sincronizado"],
  "Hors ligne · nouvelle tentative automatique": ["Offline · automatically retrying","Sin conexión · reintentando automáticamente"],
  "Publier": ["Publish","Publicar"],
  "Description": ["Description","Descripción"],
  "Titre": ["Title","Título"],
  "Rechercher": ["Search","Buscar"],
  "Ouvrir le dossier": ["Open folder","Abrir carpeta"],
  "Installer": ["Install","Instalar"],
  "Statistiques": ["Statistics","Estadísticas"],
  "Utilisateurs": ["Users","Usuarios"],
  "Désinstallations": ["Uninstalls","Desinstalaciones"],
  "Merci pour ton soutien !": ["Thanks for your support!","¡Gracias por tu apoyo!"],
  "Partager des statistiques facultatives": ["Share optional usage statistics","Compartir estadísticas opcionales"],
  "Désinstaller VI Studio": ["Uninstall VI Studio","Desinstalar VI Studio"],
  "Profil": ["Profile","Perfil"],
  "Photos": ["Photos","Fotos"],
  "Vidéos": ["Videos","Vídeos"],
  "Importer": ["Import","Importar"],
  "Version actuelle": ["Current version","Versión actual"],
  "Vérification en cours…": ["Checking for updates…","Comprobando actualizaciones…"],
  "Patiente…": ["Please wait…","Espera…"],
  "Windows x64 · Version actuelle": ["Windows x64 · Current version","Windows x64 · Versión actual"],
  "Tu as déjà un moteur installé ?": ["Do you already have an installed engine?","¿Ya tienes un motor instalado?"],
  "Démarrer": ["Start","Iniciar"],
  "Télécharger": ["Download","Descargar"],
  "Prêt": ["Ready","Listo"],
  "Une version plus récente est disponible.": ["A newer version is available.","Hay una versión más reciente disponible."],
});
let viLanguage = "fr";
const viOriginal = new WeakMap();
let viObserver = null;
function viTranslatePhrase(raw, code = viLanguage) {
  if(code === "fr") return raw;
  const entry = VI_MESSAGES[raw];
  return entry ? entry[code === "en" ? 0 : 1] : raw;
}
function viTranslateNode(node) {
  if(!node || !node.isConnected) return;
  if(node.nodeType === 3) {
    if(!node.parentElement || node.parentElement.closest('script,style,pre,code,textarea,[contenteditable],[data-no-i18n],.entry .fit,.byline,.portrait')) return;
    const value = node.textContent, trim = value.trim();
    if(!trim) return;
    const stored = viOriginal.get(node);
    const original = stored && stored.localized === value ? stored.original : value;
    const translated = viTranslatePhrase(original.trim());
    const next = original.replace(original.trim(), translated);
    if(next !== value) node.textContent = next;
    viOriginal.set(node,{original,localized:next});
    return;
  }
  if(node.nodeType !== 1) return;
  if(node.matches('script,style,pre,code,textarea,[contenteditable],[data-no-i18n]')) return;
  for(const attr of ["placeholder","title","aria-label"]){
    if(!node.hasAttribute(attr))continue;
    const actual=node.getAttribute(attr);
    const key="attr:"+attr;
    const stored=viOriginal.get(node) || {};
    const initial=stored[key] && stored[key].localized===actual?stored[key].original:actual;
    const next=viTranslatePhrase(initial);
    if(actual!==next) node.setAttribute(attr,next);
    stored[key]={original:initial,localized:next};
    viOriginal.set(node,stored);
  }
  for(const child of node.childNodes)viTranslateNode(child);
}
function viApplyLanguage(code) {
  viLanguage = VI_LOCALES[code] ? code : "fr";
  document.documentElement.lang = viLanguage;
  viTranslateNode(document.body);
  if(!viObserver) {
    viObserver = new MutationObserver(list=>{
      for(const change of list){
        if(change.type === "characterData") viTranslateNode(change.target);
        else if(change.type === "childList") for(const node of change.addedNodes)viTranslateNode(node);
      }
    });
    viObserver.observe(document.body,{subtree:true,characterData:true,childList:true});
  }
}
function viLangSelector(id) {
  return `<label for="${id}">${viTranslatePhrase("Langue")}</label><select class="fill" id="${id}">
    ${Object.entries(VI_LOCALES).map(([v,n])=>`<option value="${v}" ${viLanguage===v?"selected":""}>${n}</option>`).join("")}</select>`;
}
