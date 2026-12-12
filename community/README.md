# VIStudio Community — salon privé bêta

Le serveur Node.js 22+ sans dépendance propose quatre catégories de messages : discussion, profils graphiques portables, liens GitHub de mods et de moteurs. Il ne distribue ni n'exécute les fichiers proposés. Aucun binaire du jeu, jeton, progression ou identifiant personnel ne doit être publié. Les membres voient les 100 derniers messages, le serveur conserve au maximum 200 messages. Il ne s'agit pas d'une messagerie privée de bout en bout.

## Déploiement Render

Créer un Web Service depuis ce dépôt, branche main, Root Directory `community`, runtime Node, Build Command `node --check server.mjs`, Start Command `node server.mjs`, Health Check Path `/health`. Choisir un service et un stockage adaptés : sans disque persistant, les messages peuvent disparaître au redémarrage. Pour la persistance, monter un disque sur /var/data et définir COMMUNITY_DATA_FILE=/var/data/messages.json. Le service reste séparé du launcher. Aucun serveur n'a été déployé par ce commit.

Créer un code d'invitation aléatoire différent par membre, par exemple avec `node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"`. Configurer la variable d'environnement secrète COMMUNITY_INVITES comme un objet JSON dont les clés sont ces codes et les valeurs des objets {"name":"Pseudo","admin":false}. Utiliser admin:true seulement pour le propriétaire. Ne pas mettre les codes dans le dépôt. Révoquer un code en le supprimant de la configuration puis redémarrer. Communiquer l'adresse HTTPS Render et le code personnel à chaque invité par un canal privé. Les requêtes d'administration utilisent DELETE /v1/messages/:id avec le jeton admin dans l'en-tête Authorization Bearer. Aucun mécanisme de découverte publique des membres.

Dans VIStudio, ouvrir Community, saisir l'adresse HTTPS de confiance puis son invitation. Actualiser pour récupérer les messages ; le code n'est pas enregistré par le launcher. Les profils peuvent être copiés depuis la discussion et importés via un fichier JSON ou via la zone de saisie du salon. Les liens ne sont pas exécutés : vérifier les auteurs, licences, releases et fichiers avant tout ajout dans Extension Lab. Le serveur applique des limites de taille, de fréquence, et des contrôles de format ; ce prototype privé n'est pas encore un service public modéré à grande échelle.

Tests locaux : `node --test server.test.mjs`.
