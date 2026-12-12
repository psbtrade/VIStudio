# VIStudio Community — salon privé bêta

Le serveur Node.js 22+ sans dépendance propose quatre catégories de messages : discussion, profils graphiques portables, liens GitHub de mods et de moteurs. Il ne distribue ni n'exécute les fichiers proposés. Aucun binaire du jeu, jeton, progression ou identifiant personnel ne doit être publié. Les membres voient les 100 derniers messages, le serveur conserve au maximum 200 messages. Il ne s'agit pas d'une messagerie privée de bout en bout.

## Déploiement Render

Créer un Web Service depuis ce dépôt, branche main, Root Directory `community`, runtime Node, Build Command `node --check server.mjs`, Start Command `node server.mjs`, Health Check Path `/health`. Choisir un service et un stockage adaptés : sans disque persistant, les messages peuvent disparaître au redémarrage. Pour la persistance, monter un disque sur /var/data et définir COMMUNITY_DATA_FILE=/var/data/messages.json. Le service reste séparé du launcher. Aucun serveur n'a été déployé par ce commit.

Créer un code d'invitation aléatoire différent par membre, par exemple avec `node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"`. Configurer la variable d'environnement secrète COMMUNITY_INVITES comme un objet JSON dont les clés sont ces codes et les valeurs des objets {"name":"Pseudo","admin":false}. Le champ admin:true historique n'accorde plus de droit d'administration. Ne pas mettre les codes dans le dépôt. Révoquer un code en le supprimant de la configuration puis redémarrer. Communiquer l'adresse HTTPS Render et le code personnel à chaque invité par un canal privé. Les requêtes d'administration utilisent les routes /v1/admin/* et une session temporaire. Aucun mécanisme de découverte publique des membres.

Dans VIStudio, ouvrir Community, saisir l'adresse HTTPS de confiance puis son invitation. Le salon V59.0.10 actualise automatiquement toutes les huit secondes lorsqu'il est ouvert ; le code n'est pas enregistré par le launcher. Les profils peuvent être copiés depuis la discussion et importés via un fichier JSON ou via la zone de saisie du salon. Les liens ne sont pas exécutés : vérifier les auteurs, licences, releases et fichiers avant tout ajout dans Extension Lab. Le serveur applique des limites de taille, de fréquence, et des contrôles de format ; ce prototype privé n'est pas encore un service public modéré à grande échelle.

Tests locaux : `node --test server.test.mjs`.

## Administration V59.0.10

Les invitations normales ne donnent plus aucun droit de moderation, meme si un ancien champ admin:true existe. L'administrateur ouvre l'espace prive sur son propre PC, genere une cle aleatoire protegee par DPAPI CurrentUser dans %LOCALAPPDATA% (ne pas partager ce fichier), puis copie uniquement son empreinte SHA-256 dans COMMUNITY_ADMIN_DEVICE_HASH sur Render. Le mot de passe est defini via COMMUNITY_ADMIN_PASSWORD_HASH, sous la forme salt:hash (32 caracteres hex de sel aleatoire, 64 caracteres hex de scrypt). Utiliser un mot de passe long et unique. Pour calculer ce hash hors GitHub, lancer Node localement via `node`, puis saisir `const c=require('crypto'), s=c.randomBytes(16); console.log(s.toString('hex')+':'+c.scryptSync('REMPLACER_PAR_MOT_DE_PASSE',s,32).toString('hex'))` en remplacant le texte dans la session locale, pas dans un fichier ni dans le depot. Ne jamais partager le mot de passe. Le serveur requiert simultanement la cle du PC et le mot de passe, limite les essais, et fournit une session de 15 minutes. Changer les deux secrets en cas de perte. Ce n'est pas une attestation materielle inviolable : un logiciel malveillant execute sous la session Windows du proprietaire peut compromettre la cle.

L'administrateur peut supprimer des messages, bloquer/debloquer les invitations existantes, ajouter/retirer les liens de moteurs et mods du catalogue recommande. Le catalogue est visible aux invites ; aucun code tiers ne s'execute automatiquement. Les invitations sont toujours creees/revoquees dans les variables secretes Render. Une seule instance serveur et un disque persistant sont necessaires pour conserver le catalogue et les blocages.

Sur le PC proprietaire uniquement : ouvrir VIStudio, puis Ctrl+Maj+A. Cliquer sur Configurer ce PC / copier son empreinte. Apres configuration des secrets Render, deverrouiller avec le mot de passe. Le bouton Administration est visible dans le salon si une cle locale existe ; seul le serveur decide si elle est autorisee. Le catalogue recommande ne force aucune installation chez les membres.

## V59.0.11 — bouton admin et salon integre

Sur ton PC, Ctrl+Maj+A ouvre la configuration. Cliquer sur Configurer ce PC / copier son empreinte cree la cle DPAPI et rend visible Mon espace admin dans l'accueil, le salon et la navigation native. Ce bouton ne donne aucun droit par lui-meme ; seul le serveur autorise la cle enregistree. Ne pas copier le dossier VIStudio-Admin vers une autre machine. Le chat s'ouvre dans le launcher lorsque le layout principal est un Grid ; une fenetre de secours est utilisee sinon. Le serveur doit encore etre deploye.

## V59.0.12 — messages vocaux

Le serveur accepte les messages vocaux WAV PCM 16 bits (16/22,05/44,1/48 kHz, mono ou stéréo, 20 secondes maximum). Les données audio ne figurent pas dans le fil de messages ; leur lecture nécessite une invitation valide. Les douze derniers vocaux au maximum sont conservés dans le fichier de données (limite totale de 12 Mo en base64). Le launcher ne déclenche jamais le micro sans action explicite ; les vocaux sont prévisualisables avant envoi et supprimables par modération. Pour utiliser le vocal, déployer la V59.0.12 du serveur, puis configurer HTTPS et les invitations. Aucun serveur n'est provisionné automatiquement.
