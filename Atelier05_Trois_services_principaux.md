# Atelier 5 - Tester trois hébergements derrière Azure API Management

Vous jouez le rôle de la personne qui publie des interfaces de programmation d’application (API) derrière une passerelle. Vous déployez trois services sans données métier, puis vérifiez que chaque appel transite par Azure API Management et aboutit au service attendu.

| Service principal | Langage | Appel direct | Appel via la passerelle |
|---|---|---|---|
| Azure Functions, plan Flex Consumption | Python 3.11 | `/api/health` | `/lab-function/health` |
| Azure App Service Linux, plan Basic B1 | Node.js 24 | `/health` | `/lab-app/health` |
| Machine virtuelle (VM) Ubuntu 24.04 avec Docker | C# et ASP.NET Core sur .NET 10 | `:8080/health` | `/lab-vm/health` |

**Préparation.** Utilisez votre compte de formation `aamf-NN@<domaine>` et le groupe préparé avec ce compte. Si vous partez du groupe vide, suivez [l’atelier 1](Atelier01_Composants_et_niveaux.md) jusqu’à la mise en ligne de votre instance Basic v2. Dans **API Management services**, ouvrez cette instance et vérifiez son état et son nom dans **Overview**. Par l’icône **Cloud Shell** du portail, ouvrez **Bash** dans l’abonnement de formation. Exécutez les blocs dans l’ordre, dans la même session. Poursuivez après chaque résultat attendu. Une session sans stockage peut perdre les fichiers et les variables à sa fermeture. Chaque référence **A5-1.1.1** donne l’atelier, la thématique, l’action et la tâche à indiquer en cas de blocage.

**Parcours.** Déployez Azure Functions et App Service, puis publiez et testez ces deux routes à l’étape 5. Le déploiement de la machine virtuelle est un prolongement. Si vous faites ce prolongement, reprenez la publication pour sa troisième route et fermez le port après vos tests.

**Périmètre du laboratoire.** Les points de contrôle renvoient uniquement un identifiant de service et un état. Les trois services sont accessibles directement et temporairement. Le trajet de la passerelle vers la VM utilise HTTP (Hypertext Transfer Protocol) sans chiffrement. Ne transmettez aucun secret ni donnée réelle à ces points de contrôle. En production, prévoyez HTTPS (HTTP avec chiffrement), une identité pour le service principal et des restrictions réseau adaptées. Les ressources peuvent être facturées. Une fois les tests terminés, appliquez la procédure de fermeture du port et de nettoyage.

## 1. Vérifier le compte, le groupe et la passerelle

### 1.1. Sélectionner l’abonnement et initialiser les noms de ressources dans Bash

- **A5-1.1.1** — Renseignez `NN` avec votre identifiant participant sur deux chiffres (par exemple `07` pour l’identifiant `7`) et `APIM_SUFFIX` avec le suffixe réel de votre instance. Le compte de stockage, la fonction et l’application web utilisent aussi un suffixe aléatoire pour éviter les collisions à l’échelle d’Azure. Pour `LOCATION`, utilisez le nom Azure de la région, par exemple `westeurope` si elle vous a été attribuée. `RG` est le groupe de ressources. `GW` sera l’adresse de la passerelle. Conservez le suffixe affiché. Si vous reprenez dans une nouvelle session, réaffectez cette valeur à `SUFFIX` avant de relancer le bloc.

    ~~~bash
    SUB='REMPLACER_PAR_ID_ABONNEMENT'
    NN='07'  # Remplacez 07 par votre identifiant sur deux chiffres.
    APIM_SUFFIX='xx'  # Vos initiales ou le suffixe retenu à l’atelier 1.
    LOCATION='REMPLACER_PAR_REGION'
    command -v az curl zip unzip openssl tar base64
    SUFFIX="${SUFFIX:-$(openssl rand -hex 4)}"
    printf 'Identifiant: %s | Suffixe: %s\n' "$NN" "$SUFFIX"
    RG="rg-apim-${NN}"
    APIM="apim-fdx-${NN}-${APIM_SUFFIX}"
    FN="aamf-fn-${NN}-${SUFFIX}"
    ST="aamfstore${NN}${SUFFIX}"
    APP="aamf-app-${NN}-${SUFFIX}"
    PLAN="aamf-plan-${NN}"
    VM="aamf-vm-${NN}"
    NSG="aamf-nsg-${NN}"
    WORK="$HOME/aamf-${NN}-${SUFFIX}"
    mkdir -p "$WORK"
    az account set --subscription "$SUB"
    az account show --query '{name:name,id:id,tenant:tenantId}' -o table
    az group show -n "$RG" --query id -o tsv
    GW=$(az apim show -g "$RG" -n "$APIM" --query gatewayUrl -o tsv)
    printf 'Gateway: %s\n' "$GW"
    ~~~

- **A5-1.1.2** — Vérifiez l’identifiant de l’abonnement, le groupe et l’adresse `https://…azure-api.net`. Vérifiez les régions Flex et les versions Node.js par les commandes suivantes. Si la région, la taille de VM ou le plan est bloqué, utilisez la valeur de repli autorisée par le formateur.

    ~~~bash
    az functionapp list-flexconsumption-locations -o table
    az webapp list-runtimes --os linux -o tsv | grep -i node
    az vm list-skus -l "$LOCATION" --size Standard_B2s -o table
    ~~~

### 1.2. Préparer et importer les trois projets dans Cloud Shell

- **A5-1.2.1** — Téléchargez [aamf-projets.zip](aamf-projets.zip). L’archive contient les trois projets. Si vous travaillez à partir de sources modifiées, suivez la commande de reconstruction du [guide des projets](Projets/README.md).
- **A5-1.2.2** — Dans la barre de Cloud Shell, ouvrez **Manage files** > **Upload** et sélectionnez `aamf-projets.zip`. Cloud Shell place l’archive dans votre dossier personnel. Extrayez les projets, puis vérifiez que les trois fichiers indiqués s’affichent.

    ~~~bash
    PROJECTS="$WORK/projets"
    mkdir -p "$PROJECTS"
    unzip -oq "$HOME/aamf-projets.zip" -d "$PROJECTS"
    ls "$PROJECTS/function-python/host.json" \
       "$PROJECTS/appservice-node/server.js" \
       "$PROJECTS/vm-docker-csharp/Dockerfile"
    ~~~

## 2. Déployer le service Python dans Azure Functions

### 2.1. Créer une application Flex Consumption et publier le déclencheur HTTP

- **A5-2.1.1** — Créez le compte de stockage et l’application de fonction. Le stockage est nécessaire au fonctionnement et au déploiement de l’application.

    ~~~bash
    az storage account create -g "$RG" -n "$ST" -l "$LOCATION" \
      --sku Standard_LRS --allow-blob-public-access false &&
    az functionapp create -g "$RG" -n "$FN" --storage-account "$ST" \
      --flexconsumption-location "$LOCATION" --runtime python --runtime-version 3.11
    ~~~

    Dans **Resource groups** > `rg-apim-NN`, actualisez la liste et repérez l’application de fonction `aamf-fn-NN-<suffixe>` et son compte de stockage. La sonde `health` apparaît après le déploiement du code à l’étape suivante.

- **A5-2.1.2** — Emballez le projet Python et publiez-le. Le niveau `ANONYMOUS` s’applique à cette sonde de laboratoire. Le fichier `host.json` doit se trouver à la racine de l’archive de déploiement.

    ~~~bash
    (cd "$PROJECTS/function-python" && zip -q "$WORK/function.zip" host.json requirements.txt function_app.py) &&
    az functionapp deployment source config-zip -g "$RG" -n "$FN" \
      --src "$WORK/function.zip" --build-remote true
    ~~~


### 2.2. Vérifier directement le chemin /api/health

- **A5-2.2.1** — Récupérez le nom d’hôte réel, puis appelez le déclencheur. Attendez la fin du déploiement avant de conclure à un échec. Attendu **200** et `backend=function-python`.

    ~~~bash
    FN_HOST=$(az functionapp show -g "$RG" -n "$FN" --query 'defaultHostName || properties.defaultHostName' -o tsv)
    curl -fsS --max-time 60 -w '\nHTTP %{http_code}\n' "https://$FN_HOST/api/health"
    ~~~

## 3. Déployer le service Node.js dans App Service Linux

### 3.1. Créer le plan Basic B1 et déployer un serveur Node.js

- **A5-3.1.1** — Créez le plan et l’application. Le plan Basic B1 est facturé même sans trafic.

    Si Azure indique un quota B1 à zéro, définissez `APP_LOCATION` sur la région de repli autorisée pour le plan, par exemple `APP_LOCATION=westeurope`, puis relancez le bloc. L’application utilisera la région de ce plan. La fonction et la passerelle restent dans la région de formation.

    ~~~bash
    APP_LOCATION="${APP_LOCATION:-$LOCATION}"
    az appservice plan create -g "$RG" -n "$PLAN" -l "$APP_LOCATION" --is-linux --sku B1 &&
    az webapp create -g "$RG" -p "$PLAN" -n "$APP" --runtime 'NODE:24-lts' &&
    az webapp update -g "$RG" -n "$APP" --https-only true &&
    az webapp config set -g "$RG" -n "$APP" --startup-file 'node server.js'
    ~~~

- **A5-3.1.2** — Emballez le projet Node.js et déployez l’archive. Le serveur utilise le port fourni par la plateforme et la bibliothèque standard de Node.js.

    ~~~bash
    (cd "$PROJECTS/appservice-node" && zip -q "$WORK/node.zip" server.js) &&
    az webapp deploy -g "$RG" -n "$APP" --src-path "$WORK/node.zip" --type zip
    ~~~


### 3.2. Vérifier directement le chemin /health sur l’application

- **A5-3.2.1** — Appelez le nom d’hôte réel et vérifiez **200** et `backend=appservice-node`.

    Attendez que `az webapp deploy` termine. **Warming up Kudu** puis **Build successful** sont des étapes intermédiaires. Le premier démarrage peut rester plusieurs minutes sur **Starting the site**. Si le premier appel expire pendant le démarrage, réessayez après quelques instants. Si le délai persiste, ouvrez **Log stream** dans l’application et repérez la commande `node server.js` ou l’erreur de démarrage.

    ~~~bash
    APP_HOST=$(az webapp show -g "$RG" -n "$APP" --query 'defaultHostName || properties.defaultHostName' -o tsv)
    curl -fsS --max-time 60 -w '\nHTTP %{http_code}\n' "https://$APP_HOST/health"
    ~~~

## 4. Déployer le service C# dans Docker sur une machine virtuelle (optionnel)

### 4.1. Créer la VM Ubuntu et construire l’image Docker par Run Command

- **A5-4.1.1** — Créez la VM avec une adresse publique standard et un groupe de sécurité réseau (Network Security Group, NSG) sans règle entrante de gestion. La clé Secure Shell (SSH) est demandée à la création de la VM. Vous utiliserez **Run Command** via Azure pour administrer la VM, donc le port SSH reste fermé.

    ~~~bash
    az vm create -g "$RG" -n "$VM" -l "$LOCATION" \
      --image Canonical:ubuntu-24_04-lts:server:latest --size Standard_B2s --admin-username labadmin \
      --generate-ssh-keys --public-ip-sku Standard --public-ip-address "${VM}-ip" \
      --nsg "$NSG" --nsg-rule NONE
    ~~~

- **A5-4.1.2** — Envoyez les sources C# et le script fourni avec **Run Command**. Les fichiers du projet sont regroupés dans une archive compressée encodée en Base64 pour être transmis dans le script. Ce dernier installe Docker, construit l’image et vérifie la réponse depuis la machine virtuelle avant l’ouverture du port.

    ~~~bash
    VM_PROJECT="$PROJECTS/vm-docker-csharp"
    tar -czf "$WORK/vm-project.tar.gz" -C "$VM_PROJECT" Health.csproj Program.cs Dockerfile &&
    {
      printf '#!/usr/bin/env bash\nPROJECT_ARCHIVE=%s\n' "$(base64 -w 0 "$WORK/vm-project.tar.gz")"
      tr -d '\r' < "$VM_PROJECT/setup-vm.sh"
    } > "$WORK/run-vm.sh" &&
    az vm run-command invoke -g "$RG" -n "$VM" --command-id RunShellScript \
      --scripts "$(cat "$WORK/run-vm.sh")" --query 'value[0].message' -o tsv
    ~~~


- **A5-4.1.3** — Recherchez `backend=vm-docker-csharp` dans la réponse JSON (JavaScript Object Notation). Si elle manque, lisez la sortie d’erreur de **Run Command**. Un échec de téléchargement d’image se diagnostique avant toute ouverture du port.

### 4.2. Ouvrir temporairement le port 8080 et tester le service directement

- **A5-4.2.1** — Autorisez temporairement le trafic public sur le port 8080, uniquement si la politique de l’abonnement de formation l’autorise. N’essayez pas de contourner un refus de la politique. Vérifiez **200** et `backend=vm-docker-csharp`. Gardez la règle uniquement pendant les tests des étapes 4 et 5. En cas d’interruption, exécutez la tâche A5-5.3.1 dès que possible.

    ~~~bash
    az network nsg rule create -g "$RG" --nsg-name "$NSG" -n allow-lab-8080 \
      --priority 300 --direction Inbound --access Allow --protocol Tcp \
      --source-address-prefixes Internet --destination-port-ranges 8080
    VM_IP=$(az network public-ip show -g "$RG" -n "${VM}-ip" --query ipAddress -o tsv)
    curl -fsS --max-time 20 -w '\nHTTP %{http_code}\n' "http://$VM_IP:8080/health"
    ~~~

## 5. Publier et vérifier les trois routes dans Azure API Management

### 5.1. Créer trois API HTTP de laboratoire avec l’opération GET /health

- **A5-5.1.1** — Associez chaque préfixe à l’adresse de son service principal. Le chemin `/api` fait partie de l’adresse de base de la fonction. La passerelle ajoute `/health` fourni par l’opération. La clé d’abonnement est désactivée pour ces trois sondes uniquement. Les préfixes `lab-function`, `lab-app` et `lab-vm` peuvent être communs, car chacun les crée dans sa propre instance. Les API Petstore et Statut conservent leurs réglages.

    ~~~bash
    publish_health() {
      local api_id="$1" label="$2" backend="$3"
      az apim api create -g "$RG" -n "$APIM" --api-id "$api_id" \
        --path "$api_id" --display-name "$label" --service-url "$backend" \
        --api-type http --protocols https --subscription-required false -o none &&
      az apim api operation create -g "$RG" -n "$APIM" --api-id "$api_id" \
        --operation-id health --display-name Health --method GET --url-template /health -o none
    }
    publish_health lab-function 'Lab - Python Function' "https://$FN_HOST/api"
    publish_health lab-app 'Lab - Node App Service' "https://$APP_HOST"
    if [[ -n "${VM_IP:-}" ]]; then
      publish_health lab-vm 'Lab - C# Docker VM' "http://$VM_IP:8080"
    fi
    ~~~

- **A5-5.1.2** — Dans l’instance, ouvrez **APIs** > **APIs** et actualisez la liste. Pour chacune des API créées, ouvrez **Settings** et comparez **Web service URL** et **API URL suffix** aux valeurs du bloc. Ouvrez ensuite **Design** et vérifiez l’opération **GET /health**. Pour la fonction, l’URL du service se termine par `/api` et l’opération par `/health`. Ensemble, elles forment le chemin direct `/api/health`.

### 5.2. Comparer les réponses directes, les réponses de la passerelle et un chemin absent

- **A5-5.2.1** — Appelez les routes créées par la même passerelle. Attendu **200** pour `function-python` et `appservice-node`, et pour `vm-docker-csharp` si vous avez réalisé l’étape 4. Si le service répond en direct et que la passerelle renvoie **404** juste après la création, attendez quelques secondes et relancez l’appel. Si le **404** persiste, vérifiez l’opération et le préfixe à l’étape **A5-5.1.2**.

    ~~~bash
    routes=(lab-function lab-app)
    if [[ -n "${VM_IP:-}" ]]; then
      routes+=(lab-vm)
    fi
    for route in "${routes[@]}"; do
      printf '\n%s\n' "$route"
      curl -fsS --max-time 60 -w '\nHTTP %{http_code}\n' "$GW/$route/health"
    done
    curl -sS --max-time 20 -o /dev/null -w 'HTTP %{http_code}\n' "$GW/lab-function/absent"
    ~~~

- **A5-5.2.2** — Vérifiez le résultat négatif **404**. Dans le portail, ouvrez l’instance puis **APIs** > **APIs** > **Lab - Python Function** > **Test** > **Health**. Utilisez **Trace** si proposé et recherchez dans **Backend** l’appel à `/api/health`. La réponse du service identifie le code exécuté. La trace ou l’adresse de la requête confirme le passage par la passerelle.

### 5.3. Fermer l’accès temporaire à la VM et arrêter sa consommation de calcul

- **A5-5.3.1** — Si vous avez réalisé l’étape 4, retirez la règle de laboratoire immédiatement après le test de la route `lab-vm`. Si vous n’avez plus besoin de la VM, désallouez-la. L’appel de la passerelle vers `lab-vm` ne peut alors plus aboutir, ce qui est attendu. Les disques, l’adresse publique et le plan App Service peuvent continuer à être facturés.

    ~~~bash
    az network nsg rule delete -g "$RG" --nsg-name "$NSG" -n allow-lab-8080
    az network nsg rule list -g "$RG" --nsg-name "$NSG" \
      --query "length([?name=='allow-lab-8080'])" -o tsv
    az vm deallocate -g "$RG" -n "$VM"
    ~~~

    Le contrôle de la règle doit afficher `0`.

- **A5-5.3.2** — En fin de formation, consultez **Resource groups** > votre groupe et contrôlez la liste des ressources. Si le groupe est dédié exclusivement à votre laboratoire et que sa suppression a été convenue, utilisez **Delete resource group** puis saisissez son nom pour confirmer. Cette suppression est définitive et couvre aussi le plan App Service, les disques et les ressources réseau. Si le groupe doit être conservé, appliquez la procédure de nettoyage du formateur.

## Diagnostic rapide

| Symptôme | Contrôle |
|---|---|
| `AuthorizationFailed` ou création refusée | Vérifiez l’abonnement actif, les droits sur le groupe et la référence de la tâche. Communiquez la référence au formateur. |
| Fonction directe en 404 | Vérifiez `/api/health`, les fichiers à la racine du ZIP et le résultat du build distant. |
| App Service renvoie 503 ou sa page par défaut | Vérifiez le résultat du déploiement, `node server.js` et **Monitoring** > **Log stream**. |
| VM directe inaccessible | Comparez la réponse locale de **Run Command** à la règle NSG, au port 8080 et à l’adresse publique. |
| Appel direct valide, passerelle en 404 | Vérifiez le préfixe et le modèle d’opération `/health` dans **Design**. Si la trace montre un 404 du service de fonction, vérifiez l’adresse de base terminée par `/api`. |
| Passerelle en 401 ou en 5xx | Pour 401, contrôlez **Settings** > **Subscription required** sur l’API de laboratoire. Pour 5xx, testez à nouveau le service direct et lisez **Backend** dans la trace. |

## Validation finale

Les deux routes Azure Functions et App Service répondent **200** et renvoient chacune l’identifiant attendu. Si vous réalisez l’étape 4, vérifiez aussi le **200** de la route Docker avant de fermer le port. Un chemin absent renvoie **404**. Vous savez distinguer le préfixe public, le chemin de l’opération et l’adresse du service principal. Si vous avez ouvert le port de la machine virtuelle, vérifiez que la règle temporaire a été supprimée.

## Références

- [Importer des fichiers dans Azure Cloud Shell](https://learn.microsoft.com/en-us/azure/cloud-shell/use-the-shell-window#manage-files-menu).

- [Fonctions Azure sur Flex Consumption](https://learn.microsoft.com/en-us/azure/azure-functions/flex-consumption-how-to) et [déploiement par archive](https://learn.microsoft.com/en-us/azure/azure-functions/deployment-zip-push).
- [Déployer Node.js sur App Service](https://learn.microsoft.com/en-us/azure/app-service/quickstart-nodejs) et [configuration du port et du démarrage](https://learn.microsoft.com/en-us/azure/app-service/configure-language-nodejs).
- [Création de machine virtuelle Linux](https://learn.microsoft.com/en-us/azure/virtual-machines/linux/quick-create-cli) et [images officielles ASP.NET Core](https://mcr.microsoft.com/artifact/mar/dotnet/aspnet/about).
- [Commandes de création d’API](https://learn.microsoft.com/en-us/cli/azure/apim/api) et [commandes de création d’opération](https://learn.microsoft.com/en-us/cli/azure/apim/api/operation).
