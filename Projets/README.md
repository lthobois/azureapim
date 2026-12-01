# Projets AAMF pour l’atelier 5

Les trois projets exposent une route de contrôle qui renvoie l’identifiant du service et l’état `ok`.

| Projet | Point d’entrée | Identifiant retourné |
|---|---|---|
| [Azure Functions, Python 3.11](function-python/function_app.py) | `GET /api/health` | `function-python` |
| [App Service Linux, Node.js 24](appservice-node/server.js) | `GET /health` | `appservice-node` |
| [Machine virtuelle, Docker et C# sur .NET 10](vm-docker-csharp/Health.csproj) | `GET /health` sur le port 8080 | `vm-docker-csharp` |

Téléchargez [aamf-projets.zip](../aamf-projets.zip). Importez cette archive dans Cloud Shell à l’étape **A5-1.2.2** de [l’atelier 5](../Atelier05_Trois_services_principaux.md). L’atelier indique les commandes de création des ressources, de déploiement et de test via Azure API Management.

Si vous modifiez un projet, reconstruisez l’archive à partir de ce dossier. Dans PowerShell, depuis `Atelier/Projets`, exécutez la commande suivante. Le fichier de destination sera remplacé.

~~~powershell
.\creer-archive.ps1
~~~

## Essais locaux

- **Node.js**. Dans `appservice-node`, exécutez `node server.js`, puis ouvrez `http://localhost:8080/health`.
- **C# sous Docker**. Dans `vm-docker-csharp`, exécutez `docker build -t aamf-health:1 .`, puis `docker run --rm -p 127.0.0.1:8080:8080 aamf-health:1`. Ouvrez `http://localhost:8080/health`. Arrêtez le serveur Node.js au préalable pour libérer le port.
