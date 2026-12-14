param([switch]$SelfTest,[ValidateSet('fr','en','es')][string]$TestLanguage='fr')
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$runtime=Join-Path $root 'Larp'
$prefFile=Join-Path $root 'studio-preferences.json'
$utf8=New-Object System.Text.UTF8Encoding($false)
$startupLog=Join-Path $root 'studio-startup-error.log'
function Write-Startup([string]$message) {
  try { [IO.File]::AppendAllText($startupLog,((Get-Date -Format 'yyyy-MM-dd HH:mm:ss')+' '+$message+[Environment]::NewLine),$utf8) } catch { Write-Warning $_.Exception.Message }
}
try {
 if(!$SelfTest){$hashProvider=[Security.Cryptography.SHA256]::Create();try{$instanceKey=[BitConverter]::ToString($hashProvider.ComputeHash([Text.Encoding]::UTF8.GetBytes($root.ToLowerInvariant()))).Replace('-','')}finally{$hashProvider.Dispose()};$created=$false;$script:instanceMutex=[Threading.Mutex]::new($true,('Local\VIStudio-'+$instanceKey),[ref]$created);if(!$created){$script:instanceMutex.Dispose();Add-Type -AssemblyName System.Windows.Forms;[void][System.Windows.Forms.MessageBox]::Show('VI Studio est deja ouvert.','VI Studio','OK','Information');exit 0}}
 try { [IO.File]::WriteAllText($startupLog,'',$utf8) } catch { Write-Warning $_.Exception.Message }
 Write-Startup ('V43 - PowerShell '+$PSVersionTable.PSVersion+' - '+[Threading.Thread]::CurrentThread.GetApartmentState())
 if([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA'){throw 'Le launcher requiert PowerShell en mode STA.'}
 Write-Startup 'Chargement WPF'
 foreach($assembly in 'PresentationFramework','PresentationCore','WindowsBase','System.Windows.Forms'){ Add-Type -AssemblyName $assembly }

 # VIStudio localization: presentation only; never translate paths, engine IDs or stored values.
 $script:viLanguageFile=Join-Path $root 'studio-language.txt'
 $script:viTranslations=[Collections.Generic.Dictionary[string,string[]]]::new([StringComparer]::Ordinal)
 $viRows=@'
[["Accueil","Home","Inicio"],["Jouer","Play","Jugar"],["JOUER","PLAY","JUGAR"],["▶   JOUER","▶   PLAY","▶   JUGAR"],["Graphismes","Graphics","Gráficos"],["Centre NVIDIA","NVIDIA Center","Centro NVIDIA"],["Optimisations","Optimization","Optimización"],["Performances","Performance","Rendimiento"],["Progression","Progress","Progreso"],["Paramètres","Settings","Ajustes"],["Versions","Versions","Versiones"],["Moteurs","Engines","Motores"],["Moteur","Engine","Motor"],["Bibliothèque","Library","Biblioteca"],["BIBLIOTHÈQUE","LIBRARY","BIBLIOTECA"],["‹  Tous les moteurs","‹  All engines","‹  Todos los motores"],["ESPACE DE JEU","GAMING SPACE","ESPACIO DE JUEGO"],["Ton espace de jeu","Your gaming space","Tu espacio de juego"],["Ton espace de jeu dédié","Your dedicated gaming space","Tu espacio de juego dedicado"],["Bibliotheque, versions et mods","Library, versions and mods","Biblioteca, versiones y mods"],["Qualité, fluidité et moteur","Quality, smoothness and engine","Calidad, fluidez y motor"],["Pilote, composants et système","Driver, components and system","Controlador, componentes y sistema"],["Sauvegardes et import","Saves and import","Partidas guardadas e importación"],["Bibliothèque et compatibilité","Library and compatibility","Biblioteca y compatibilidad"],["Mesures, essais et diagnostics","Metrics, tests and diagnostics","Mediciones, pruebas y diagnóstico"],["Installation et maintenance","Setup and maintenance","Instalación y mantenimiento"],["Matériel à analyser","Hardware not analyzed","Hardware sin analizar"],["Ouvrir Optimisation PC","Open PC optimization","Abrir optimización del PC"],["Construction & Spa","Construction & Spa","Construcción y spa"],["V55 · Projet non officiel","V55 · Unofficial project","V55 · Proyecto no oficial"],["Retour","Back","Atrás"],["Suivant","Next","Siguiente"],["Quitter l’assistant","Exit the wizard","Salir del asistente"],["Ta configuration. Ton expérience.","Your setup. Your experience.","Tu configuración. Tu experiencia."],["CONFIGURATION ACTIVE","ACTIVE CONFIGURATION","CONFIGURACIÓN ACTIVA"],["Changer de profil","Change profile","Cambiar perfil"],["Préparer mon PC","Prepare my PC","Preparar mi PC"],["Assistant de configuration","Setup wizard","Asistente de configuración"],["MOTEUR NVIDIA","NVIDIA ENGINE","MOTOR NVIDIA"],["SAUVEGARDE","SAVE GAME","PARTIDA GUARDADA"],["OPTIMISATION PC","PC OPTIMIZATION","OPTIMIZACIÓN DEL PC"],["Analyse et priorité de session","Analysis and session priority","Análisis y prioridad de sesión"],["CHOISIR UN PROFIL","CHOOSE A PROFILE","ELEGIR UN PERFIL"],["Équilibré HD","Balanced HD","Equilibrado HD"],["Cinématique","Cinematic","Cinemático"],["Fluidité HD","Smooth HD","Fluidez HD"],["Diagnostic","Diagnostics","Diagnóstico"],["CONFIGURATION PRÉVUE","PLANNED CONFIGURATION","CONFIGURACIÓN PREVISTA"],["Réappliquer le profil au prochain lancement","Reapply profile on next launch","Reaplicar perfil al iniciar"],["AFFINAGE GRAPHIQUE (FACULTATIF)","GRAPHICS FINE-TUNING (OPTIONAL)","AJUSTE GRÁFICO (OPCIONAL)"],["OFF — réglages du profil","OFF — profile settings","OFF — ajustes del perfil"],["OFF — paramètres natifs","OFF — native settings","OFF — ajustes nativos"],["Génération d’images (indépendante du boost graphique)","Frame generation (independent of graphics boost)","Generación de fotogramas (independiente del ajuste gráfico)"],["Génération d’images du profil","Profile frame generation","Generación de fotogramas del perfil"],["Sans génération — mesure des FPS réels","No frame generation — measure real FPS","Sin generación — medir FPS reales"],["Résolution de sortie (indépendante du profil)","Output resolution (independent of profile)","Resolución de salida (independiente del perfil)"],["Résolution du profil","Profile resolution","Resolución del perfil"],["Défaut / natif","Default / native","Predeterminado / nativo"],["Streamline — DLL signées requises","Streamline — signed DLLs required","Streamline — requiere DLL firmadas"],["Passer la vidéo d’introduction (pas le prologue)","Skip intro video (not the prologue)","Omitir vídeo de introducción (no el prólogo)"],["Modèle DLSS (redémarrage nécessaire)","DLSS model (restart required)","Modelo DLSS (requiere reinicio)"],["Défaut moteur (M)","Engine default (M)","Predeterminado del motor (M)"],["Composants NVIDIA","NVIDIA components","Componentes NVIDIA"],["Système & matériel","System & hardware","Sistema y hardware"],["Stabilité & secours","Stability & recovery","Estabilidad y recuperación"],["Valeur non vérifiée.","Value not verified.","Valor sin verificar."],["Appliquer 2048 Mio","Apply 2048 MiB","Aplicar 2048 MiB"],["Appliquer 1024 Mio","Apply 1024 MiB","Aplicar 1024 MiB"],["Démarrage administrateur de secours","Recovery launch as administrator","Inicio de recuperación como administrador"],["Statut en cours de lecture.","Reading status.","Leyendo estado."],["Télécharger et installer","Download and install","Descargar e instalar"],["Importer le ZIP officiel","Import official ZIP","Importar ZIP oficial"],["Utiliser Streamline au prochain lancement","Use Streamline on next launch","Usar Streamline al iniciar"],["Revenir à NGX","Return to NGX","Volver a NGX"],["État du système","System status","Estado del sistema"],["Aucune analyse NVIDIA.","No NVIDIA analysis.","Sin análisis de NVIDIA."],["Lire le statut NVIDIA","Read NVIDIA status","Leer estado de NVIDIA"],["Analyser mon ordinateur","Analyze my computer","Analizar mi ordenador"],["Outils et compatibilité","Tools and compatibility","Herramientas y compatibilidad"],["Installer PresentMon officiel","Install official PresentMon","Instalar PresentMon oficial"],["Mode Jeu Windows","Windows Game Mode","Modo Juego de Windows"],["Restaurer le plan précédent","Restore previous plan","Restaurar plan anterior"],["Choisir le profil dans Graphismes","Choose a profile in Graphics","Elegir un perfil en Gráficos"],["Stabilité et secours","Stability and recovery","Estabilidad y recuperación"],["Préparer un lancement de secours","Prepare recovery launch","Preparar inicio de recuperación"],["Sources expérimentales (facultatif)","Experimental sources (optional)","Fuentes experimentales (opcional)"],["Sauvegarde AMD incluse","Included AMD save","Partida AMD incluida"],["Importer la sauvegarde fournie","Import supplied save","Importar partida incluida"],["Importer une autre sauvegarde / un backup","Import another save / backup","Importar otra partida / copia"],["Importer une archive ZIP (AMD / NVIDIA)","Import ZIP archive (AMD / NVIDIA)","Importar archivo ZIP (AMD / NVIDIA)"],["Ouvrir les sauvegardes de secours","Open backups","Abrir copias de seguridad"],["Menyoo DX12 · Gestionnaire","Menyoo DX12 · Manager","Menyoo DX12 · Gestor"],["Statut en cours de vérification","Checking status","Comprobando estado"],["Activer Menyoo au lancement","Enable Menyoo at launch","Activar Menyoo al iniciar"],["Synchroniser / activer","Sync / enable","Sincronizar / activar"],["Installer / mettre à jour Menyoo","Install / update Menyoo","Instalar / actualizar Menyoo"],["Rechercher les mises à jour","Check for updates","Buscar actualizaciones"],["Restaurer la version précédente","Restore previous version","Restaurar versión anterior"],["Commandes et touche Menyoo","Menyoo controls and key","Controles y tecla de Menyoo"],["Dernière session","Last session","Última sesión"],["Auto-Tuning & essais","Auto-tuning & tests","Ajuste automático y pruebas"],["Outils & exports","Tools & exports","Herramientas y exportación"],["Résumé des performances","Performance summary","Resumen de rendimiento"],["Comparer et optimiser","Compare and optimize","Comparar y optimizar"],["PARCOURS DE COMPARAISON","BENCHMARK ROUTE","RECORRIDO DE PRUEBA"],["Comparer les sessions du parcours","Compare route sessions","Comparar sesiones del recorrido"],["Capture et diagnostics","Capture and diagnostics","Captura y diagnóstico"],["Capture PresentMon 60 s (jeu ouvert)","PresentMon capture 60 s (game open)","Captura PresentMon 60 s (juego abierto)"],["Mises à jour officielles","Official updates","Actualizaciones oficiales"],["Recherche des releases...","Checking releases...","Buscando versiones..."],["Installer automatiquement les versions stables compatibles au démarrage","Automatically install compatible stable versions on startup","Instalar automáticamente versiones estables compatibles al iniciar"],["Installer LARP stable NVIDIA","Install stable NVIDIA LARP","Instalar LARP NVIDIA estable"],["Installer LARP RC NVIDIA (test)","Install NVIDIA LARP RC (test)","Instalar LARP NVIDIA RC (prueba)"],["Mettre à jour Menyoo","Update Menyoo","Actualizar Menyoo"],["Restaurer le moteur précédent","Restore previous engine","Restaurar motor anterior"],["Restaurer Menyoo précédent","Restore previous Menyoo","Restaurar Menyoo anterior"],["Emplacement du jeu existant","Existing game location","Ubicación del juego existente"],["Sélectionner le dossier du jeu","Select game folder","Seleccionar carpeta del juego"],["Series S — recommandé pour 12 Go","Series S — recommended for 12 GB","Series S — recomendado para 12 GB"],["Series X — qualité, streaming natif","Series X — quality, native streaming","Series X — calidad, streaming nativo"],["Prêt pour ta prochaine session","Ready for your next session","Listo para tu próxima sesión"],["Ta bibliothèque, tes réglages et ta communauté.","Your library, settings and community.","Tu biblioteca, ajustes y comunidad."],["Commencer l’installation","Start setup","Iniciar instalación"],["Reprendre mon moteur","Resume my engine","Continuar con mi motor"],["Explorer les moteurs","Explore engines","Explorar motores"],["Visuel suivant","Next image","Siguiente imagen"],["Guide d’installation  →","Installation guide  →","Guía de instalación  →"],["PREMIER DÉMARRAGE","FIRST START","PRIMER INICIO"],["Prépare ta première partie","Prepare your first session","Prepara tu primera sesión"],["Trois étapes pour retrouver une installation compatible.","Three steps to a compatible setup.","Tres pasos para una instalación compatible."],["01  /  LE JEU","01  /  GAME","01  /  JUEGO"],["01  /  JEU","01  /  GAME","01  /  JUEGO"],["02  /  MOTEUR","02  /  ENGINE","02  /  MOTOR"],["03  /  JOUER","03  /  PLAY","03  /  JUGAR"],["Sélectionner le jeu","Select game","Seleccionar juego"],["Choisir un moteur","Choose an engine","Elegir motor"],["Vérifier la compatibilité","Check compatibility","Comprobar compatibilidad"],["VI STUDIO · MISES À JOUR","VI STUDIO · UPDATES","VI STUDIO · ACTUALIZACIONES"],["Recherche automatique au démarrage…","Automatic check at startup…","Comprobación automática al iniciar…"],["Mises à jour","Updates","Actualizaciones"],["NOUVEAUTÉS DISPONIBLES","UPDATES AVAILABLE","ACTUALIZACIONES DISPONIBLES"],["Installer la mise à jour VIStudio","Install VIStudio update","Instalar actualización de VIStudio"],["Mettre à jour moteurs / mods","Update engines / mods","Actualizar motores / mods"],["Plus tard","Later","Más tarde"],["INSTALLÉS","INSTALLED","INSTALADOS"],["PRÊTS À JOUER","READY TO PLAY","LISTOS PARA JUGAR"],["MISES À JOUR","UPDATES","ACTUALIZACIONES"],["En attente de vérification","Awaiting verification","Pendiente de comprobación"],["Dossiers","Folders","Carpetas"],["Ta bibliothèque","Your library","Tu biblioteca"],["Sélection VIStudio","VIStudio selection","Selección VIStudio"],["À la une","Featured","Destacados"],["★  FAVORI","★  FAVORITE","★  FAVORITO"],["Détection…","Detecting…","Detectando…"],["Autres moteurs","Other engines","Otros motores"],["PROFILS / PERFORMANCE","PROFILES / PERFORMANCE","PERFILES / RENDIMIENTO"],["Rejoindre le club","Join the club","Unirse al club"],["Messages, vocaux et fichiers.","Messages, voice and files.","Mensajes, audios y archivos."],["Exporter mes réglages","Export my settings","Exportar mis ajustes"],["Importer un profil","Import a profile","Importar un perfil"],["Mon espace admin","My admin area","Mi zona de administración"],["Installation, dossiers et progression","Setup, folders and progress","Instalación, carpetas y progreso"],["PREMIER DÉMARRAGE  /  PARTAGE PRIVÉ","FIRST START  /  PRIVATE SHARING","PRIMER INICIO  /  USO COMPARTIDO PRIVADO"],["Installation et progression","Setup and progress","Instalación y progreso"],["Site officiel de l'éditeur","Publisher's official website","Sitio oficial del editor"],["Sélectionner mon jeu","Select my game","Seleccionar mi juego"],["Aucun chemin sélectionné","No path selected","Ninguna ruta seleccionada"],["Progression à partager","Progress to share","Progreso para compartir"],["Exporter ma progression","Export my progress","Exportar mi progreso"],["Importer un ZIP","Import a ZIP","Importar un ZIP"],["Vérifier les moteurs","Check engines","Comprobar motores"],["Mettre à jour les moteurs","Update engines","Actualizar motores"],["CENTRE DE CONTRÔLE","CONTROL CENTER","CENTRO DE CONTROL"],["Tes moteurs, indépendants du launcher.","Your engines, independent of the launcher.","Tus motores, independientes del launcher."],["Extensions et options avancées","Extensions and advanced options","Extensiones y opciones avanzadas"],["Ajoute tes propres moteurs et mods","Add your own engines and mods","Añade tus propios motores y mods"],["Commandes du guide en jeu","In-game guide controls","Controles de la guía en el juego"],["Versions : vérification non lancée","Versions: check not started","Versiones: comprobación no iniciada"],["Détection locale…","Local detection…","Detección local…"],["Dossier","Folder","Carpeta"],["Actualiser","Refresh","Actualizar"],["VI Studio - Mise à jour","VI Studio - Update","VI Studio - Actualización"],["Préparer le moteur","Prepare engine","Preparar motor"],["Composants","Components","Componentes"],["Jeu","Game","Juego"],["Installer","Install","Instalar"],["Préparer tout automatiquement","Prepare everything automatically","Preparar todo automáticamente"],["Préparer le jeu","Prepare game","Preparar juego"],["Préparer automatiquement","Prepare automatically","Preparar automáticamente"],["Installation du jeu local","Local game installation","Instalación local del juego"],["Modifier","Edit","Modificar"],["Chemin de ton installation locale","Path to your local installation","Ruta de tu instalación local"],["Nom du parcours (benchmark)","Route name (benchmark)","Nombre del recorrido (prueba)"],["PROFILS DU MOTEUR","ENGINE PROFILES","PERFILES DEL MOTOR"],["Choisis ton expérience","Choose your experience","Elige tu experiencia"],["Appliquer le profil","Apply profile","Aplicar perfil"],["Exporter ce profil","Export this profile","Exportar este perfil"],["Profil MiniXS","MiniXS profile","Perfil MiniXS"],["Equilibre","Balanced","Equilibrado"],["Mode console","Console mode","Modo consola"],["Ouvrir les réglages natifs AMD","Open native AMD settings","Abrir ajustes nativos AMD"],["Réparer Agility + DLSS","Repair Agility + DLSS","Reparar Agility + DLSS"],["NVIDIA · Paramètres 3D du moteur","NVIDIA · Engine 3D settings","NVIDIA · Ajustes 3D del motor"],["Limite FPS (facultative)","FPS limit (optional)","Límite de FPS (opcional)"],["Conserver ma limite actuelle","Keep my current limit","Mantener mi límite actual"],["Lire mes réglages","Read my settings","Leer mis ajustes"],["Sauvegarder et optimiser","Back up and optimize","Guardar copia y optimizar"],["Restaurer mes réglages","Restore my settings","Restaurar mis ajustes"],["Panneau NVIDIA / copier chemin","NVIDIA panel / copy path","Panel NVIDIA / copiar ruta"],["Retour à Jouer","Back to Play","Volver a Jugar"],["Versions du moteur","Engine versions","Versiones del motor"],["Installer / mettre à jour","Install / update","Instalar / actualizar"],["Version RC expérimentale","Experimental RC version","Versión RC experimental"],["Versions locales","Local versions","Versiones locales"],["Activer cette version","Activate this version","Activar esta versión"],["Copier la progression LarpCity","Copy LarpCity progress","Copiar progreso de LarpCity"],["Importer depuis un autre moteur","Import from another engine","Importar desde otro motor"],["Importer la progression sélectionnée","Import selected progress","Importar progreso seleccionado"],["Charger les mods MiniXS au lancement","Load MiniXS mods at launch","Cargar mods MiniXS al iniciar"],["Activer","Enable","Activar"],["Désactiver","Disable","Desactivar"],["Restaurer","Restore","Restaurar"],["Documentation officielle","Official documentation","Documentación oficial"],["Compatibilité des mods","Mod compatibility","Compatibilidad de mods"],["Vérifier les moteurs et mods","Check engines and mods","Comprobar motores y mods"],["Installer Kerosene (Vodka)","Install Kerosene (Vodka)","Instalar Kerosene (Vodka)"],["Home Studio · Construction & Spa","Home Studio · Construction & Spa","Home Studio · Construcción y spa"],["Vérifier mon moteur","Check my engine","Comprobar mi motor"],["Préparer le chargeur","Prepare loader","Preparar cargador"],["Dossier des mods","Mods folder","Carpeta de mods"],["01  /  MEUBLES","01  /  FURNITURE","01  /  MUEBLES"],["Construis ton intérieur","Build your interior","Construye tu interior"],["152 modèles natifs · placement en jeu","152 native models · in-game placement","152 modelos nativos · colocación en juego"],["Installer les meubles","Install furniture","Instalar muebles"],["Jacuzzi & détente","Hot tub & relaxation","Jacuzzi y descanso"],["Spa natif ou animé selon le moteur.","Native or animated spa depending on engine.","Spa nativo o animado según el motor."],["Installer le jacuzzi","Install hot tub","Instalar jacuzzi"],["Commandes en jeu","In-game controls","Controles en juego"],["Actualiser les commandes","Refresh controls","Actualizar controles"],["Catalogue, configurations et options avancées","Catalog, configurations and advanced options","Catálogo, configuraciones y opciones avanzadas"],["HOME STUDIO  /  CONSTRUCTION & SPA","HOME STUDIO  /  CONSTRUCTION & SPA","HOME STUDIO  /  CONSTRUCCIÓN Y SPA"],["Crée ton espace","Create your space","Crea tu espacio"],["Installer Riptide","Install Riptide","Instalar Riptide"],["Restaurer Riptide","Restore Riptide","Restaurar Riptide"],["Dossier des miniatures","Thumbnails folder","Carpeta de miniaturas"],["Diagnostic mods","Mod diagnostics","Diagnóstico de mods"],["Copier la référence sélectionnée","Copy selected reference","Copiar referencia seleccionada"],["Configurer les assises","Configure seating","Configurar asientos"],["Copier les coordonnées","Copy coordinates","Copiar coordenadas"],["Importer un GLB","Import GLB","Importar GLB"],["Retirer le GLB","Remove GLB","Retirar GLB"],["Enregistrer le scénario","Save scenario","Guardar escenario"],["Aperçu animé (navigateur)","Animated preview (browser)","Vista animada (navegador)"],["Configuration locale","Local setup","Configuración local"],["Tes sauvegardes ne sont jamais remplacées par cet assistant.","This wizard never replaces your saves.","Este asistente nunca reemplaza tus partidas guardadas."],["CONFIGURATION GUIDÉE","GUIDED SETUP","CONFIGURACIÓN GUIADA"],["Ta prochaine aventure commence ici.","Your next adventure starts here.","Tu próxima aventura empieza aquí."],["Choisis une copie autorisée, identifie son dossier, sélectionne un moteur compatible puis configure ses options. Les étapes sont vérifiées sur ton PC.","Choose an authorized copy, locate its folder, select a compatible engine and configure its options. The steps are checked on your PC.","Elige una copia autorizada, localiza su carpeta, selecciona un motor compatible y configura sus opciones. Los pasos se verifican en tu PC."],["Copie autorisée et dossier","Authorized copy and folder","Copia autorizada y carpeta"],["Installation et dépendances","Installation and dependencies","Instalación y dependencias"],["Profils et vérifications","Profiles and checks","Perfiles y comprobaciones"],["Bienvenue","Welcome","Bienvenido"],["Obtenir le jeu","Get the game","Obtener el juego"],["Site de l’éditeur","Publisher website","Sitio del editor"],["qBittorrent officiel","Official qBittorrent","qBittorrent oficial"],["Si ton jeu est déjà installé, continue directement.","If your game is already installed, continue directly.","Si ya tienes el juego instalado, continúa directamente."],["Choisir le moteur","Choose engine","Elegir motor"],["Choisis le moteur que tu souhaites configurer.","Choose the engine you want to configure.","Elige el motor que deseas configurar."],["NVIDIA / profils natifs","NVIDIA / native profiles","NVIDIA / perfiles nativos"],["Presets graphiques","Graphics presets","Ajustes gráficos"],["Panneau graphique natif","Native graphics panel","Panel gráfico nativo"],["Radeon / lancement non validé","Radeon / launch not validated","Radeon / inicio sin validar"],["Dossier du jeu","Game folder","Carpeta del juego"],["Dossier du jeu / exécutable local","Game folder / local executable","Carpeta del juego / ejecutable local"],["Détecter automatiquement","Detect automatically","Detectar automáticamente"],["Choisir le fichier du jeu","Choose game file","Elegir archivo del juego"],["Choisir un dossier","Choose folder","Elegir carpeta"],["La détection vérifie uniquement les chemins déjà connus. Elle ne lance aucun exécutable et ne parcourt pas tous tes disques.","Detection only checks known paths. It does not run executables or scan all your drives.","La detección solo comprueba rutas conocidas. No ejecuta archivos ni recorre todos tus discos."],["Installer / compléter le moteur","Install / complete engine","Instalar / completar motor"],["Profil graphique de départ","Initial graphics profile","Perfil gráfico inicial"],["Enregistrer ce profil","Save this profile","Guardar este perfil"],["Vérification finale","Final check","Comprobación final"],["Lancer le jeu","Launch game","Iniciar juego"],["Ouvrir les optimisations","Open optimization","Abrir optimización"],["← Retour","← Back","← Atrás"],["Continuer →","Continue →","Continuar →"],["Terminer","Finish","Finalizar"],["Installation","Installation","Instalación"],["Optimisation","Optimization","Optimización"],["Première session","First session","Primera sesión"],["Prépare ta configuration sans perdre tes données.","Prepare your setup without losing your data.","Prepara tu configuración sin perder tus datos."],["Sources autorisées uniquement.","Authorized sources only.","Solo fuentes autorizadas."],["Sélectionne le moteur adapté à ton PC.","Select the engine suited to your PC.","Selecciona el motor adecuado para tu PC."],["Vérifie le chemin local avant de poursuivre.","Check the local path before continuing.","Comprueba la ruta local antes de continuar."],["Installation contrôlée par le moteur existant du launcher.","Installation managed by the launcher's existing engine.","Instalación gestionada por el motor existente del launcher."],["Choisis un point de départ adapté à ta machine.","Choose a starting point suited to your hardware.","Elige un punto de partida adecuado para tu equipo."],["Vérifie le résultat et ouvre ta première session.","Check the result and open your first session.","Comprueba el resultado e inicia tu primera sesión."],["APERÇU · simulation sans écriture","PREVIEW · read-only simulation","VISTA PREVIA · simulación sin escritura"],["Sélectionne un moteur pour continuer.","Select an engine to continue.","Selecciona un motor para continuar."],["Aucun fichier sélectionné","No file selected","Ningún archivo seleccionado"],["Fichier local détecté · compatibilité vérifiée à l’étape installation.","Local file found · compatibility checked during setup.","Archivo local detectado · compatibilidad comprobada durante la instalación."],["Choisis un exécutable local autorisé.","Choose an authorized local executable.","Elige un ejecutable local autorizado."],["Opération en cours…","Operation in progress…","Operación en curso…"],["Le moteur est signalé prêt par le launcher.","The launcher reports the engine is ready.","El launcher indica que el motor está listo."],["Simulation : clique sur Installer pour poursuivre.","Simulation: click Install to continue.","Simulación: haz clic en Instalar para continuar."],["État du moteur indisponible.","Engine status unavailable.","Estado del motor no disponible."],["Compatibilité non validée sur ce PC. Aucun lancement forcé.","Compatibility not validated on this PC. No forced launch.","Compatibilidad sin validar en este PC. No se fuerza el inicio."],["Moteur non installé ou à réactiver.","Engine not installed or needs reactivation.","Motor no instalado o pendiente de reactivación."],["Dépendances à compléter dans le moteur. MiniXS peut les installer ici.","Engine dependencies are missing. MiniXS can install them here.","Faltan dependencias del motor. MiniXS puede instalarlas aquí."],["Installation locale à vérifier.","Local installation needs checking.","Instalación local pendiente de comprobación."],["Prêt pour la première session","Ready for the first session","Listo para la primera sesión"],["Configuration à vérifier","Setup needs checking","Configuración pendiente de comprobar"],["Aperçu simulé : aucun jeu ni moteur réel n’a été modifié.","Simulated preview: no real game or engine was modified.","Vista simulada: no se modificó ningún juego ni motor real."],["Le contrôle local signale le moteur prêt. Le résultat en jeu reste à confirmer.","Local check reports the engine ready. In-game results remain to be confirmed.","La comprobación local indica que el motor está listo. Falta confirmar el resultado en el juego."],["Retourne à Installation pour compléter les éléments manquants.","Return to Installation to complete missing items.","Vuelve a Instalación para completar los elementos que faltan."],["L’installation doit se terminer avant de fermer.","Installation must finish before closing.","La instalación debe terminar antes de cerrar."],["Complète les vérifications avant de continuer.","Complete the checks before continuing.","Completa las comprobaciones antes de continuar."],["Tu peux revenir aux étapes précédentes.","You can return to previous steps.","Puedes volver a los pasos anteriores."],["Langue / Language / Idioma","Language / Langue / Idioma","Idioma / Language / Langue"],["Langue de l’application","Application language","Idioma de la aplicación"],["ÉTAPE","STEP","PASO"],["Sélection :","Selected:","Selección:"],["Erreur","Error","Error"],["Prêt","Ready","Listo"],["Installé","Installed","Instalado"],["Non installé","Not installed","No instalado"],["Disponible","Available","Disponible"],["Fichier local introuvable.","Local file not found.","Archivo local no encontrado."],["Désactivé","Disabled","Desactivado"],["Auto Boost matériel","Automatic hardware boost","Ajuste automático de hardware"]]
'@ | ConvertFrom-Json
 foreach($row in $viRows){$script:viTranslations.Add([string]$row[0],[string[]]@($row[1],$row[2]))}
 function Get-VIText([string]$value){
   if($script:viLanguage -eq 'fr' -or [string]::IsNullOrEmpty($value)){return $value}
   $pair=$null
   if($script:viTranslations.TryGetValue($value,[ref]$pair)){return $pair[[int]($script:viLanguage -eq 'es')]}
   return $value
 }
 function Convert-VITextMarkup([string]$markup){
   if($script:viLanguage -eq 'fr'){return $markup}
   return [regex]::Replace($markup,'(?<prefix>\b(?:Text|Content|ToolTip|Header|Title)=")(?<value>[^"]*)"',{
     param($m)
     $value=[Net.WebUtility]::HtmlDecode($m.Groups['value'].Value)
     $translated=Get-VIText $value
     if($translated -ceq $value){return $m.Value}
     return $m.Groups['prefix'].Value+[Security.SecurityElement]::Escape($translated)+'"'
   })
 }
 function Show-VILanguageChoice([System.Windows.Window]$Owner=$null){
   $dialog=[Windows.Markup.XamlReader]::Parse(@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VIStudio · Language" Width="450" Height="365" ResizeMode="NoResize" WindowStartupLocation="CenterScreen" Background="#21182E" Foreground="#F6F2FA" FontFamily="Segoe UI" ShowInTaskbar="True"><StackPanel Margin="28"><TextBlock Text="VIStudio" FontSize="26" FontWeight="Bold" Foreground="#FFC0DA"/><TextBlock Text="Choisis ta langue · Choose your language · Elige tu idioma" TextWrapping="Wrap" FontSize="15" Margin="0,8,0,20"/><Button x:Name="FR" Tag="fr" Content="Français" Height="46" Margin="0,0,0,9" Background="#E9B8ED" Foreground="#211425" FontWeight="SemiBold"/><Button x:Name="EN" Tag="en" Content="English" Height="46" Margin="0,0,0,9" Background="#E9B8ED" Foreground="#211425" FontWeight="SemiBold"/><Button x:Name="ES" Tag="es" Content="Español" Height="46" Background="#E9B8ED" Foreground="#211425" FontWeight="SemiBold"/><TextBlock Text="Modifiable à tout moment / Change anytime / Cambia cuando quieras" TextWrapping="Wrap" FontSize="11" Margin="0,15,0,0" Foreground="#C5B7D2"/></StackPanel></Window>
'@)
   if($Owner){$dialog.Owner=$Owner;$dialog.WindowStartupLocation='CenterOwner';$dialog.ShowInTaskbar=$false}
   foreach($id in 'FR','EN','ES'){$dialog.FindName($id).Add_Click({param($sender,$eventArgs)$dialog.Tag=[string]$sender.Tag;$dialog.DialogResult=$true})}
   if($dialog.ShowDialog() -eq $true){return [string]$dialog.Tag}
   return ''
 }
 function Save-VILanguage([string]$value){
   if($value -cnotin @('fr','en','es')){throw 'Invalid language'}
   $temp=$script:viLanguageFile+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
   try{[IO.File]::WriteAllText($temp,$value,[Text.UTF8Encoding]::new($false));if(Test-Path -LiteralPath $script:viLanguageFile){[IO.File]::Replace($temp,$script:viLanguageFile,$null)}else{[IO.File]::Move($temp,$script:viLanguageFile)}}finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue}}
 }
 $script:viLanguage='fr'
 if($SelfTest){$script:viLanguage=$TestLanguage}
 else{
   $saved=if(Test-Path -LiteralPath $script:viLanguageFile){try{[IO.File]::ReadAllText($script:viLanguageFile).Trim()}catch{''}}else{''}
   if($saved -cnotin @('fr','en','es')){$saved=Show-VILanguageChoice;if(!$saved){exit 0};Save-VILanguage $saved}
   $script:viLanguage=$saved
 }
 $script:viLanguageRestart=$false

 Write-Startup 'Lecture et creation de la fenetre XAML'
 try {
   Add-Type -TypeDefinition 'using System.Runtime.InteropServices; public static class StudioAppId { [DllImport("shell32.dll", CharSet=CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id); }' -ErrorAction Stop
   $null=[StudioAppId]::SetCurrentProcessExplicitAppUserModelID('LarpStudio.ViceCity.Launcher')
 }catch{Write-Startup ('Identite application : '+$_.Exception.Message)}
 $xamlPath=Join-Path $root 'studio.xaml'
 $markup=[IO.File]::ReadAllText($xamlPath,[Text.Encoding]::UTF8)
 $win=[System.Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup $markup))
 try {$win.Icon=[System.Windows.Media.Imaging.BitmapFrame]::Create([Uri]::new([IO.Path]::GetFullPath((Join-Path $root 'assets\studio-vi.ico')),[UriKind]::Absolute))}catch{Write-Startup ('Icone : '+$_.Exception.Message)}
 $ui=@{}
 $requiredNames=@('NavHome','NavProfiles','NavAdaptive','NavSaves','NavMods','NavDiagnostics','NavSettings','HomePage','Hero','PrevImage','NextImage','Play','HomeSummary','EngineStatus','SaveStatus','ModStatus','ProfilesPage','PBalanced','PAdaptive','PQuality','PPerformance','PAction','PDiagnostic','QuickSeriesS','QuickSeriesX','Reapply','AdaptivePage','OpenSource','SavesPage','ImportBundled','ImportOther','OpenBackups','ModsPage','ModEnabled','InstallMod','DiagnosticsPage','LastMetrics','Telemetry','Export','OpenLogs','OpenReports','SettingsPage','GamePath','ChooseGame','SeriesS','SeriesX','Verify','OpenEngine','Status','Progress','Details','BoostMode','BoostFG','BoostMemory','BoostReflex','OpenWizard','WizardBar','WizardTitle','WizardHint','WizardProgress','WizardBack','WizardNext','WizardCancel','PageScroll','ProfileChoices','BoostPanel','ImportZip','QuickProfiles','ProfilePreview','ProfilePending','HardwareInfo','Recommendation','AnalyzePC','ApplyAuto','ModDetail','OpenLastLog','HardwareSide','HardwareSide2','QuickAuto','PcBoost','EngineBoost','DlssModel','OutputResolution','FgBackend','SkipIntro','NvidiaStatus','CheckNvidia','Heap2048','Heap1024','StreamlineLink','SafeLaunch','BenchScene','CompareRuns','BenchResult','PresentMonLink','CapturePM','Quick1080','AutoTune','LiveOverlay','TuneStatus','StreamlineZip','StreamlineStatus','HeapStatus','ActivityTitle','ActivityTime','UseStreamline','UseNgx','HeapHelp','InstallPresentMon','OpenGraphicsWindows','OpenGameMode','ShowActivity','PowerHigh','PowerRestore','GraphicsProfilesTab','GraphicsAdvancedTab','NvidiaComponentsTab','NvidiaSystemTab','NvidiaRecoveryTab','NvidiaComponents','NvidiaSystem','NvidiaRecovery','MetricsTab','BenchmarkTab','ToolsTab','MetricsSection','BenchmarkSection','ToolsSection','PageTitle','PageSubtitle','UpdateStatus','CheckUpdates','UpdateStable','UpdatePreview','UpdateMod','RollbackEngine','RollbackMod','AutoUpdates','NavEngines','EnginesPage','ModUpdateDirect','ModCheckDirect','ModRollbackDirect','ModUpdateDetail','NativeNavigation','NativeActivity','WorkspaceCaption','V41NativeKeys')
 foreach($name in $requiredNames){
   $element=$win.FindName($name)
   if($null -eq $element){throw "Element graphique introuvable : $name"}
   $ui[$name]=$element
 }
 Write-Startup 'Controles graphiques charges ; lecture des preferences'
 $prefs=[ordered]@{game='';profile='adaptive';console='Series S';mod=$true;telemetry=$true;boost='off';boostfg='profile';boostmemory=$false;boostreflex=$false;wizarddone=$false;pcboost=$false;engineboost='off';dlssmodel='default';resolution='profile';backend='default';skipintro=$false;scene='';autotune=$false;overlay=$false;autoupdates=$false}
 if(Test-Path -LiteralPath $prefFile){ try { $old=Get-Content -LiteralPath $prefFile -Raw | ConvertFrom-Json; foreach($key in @($prefs.Keys)){if($null -ne $old.$key){$prefs[$key]=$old.$key}} } catch{} }
 if(!$prefs.game -and (Test-Path -LiteralPath (Join-Path $runtime 'game-dir.txt'))){$prefs.game=(Get-Content -LiteralPath (Join-Path $runtime 'game-dir.txt') -Raw).Trim()}
 . (Join-Path $runtime 'v33-profiles.ps1')
 . (Join-Path $root 'VI Studio\v41-guide-core.ps1')
 $profileNames=@{balanced='Équilibré HD';adaptive='Smart Quality';quality='Cinématique';performance='Fluidité HD';action='Action';diagnostic='Diagnostic'}
 $boostNames=@{off='Désactivé';quality='Quality Boost';smart='Intelligent Boost';extreme='Extreme Boost';auto='Auto Boost matériel'}
 $profileMap=[ordered]@{balanced='PBalanced';adaptive='PAdaptive';quality='PQuality';performance='PPerformance';action='PAction';diagnostic='PDiagnostic'}
 if(!$profileMap.Contains([string]$prefs.profile)){$prefs.profile='adaptive'}
 if($prefs.boost -eq 'auto'){$prefs.profile='adaptive';$prefs.boost='off'}
 $ui[$profileMap[$prefs.profile]].IsChecked=$true
 $ui.PcBoost.IsChecked=[bool]$prefs.pcboost
 $ui.SeriesS.IsChecked=($prefs.console -ne 'Series X');$ui.SeriesX.IsChecked=($prefs.console -eq 'Series X')
 $boostChoices=@('off','quality','smart','extreme');$fgChoices=@('profile','fsr2','dlss2','mvfg2','mvfg3','mvfg4','off','dlss3','dlss4','dlss5','dlss6')
 $engineChoices=@('off','safe','world','cpu','storage','vram','descriptor','spin','reflex','texturecache','copymemo','hostfloat');$modelChoices=@('default','K','L','M')
 if($prefs.engineboost -notin $engineChoices){$prefs.engineboost='off'};if($prefs.dlssmodel -notin $modelChoices){$prefs.dlssmodel='default'}
 $resolutionChoices=@('profile','2560x1440','1920x1080','1664x936','1280x720');$backendChoices=@('default','ngx','streamline')
 if($prefs.resolution -notin $resolutionChoices){$prefs.resolution='profile'};if($prefs.backend -notin $backendChoices){$prefs.backend='default'}
 $ui.OutputResolution.SelectedIndex=[Array]::IndexOf($resolutionChoices,[string]$prefs.resolution);$ui.FgBackend.SelectedIndex=[Array]::IndexOf($backendChoices,[string]$prefs.backend);$ui.SkipIntro.IsChecked=[bool]$prefs.skipintro;$ui.BenchScene.Text=[string]$prefs.scene;$ui.AutoTune.IsChecked=[bool]$prefs.autotune;$ui.LiveOverlay.IsChecked=[bool]$prefs.overlay;$ui.AutoUpdates.IsChecked=[bool]$prefs.autoupdates
 $ui.EngineBoost.SelectedIndex=[Array]::IndexOf($engineChoices,[string]$prefs.engineboost);$ui.DlssModel.SelectedIndex=[Array]::IndexOf($modelChoices,[string]$prefs.dlssmodel)
 if($prefs.boost -notin $boostChoices){$prefs.boost='off'}
 if($prefs.boostfg -notin $fgChoices){$prefs.boostfg='profile'}
 $ui.BoostMode.SelectedIndex=[Array]::IndexOf($boostChoices,[string]$prefs.boost)
 $ui.BoostFG.SelectedIndex=[Array]::IndexOf($fgChoices,[string]$prefs.boostfg)
 $ui.BoostMemory.IsChecked=[bool]$prefs.boostmemory;$ui.BoostReflex.IsChecked=[bool]$prefs.boostreflex
 $ui.ModEnabled.IsChecked=[bool]$prefs.mod; $ui.Telemetry.IsChecked=[bool]$prefs.telemetry; $ui.GamePath.Text=[string]$prefs.game
 $script:job=$null; $script:jobAction='';$script:stdout='';$script:stderr='';$script:request='';$script:minimized=$false;$script:slide=0;$script:page='Home';$script:wizardStep=-1;$script:gameObserved=$false
 $script:jobHandle=$null;$script:hardware=$null;$script:graphicsSection='profiles'
 $pages=@('Engines','Home','Profiles','Adaptive','Saves','Mods','Diagnostics','Settings')
 $script:assets=@(1..3 | ForEach-Object {Join-Path $root "assets\vice-$_.jpg"})
 function Store-Preferences {
   if($SelfTest){return}
   foreach($key in $profileMap.Keys){if($ui[$profileMap[$key]].IsChecked){$prefs.profile=$key}}
   $prefs.game=$ui.GamePath.Text; $prefs.console=if($ui.SeriesX.IsChecked){'Series X'}else{'Series S'}
   $prefs.mod=[bool]$ui.ModEnabled.IsChecked;$prefs.telemetry=[bool]$ui.Telemetry.IsChecked
   $prefs.boost=$boostChoices[[Math]::Max(0,$ui.BoostMode.SelectedIndex)];$prefs.boostfg=$fgChoices[[Math]::Max(0,$ui.BoostFG.SelectedIndex)]
   $prefs.engineboost=$engineChoices[[Math]::Max(0,$ui.EngineBoost.SelectedIndex)];$prefs.dlssmodel=$modelChoices[[Math]::Max(0,$ui.DlssModel.SelectedIndex)]
   $prefs.resolution=$resolutionChoices[[Math]::Max(0,$ui.OutputResolution.SelectedIndex)];$prefs.backend=$backendChoices[[Math]::Max(0,$ui.FgBackend.SelectedIndex)];$prefs.skipintro=[bool]$ui.SkipIntro.IsChecked;$prefs.scene=$ui.BenchScene.Text.Trim();$prefs.autotune=[bool]$ui.AutoTune.IsChecked;$prefs.overlay=[bool]$ui.LiveOverlay.IsChecked;$prefs.autoupdates=[bool]$ui.AutoUpdates.IsChecked
   $prefs.pcboost=[bool]$ui.PcBoost.IsChecked;$prefs.boostmemory=[bool]$ui.BoostMemory.IsChecked;$prefs.boostreflex=[bool]$ui.BoostReflex.IsChecked
   $temp="$prefFile.$([guid]::NewGuid().ToString('N')).tmp"
   try {
     [IO.File]::WriteAllText($temp,($prefs|ConvertTo-Json),$utf8)
     if(Test-Path -LiteralPath $prefFile){[IO.File]::Replace($temp,$prefFile,"$prefFile.bak")}else{[IO.File]::Move($temp,$prefFile)}
   } catch {
     Write-Startup ('Preferences non enregistrees : '+$_.Exception.Message)
     $ui.Status.Text='Preferences non enregistrees';$ui.Details.Text=$_.Exception.Message
     if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue}
   }
 }
 function Show-Image {
   try {
     $path=$script:assets[$script:slide]
     if(!(Test-Path -LiteralPath $path -PathType Leaf)){throw "Image absente : $path"}
     $bitmap=New-Object System.Windows.Media.Imaging.BitmapImage
     $bitmap.BeginInit();$bitmap.CacheOption=[System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
     $bitmap.UriSource=[Uri]::new([IO.Path]::GetFullPath($path),[UriKind]::Absolute)
     $bitmap.EndInit();$bitmap.Freeze();$ui.Hero.Source=$bitmap
   } catch { Write-Startup ('Image ignoree : '+$_.Exception.Message) }
 }
 function Update-ProfilePreview {
   $selected=[string]$prefs.profile
   foreach($key in $profileMap.Keys){if($ui[$profileMap[$key]].IsChecked){$selected=$key}}
   $boost=$boostChoices[[Math]::Max(0,$ui.BoostMode.SelectedIndex)]
   $fg=$fgChoices[[Math]::Max(0,$ui.BoostFG.SelectedIndex)]
   $console=if($ui.SeriesX.IsChecked){'Series X'}else{'Series S'}
   $picture=Get-V33Picture $selected $script:hardware $console
   $res=$picture.resolution;$dlss=$picture.upscaler_mode;$cap=[int]$picture.frame_rate;$gen=if($picture.frame_generation -eq 'off'){'OFF'}else{$picture.frame_generator.ToUpperInvariant()+' 2x'};$sharp=$picture.upscaler_sharpening;$tex=if($picture.texture_detail -eq 'full'){'Full'}else{'1 niveau inférieur'}
   if($boost -eq 'extreme'){$dlss='performance'}elseif($boost -eq 'smart' -and $selected -eq 'balanced' -and $console -eq 'Series S'){$dlss='balanced'}
   switch($fg){'fsr2'{$gen='FSR 2x'};'dlss2'{$gen='DLSS 2x'};'mvfg2'{$gen='MVFG 2x (exp.)'};'mvfg3'{$gen='MVFG 3x (exp.)'};'mvfg4'{$gen='MVFG 4x (exp.)'};'off'{$gen='OFF'};default{if($fg -match '^dlss[3-6]$'){$gen='DLSS MFG '+$fg.Substring(4)+'x (exp.)'}}}
   $console=if($ui.SeriesX.IsChecked){'Series X'}else{'Series S'}
   $brushes=New-Object System.Windows.Media.BrushConverter
   $ui.QuickSeriesS.Background=$brushes.ConvertFromString($(if($console -eq 'Series S'){'#3C3554'}else{'#121724'}))
   $ui.QuickSeriesX.Background=$brushes.ConvertFromString($(if($console -eq 'Series X'){'#3C3554'}else{'#121724'}))
   
   if($picture.upscaler -eq 'fsr'){$dlss='FSR '+$dlss}else{$dlss='DLSS '+$dlss}
   if($prefs.resolution -ne 'profile'){$res=$prefs.resolution}
   $ui.HomeSummary.Text="$($profileNames[$selected])  •  $console  •  $res  •  $($boostNames[$boost])"
   $engineLabel=([string]$ui.EngineBoost.SelectedItem.Content);$modelLabel=([string]$ui.DlssModel.SelectedItem.Content)
   $ui.ProfilePreview.Text="$res  |  $dlss  |  Plafond $cap FPS réels  |  $gen  |  Netteté $sharp | Textures $tex`nMoteur : $engineLabel | Modèle DLSS : $modelLabel"
   $budget=Get-V33Budget $console $script:hardware ($boost -ne 'off' -and [bool]$ui.BoostMemory.IsChecked)
   if($budget){$ui.ProfilePreview.Text+="`nStreaming : $budget Mio (budget géré au lancement)."}elseif($console -eq 'Series X'){$ui.ProfilePreview.Text+="`nStreaming : budget natif ou manuel conservé."}
   if($prefs.backend -eq 'streamline'){$ui.ProfilePreview.Text+="`nStreamline actif : en cas de crash F10, tester NGX."}
   if($prefs.autotune){$ui.ProfilePreview.Text+="`nAuto-Tuning actif : le prochain essai peut remplacer résolution et DLSS."}

   $marker=Join-Path $runtime 'RTX-v22-profile.txt'
   $applied='';if(Test-Path -LiteralPath $marker){$applied=([string](Get-Content -LiteralPath $marker -Raw -ErrorAction SilentlyContinue)).Trim()}
   $stateFile=Join-Path $runtime 'RTX-v23-boost.json';$sameBoost=$false
   if(Test-Path -LiteralPath $stateFile){try{$state=Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json;$effectiveFG=$fg;$mem=($boost -ne 'off' -and $ui.BoostMemory.IsChecked);$reflex=($boost -ne 'off' -and $ui.BoostReflex.IsChecked);$sameBoost=($state.version -eq 35 -and (($state.resolution -eq $prefs.resolution) -or (!$state.resolution -and $prefs.resolution -eq 'profile')) -and $state.mode -eq $boost -and $state.fg -eq $effectiveFG -and [bool]$state.memory -eq $mem -and [bool]$state.reflex -eq $reflex -and ($state.console -eq $console))}catch{}}
   $ui.ProfilePending.Text=if($applied -eq $selected -and $sameBoost -and !$ui.Reapply.IsChecked){'Profil déjà appliqué. Les changements manuels F10 restent prioritaires.'}else{'Sélection prête : application automatique au prochain lancement.'}
 }
 function Refresh-Hardware {
   $file=Join-Path $runtime 'RTX-v26-hardware.json'
   if(!(Test-Path -LiteralPath $file)){return}
   try {
     $script:hardware=Get-Content -LiteralPath $file -Raw -Encoding UTF8|ConvertFrom-Json
     $h=$script:hardware;$v=if($h.vram_mib -gt 0){('{0:N1} Gio' -f ($h.vram_mib/1024))}else{'VRAM inconnue'}
     $ui.HardwareInfo.Text="$($h.gpu) | $v | Pilote $($h.driver)`n$($h.cpu) | $($h.cores) cœurs / $($h.threads) threads | RAM $($h.ram_gib) Gio`nÉcran : $($h.display)"
     $ui.Recommendation.Text="Base graphique détectée (dans Graphismes) : $($h.resolution) | $($h.upscaler.ToUpperInvariant()) $($h.dlss) | $($h.console)`n$($h.reason)"
     $extra=@()
     if($null -ne $h.ram_free_gib){$extra+="RAM libre : $($h.ram_free_gib) Gio · mémoire virtuelle totale : $($h.virtual_total_gib) Gio"}
     if($null -ne $h.launcher_disk_free_gib){$extra+="SSD / disque du launcher : $($h.launcher_disk_free_gib) Gio libres"}
     if($h.power_plan){$extra+="Alimentation : $($h.power_plan)"}
     if($h.top_ram){$extra+='Processus les plus consommateurs de RAM (aucune fermeture automatique) :';$extra+=@($h.top_ram|ForEach-Object {"$($_.name) — $($_.ram_mib) Mio"})}
     if($extra.Count){$ui.Recommendation.Text+="`n`n"+($extra -join "`n")}
     $ui.HardwareSide.Text="$($h.gpu)";$ui.HardwareSide2.Text="$v · $($h.ram_gib) Gio RAM"
   }catch{Write-Startup ('Analyse non lisible : '+$_.Exception.Message)}
 }
 function Get-ModLabel {
   $dll=Join-Path $runtime 'mods\MenyooDX12.dll';$disabled="$dll.disabled";$stuff=Join-Path $runtime 'mods\menyooStuff'
   $installed=(Test-Path -LiteralPath $stuff -PathType Container) -and ((Test-Path -LiteralPath $dll -PathType Leaf) -or (Test-Path -LiteralPath $disabled -PathType Leaf))
   $log=Join-Path $runtime 'logs\play.log';$loaded=$false
   if(Test-Path -LiteralPath $log){try{$loaded=[bool](Select-String -LiteralPath $log -Pattern '(?i)mod loaded.*MenyooDX12|MenyooDX12.*mod loaded|\bMod MenyooDX12 loaded\b' -List -ErrorAction Stop)}catch{}}
   $detail=if(!$installed){'Non installé'}elseif(Test-Path -LiteralPath $dll -PathType Leaf){'Installé · DLL activée'}else{'Installé · DLL désactivée'}
   if($loaded){$detail+=' · Chargement confirmé (dernière session)'}else{$detail+=' · Chargement en jeu non confirmé'}
   if($ui.ModEnabled.IsChecked){$detail+=' · Activé au prochain lancement'}else{$detail+=' · Désactivé au prochain lancement'}
   $ui.ModDetail.Text=$detail
   if(!$ui.ModEnabled.IsChecked){return 'Désactivé au prochain lancement'}
   if($installed -and (Test-Path -LiteralPath $dll)){if($loaded){return 'Installé · chargé (dernière session)'};return 'Installé · activé'}
   if($installed){return 'Installé · activation prévue'}
   return 'Installation au lancement'
 }
 function Refresh-Status {
   $ui.TuneStatus.Text='Auto-Tuning : aucun essai enregistre.'
   $tp=Join-Path $runtime 'logs\v30-tuning-plan.json'
   if(Test-Path -LiteralPath $tp){try{$t=Get-Content -LiteralPath $tp -Raw -Encoding UTF8|ConvertFrom-Json;$ui.TuneStatus.Text=('Dernier plan : '+$t.label+' | '+$t.phase+' | '+$t.valid_runs+'/'+$t.required_runs+' avant ce lancement. '+$t.reason)}catch{}}
   $tl=Join-Path $runtime 'logs\v30-tuning-last.json';if(Test-Path -LiteralPath $tl){try{$last=Get-Content -LiteralPath $tl -Raw -Encoding UTF8|ConvertFrom-Json;$ui.TuneStatus.Text+=(' | Dernier essai '+$last.candidate+' : '+$(if($last.valid){'valide'}else{'non retenu'})+' ; '+$last.samples+' mesures ; '+$last.fps+' FPS.')}catch{}}
   $nv=$null;$report=$null
   $pmFile=Join-Path $runtime 'logs\presentmon-summary.json';$pmText='';if(Test-Path -LiteralPath $pmFile){try{$pm=Get-Content -LiteralPath $pmFile -Raw -Encoding UTF8|ConvertFrom-Json;$pmText="`nPresentMon : p99 des intervalles de present $($pm.p99_present_interval_ms) ms ($($pm.samples) mesures, capture separee)."}catch{}}
   Refresh-Hardware
   $nvFile=Join-Path $runtime 'logs\v29-system.json';if(Test-Path -LiteralPath $nvFile){try{$nv=Get-Content -LiteralPath $nvFile -Raw -Encoding UTF8|ConvertFrom-Json;$ui.NvidiaStatus.Text="HAGS : $($nv.hags)`nEcran (maximum detecte) : $($nv.refresh_hz) Hz`nMarge de commit : $($nv.commit_free_gib) Gio`nStreamline signe : $($nv.streamline_ready)`nShader Heap : $($nv.heap_output)"}catch{}}
   $heapRecord=Join-Path $runtime 'logs\v31-heap.json'
   $ui.HeapStatus.Text='Valeur non vérifiée. Utilise Lire le statut NVIDIA.'
   if($nv -and $nv.heap_output){$ui.HeapStatus.Text=([string]$nv.heap_output).Trim()}
   if((Test-Path -LiteralPath $heapRecord) -and (!(Test-Path -LiteralPath $nvFile) -or (Get-Item -LiteralPath $heapRecord).LastWriteTimeUtc -ge (Get-Item -LiteralPath $nvFile).LastWriteTimeUtc)){try{$hr=Get-Content -LiteralPath $heapRecord -Raw -Encoding UTF8|ConvertFrom-Json;$ui.HeapStatus.Text=('Dernière demande : '+$hr.requested_mib+' Mio · '+$hr.state+"`n"+$hr.after);if($hr.error){$ui.HeapStatus.Text+="`n"+$hr.error}}catch{}}
   $slDir=Join-Path $runtime 'bin\streamline';$slMissing=@(foreach($name in 'sl.interposer.dll','sl.common.dll','sl.dlss_g.dll','sl.reflex.dll','sl.pcl.dll','nvngx_dlssg.dll'){if(!(Test-Path -LiteralPath (Join-Path $slDir $name) -PathType Leaf)){$name}})
   $ui.StreamlineStatus.Text=if($slMissing.Count){'Non complet · '+(6-$slMissing.Count)+'/6 DLL présentes'}else{'6/6 DLL présentes · signatures contrôlées par le moteur au lancement'}
   $slRecord=Join-Path $runtime 'logs\v31-streamline.json';if(!$slMissing.Count -and (Test-Path -LiteralPath $slRecord)){try{$sr=Get-Content -LiteralPath $slRecord -Raw -Encoding UTF8|ConvertFrom-Json;$ui.StreamlineStatus.Text+=' · dernière installation vérifiée : '+$sr.version}catch{}}
   $engineTag='v1.3.0';$engineState=Join-Path $runtime 'RTX-v35-engine.json';if(Test-Path -LiteralPath $engineState){try{$engineTag=(Get-Content -LiteralPath $engineState -Raw|ConvertFrom-Json).tag}catch{}}
   $ui.EngineStatus.Text=if(Test-Path -LiteralPath (Join-Path $runtime 'bin\larp.exe')){"$engineTag · présent"}else{'Moteur manquant'}
   $modTag='non installé';$modState=Join-Path $runtime 'RTX-menyoo-install.json';if(Test-Path -LiteralPath $modState){try{$modTag=(Get-Content -LiteralPath $modState -Raw|ConvertFrom-Json).version}catch{}}
   $ui.UpdateStatus.Text="Moteur installé : $engineTag  |  Menyoo : $modTag`nVérification automatique au démarrage ou manuelle."
   $releaseReport=Join-Path $runtime 'logs\v35-updates.json';if(Test-Path -LiteralPath $releaseReport){try{$u=Get-Content -LiteralPath $releaseReport -Raw|ConvertFrom-Json;$ui.UpdateStatus.Text="Moteur installé : $engineTag  |  Menyoo : $modTag`nStable NVIDIA : $($u.stable)  |  RC NVIDIA : $($u.preview)  |  Menyoo : $($u.menyoo)`nDernière vérification : $($u.checked)";if($u.errors.Count){$ui.UpdateStatus.Text+="`n"+($u.errors -join "`n")}}catch{}}

   $hubReleases=Join-Path $root 'Engines\releases.json'
   if(Test-Path -LiteralPath $hubReleases){try{if(!(Test-Path -LiteralPath $releaseReport) -or (Get-Item -LiteralPath $hubReleases).LastWriteTimeUtc -gt (Get-Item -LiteralPath $releaseReport).LastWriteTimeUtc){$all=@(Get-Content -LiteralPath $hubReleases -Raw -Encoding UTF8|ConvertFrom-Json);$lr=$all|Where-Object {$_.id -eq 'larp'}|Select-Object -First 1;$mr=$all|Where-Object {$_.id -eq 'mod'}|Select-Object -First 1;if($lr -and $mr){$ui.UpdateStatus.Text="Moteur installé : $engineTag  |  Menyoo : $modTag`nStable NVIDIA : $($lr.stable)  |  RC NVIDIA : $($lr.preview)  |  Menyoo : $($mr.stable)";if($lr.error){$ui.UpdateStatus.Text+="`nNVIDIA : $($lr.error)"};if($mr.error){$ui.UpdateStatus.Text+="`nMenyoo : $($mr.error)"}}}}catch{}}
   $data=Join-Path $runtime 'data\7952987A'; $ui.SaveStatus.Text=if((Test-Path -LiteralPath (Join-Path $data 'saves')) -and (Test-Path -LiteralPath (Join-Path $data 'storage'))){'Données présentes'}else{'Import au lancement'}
   $ui.ModStatus.Text=Get-ModLabel
   $ui.ModUpdateDetail.Text=$ui.UpdateStatus.Text
   Update-ProfilePreview
   $log=Join-Path $runtime 'logs\play.log';$ui.LastMetrics.Text='Aucune session mesurée.'
   if(Test-Path -LiteralPath $log){
     $tail=@(Get-Content -LiteralPath $log -Tail 6000 -ErrorAction SilentlyContinue)
     $culture=[Globalization.CultureInfo]::InvariantCulture
     $samples=@(foreach($line in $tail){if($line -match '(?i)(\d+(?:\.\d+)?)\s+fps,\s*(\d+(?:\.\d+)?)\s+ms/frame.*?,\s*(\d+) draws/frame' -and [int]$Matches[3] -ge 1000){[double]::Parse($Matches[1],$culture)}})
     $display=@(foreach($line in $tail){if($line -match 'pictures shown\s+(\d+(?:\.\d+)?)\s+a second'){[double]::Parse($Matches[1],$culture)}})
     if($samples.Count){$mean=($samples|Measure-Object -Average).Average;$minimum=($samples|Measure-Object -Minimum).Minimum;$ui.LastMetrics.Text=('FPS réels : moyenne {0:N1} · minimum des échantillons {1:N1} ({2} mesures, scènes à ≥ 1000 draws/image).' -f $mean,$minimum,$samples.Count)}else{$ui.LastMetrics.Text='Pas assez de mesures FPS de scènes complexes dans le journal.'}
     if($display.Count){$ui.LastMetrics.Text+=('`nFPS affichés avec FG : {0:N1} en moyenne ({1} mesures, fenêtres possiblement différentes).' -f ($display|Measure-Object -Average).Average,$display.Count).Replace('`n',[Environment]::NewLine)}
     if($script:hardware -and $samples.Count -gt 2){$ui.Recommendation.Text+=('`nDernière session : {0:N1} FPS réels (proxy scènes complexes). Comparer les profils dans la même scène et avec le même FG.' -f $mean).Replace('`n',[Environment]::NewLine)}
   }
   $reportFile=Join-Path $runtime 'logs\engine-session.json'
   if(Test-Path -LiteralPath $reportFile -PathType Leaf){try{$report=Get-Content -LiteralPath $reportFile -Raw -Encoding UTF8|ConvertFrom-Json;$ui.LastMetrics.Text+="`nEngine Boost : $($report.mode) | FG demandé : $($report.requested_fg) | FG préparé : $($report.effective_request_fg)`nÉtat FG moteur : $($report.reported_generation_state)`nMédiane FPS réels : $($report.median_real_fps) | Médiane des temps échantillonnés : $($report.median_sample_ms) ms. Voir engine-evidence.log pour les confirmations moteur."}catch{}}

   if($pmText){$ui.LastMetrics.Text+=$pmText}
   if($nv -and $nv.refresh_hz -and $report -and $report.real_samples -ge 5 -and $report.median_real_fps -gt 0){
     $native=[double]$report.median_real_fps;$hz=[double]$nv.refresh_hz
     $m=if($native -lt 30){1}elseif($native -lt 45){2}else{[math]::Min(3,[math]::Max(1,[math]::Floor($hz/$native)))}
     $ui.LastMetrics.Text+="`nSmart MFG : essai prudent ${m}x (indicatif ; ecran max detecte $hz Hz, derniere session $native FPS reels). Ne change pas le mode automatiquement."
   }

 }
 function Set-Section([string]$group,[string]$section){
   $brushes=New-Object System.Windows.Media.BrushConverter
   switch($group){
     'graphics' {$sections=[ordered]@{profiles='ProfileChoices';advanced='BoostPanel'};$tabs=[ordered]@{profiles='GraphicsProfilesTab';advanced='GraphicsAdvancedTab'};$script:graphicsSection=$section}
     'nvidia' {$sections=[ordered]@{components='NvidiaComponents';system='NvidiaSystem';recovery='NvidiaRecovery'};$tabs=[ordered]@{components='NvidiaComponentsTab';system='NvidiaSystemTab';recovery='NvidiaRecoveryTab'}}
     'metrics' {$sections=[ordered]@{metrics='MetricsSection';benchmark='BenchmarkSection';tools='ToolsSection'};$tabs=[ordered]@{metrics='MetricsTab';benchmark='BenchmarkTab';tools='ToolsTab'}}
   }
   foreach($key in $sections.Keys){
     $ui[$sections[$key]].Visibility=if($key -eq $section){'Visible'}else{'Collapsed'}
     $ui[$tabs[$key]].Background=$brushes.ConvertFromString($(if($key -eq $section){'#3C3554'}else{'#121724'}))
     $ui[$tabs[$key]].Foreground=$brushes.ConvertFromString($(if($key -eq $section){'#F6DCFF'}else{'#BAC4DA'}))
   }
   $ui.PageScroll.ScrollToTop()
 }
 function Select-Page([string]$name){
   if($script:hubBusy -and $name -ne 'Engines'){return}
   if($script:job -and $name -eq 'Engines'){return}
   $script:page=$name
   $ui.NativeNavigation.Visibility=if($name -eq 'Engines'){'Collapsed'}else{'Visible'};$ui.NativeActivity.Visibility=$ui.NativeNavigation.Visibility;$ui.WorkspaceCaption.Text=if($name -eq 'Engines'){Get-VIText 'BIBLIOTHÈQUE'}else{'LARPCITY · NVIDIA'}
   $ui.PageScroll.Visibility=if($name -eq 'Engines'){'Collapsed'}else{'Visible'}
   $headings=@{Engines=@('Moteurs','Bibliotheque, versions et mods');Home=@('LarpCity NVIDIA','Ton espace de jeu dédié');Profiles=@('Graphismes','Qualité, fluidité et moteur');Adaptive=@('Centre NVIDIA','Pilote, composants et système');Saves=@('Progression','Sauvegardes et import');Mods=@('Mods','Bibliothèque et compatibilité');Diagnostics=@('Performances','Mesures, essais et diagnostics');Settings=@('Paramètres','Installation et maintenance')}
   $ui.PageTitle.Text=Get-VIText $headings[$name][0];$ui.PageSubtitle.Text=Get-VIText $headings[$name][1]
   if(!$script:job){Store-Preferences}
   $brushes=New-Object System.Windows.Media.BrushConverter
   foreach($p in $pages){
     $ui[($p+'Page')].Visibility=if($p -eq $name){[System.Windows.Visibility]::Visible}else{[System.Windows.Visibility]::Collapsed}
     $color=if($p -eq $name){'#3C3554'}else{'#111522'}
     $ui[('Nav'+$p)].Background=$brushes.ConvertFromString($color)
   }
   $ui.PageScroll.ScrollToTop()
   if($name -eq 'Engines' -and !$SelfTest){Show-EmbeddedHub}
   if(!$script:job){$fade=New-Object System.Windows.Media.Animation.DoubleAnimation;$fade.From=0.65;$fade.To=1.0;$fade.Duration=[System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(180));$ui[($name+'Page')].BeginAnimation([System.Windows.UIElement]::OpacityProperty,$fade)}
   if(!$script:job -and $name -ne 'Engines'){try{Refresh-Status}catch{Write-Startup ('Statuts indisponibles : '+$_.Exception.Message)}}
 }
 $wizardPages=@('Settings','Profiles','Saves','Profiles','Mods','Home')
 $wizardTitles=@('Dossier du jeu','Qualité graphique','Ta progression','FPS Boost','Mods','Prêt à jouer')
 $wizardHints=@('Sélectionne les fichiers du jeu existant, puis le mode console.','Choisis un profil. Tu pourras le modifier plus tard.','Conserve la progression présente ou importe une sauvegarde compatible. Si le dossier est vierge, la sauvegarde fournie sera importée automatiquement.','Choisis le boost et la génération des images. Les options expérimentales restent facultatives.','Active Menyoo si tu le souhaites. Son installation se fera au lancement.','Tes choix sont mémorisés. Le jeu se lance avec ton cache actuel.')
 function Show-WizardStep {
   $n=$script:wizardStep
   if($n -lt 0){return}
   $ui.WizardBar.Visibility='Visible';$ui.WizardTitle.Text=('{0}/6 — {1}' -f ($n+1),$wizardTitles[$n]);$ui.WizardHint.Text=$wizardHints[$n];$ui.WizardProgress.Value=$n+1
   $ui.WizardBack.IsEnabled=($n -gt 0);$ui.WizardNext.Content=if($n -eq 5){'Terminer et jouer'}else{'Suivant'}
   Set-Section 'graphics' $(if($n -eq 3){'advanced'}else{'profiles'});$ui.GraphicsProfilesTab.IsEnabled=$false;$ui.GraphicsAdvancedTab.IsEnabled=$false
   foreach($p in $pages){$ui[('Nav'+$p)].IsEnabled=$false}
   $ui.OpenWizard.Visibility='Collapsed';$ui.Play.Visibility='Collapsed'
   Select-Page $wizardPages[$n]
 }
 function Close-Wizard {
   $script:wizardStep=-1;$ui.WizardBar.Visibility='Collapsed';Set-Section 'graphics' 'profiles';$ui.GraphicsProfilesTab.IsEnabled=$true;$ui.GraphicsAdvancedTab.IsEnabled=$true;$ui.OpenWizard.Visibility='Visible';$ui.Play.Visibility='Visible'
   foreach($p in $pages){$ui[('Nav'+$p)].IsEnabled=$true}
   Select-Page 'Home'
 }
 function Next-Wizard {
   if($script:job){return}
   Store-Preferences
   if($script:wizardStep -eq 0 -and (!$prefs.game -or !(Test-Path -LiteralPath (Join-Path $prefs.game 'game_scarlett_master.exe') -PathType Leaf))){if(!(Choose-Game)){return}}
   if($script:wizardStep -eq 5){$prefs.wizarddone=$true;Store-Preferences;Close-Wizard;Start-JobAction 'launch';return}
   $script:wizardStep++;Show-WizardStep
 }
 function Pick-Folder([string]$title,[string]$initial=''){
   $dialog=New-Object Windows.Forms.FolderBrowserDialog;$dialog.Description=$title;$dialog.ShowNewFolderButton=$false
   if($initial -and (Test-Path -LiteralPath $initial -PathType Container)){$dialog.SelectedPath=$initial}
   try {if($dialog.ShowDialog() -eq [Windows.Forms.DialogResult]::OK){return $dialog.SelectedPath}}finally{$dialog.Dispose()}
 }
 function Choose-Game {
   $path=Pick-Folder 'Sélectionne le dossier contenant game_scarlett_master.exe' $ui.GamePath.Text
   if(!$path){return $false}
   if(!(Test-Path -LiteralPath (Join-Path $path 'game_scarlett_master.exe') -PathType Leaf)){[Windows.MessageBox]::Show($win,'Ce dossier ne contient pas game_scarlett_master.exe.','Dossier du jeu','OK','Warning')|Out-Null;return $false}
   $ui.GamePath.Text=$path;Store-Preferences;return $true
 }
 function Open-Folder([string]$path){if(!(Test-Path -LiteralPath $path)){New-Item -ItemType Directory -Path $path -Force|Out-Null};Start-Process explorer.exe -ArgumentList ('"'+$path+'"') }
 function Set-Busy([bool]$busy){ foreach($n in 'Play','QuickProfiles','ImportBundled','ImportOther','InstallMod','Verify','ChooseGame','Export','Reapply','ModEnabled','Telemetry','SeriesS','SeriesX','PBalanced','PAdaptive','PQuality','PPerformance','PAction','PDiagnostic','QuickSeriesS','QuickSeriesX','BoostMode','BoostFG','BoostMemory','BoostReflex','ImportZip','OpenWizard','WizardNext','WizardBack','WizardCancel','AnalyzePC','ApplyAuto','QuickAuto','PcBoost','EngineBoost','DlssModel','OutputResolution','FgBackend','SkipIntro','CheckNvidia','Heap2048','Heap1024','SafeLaunch','CompareRuns','BenchScene','Quick1080','AutoTune','LiveOverlay','StreamlineLink','StreamlineZip','UseStreamline','UseNgx','InstallPresentMon','HeapHelp','PowerHigh','PowerRestore','PresentMonLink','CheckUpdates','UpdateStable','UpdatePreview','UpdateMod','RollbackEngine','RollbackMod','AutoUpdates','ModUpdateDirect','ModCheckDirect','ModRollbackDirect','NavEngines'){ $ui[$n].IsEnabled=!$busy };$ui.Progress.Visibility=if($busy){'Visible'}else{'Collapsed'};if($busy){$ui.ShowActivity.IsChecked=$true;$ui.Details.Visibility='Visible'};if($busy){$carousel.Stop()}else{$carousel.Start();if($script:wizardStep -ge 0){$ui.WizardBack.IsEnabled=($script:wizardStep -gt 0)}} }
 function Start-JobAction([string]$action,[string]$source=''){
   if($script:job -or $script:hubBusy){return};Store-Preferences
   if($action -eq 'launch' -and (!$prefs.game -or !(Test-Path -LiteralPath (Join-Path $prefs.game 'game_scarlett_master.exe') -PathType Leaf))){if(!(Choose-Game)){return}}
   if($action -eq 'launch' -and $prefs.autotune -and !$prefs.scene){Select-Page 'Diagnostics';Set-Section 'metrics' 'benchmark';throw 'Indique un nom de parcours avant de lancer Auto-Tuning.'}
   if($action -eq 'launch' -and $prefs.console -eq 'Series X'){if([Windows.MessageBox]::Show($win,'Series X : budget natif par défaut. La charge mémoire peut rester plus élevée que le mode Series S. Continuer ?','Mode expérimental','YesNo','Warning') -ne 'Yes'){return}}
   $session=Join-Path $root 'studio-logs';New-Item -ItemType Directory -Path $session -Force|Out-Null
   $id=(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,6)
   $script:request=Join-Path $session "$id.json";$script:stdout=Join-Path $session "$id.log";$script:stderr=Join-Path $session "$id.err.log"
   $r=[ordered]@{autoupdates=$prefs.autoupdates;autotune=$prefs.autotune;overlay=$prefs.overlay;action=$action;source=$source;game=$prefs.game;profile=$prefs.profile;console=$prefs.console;mod=$prefs.mod;telemetry=$prefs.telemetry;reapply=[bool]$ui.Reapply.IsChecked;boost=$prefs.boost;boostfg=$prefs.boostfg;boostmemory=$prefs.boostmemory;boostreflex=$prefs.boostreflex;pcboost=$prefs.pcboost;engineboost=$prefs.engineboost;dlssmodel=$prefs.dlssmodel;resolution=$prefs.resolution;backend=$prefs.backend;skipintro=$prefs.skipintro;scene=$prefs.scene}
   $screen=[Windows.Forms.Screen]::PrimaryScreen.Bounds;$r['screenwidth']=$screen.Width;$r['screenheight']=$screen.Height
   [IO.File]::WriteAllText($script:request,($r|ConvertTo-Json),$utf8)
   $worker=Join-Path $runtime 'v22-worker.ps1'
   $args_='-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+$worker+'" -Request "'+$script:request+'"'
   $script:job=Start-Process -FilePath powershell.exe -ArgumentList $args_ -WorkingDirectory $runtime -WindowStyle Hidden -RedirectStandardOutput $script:stdout -RedirectStandardError $script:stderr -PassThru
   try {$script:jobHandle=$script:job.Handle}catch{$script:jobHandle=$null}
   $script:jobStarted=Get-Date;$ui.ActivityTitle.Text= switch($action){'heap'{'NVIDIA · Shader Heap'} 'streamline'{'NVIDIA · Installation Streamline'} 'presentmon'{'Performances · PresentMon'} 'launch'{'Session de jeu'} default{'Activité du launcher'}};$ui.ActivityTime.Text='00:00';$ui.Progress.IsIndeterminate=$true;$script:gameObserved=$false;$script:priorityDone=$false;$script:jobAction=$action;$ui.Status.Foreground=([System.Windows.Media.BrushConverter]::new()).ConvertFromString('#F3B9DE');$ui.Status.Text=if($action -eq 'launch'){'Préparation du jeu…'}else{'Opération en cours…'};$ui.Details.Text='Vérification en cours. Les étapes apparaissent ici.';Set-Busy $true
   $poll.Start()
 }
 function Invoke-Safe([scriptblock]$action){try{& $action}catch{$ui.Status.Text='Erreur';$ui.Details.Text=$_.Exception.Message;$ui.ShowActivity.IsChecked=$true;[Windows.MessageBox]::Show($win,$_.Exception.Message,'LARP Studio','OK','Error')|Out-Null}}
 Write-Startup 'Initialisation des timers et des commandes'
 $carousel=New-Object System.Windows.Threading.DispatcherTimer;$carousel.Interval=[TimeSpan]::FromSeconds(7);$carousel.Add_Tick({if($script:page -eq 'Home' -and !$script:job){$script:slide=($script:slide+1)%3;Show-Image}})
 $poll=New-Object System.Windows.Threading.DispatcherTimer;$poll.Interval=[TimeSpan]::FromSeconds(2);$poll.Add_Tick({
    if(!$script:job){$poll.Stop();return}
    try {
      $ui.ActivityTime.Text=((Get-Date)-$script:jobStarted).ToString('hh\:mm\:ss')
      $script:job.Refresh()
      if(Test-Path -LiteralPath $script:stdout){
        $raw=@(Get-Content -LiteralPath $script:stdout -Encoding UTF8 -Tail 24 -ErrorAction SilentlyContinue)
        $last=@($raw | Where-Object {$_ -notmatch '^STUDIO_'})
        if($last.Count){$ui.Details.Text=($last -join [Environment]::NewLine);$ui.Details.ScrollToEnd()}
        if($script:jobAction -in 'streamline','updates','update-engine','update-rc','update-mod'){
          $mark=@($raw|Where-Object {$_ -match '^STUDIO_PROGRESS='}|Select-Object -Last 1)
          if($mark.Count){if($mark[0] -match '^STUDIO_PROGRESS=(\d+)$'){$ui.Progress.IsIndeterminate=$false;$ui.Progress.Value=[int]$Matches[1];$ui.Status.Text='Téléchargement officiel · '+$Matches[1]+' %'}else{$ui.Progress.IsIndeterminate=$true;$ui.Status.Text='Vérification et installation…'}}
        }
        if($script:jobAction -eq 'heap' -and !$script:job.HasExited){$ui.Status.Text='Shader Heap · autorisation ou vérification NVIDIA';if($last.Count){$ui.Status.Text=$last[-1]}}
      }
      if(!$script:job.HasExited){if($script:jobAction -eq 'launch' -and (Get-Process -Name larp -ErrorAction SilentlyContinue)){$script:gameObserved=$true;
        if($prefs.pcboost -and !$script:priorityDone){
          $expected=[IO.Path]::GetFullPath((Join-Path $runtime 'bin\larp.exe'))
          foreach($proc in @(Get-Process -Name larp -ErrorAction SilentlyContinue)){
            try {
              if($proc.Path -ine $expected){continue}
              $script:priorityDone=$true;$before=[string]$proc.PriorityClass
              if($proc.PriorityClass -eq [Diagnostics.ProcessPriorityClass]::Normal -or $proc.PriorityClass -eq [Diagnostics.ProcessPriorityClass]::BelowNormal -or $proc.PriorityClass -eq [Diagnostics.ProcessPriorityClass]::Idle){$proc.PriorityClass=[Diagnostics.ProcessPriorityClass]::AboveNormal}
              $rec=[ordered]@{timestamp=(Get-Date -Format o);enabled=$true;pid=$proc.Id;before=$before;after=[string]$proc.PriorityClass;status='Priorite de session appliquee';changes='Aucun changement global Windows'}
              [IO.File]::WriteAllText((Join-Path $runtime 'logs\pc-session.json'),($rec|ConvertTo-Json),$utf8)
            }catch{Write-Startup ('Priorite non modifiee : '+$_.Exception.Message);$script:priorityDone=$true}
          }
        }
        $ui.Status.Text='Jeu en cours · suivre les shaders dans le jeu';if($win.WindowState -ne 'Minimized' -and !$script:minimized){$script:minimized=$true;$win.WindowState='Minimized'}};return}
      $exitCode=$null;try{$script:job.WaitForExit();$exitCode=$script:job.ExitCode}catch{}
      $script:job.Dispose();$script:job=$null;$script:jobHandle=$null;$poll.Stop();Set-Busy $false
      $engineExit=$null;$workerResult=$null;$output=@()
      if(Test-Path -LiteralPath $script:stdout){
        $output=@(Get-Content -LiteralPath $script:stdout -Encoding UTF8 -ErrorAction SilentlyContinue)
        foreach($line in $output){if($line -match '^\s*STUDIO_ENGINE_EXIT=(-?\d+)\s*$'){$engineExit=[long]$Matches[1]};if($line -match '^\s*STUDIO_WORKER_RESULT=([01])\s*$'){$workerResult=[int]$Matches[1]}}
      }
      if($null -ne $workerResult){$exitCode=$workerResult}
      if($script:jobAction -eq 'launch'){$win.WindowState='Normal';$win.Activate()|Out-Null;$script:minimized=$false;if($engineExit -eq 0 -or $exitCode -eq 0){$ui.Reapply.IsChecked=$false}}
      $brushes=New-Object Windows.Media.BrushConverter
      if($script:jobAction -eq 'launch' -and ($exitCode -eq 0 -or $engineExit -eq 0)){
        $ui.Status.Text='Session terminée · prêt à rejouer';$ui.Status.Foreground=$brushes.ConvertFromString('#BDE68A');$ui.Details.Text=if($workerResult -eq 1){'Jeu terminé correctement ; une opération annexe a échoué. Voir le journal.'}else{'Retour au launcher. Diagnostics dans leur onglet.'}
      }elseif($script:jobAction -eq 'launch' -and $script:gameObserved){
        $ui.Status.Text='Session terminée · diagnostic disponible';$ui.Status.Foreground=$brushes.ConvertFromString('#F4C887');$ui.Details.Text="Code moteur : $engineExit. En cas de fermeture manuelle, aucune action nécessaire. En cas de crash, consulter le journal."
      }elseif($exitCode -eq 0){$ui.Status.Text='Terminé · opération réussie';$ui.Status.Foreground=$brushes.ConvertFromString('#BDE68A');if($script:jobAction -in 'heap','streamline','system','presentmon','power-high','power-restore','updates','update-engine','update-rc','update-mod','rollback-engine','rollback-mod'){$ui.Details.Text=(@($output|Where-Object {$_ -notmatch '^STUDIO_' }|Select-Object -Last 12) -join [Environment]::NewLine)}else{$ui.Details.Text='Opération terminée. Journal complet disponible.'}}
      else{
        $ui.Status.Text=if($null -eq $exitCode){'Résultat non confirmé'}else{"Échec (code $exitCode)"};$ui.Status.Foreground=$brushes.ConvertFromString('#FFA4B4')
        if(Test-Path -LiteralPath $script:stderr){$err=@(Get-Content -LiteralPath $script:stderr -Encoding UTF8 -Tail 5 -ErrorAction SilentlyContinue);if($err.Count){$ui.Details.Text+=([Environment]::NewLine+($err -join [Environment]::NewLine))}}
        if($null -ne $exitCode){[Windows.MessageBox]::Show($win,$ui.Details.Text+"`n`nJournal : $script:stdout",'Opération interrompue','OK','Warning')|Out-Null}
      }
      if($script:jobAction -eq 'compare' -and (Test-Path -LiteralPath $script:stdout)){$ui.BenchResult.Text=(@(Get-Content -LiteralPath $script:stdout -Encoding UTF8|Where-Object {$_ -notmatch '^STUDIO_'}) -join [Environment]::NewLine)}
      Refresh-Status
    }catch{$ui.Status.Text='Erreur de suivi · consulter le journal';$ui.Details.Text=$_.Exception.Message;Write-Startup ('Suivi V31 : '+$_.Exception.Message);if(!$script:job){$poll.Stop();Set-Busy $false}}
 })
 function Select-AutoBoost { if(!$script:job){Select-Page 'Profiles';Set-Section 'graphics' 'profiles'} }
 $ui.AnalyzePC.Add_Click({Invoke-Safe {Start-JobAction 'analyze'}})
 $ui.ApplyAuto.Add_Click({Invoke-Safe {Select-AutoBoost}})
 $ui.QuickAuto.Add_Click({Invoke-Safe {Select-Page 'Adaptive';Set-Section 'nvidia' 'system';if(!$script:hardware){Start-JobAction 'analyze'}}})
 $ui.PcBoost.Add_Click({Invoke-Safe {Store-Preferences}})
 $ui.V41NativeKeys.Add_Click({Invoke-Safe {if($script:job){throw 'Operation en cours.'};Show-V41KeyDialog 'larp' $runtime}})
 $ui.ModEnabled.Add_Click({Invoke-Safe {Store-Preferences;$ui.ModStatus.Text=Get-ModLabel}})
 $ui.OpenLastLog.Add_Click({Invoke-Safe {if($script:stdout -and (Test-Path -LiteralPath $script:stdout)){Start-Process notepad.exe -ArgumentList ('"'+$script:stdout+'"')}else{Open-Folder (Join-Path $root 'studio-logs')}}})
 $ui.QuickProfiles.Add_Click({Invoke-Safe {Select-Page 'Profiles';Set-Section 'graphics' 'profiles'}})
 foreach($key in $profileMap.Keys){$ui[$profileMap[$key]].Add_Checked({if(!$script:job){Invoke-Safe {Store-Preferences;Update-ProfilePreview}}})}
 $ui.BoostMode.Add_SelectionChanged({if(!$script:job){Invoke-Safe {Store-Preferences;Update-ProfilePreview}}})
 $ui.BoostFG.Add_SelectionChanged({if(!$script:job){Invoke-Safe {Store-Preferences;Update-ProfilePreview}}})
 foreach($name in 'EngineBoost','DlssModel','OutputResolution','FgBackend'){$ui[$name].Add_SelectionChanged({if(!$script:job){Invoke-Safe {Store-Preferences;Update-ProfilePreview}}})}
 foreach($name in 'BoostMemory','BoostReflex','Reapply','SkipIntro'){$ui[$name].Add_Click({if(!$script:job){Invoke-Safe {Store-Preferences;Update-ProfilePreview}}})}
 foreach($name in 'SeriesS','SeriesX'){$ui[$name].Add_Checked({if(!$script:job){Invoke-Safe {Store-Preferences;Update-ProfilePreview}}})}
 $ui.QuickSeriesS.Add_Click({Invoke-Safe {$ui.SeriesS.IsChecked=$true;Store-Preferences;Update-ProfilePreview}})
 $ui.QuickSeriesX.Add_Click({Invoke-Safe {$ui.SeriesX.IsChecked=$true;Store-Preferences;Update-ProfilePreview}})
 $ui.Quick1080.Add_Click({Invoke-Safe {$ui.PQuality.IsChecked=$true;$ui.BoostMode.SelectedIndex=0;$ui.OutputResolution.SelectedIndex=2;Store-Preferences;Update-ProfilePreview}})
 $ui.CheckNvidia.Add_Click({Invoke-Safe {Start-JobAction 'system'}})
 $ui.Heap2048.Add_Click({Invoke-Safe {if([Windows.MessageBox]::Show($win,'Modifier le Shader Heap du profil NVIDIA LARP à 2048 Mio ? Note la valeur actuelle avant de continuer.','Autorisation','YesNo','Warning') -eq 'Yes'){Start-JobAction 'heap' '2048'}}})
 $ui.Heap1024.Add_Click({Invoke-Safe {if([Windows.MessageBox]::Show($win,'Modifier le Shader Heap du profil NVIDIA LARP à 1024 Mio ?','Autorisation','YesNo','Warning') -eq 'Yes'){Start-JobAction 'heap' '1024'}}})
 $ui.StreamlineLink.Add_Click({Invoke-Safe {if([Windows.MessageBox]::Show($win,'Télécharger le SDK officiel NVIDIA Streamline 2.14.16 (263 Mio) et installer les six DLL signées ? Le SDK est soumis aux conditions NVIDIA. Les DLL existantes seront sauvegardées.','Streamline officiel','YesNo','Question') -eq 'Yes'){Start-JobAction 'streamline'}}})
 $ui.StreamlineZip.Add_Click({Invoke-Safe {$dlg=New-Object Microsoft.Win32.OpenFileDialog;$dlg.Filter='SDK NVIDIA officiel (*.zip)|*.zip';if($dlg.ShowDialog($win)) {Start-JobAction 'streamline' $dlg.FileName}}})
 $ui.UseStreamline.Add_Click({Invoke-Safe {
    if($script:job){return}
    $dir=Join-Path $runtime 'bin\streamline';foreach($name in 'sl.interposer.dll','sl.common.dll','sl.dlss_g.dll','sl.reflex.dll','sl.pcl.dll','nvngx_dlssg.dll'){if(!(Test-Path -LiteralPath (Join-Path $dir $name) -PathType Leaf)){throw 'Installe Streamline avant de choisir ce backend.'}}
    if([Windows.MessageBox]::Show($win,'Utiliser Streamline avec DLSS Frame Generation 2x pour le premier essai ? Les signatures seront vérifiées au démarrage et NGX reste le mode de secours.','Backend DLSS','YesNo','Question') -eq 'Yes'){
      $ui.BoostFG.SelectedIndex=[Array]::IndexOf($fgChoices,'dlss2');$ui.FgBackend.SelectedIndex=[Array]::IndexOf($backendChoices,'streamline');Store-Preferences;Update-ProfilePreview;$ui.Status.Text='Streamline demandé pour le prochain lancement';$ui.Details.Text='DLSS FG 2x sélectionné. Les réglages graphiques et le cache restent disponibles.'
    }
 }})
 $ui.UseNgx.Add_Click({Invoke-Safe {if(!$script:job){$ui.FgBackend.SelectedIndex=[Array]::IndexOf($backendChoices,'ngx');Store-Preferences;Update-ProfilePreview;$ui.Status.Text='NGX demandé pour le prochain lancement'}}})
 $ui.ShowActivity.Add_Checked({$ui.Details.Visibility='Visible'})
 $ui.ShowActivity.Add_Unchecked({$ui.Details.Visibility='Collapsed'})
 $ui.InstallPresentMon.Add_Click({Invoke-Safe {Start-JobAction 'presentmon'}})
 $ui.PresentMonLink.Add_Click({Invoke-Safe {Start-JobAction 'presentmon'}})
 $ui.HeapHelp.Add_Click({Invoke-Safe {if(!$script:job){Start-Process explorer.exe -ArgumentList ('/select,"'+(Join-Path $root 'SHADER-HEAP-ADMIN.cmd')+'"');$ui.Status.Text='Secours : clic droit sur le CMD, exécuter comme administrateur';$ui.Details.Text='Ferme le jeu, puis accepte les droits Windows. Reviens ici et clique sur Lire le statut NVIDIA.';$ui.ShowActivity.IsChecked=$true}}})
 $ui.OpenGraphicsWindows.Add_Click({Invoke-Safe {Start-Process 'ms-settings:display-advancedgraphics'}})
 $ui.OpenGameMode.Add_Click({Invoke-Safe {Start-Process 'ms-settings:gaming-gamemode'}})
 $ui.PowerHigh.Add_Click({Invoke-Safe {if([Windows.MessageBox]::Show($win,'Activer le plan haute performance pour tout Windows ? Consommation et chaleur potentiellement plus élevées. Le plan précédent sera sauvegardé.','Alimentation Windows','YesNo','Question') -eq 'Yes'){Start-JobAction 'power-high'}}})
 $ui.PowerRestore.Add_Click({Invoke-Safe {Start-JobAction 'power-restore'}})
 $ui.AutoTune.Add_Click({Invoke-Safe {Store-Preferences}})
 $ui.LiveOverlay.Add_Click({Invoke-Safe {Store-Preferences}})
 $ui.CompareRuns.Add_Click({Invoke-Safe {Start-JobAction 'compare'}})
 $ui.SafeLaunch.Add_Click({Invoke-Safe {if([Windows.MessageBox]::Show($win,'Préparer le prochain lancement en Series S, sans mod, sans FG et sans optimisations expérimentales ? Les sauvegardes restent intactes.','Mode de secours','YesNo','Question') -eq 'Yes'){$ui.AutoTune.IsChecked=$false;$ui.PBalanced.IsChecked=$true;$ui.SeriesS.IsChecked=$true;$ui.ModEnabled.IsChecked=$false;$ui.PcBoost.IsChecked=$false;$ui.BoostMode.SelectedIndex=0;$ui.BoostFG.SelectedIndex=[Array]::IndexOf($fgChoices,'off');$ui.EngineBoost.SelectedIndex=0;$ui.DlssModel.SelectedIndex=0;$ui.OutputResolution.SelectedIndex=2;$ui.FgBackend.SelectedIndex=0;$ui.SkipIntro.IsChecked=$false;$ui.Reapply.IsChecked=$true;Store-Preferences;Update-ProfilePreview;Select-Page 'Home'}}})
 $ui.CapturePM.Add_Click({Invoke-Safe {
   $expected=Join-Path $runtime 'bin\larp.exe';$proc=Get-Process -Name larp -ErrorAction SilentlyContinue|Where-Object {$_.Path -ieq $expected}|Select-Object -First 1
   if(!$proc){throw 'Le jeu doit être ouvert. Reviens au launcher après le chargement.'}
   $pmTool=Join-Path $runtime 'tools\PresentMon\PresentMon-2.6.1-x64.exe';if(!(Test-Path -LiteralPath $pmTool -PathType Leaf)){$pick=New-Object Windows.Forms.OpenFileDialog;$pick.Filter='PresentMon console (*.exe)|*.exe';$pick.Title='Sélectionner PresentMon officiel';if($pick.ShowDialog() -ne 'OK'){return};$pmTool=$pick.FileName}
   $helper=Join-Path $runtime 'v29-presentmon.ps1';$argsPM='-NoProfile -ExecutionPolicy Bypass -File "'+$helper+'" -Tool "'+$pmTool+'" -GamePid '+$proc.Id
   Start-Process powershell.exe -ArgumentList $argsPM -WindowStyle Hidden;$ui.Details.Text='Capture demandée. Retourne en jeu dans les 10 secondes ; consulte presentmon-status.log après la capture.'
 }})
 $ui.GraphicsProfilesTab.Add_Click({Invoke-Safe {Set-Section 'graphics' 'profiles'}})
 $ui.GraphicsAdvancedTab.Add_Click({Invoke-Safe {Set-Section 'graphics' 'advanced'}})
 $ui.NvidiaComponentsTab.Add_Click({Invoke-Safe {Set-Section 'nvidia' 'components'}})
 $ui.NvidiaSystemTab.Add_Click({Invoke-Safe {Set-Section 'nvidia' 'system'}})
 $ui.NvidiaRecoveryTab.Add_Click({Invoke-Safe {Set-Section 'nvidia' 'recovery'}})
 $ui.MetricsTab.Add_Click({Invoke-Safe {Set-Section 'metrics' 'metrics'}})
 $ui.BenchmarkTab.Add_Click({Invoke-Safe {Set-Section 'metrics' 'benchmark'}})
 $ui.ToolsTab.Add_Click({Invoke-Safe {Set-Section 'metrics' 'tools'}})
 Set-Section 'graphics' 'profiles';Set-Section 'nvidia' 'components';Set-Section 'metrics' 'metrics'
 $ui.NavEngines.Add_Click({Invoke-Safe {if(!$script:hubBusy -and !$script:job){Select-Page 'Engines'}}})
 $ui.NavHome.Add_Click({Invoke-Safe {Select-Page 'Home'}})
 $ui.NavProfiles.Add_Click({Invoke-Safe {Select-Page 'Profiles'}})
 $ui.NavAdaptive.Add_Click({Invoke-Safe {Select-Page 'Adaptive'}})
 $ui.NavSaves.Add_Click({Invoke-Safe {Select-Page 'Saves'}})
 $ui.NavMods.Add_Click({Invoke-Safe {Select-Page 'Mods'}})
 $ui.NavDiagnostics.Add_Click({Invoke-Safe {Select-Page 'Diagnostics'}})
 $ui.NavSettings.Add_Click({Invoke-Safe {Select-Page 'Settings'}})
 # Explicit handlers avoid closure ambiguity in Windows PowerShell event scopes.
 $ui.PrevImage.Add_Click({$script:slide=($script:slide+2)%3;Show-Image});$ui.NextImage.Add_Click({$script:slide=($script:slide+1)%3;Show-Image})
 $ui.Play.Add_Click({Invoke-Safe {Start-JobAction 'launch'}})
 $ui.ChooseGame.Add_Click({Invoke-Safe {Choose-Game|Out-Null}})
 $ui.Verify.Add_Click({Invoke-Safe {Start-JobAction 'verify'}})
 $ui.CheckUpdates.Add_Click({Invoke-Safe {Start-JobAction 'updates' 'manual-check'}})
 $ui.UpdateStable.Add_Click({Invoke-Safe {if([Windows.MessageBox]::Show($win,'Installer la dernière version stable NVIDIA compatible ? Le cache et les sauvegardes restent en place, mais une compilation peut être nécessaire.','Moteur NVIDIA','YesNo','Question') -eq 'Yes'){Start-JobAction 'update-engine'}}})
 $ui.UpdatePreview.Add_Click({Invoke-Safe {if([Windows.MessageBox]::Show($win,'Installer la dernière RC NVIDIA compatible ? Version expérimentale, risques de bugs et recompilation. Un backup sera créé.','Release candidate','YesNo','Warning') -eq 'Yes'){Start-JobAction 'update-rc'}}})
 $ui.UpdateMod.Add_Click({Invoke-Safe {if([Windows.MessageBox]::Show($win,'Télécharger et installer la dernière release stable Menyoo ? Le mod précédent sera sauvegardé.','Menyoo','YesNo','Question') -eq 'Yes'){Start-JobAction 'update-mod'}}})
 $ui.RollbackEngine.Add_Click({Invoke-Safe {$ui.AutoUpdates.IsChecked=$false;Store-Preferences;Start-JobAction 'rollback-engine'}})
 $ui.RollbackMod.Add_Click({Invoke-Safe {$ui.AutoUpdates.IsChecked=$false;Store-Preferences;Start-JobAction 'rollback-mod'}})
 $ui.AutoUpdates.Add_Click({Invoke-Safe {Store-Preferences}})

 $ui.ModUpdateDirect.Add_Click({Invoke-Safe {if([Windows.MessageBox]::Show($win,'Installer la derniere release officielle de Menyoo ? Sauvegarde prealable.','Menyoo','YesNo','Question') -eq 'Yes'){Start-JobAction 'update-mod'}}})
 $ui.ModCheckDirect.Add_Click({Invoke-Safe {Start-JobAction 'updates' 'manual-check'}})
 $ui.ModRollbackDirect.Add_Click({Invoke-Safe {$ui.AutoUpdates.IsChecked=$false;Store-Preferences;Start-JobAction 'rollback-mod'}})
 $ui.InstallMod.Add_Click({Invoke-Safe {Start-JobAction 'mod'}})
 $ui.Export.Add_Click({Invoke-Safe {Start-JobAction 'export'}})
 $ui.ImportBundled.Add_Click({Invoke-Safe {if([Windows.MessageBox]::Show($win,'Importer la sauvegarde fournie ? La progression actuelle sera déplacée vers un backup.','Confirmer','YesNo','Warning') -eq 'Yes'){Start-JobAction 'import'}}})
 $ui.ImportOther.Add_Click({Invoke-Safe {$path=Pick-Folder 'Choisis le dossier contenant saves et storage (ou une ancienne installation LARP)';if($path -and [Windows.MessageBox]::Show($win,'Remplacer la progression actuelle par cette sauvegarde ? Un backup sera créé.','Confirmer','YesNo','Warning') -eq 'Yes'){Start-JobAction 'import' $path}}})
 $ui.ImportZip.Add_Click({Invoke-Safe {
   $dialog=New-Object Windows.Forms.OpenFileDialog;$dialog.Filter='Archives ZIP (*.zip)|*.zip';$dialog.CheckFileExists=$true
   try {if($dialog.ShowDialog() -eq [Windows.Forms.DialogResult]::OK){$path=$dialog.FileName;if([Windows.MessageBox]::Show($win,'Importer cette archive ? La progression actuelle sera sauvegardée avant remplacement.','Confirmer','YesNo','Warning') -eq 'Yes'){Start-JobAction 'import' $path}}}finally{$dialog.Dispose()}
 }})
 $ui.OpenWizard.Add_Click({Invoke-Safe {if(!$script:job){$script:wizardStep=0;Show-WizardStep}}})
 $ui.WizardNext.Add_Click({Invoke-Safe {Next-Wizard}})
 $ui.WizardBack.Add_Click({Invoke-Safe {if(!$script:job -and $script:wizardStep -gt 0){$script:wizardStep--;Show-WizardStep}}})
 $ui.WizardCancel.Add_Click({Invoke-Safe {if(!$script:job){Store-Preferences;Close-Wizard}}})
 $ui.OpenBackups.Add_Click({Invoke-Safe {Open-Folder (Join-Path $runtime 'RTX-backups')}})
 $ui.OpenReports.Add_Click({Invoke-Safe {Open-Folder (Join-Path $runtime 'RTX-backups')}})
 $ui.OpenLogs.Add_Click({Invoke-Safe {Open-Folder (Join-Path $runtime 'logs')}})
 $ui.OpenEngine.Add_Click({Invoke-Safe {Open-Folder $runtime}})
 $ui.OpenSource.Add_Click({Invoke-Safe {Open-Folder (Join-Path $root 'source-experimentale')}})
 . (Join-Path $root 'VI Studio\hub-embedded.ps1')
 $win.FindName('VILanguage').Add_Click({
   if($script:hubBusy -or $script:job){return}
   $choice=Show-VILanguageChoice $win
   if(!$choice -or $choice -ceq $script:viLanguage){return}
   $prompt=switch($choice){'en'{'Restart VIStudio to apply the selected language?'}'es'{'¿Reiniciar VIStudio para aplicar el idioma seleccionado?'}default{'Redémarrer VIStudio pour appliquer la langue choisie ?'}}
   if([Windows.MessageBox]::Show($win,$prompt,'VIStudio','YesNo','Question') -eq 'Yes'){
     try{Save-VILanguage $choice;$script:viLanguageRestart=$true;$win.Close()}catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'VIStudio','OK','Error')}
   }
 })

 $win.FindName('V52Construction').Add_Click({Invoke-Safe {if(!$script:hubBusy -and !$script:job){Select-Page 'Engines';Open-V52Construction 'larp'}}})
 $win.Add_Closing({param($sender,$eventArgs) if($script:hubBusy){$eventArgs.Cancel=$true;return};if($script:job){$eventArgs.Cancel=$true;$win.WindowState='Minimized'}else{try{Store-Preferences}catch{};$carousel.Stop();$poll.Stop();$hubTimer.Stop();$script:hubScanTimer.Stop();try{Save-Prefs}catch{}}})
 try {
   $exe=Join-Path $root 'VI Studio.exe'
   if(!$SelfTest -and (Test-Path -LiteralPath $exe -PathType Leaf)){$shell=New-Object -ComObject WScript.Shell;$link=$shell.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'VI Studio.lnk'));$link.TargetPath=$exe;$link.Arguments='';$link.WorkingDirectory=$root;$link.IconLocation="$exe,0";$link.Description='VI Studio V55';$link.Save()}
 }catch{Write-Startup ('Raccourci : '+$_.Exception.Message)}
 Write-Startup 'Chargement du carrousel et de la page accueil' 
 Show-Image;Select-Page 'Engines'
 # The library opens first. NVIDIA setup is available from its own page.
 if($SelfTest){foreach($id in 'minixs','amd','bogdy','vodka'){Enter-Engine $id;foreach($section in 'Play','Graphics','Versions','Saves','Mods','Metrics','Construction'){Select-Tab $section};Show-Library};Open-V52Construction 'larp';Enter-Engine 'larp';Select-Page 'Home';Select-Page 'Engines';Update-ProfilePreview;Write-Startup 'AUTOTEST OK : construction de la fenetre et initialisation terminees';Write-Output 'AUTOTEST OK';exit 0}
 $script:v35Checked=$false
 $win.Add_ContentRendered({Write-Startup 'Fenetre affichee';if(!$script:v35Checked){$script:v35Checked=$true;try{Start-HubScan}catch{Write-Startup ('Verification des releases : '+$_.Exception.Message)}}})
 $carousel.Start()
 Write-Startup 'Ouverture de la fenetre'
 $null=$win.ShowDialog()
 if($script:viLanguageRestart){
   $next=Join-Path $root 'LARP Studio.exe'
   if(!(Test-Path -LiteralPath $next -PathType Leaf)){$next=Join-Path $root 'VI Studio.exe'}
   if($script:instanceMutex){$script:instanceMutex.ReleaseMutex();$script:instanceMutex.Dispose();$script:instanceMutex=$null}
   Start-Process -FilePath $next -WorkingDirectory $root
 }
 Write-Startup 'Fermeture normale'
 exit 0
 } catch {
 $failure=$_
 Write-Startup ('ERREUR : '+($failure|Format-List * -Force|Out-String))
 Write-Startup ('Exception complete : '+$failure.Exception.ToString())
 [Console]::Error.WriteLine($failure.ToString())
 if(!$SelfTest){try {Add-Type -AssemblyName System.Windows.Forms;[System.Windows.Forms.MessageBox]::Show($failure.Exception.Message+"`nJournal : $startupLog",'VI Studio V43')|Out-Null}catch{}}
 exit 1
}
