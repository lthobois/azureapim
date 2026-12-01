# Atelier 2 - Exposer et tester ses premières API

## Variante pilote Azure Functions

Cette variante remplace l’import Petstore pendant le pilote. Conservez la fonction et l’API Contrôle d’état pour les ateliers 3 et 4. Dans ces deux ateliers, choisissez la route `/controle-etat/health`.

1. Reprenez l’instance de l’atelier 1. Dans [l’atelier 5](Atelier05_Trois_services_principaux.md), suivez les tâches **A5-1.1.1** à **A5-2.2.1** pour importer le projet, déployer la fonction Python et vérifier la réponse directe `200` à `/api/health`.
2. Dans **APIs > APIs > Add API > OpenAPI**, importez le fichier [openapi.yaml](Projets/function-python/openapi.yaml) et utilisez le suffixe `controle-etat`. Dans **Settings**, saisissez `https://<nom-d’hôte-de-la-fonction>/api` dans **Web service URL** et gardez **Subscription required** coché. Le contrat définit le chemin `/health`. La passerelle l’ajoute à l’adresse de base du service.
3. Dans **Design**, vérifiez que l’opération **GET /health** figure dans la liste. Dans **Test**, sélectionnez **Vérifier l’état du service** et cliquez sur **Trace**. Vérifiez le `200` et le champ `backend` à `function-python`. Dans **Backend**, comparez le chemin envoyé à la fonction, `/api/health`, avec le chemin public `/controle-etat/health`. Si l’opération existe et que la passerelle renvoie `404` juste après l’import, attendez quelques secondes puis réessayez avant de modifier le chemin.
4. Reprenez la méthode de la tâche **A2-3.3.1** pour obtenir la clé d’accès total. Vérifiez `401` pour `/controle-etat/health` sans clé, `200` avec la clé et `404` pour `/controle-etat/absent` avec la clé. Expliquez à quel stade chaque réponse est produite.
5. Suivez la thématique 4 pour créer **Statut** et obtenir une réponse simulée sans appel à la fonction. Appliquez le nettoyage convenu en fin de parcours si aucune activité suivante n’utilise la fonction.

## Objectif opérationnel

Dans votre instance Azure API Management Basic v2, publier deux interfaces de programmation d’application (API). Importer l'API Swagger Petstore à partir de sa spécification OpenAPI, configurer une opération, la tester depuis le portail et depuis la ligne de commande, puis créer une API simulée.

## Situation professionnelle simulée

Vous devez publier une API existante derrière une passerelle sans modifier le service qui l'implémente. L'API retenue est Swagger Petstore, une API publique de démonstration décrite par une spécification OpenAPI. Vous réutilisez votre instance Basic v2 créée à l’atelier 1.

## Résultat attendu

À la fin de l'atelier, vous disposez :

- de l'instance `apim-fdx-NN-<initiales>` en ligne, au niveau Basic v2 ;
- de l'API **Petstore** publiée sous `https://apim-fdx-NN-<initiales>.azure-api.net/petstore`, testée avec et sans clé ;
- de l'API simulée **Statut**, qui répond à `GET /statut/ping` sans service principal ;
- si vous faites le bonus, de votre liste de contrôle avant production dans `C:\APIM\reponses-atelier2.txt`.

Après cet atelier, vous pouvez enchaîner avec [l’atelier 5](Atelier05_Trois_services_principaux.md) pour créer et tester vos propres services Azure Functions, App Service et Docker. Les ateliers 3 et 4 reprennent les API Petstore et Statut configurées ici.

## Environnement

- [Portail Azure](https://portal.azure.com), compte de formation `aamf-NN@<domaine>` utilisé à l’atelier 1, rôle **Contributor** sur le groupe de ressources `rg-apim-NN`.
- `NN` : votre identifiant participant sur deux chiffres, par exemple `07` pour l’identifiant `7` ; `<initiales>` : vos initiales en minuscules, par exemple `lt`.
- Région : celle indiquée par le formateur.
- Azure Cloud Shell en **Bash** : [portail Azure](https://portal.azure.com) → icône **Cloud Shell** de la barre supérieure. Les commandes `curl` et `jq` y sont disponibles.
- Spécification OpenAPI : `https://petstore3.swagger.io/api/v3/openapi.json`.

Dans les commandes, remplacez `NN` et `xx` par vos valeurs. Pour l’identifiant `7` et les initiales `lt`, retrouvez `apim-fdx-07-lt` dans `rg-apim-07`. Les noms Petstore et Statut sont réutilisables par tous, car ils appartiennent à l’instance de chaque participant.

## Repérer une tâche

Chaque tâche porte une référence de la forme **A2-3.2.1** : atelier, thématique, action et tâche. En cas de blocage, communiquez cette seule référence au formateur.

## Progression de l'atelier

| Étape | Thématique |
|---|---|
| 1 | Retrouver la passerelle et vérifier Petstore |
| 2 | Importer l'API Petstore |
| 3 | Configurer et tester l'API |
| 4 | Créer l'API simulée Statut |
| 5 | Vérifier avant la production (optionnel) |

## Fichier de réponses

L’étape optionnelle 5 demande une prise de notes, dans `C:\APIM\reponses-atelier2.txt` :

```text
ATELIER 2 - Verifications avant production

Verification 1 :
  Comment la controler :
Verification 2 :
  Comment la controler :
(jusqu'a 6 verifications)
```

## Déroulé de l'atelier

Vous partez du groupe `rg-apim-NN` fourni avec le compte participant. La première action retrouve l’instance créée dans ce groupe à l’atelier 1. Les actions suivantes y créent Petstore et Statut. À la fin, conservez le nom réel de l’instance et son adresse **Gateway URL** pour reprendre les ateliers suivants.

### 1. Retrouver la passerelle et vérifier Petstore

#### Pourquoi cette étape

Identifiez la passerelle issue de l’atelier 1, puis testez directement le service Petstore. Vous pourrez ainsi comparer le comportement du service public à celui observé via votre passerelle.

#### 1.1. Retrouver l’instance Basic v2 créée à l’atelier 1

- **A2-1.1.1** — Si vous partez du groupe vide, suivez [l’atelier 1](Atelier01_Composants_et_niveaux.md) jusqu’au contrôle de la passerelle. Recherchez **API Management services**, vérifiez le filtre **Subscription**, puis ouvrez votre instance dans `rg-apim-NN`.
- **A2-1.1.2** — Dans **Overview**, contrôlez **Basic v2** et **Online**, puis copiez **Gateway URL**. Cette adresse sera la valeur de `GW`.

#### 1.2. Vérifier le service principal Petstore depuis Cloud Shell avant l’import

- **A2-1.2.1** — Cliquez sur l’icône **Cloud Shell** dans la barre supérieure du portail. Au premier démarrage, choisissez **Bash**. Si l’écran de configuration s’affiche, sélectionnez **No storage account required**, choisissez l’abonnement de formation et cliquez sur **Apply**. Attendez l’invite de commandes avant de coller les blocs. Si un message mentionne `Microsoft.CloudShell` et que l’invite est disponible, poursuivez. Si l’ouverture échoue, transmettez ce message au formateur.
- **A2-1.2.2** — Appelez directement le service principal, puis lisez les serveurs et les chemins de la spécification :

    ```bash
    curl -s "https://petstore3.swagger.io/api/v3/pet/findByStatus?status=available" | jq '.[0]'
    curl -s https://petstore3.swagger.io/api/v3/openapi.json | jq '.servers, (.paths | keys)'
    ```

**Résultat attendu.** Le service principal renvoie des animaux au format JSON (JavaScript Object Notation). La spécification déclare le serveur `/api/v3` et le chemin `/pet/findByStatus`. Ce test direct distingue une panne de Petstore d’une erreur de passerelle. Si le service est indisponible, réalisez d’abord la partie Statut.

### 2. Importer l'API Petstore

#### Pourquoi cette étape

L'import lit la spécification OpenAPI : il crée les opérations et retient l'URL du service principal. Le suffixe choisi distingue cette API des autres API de l'instance.

#### 2.1. Importer la spécification OpenAPI avec le nom Petstore et le suffixe petstore

- **A2-2.1.1** — Dans l'instance, ouvrez **APIs** > **APIs** > **+ Add API**, puis choisissez la vignette **OpenAPI**.
- **A2-2.1.2** — Sélectionnez **Full**, entrez d’abord l’adresse de la spécification et attendez le préremplissage des noms. Remplacez ensuite les valeurs proposées :

    - spécification OpenAPI : `https://petstore3.swagger.io/api/v3/openapi.json` ;
    - nom d'affichage : `Petstore` ; nom : `petstore` ;
    - suffixe de l'URL de l'API : `petstore` ;
    - schéma d'URL : **HTTPS** seul.

- **A2-2.1.3** — Laissez le champ **Products** vide, puis cliquez sur **Create**.

#### 2.2. Contrôler les opérations importées et l'URL du service web

- **A2-2.2.1** — Parcourez la liste des opérations de **Petstore**.
- **A2-2.2.2** — Ouvrez l'onglet **Settings** et lisez les champs **Web service URL** et **API URL suffix**, puis la case **Subscription required**.

**Résultat attendu :** la liste contient une vingtaine d'opérations, dont `Finds Pets by status` (`GET /pet/findByStatus`), `Find pet by ID` (`GET /pet/{petId}`) et `Returns pet inventories by status` (`GET /store/inventory`). L'URL du service web vaut `https://petstore3.swagger.io/api/v3` : l'import a combiné l'adresse de la spécification et son serveur relatif `/api/v3`. **Subscription required** est coché. Si l'URL du service web est vide, saisissez-la manuellement et enregistrez.

### 3. Configurer et tester l'API

#### Pourquoi cette étape

La description des paramètres documente l'API et prépare la console de test. Les tests montrent ensuite le rôle de la passerelle : elle refuse les appels sans clé avant même de contacter le service principal.

#### 3.1. Contrôler le paramètre status importé et ses trois valeurs

- **A2-3.1.1** — Ouvrez l'opération **Finds Pets by status**, puis l'icône de modification de la zone **Frontend**.
- **A2-3.1.2** — Vérifiez que le modèle d’adresse est `/pet/findByStatus?status={status}`. Dans **Template**, ouvrez **Values** sur la ligne `status`. Vérifiez `available`, `pending`, `sold` et la valeur par défaut `available`. Azure transforme le paramètre obligatoire de la spécification en paramètre du modèle d’adresse. Si nécessaire, corrigez les valeurs puis cliquez sur **Save**.

#### 3.2. Tester findByStatus et getPetById dans la console avec la trace

- **A2-3.2.1** — Ouvrez l'onglet **Test**, sélectionnez **Finds Pets by status**, vérifiez que `status` vaut `available`, puis cliquez sur **Trace**. Si une fenêtre propose d'activer le suivi pour une durée limitée, acceptez.
- **A2-3.2.2** — Dans la réponse, relevez l'`id` d'un animal, puis testez **Find pet by ID** avec cet `id`.
- **A2-3.2.3** — Ouvrez l’onglet **Trace** du résultat. Dans **Inbound**, identifiez la requête reçue par la passerelle. Dans **Backend**, contrôlez le chemin envoyé à Petstore et le code retourné. Dans **Outbound**, observez la réponse renvoyée au client. Si seul **Send** est disponible, utilisez-le pour valider la réponse et consultez la procédure de trace pour vérifier les droits requis. [Trace d’une requête dans le portail](https://learn.microsoft.com/en-us/azure/api-management/api-management-howto-api-inspector).

#### 3.3. Appeler la passerelle avec curl, sans clé puis avec la clé d'accès total

- **A2-3.3.1** — Dans **APIs** > **Subscriptions**, ouvrez le menu `...` de l'abonnement **Built-in all-access subscription**, cliquez sur **Show/hide keys**, puis copiez la **Primary key**.
- **A2-3.3.2** — Dans Cloud Shell, définissez les variables, puis appelez l'API sans clé :

    ```bash
    GW="https://apim-fdx-NN-xx.azure-api.net"
    KEY="<cle primaire copiee>"
    curl -i "$GW/petstore/pet/findByStatus?status=available"
    ```

- **A2-3.3.3** — Appelez la même opération avec la clé, puis un chemin inconnu :

    ```bash
    curl -s -o /dev/null -w "%{http_code}\n" "$GW/petstore/pet/findByStatus?status=available" -H "Ocp-Apim-Subscription-Key: $KEY"
    curl -i "$GW/petstore/inconnu" -H "Ocp-Apim-Subscription-Key: $KEY"
    ```

**Résultat attendu :** la console renvoie **200 OK** et une liste d'animaux ; la trace montre l'URL réellement appelée, `https://petstore3.swagger.io/api/v3/pet/findByStatus?status=available`, et la durée de l'appel au service principal. Sans clé, curl affiche **HTTP/1.1 401** et un message signalant l'absence de clé d'abonnement : le service principal n'a pas été appelé. Avec la clé, le code est **200**. Le chemin inconnu renvoie **404** : aucune opération ne correspond, la passerelle répond elle-même. Les données de Petstore sont partagées par tous ses utilisateurs : un `id` peut disparaître entre deux appels ; reprenez alors un autre `id`. Si l'appel avec la clé renvoie 401, vérifiez qu'il n'y a pas d'espace en trop dans la variable `KEY`.

L'abonnement d'accès total est réservé à l'administration : à l'atelier 3, vous le remplacerez par un abonnement de produit.

### 4. Créer l'API simulée Statut

#### Pourquoi cette étape

Une API simulée répond à partir de l'exemple déclaré dans sa description, sans service principal. Elle permet de publier un contrat avant son implémentation et sert de repli si Petstore est indisponible.

#### 4.1. Créer une API HTTP vide nommée Statut avec le suffixe statut

- **A2-4.1.1** — Ouvrez **APIs** > **APIs** > **+ Add API**, choisissez **HTTP** (définition manuelle), puis **Basic**. Saisissez **Display name** `Statut`, **Name** `statut` et **API URL suffix** `statut`. Laissez **Web service URL** vide puisque la passerelle fournira elle-même la réponse. Cliquez sur **Create**, puis vérifiez **Settings** > **Subscription required** pour utiliser la clé dans les tests.

#### 4.2. Ajouter l'opération GET /ping avec un exemple de réponse 200

- **A2-4.2.1** — Sélectionnez **Statut**, ouvrez **Design** puis **+ Add operation**. Dans **Display name**, saisissez `Ping`. Choisissez la méthode **GET** et saisissez `/ping` comme chemin de l’opération. Le suffixe `statut` sera ajouté par la passerelle.
- **A2-4.2.2** — Dans **Responses**, cliquez sur **+ Add response** et sélectionnez **200 OK**. Dans **Representations**, cliquez sur **+ Add representation**, filtrez sur `application/json` et sélectionnez cette ligne. Cliquez dans la cellule **Sample** pour ouvrir son éditeur, collez le bloc suivant, puis cliquez sur **Save**. La politique de simulation utilisera ce contenu. [Réponse simulée dans le portail](https://learn.microsoft.com/en-us/azure/api-management/mock-api-responses?tabs=azure-portal).

    ```json
    {"statut": "ok", "source": "simulation"}
    ```

#### 4.3. Activer la réponse simulée et tester /statut/ping

- **A2-4.3.1** — Sur l’opération **Ping**, dans **Inbound processing**, cliquez sur **+ Add policy**, choisissez **Mock responses**, vérifiez **200 OK, application/json**, puis cliquez sur **Save**.
- **A2-4.3.2** — Testez l'opération dans l'onglet **Test**, puis depuis Cloud Shell :

    ```bash
    curl -s "$GW/statut/ping" -H "Ocp-Apim-Subscription-Key: $KEY"
    ```

**Résultat attendu :** l'éditeur de code de l'opération contient `<mock-response status-code="200" content-type="application/json" />` dans `<inbound>`. La console et curl renvoient `{"statut": "ok", "source": "simulation"}` avec le code 200. La zone **Backend** de l'opération signale que la réponse est simulée. Si la réponse est vide, l'exemple n'a pas été enregistré dans la représentation : reprenez la tâche **A2-4.2.2**.

### 5. Vérifier avant la production (optionnel)

#### Pourquoi cette étape

Une API qui répond n'est pas encore prête pour des consommateurs réels. Vous établissez la liste des contrôles qui manquent encore à votre API Petstore ; les ateliers 3 et 4 en traiteront une partie.

#### 5.1. Établir six vérifications avant production et leur moyen de contrôle

- **A2-5.1.1** — Créez `C:\APIM\reponses-atelier2.txt` avec la trame de la section « Fichier de réponses ».
- **A2-5.1.2** — Notez six vérifications à mener avant d'ouvrir Petstore à des consommateurs, chacune avec la manière de la contrôler dans l'instance ou par un appel. Enregistrez.
- **A2-5.1.3** — Comparez votre liste à la section « Réponses de référence ».

**Résultat attendu :** votre liste couvre au moins quatre des domaines de la référence : documentation, transport, contrôle d'accès, protection du service principal, consommation, supervision, évolution, disponibilité.

## Erreurs fréquentes

| Symptôme | Cause probable | Correction |
|---|---|---|
| Nom d'instance refusé | Nom déjà utilisé dans Azure | Changer les initiales |
| Import en échec | URL de spécification mal saisie ou Petstore indisponible | Vérifier l'URL avec curl ; à défaut, poursuivre avec Statut et signaler la référence |
| 401 malgré la clé | Clé incomplète, mauvais en-tête | Recopier la clé, vérifier `Ocp-Apim-Subscription-Key` |
| 404 sur toute l'API | Suffixe différent de `petstore` | Onglet **Settings** de l'API |
| 500 sur Statut | Réponse 200 sans exemple | Ajouter l'exemple JSON à la représentation |

## Validation finale

- La vue d'ensemble de l'instance affiche **Online** et **Basic v2**.
- `curl -s -o /dev/null -w "%{http_code}\n" "$GW/petstore/store/inventory" -H "Ocp-Apim-Subscription-Key: $KEY"` affiche `200`, et `401` sans l'en-tête.
- `curl -s "$GW/statut/ping" -H "Ocp-Apim-Subscription-Key: $KEY"` renvoie l'exemple simulé.
- Si vous avez réalisé le bonus, `C:\APIM\reponses-atelier2.txt` contient six vérifications comparées à la référence.

## Réponses de référence

| Vérification | Contrôle |
|---|---|
| Opérations décrites, exemples et codes de retour documentés | Onglet **Design**, aperçu dans le portail des développeurs |
| HTTPS seul | **Settings** > **Schéma d'URL** |
| Aucun appel anonyme | Appel sans clé ni jeton : 401 |
| Service principal non joignable en contournant la passerelle | Appel direct au service principal refusé ; dans le laboratoire, Petstore est public : simplification pédagogique |
| Limites et quotas définis | Politiques du produit (atelier 3) |
| Supervision et alertes actives | Journaux et Application Insights (atelier 4) |
| Stratégie de versions et de révisions | Ensemble de versions (atelier 3) |
| Niveau de service avec SLA | **Overview** > niveau tarifaire : pas Développeur |
| Configuration reproductible | Export ou modèle Bicep, Terraform, commandes `az apim` versionnées |
