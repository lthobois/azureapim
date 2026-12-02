# Atelier 4 - Sécuriser une API et mettre en place son suivi d'usage

## Objectif opérationnel

Protéger l’API Petstore par la validation d'un jeton OAuth 2.0 (Open Authorization) émis par Microsoft Entra ID, publier le portail des développeurs, connecter Application Insights et Log Analytics, puis analyser l'usage et écrire une requête de détection d'usage anormal.

## Situation professionnelle simulée

La clé d'abonnement identifie un consommateur mais ne prouve pas son identité : quiconque l'obtient peut l'utiliser. Vous exigez désormais un jeton émis par Microsoft Entra ID pour appeler l’API Petstore, vous ouvrez le portail des développeurs et vous mettez en place la supervision qui permettra de repérer un usage anormal.

## Résultat attendu

À la fin de l'atelier, vous disposez :

- des inscriptions d'applications `apim-fdx-NN-api` et `apim-fdx-NN-client` ;
- de l’API Petstore qui renvoie 401 sans jeton valide et 200 avec un jeton ;
- en bonus, du portail des développeurs publié, d’un compte local connecté et d’un appel réussi depuis la console de test ;
- d'Application Insights `appi-apim-NN` et de l'espace de travail Log Analytics `log-apim-NN` alimentés par l'instance.

## Environnement

Dans Cloud Shell, définissez la route de l’opération **Finds Pets by status** de Petstore avant le premier appel.

~~~bash
ROUTE='/petstore/pet/findByStatus?status=available'
~~~

- Instance Basic v2 de [l’atelier 1](Atelier01_Composants_et_niveaux.md), l’API Petstore et Statut de [l’atelier 2](Atelier02_Deploiement_et_exposition.md), produit **Partenaires**, abonnement `partenaire-NN` et limite de l’[atelier 3](Atelier03_Produits_et_politiques.md). Retrouvez **Gateway URL** dans **Overview** et la clé primaire dans **APIs** > **Subscriptions** > `partenaire-NN`.
- Droit de créer des inscriptions d'applications dans Microsoft Entra ID : [portail Azure](https://portal.azure.com) → **Microsoft Entra ID** → **App registrations**. Si ce droit vous est refusé, le formateur vous remet les identifiants de deux inscriptions préparées.
- Azure Cloud Shell en **Bash**, avec les variables `GW` et `KEY` (clé primaire de `partenaire-NN`) :

    ```bash
    GW="https://apim-fdx-NN-xx.azure-api.net"
    KEY="<cle primaire de partenaire-NN>"
    ```

La limitation du produit reste à 5 appels par minute : les commandes de cet atelier espacent les appels en conséquence.

## Repérer une tâche

Chaque tâche porte une référence de la forme **A4-2.2.1** : atelier, thématique, action et tâche. En cas de blocage, communiquez cette seule référence au formateur.

## Progression de l'atelier

| Étape | Thématique |
|---|---|
| 1 | Inscrire l'API et le client dans Entra ID |
| 2 | Protéger l’API Petstore par un jeton |
| 3 | Appeler l'API sans puis avec jeton |
| 4 | Publier et tester le portail des développeurs avec un compte local (optionnel) |
| 5 | Connecter la supervision et générer du trafic |
| 6 | Analyser l'usage et détecter une anomalie |

## Déroulé de l'atelier

### 1. Inscrire l'API et le client dans Entra ID

#### Pourquoi cette étape

Dans le flux d'identifiants client, deux applications sont déclarées dans Entra ID : l'API, qui sera l'audience du jeton, et le client, qui prouve son identité par un secret pour obtenir ce jeton.

#### 1.1. Inscrire apim-fdx-NN-api et exposer son URI d'ID d'application api://

- **A4-1.1.1** — Dans la recherche globale du portail, ouvrez **Microsoft Entra ID**. Vérifiez que le domaine affiché est celui de formation. Ouvrez **App registrations** > **+ New registration**. Saisissez `apim-fdx-NN-api`, choisissez **Accounts in this organizational directory only** et laissez **Redirect URI** vide. Cliquez sur **Register**, puis ouvrez **Overview** et repérez **Application (client) ID** et **Directory (tenant) ID**.
- **A4-1.1.2** — Dans **Expose an API**, cliquez sur **Add** à côté de **Application ID URI**. Le bouton peut s’appeler **Add the App ID URI** dans le portail français. Acceptez la valeur proposée `api://<ID d'application>`, puis enregistrez.

#### 1.2. Inscrire apim-fdx-NN-client et lui créer un secret

- **A4-1.2.1** — Revenez à **App registrations** > **+ New registration**. Inscrivez `apim-fdx-NN-client` dans le même annuaire, avec **Accounts in this organizational directory only** et **Redirect URI** vide. Cliquez sur **Register**, puis repérez son propre **Application (client) ID** dans **Overview**. Il identifie le client qui présente le jeton. L’identifiant de la première inscription identifie l’API destinataire du jeton.
- **A4-1.2.2** — Dans **Certificates & secrets**, cliquez sur **+ New client secret**, saisissez `atelier4` comme description et choisissez la durée prédéfinie la plus courte (90 jours dans le portail testé), puis cliquez sur **Add**.
- **A4-1.2.3** — Copiez immédiatement la colonne **Value** du secret et définissez dans Cloud Shell les variables suivantes, en relevant les identifiants dans **Overview** de chaque inscription :

    ```bash
    TENANT="<ID de l'annuaire (locataire)>"
    API_ID="<ID d'application (client) de apim-fdx-NN-api>"
    CLIENT_ID="<ID d'application (client) de apim-fdx-NN-client>"
    read -r -s -p 'Valeur du secret client : ' CLIENT_SECRET; printf '\n'
    ```

**Résultat attendu :** la page **Expose an API** de `apim-fdx-NN-api` affiche l'URI `api://` suivi de son ID d'application. La valeur du secret n'est affichée qu'une fois : si vous l'avez perdue ou si la session Cloud Shell a expiré, créez un nouveau secret plutôt que de chercher l'ancien. Un message « Vous n'êtes pas autorisé à créer des inscriptions » signifie que le locataire l'interdit : signalez la référence **A4-1.1.1**.

### 2. Protéger l’API Petstore par un jeton

#### Pourquoi cette étape

La passerelle valide la signature, l'émetteur, l'audience et l'expiration du jeton avant tout appel au service principal. Les identifiants du locataire et de l'API sont stockés en valeurs nommées pour ne rien coder en dur dans la politique.

#### 2.1. Créer les valeurs nommées tenant-id et api-app-id

- **A4-2.1.1** — Dans l'instance, ouvrez **APIs** > **Named values** > **+ Add** : nom et nom d'affichage `tenant-id`, type **Plain**, valeur : l'ID de l'annuaire. Enregistrez.
- **A4-2.1.2** — Ajoutez de même `api-app-id` avec l'ID d'application de `apim-fdx-NN-api`.

#### 2.2. Ajouter validate-azure-ad-token en entrée de toutes les opérations de l’API Petstore

- **A4-2.2.1** — Ouvrez l’API Petstore, **All operations**, puis l'éditeur de code de la section **Inbound processing**.
- **A4-2.2.2** — Remplacez la section `<inbound>` par le bloc suivant, puis enregistrez :

    ```xml
    <inbound>
        <base />
        <validate-azure-ad-token tenant-id="{{tenant-id}}">
            <audiences>
                <audience>api://{{api-app-id}}</audience>
                <audience>{{api-app-id}}</audience>
            </audiences>
        </validate-azure-ad-token>
        <set-header name="Authorization" exists-action="delete" />
    </inbound>
    ```

**Résultat attendu :** la politique est enregistrée sans erreur et la section `<outbound>` conserve l'en-tête `X-Correlation-Id` de l'atelier 3. La politique est placée après `<base />` : la limitation et le quota du produit s'exécutent d'abord, puis le jeton est contrôlé. Les deux audiences acceptent les jetons au format v1, dont l'audience est l'URI `api://`, et au format v2, dont l'audience est l'ID d'application.

### 3. Appeler l'API sans puis avec jeton

#### Pourquoi cette étape

Les appels comparés prouvent que la clé seule ne suffit plus et que seul un client authentifié par Entra ID accède à l'API.

#### 3.1. Appeler l’API Petstore avec la clé seule

- **A4-3.1.1** — Dans Cloud Shell :

    ```bash
    curl -i "$GW$ROUTE" -H "Ocp-Apim-Subscription-Key: $KEY"
    ```

#### 3.2. Obtenir un jeton par le flux d'identifiants client et lire ses revendications

- **A4-3.2.1** — Demandez un jeton à Entra ID :

    ```bash
    TOKEN=$(curl -s -X POST "https://login.microsoftonline.com/$TENANT/oauth2/v2.0/token" \
      -d "grant_type=client_credentials" -d "client_id=$CLIENT_ID" \
      --data-urlencode "client_secret=$CLIENT_SECRET" \
      -d "scope=api://$API_ID/.default" | jq -r .access_token)
    if [[ -z "$TOKEN" || "$TOKEN" == null ]]; then
      echo 'Aucun jeton reçu : vérifiez la réponse Entra ID avant de poursuivre.'
    else
      echo 'Jeton reçu.'
    fi
    ```

- **A4-3.2.2** — Décodez la partie centrale du jeton, qui contient les revendications :

    ```bash
    P=$(echo "$TOKEN" | cut -d. -f2 | tr '_-' '/+'); while [ $(( ${#P} % 4 )) -ne 0 ]; do P="$P="; done
    echo "$P" | base64 -d | jq '{aud, iss, appid, azp, ver, exp}'
    ```

#### 3.3. Appeler l’API Petstore avec la clé et le jeton, puis avec un jeton altéré

- **A4-3.3.1** — Après une minute sans appel, lancez :

    ```bash
    curl -s -D - -o /dev/null "$GW$ROUTE" -H "Ocp-Apim-Subscription-Key: $KEY" -H "Authorization: Bearer $TOKEN" | grep -i -E "HTTP/|x-correlation-id"
    curl -s -o /dev/null -w "%{http_code}\n" "$GW$ROUTE" -H "Ocp-Apim-Subscription-Key: $KEY" -H "Authorization: Bearer ${TOKEN}x"
    ```

**Résultat attendu :** avec la clé seule, la passerelle renvoie **401** et un message d'erreur sur le jeton absent ou invalide. Le jeton commence par `eyJ` ; ses revendications montrent `aud` égal à `api://<API_ID>` (jeton v1) ou à `<API_ID>` (jeton v2), `iss` contenant votre ID de locataire, `appid` ou `azp` égal à `CLIENT_ID`, et `exp` sous forme de date Unix. Avec la clé et le jeton, l'appel renvoie **200** et l'en-tête `x-correlation-id`. Le jeton altéré renvoie **401** : la signature n'est plus valide. Si `TOKEN` vaut `null`, affichez la réponse d'Entra ID en retirant `| jq -r .access_token` : un code `AADSTS7000215` signale un secret erroné, `AADSTS500011` une étendue inconnue. La console de test du portail Azure renvoie désormais 401 sur l’API Petstore, car elle n'envoie pas de jeton : c'est attendu.

Le dernier réglage retire le jeton avant l’appel au service principal. Si l’appel direct à `https://petstore3.swagger.io/api/v3/pet/findByStatus?status=available` renvoie `500`, ajoutez temporairement une opération `GET /atelier4-sonde` dans Petstore. Dans sa section `inbound`, après `<base />`, ajoutez `<return-response><set-status code="200" reason="OK" /></return-response>`. Rejouez les trois appels sur `/petstore/atelier4-sonde`. Vous devez obtenir `401`, `200`, puis `401`. Le `<base />` applique les contrôles d’authentification avant la réponse simulée.

### 4. Publier et tester le portail des développeurs avec un compte local (optionnel)

#### Pourquoi cette étape

Le portail permet aux consommateurs de découvrir les API et de s'abonner en libre-service. Ses modifications ne sont visibles qu'après publication, et la visibilité des produits dépend des groupes.

#### 4.1. Publier le portail et activer CORS pour sa console de test

- **A4-4.1.1** — Dans l’instance, ouvrez **Developer portal** > **Portal settings**. Si le portail est désactivé, sélectionnez **Enabled** puis **Save**. Attendez la confirmation d’activation avant d’ouvrir **Portal overview**. Si Azure signale que le service est en cours de transition, attendez la fin de la mise à jour, puis actualisez la vue. Cliquez sur **Publish** et confirmez. [Activation du portail des développeurs](https://learn.microsoft.com/en-us/azure/api-management/developer-portal-overview).
- **A4-4.1.2** — Sur la même page, cliquez sur **Enable CORS** si le bouton est proposé. Confirmez l’ajout de l’origine du portail et vérifiez que le récapitulatif signale que CORS est configuré.

#### 4.2. Comparer la vue administrateur et la vue anonyme

- **A4-4.2.1** — Cliquez sur **Developer portal** en haut de la page de l’instance pour ouvrir l’éditeur. Dans **Pages**, sélectionnez **Products: List**, puis **View as > Administrators**. Si l’aperçu affiche **No products to display**, vérifiez dans Azure **Products > Partenaires > Product > Visibility** que les groupes **Administrators** et **Developers** sont associés au produit. Relevez l’écart entre l’aperçu et la configuration.
- **A4-4.2.2** — Ouvrez `https://apim-fdx-NN-xx.developer.azure-api.net/products` dans une fenêtre de navigation privée. Vérifiez que le bouton **Sign in** est affiché avant de contrôler la liste des produits.

**Résultat attendu :** le produit **Partenaires** est publié et associé à **Administrators** et **Developers**. Si l’éditeur affiche le catalogue, comparez son contenu avec la liste des API du produit sous **Products** dans Azure. En navigation privée, le visiteur anonyme appartient au groupe **Invités** : **Partenaires**, visible seulement des groupes Administrateurs et Développeurs, n'apparaît pas. CORS (Cross-Origin Resource Sharing) autorise la console de test du portail à appeler la passerelle depuis le domaine du portail. Si le portail ne charge pas, vérifiez l’état de publication. Si le catalogue anonyme charge et affiche **No products to display**, le résultat est compatible avec la visibilité du produit.

#### 4.3. Activer le fournisseur Username and password et créer un compte

- **A4-4.3.1** — Dans le portail Azure, ouvrez votre instance puis **Developer portal** > **Identities**. Vérifiez que **Username and password** figure dans **Provider type**. S’il est absent, sélectionnez **+ Add**, choisissez **Username and password** dans **Type**, puis cliquez sur **Add**. Après cet ajout, revenez dans **Portal overview** et republiez le portail. [Configurer le fournisseur Username and password](https://learn.microsoft.com/en-us/azure/api-management/developer-portal-basic-authentication).
- **A4-4.3.2** — Ouvrez **Developer portal** > **Users** > **+ Add**. Renseignez le prénom et le nom du compte de test, une adresse e-mail de formation et un mot de passe réservé à ce compte. Cliquez sur **Add**, puis vérifiez que le compte est **Active** et appartient au groupe **Developers**. [Créer un compte développeur](https://learn.microsoft.com/en-us/azure/api-management/api-management-howto-create-or-invite-developers).

#### 4.4. Se connecter, s’abonner et appeler Statut

- **A4-4.4.1** — Revenez dans la fenêtre privée de l’étape 4.2. Cliquez sur **Sign in**, puis saisissez l’adresse e-mail et le mot de passe du compte local. Vérifiez que le profil affiche ce compte. Ouvrez **Products** et vérifiez que **Partenaires** est désormais visible.
- **A4-4.4.2** — Ouvrez **Partenaires**, saisissez `portail-NN` comme nom d’abonnement et cliquez sur **Subscribe**. Dans le profil du compte, vérifiez que l’abonnement au produit est actif. S’il est en attente, vérifiez dans le portail Azure le réglage d’approbation du produit configuré à l’atelier 3. [Abonnements API Management](https://learn.microsoft.com/en-us/azure/api-management/api-management-howto-create-subscriptions).
- **A4-4.4.3** — Dans **APIs**, ouvrez **Statut** > **Ping** puis **Try it**. Sélectionnez l’abonnement `portail-NN` dans la console, ou renseignez l’en-tête `Ocp-Apim-Subscription-Key` avec sa clé primaire depuis le profil. Cliquez sur **Send** et contrôlez le code **200** et le corps `{"statut":"ok","source":"simulation"}`. Après le test, déconnectez-vous et vérifiez dans **Products** que **Partenaires** est de nouveau masqué.

**Résultat attendu.** Le compte local ouvre une session et donne accès au produit. La clé de son abonnement autorise l’appel à `GET /statut/ping`. Petstore exige toujours son jeton Microsoft Entra ID en plus de la clé. Si la console signale une erreur CORS, reprenez **A4-4.1.2**. Si la passerelle renvoie **401** sur Statut, vérifiez la clé et l’état de l’abonnement.

### 5. Connecter la supervision et générer du trafic

#### Pourquoi cette étape

Les journaux de passerelle envoyés à Log Analytics décrivent chaque appel et alimentent l'analytique ; Application Insights suit les requêtes et les dépendances vers le service principal. Les données arrivent avec quelques minutes de retard : le trafic est généré dès la connexion.

#### 5.1. Créer l'espace de travail log-apim-NN et Application Insights appi-apim-NN

- **A4-5.1.1** — Recherchez **Log Analytics workspaces** > **Create**. Dans **Basics**, choisissez l’abonnement de formation, le groupe `rg-apim-NN` et la région de l’instance. Saisissez `log-apim-NN`, puis **Review + create** > **Create**. Attendez la fin du déploiement. Cet espace reçoit les journaux et permet de les interroger.
- **A4-5.1.2** — Recherchez **Application Insights** > **Create**. Dans **Basics**, choisissez le même abonnement, groupe et région. Saisissez `appi-apim-NN` et sélectionnez l’espace de travail `log-apim-NN`. Cliquez sur **Review + create** > **Create** et attendez la fin du déploiement. Cette ressource recevra les traces applicatives de la passerelle.

#### 5.2. Connecter Application Insights à l'instance et l'activer sur toutes les API

- **A4-5.2.1** — Dans votre instance API Management, ouvrez **Monitoring** > **Application Insights** > **+ Add**. Sélectionnez `appi-apim-NN`, saisissez une description et laissez **Add availability monitor** décoché si proposé. Cliquez sur **Create** et contrôlez que la connexion apparaît dans la liste. La connexion donne une destination aux traces. Activez ensuite leur collecte à l’étape suivante. [Intégration d’Application Insights](https://learn.microsoft.com/en-us/azure/api-management/api-management-howto-app-insights).
- **A4-5.2.2** — Ouvrez **APIs** > **APIs** > **All APIs** > **Settings**. Dans **Diagnostic logs**, onglet **Application Insights**, cochez **Enable**, choisissez la destination `appi-apim-NN`, un échantillonnage de `100` %, puis enregistrez.

#### 5.3. Envoyer les journaux de passerelle vers log-apim-NN par le paramètre de diagnostic diag-apim-NN

- **A4-5.3.1** — Ouvrez **Monitoring** > **Diagnostic settings** (**Supervision** > **Paramètres de diagnostic** dans le portail français) > **+ Add diagnostic setting**. Nom `diag-apim-NN`, cochez la catégorie des journaux de passerelle (**Logs related to ApiManagement Gateway**), puis **Send to Log Analytics workspace** : `log-apim-NN`, table de destination **Resource specific**. Enregistrez.

#### 5.4. Générer un trafic normal, puis deux rafales anormales

- **A4-5.4.1** — Générez dix appels normaux espacés, qui respectent la limite :

    ```bash
    for i in $(seq 1 10); do curl -s -o /dev/null -w "%{http_code} " "$GW$ROUTE" -H "Ocp-Apim-Subscription-Key: $KEY" -H "Authorization: Bearer $TOKEN"; sleep 13; done; echo
    ```

- **A4-5.4.2** — Simulez des appels sans jeton puis une rafale :

    ```bash
    for i in $(seq 1 12); do curl -s -o /dev/null -w "%{http_code} " "$GW$ROUTE" -H "Ocp-Apim-Subscription-Key: $KEY"; done; echo
    sleep 60
    for i in $(seq 1 20); do curl -s -o /dev/null -w "%{http_code} " "$GW/statut/ping" -H "Ocp-Apim-Subscription-Key: $KEY"; done; echo
    ```

**Résultat attendu :** les appels normaux affichent dix fois `200` ; la première série anormale affiche des `401` puis des `429` une fois la limite atteinte, car la limite du produit s'applique avant le contrôle du jeton ; la rafale sur Statut affiche des `200` puis des `429`. Sur Basic v2, le rang du premier refus peut varier. Le jeton expire au bout d'environ une heure : si les appels normaux renvoient 401, reprenez la tâche **A4-3.2.1**. Pendant l'arrivée des données, vous pouvez revenir à l’étape 4 pour publier le portail.

### 6. Analyser l'usage et détecter une anomalie

#### Pourquoi cette étape

Un usage anormal se repère par rapport à une référence : pic d'appels d'un abonnement, rafales de 401 ou de 429, nouvelle origine. Vous lisez les statistiques, puis vous transformez ces signaux en requête exploitable par une alerte.

#### 6.1. Consulter les requêtes dans Application Insights

- **A4-6.1.1** — Environ cinq minutes après le trafic, ouvrez `appi-apim-NN` > **Logs**, fermez la galerie de requêtes et choisissez **Mode KQL** dans le sélecteur. Si l’écran affiche le mode **Agent**, désactivez-le pour revenir à l’éditeur manuel. Exécutez :

    ```kusto
    requests
    | where timestamp > ago(1h)
    | summarize Appels = count() by name, resultCode
    | order by Appels desc
    ```

- **A4-6.1.2** — Ouvrez **Investigate** > **Application map** et sélectionnez le lien vers le service principal.

#### 6.2. Lire l'analytique et les journaux de passerelle de l'instance

- **A4-6.2.1** — Dans l'instance, ouvrez **Monitoring** > **Analytics** et parcourez les vues par API, par opération et par abonnement.
- **A4-6.2.2** — Ouvrez **Monitoring** > **Logs** (**Supervision** > **Journaux** dans le portail français), sélectionnez **Mode KQL** comme à l’étape **A4-6.1.1**, puis exécutez :

    ```kusto
    ApiManagementGatewayLogs
    | where TimeGenerated > ago(1h)
    | summarize Appels = count() by ApiId, ResponseCode, ApimSubscriptionId
    | order by Appels desc
    ```

Après l’activation d’un nouveau paramètre de diagnostic, Azure Monitor indique que les premières données peuvent prendre jusqu’à 90 minutes à arriver. Si la requête est vide pendant la séance, vérifiez la destination et la catégorie **GatewayLogs**, puis relancez-la après ingestion. [Délai initial des paramètres de diagnostic Azure Monitor](https://learn.microsoft.com/azure/azure-monitor/data-collection/diagnostic-settings#expected-latency-after-creating-a-diagnostic-setting).

#### 6.3. (Optionnel) Écrire une requête de détection et définir la réaction associée

- **A4-6.3.1** — Écrivez dans l'onglet **Logs** de l'instance une requête qui signale, par intervalle de 5 minutes, les adresses IP ou les abonnements présentant plus de 10 réponses 401 ou plus de 5 réponses 429. Exécutez-la, puis expliquez la réaction prévue si un seuil est dépassé.
- **A4-6.3.2** — Comparez votre requête à la section « Réponses de référence ».

**Résultat attendu :** la requête Application Insights liste les opérations appelées avec leurs codes 200, 401 et 429 ; le mappage d’application montre la dépendance vers le nom d’hôte du service choisi avec sa durée moyenne. La table `ApiManagementGatewayLogs` ventile les appels reçus par API, code de réponse et abonnement `partenaire-NN`. Les totaux peuvent différer pendant l’ingestion. Votre requête de détection renvoie au moins une ligne correspondant aux rafales de l'étape 5, avec l'adresse IP de Cloud Shell. Si l'analytique ou la table sont vides, les journaux ne sont pas encore arrivés : attendez cinq minutes de plus ; si elles restent vides après quinze minutes, vérifiez le paramètre de diagnostic de la tâche **A4-5.3.1**.

## Erreurs fréquentes

| Symptôme | Cause probable | Correction |
|---|---|---|
| 401 avec un jeton valide | Audience différente de celles de la politique | Comparer `aud` du jeton aux valeurs nommées |
| `TOKEN` vaut `null` | Secret erroné ou étendue mal formée | Afficher la réponse d'Entra ID et lire le code `AADSTS` |
| Politique refusée à l'enregistrement | Valeur nommée absente | Créer `tenant-id` et `api-app-id` |
| 429 pendant le trafic normal | Appels trop rapprochés | Respecter l'espacement de 13 secondes |
| Journaux vides | Délai d'ingestion ou paramètre de diagnostic absent | Attendre ; vérifier `diag-apim-NN` |

## Validation finale

- l’API Petstore renvoie 401 sans jeton et 200 avec la clé et un jeton valide.
- Si vous avez réalisé l’étape 4, le compte local voit **Partenaires** après connexion et obtient **200** sur **Statut** avec son abonnement. Le produit est masqué après déconnexion.
- Application Insights `appi-apim-NN` et la table `ApiManagementGatewayLogs` contiennent les appels de l'atelier.

## Réponses de référence

```kusto
ApiManagementGatewayLogs
| where TimeGenerated > ago(1h)
| summarize Appels = count(),
            Refus401 = countif(ResponseCode == 401),
            Refus429 = countif(ResponseCode == 429)
    by CallerIpAddress, ApimSubscriptionId, bin(TimeGenerated, 5m)
| where Refus401 > 10 or Refus429 > 5
| order by TimeGenerated desc
```

- **Seuils :** fixés au-dessus de l'usage normal observé, qui ne produit ni 401 ni 429 ; en production, ils se calent sur plusieurs semaines d'historique.
- **Réaction :** vérifier l'abonnement et l'adresse IP concernés ; en cas de rafale de 401, suspendre l'abonnement ou régénérer sa clé ; en cas de 429 répétés, contacter le consommateur pour corriger son client ou revoir la limite.
- **Industrialisation :** créer une règle d'alerte de recherche dans les journaux à partir de cette requête, évaluée toutes les 5 minutes.

## Pour aller plus loin (optionnel)

- Depuis **Logs**, cliquez sur **New alert rule** pour transformer la requête de référence en alerte, avec une action par courriel vers votre adresse.
- Ajoutez `<client-application-ids><application-id>{{client-app-id}}</application-id></client-application-ids>` à la politique, après avoir créé la valeur nommée `client-app-id`, pour n'accepter que votre client.

## Nettoyage (optionnel)

Si vous devez encore réaliser [l’atelier 5](Atelier05_Trois_services_principaux.md), conservez le groupe et la passerelle jusqu’à la fin de ce parcours. Le formateur coordonne la suppression des groupes en fin de formation. Les inscriptions d'applications ne sont pas dans ces groupes : supprimez `apim-fdx-NN-api` et `apim-fdx-NN-client` dans **Microsoft Entra ID** > **App registrations** si le formateur vous le demande. Cette suppression est définitive.
