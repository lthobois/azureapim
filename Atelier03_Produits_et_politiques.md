# Atelier 3 - Encadrer l'usage par un produit et des politiques

## Objectif opérationnel

Créer un produit regroupant plusieurs API, gérer un abonnement et la rotation de ses clés, lui associer une politique de limitation de débit et un quota, ajouter une transformation d'en-tête, observer le comportement au dépassement, puis publier une seconde version d'API.

## Situation professionnelle simulée

L’API du laboratoire et l'API Statut de l'atelier 2 sont appelables par quiconque possède la clé d'accès total. Vous les proposez désormais à des consommateurs sous la forme d'un produit **Partenaires**, avec un abonnement par consommateur et des limites qui protègent le service principal.

## Résultat attendu

À la fin de l'atelier, vous disposez :

- du produit **Partenaires** publié, contenant l’API du laboratoire et Statut ;
- de l'abonnement `partenaire-NN` dont la clé primaire a été régénérée ;
- d'une limitation à 5 appels par minute et d'un quota de 200 appels par heure sur le produit ;
- de l'en-tête `X-Correlation-Id` ajouté aux réponses de l’API du laboratoire ;
- en bonus, de la version `v2` de Statut, appelable sous `/statut/v2/ping` ;
- d'un seuil de limitation justifié dans `C:\APIM\reponses-atelier3.txt`.

## Environnement

Choisissez le même service qu’à l’atelier 2. Dans cet atelier, « API du laboratoire » désigne l’API de la première colonne.

| API du laboratoire | Opération de test | Valeur de `ROUTE` |
|---|---|---|
| Contrôle d’état (Azure Functions) | Vérifier l’état du service | `/controle-etat/health` |
| Petstore | Returns pet inventories by status | `/petstore/store/inventory` |

Dans Cloud Shell, définissez la route avant le premier appel. Adaptez la valeur si vous utilisez Petstore.

~~~bash
ROUTE='/controle-etat/health'
~~~


- Terminez le parcours choisi dans [l’atelier 2](Atelier02_Deploiement_et_exposition.md) pour disposer de l’API du laboratoire et de Statut sur l’instance de l’atelier 1. Pour reprendre, recherchez **API Management services**, filtrez sur `rg-apim-NN`, ouvrez votre instance, puis copiez **Overview** > **Gateway URL**. Sous **APIs** > **APIs**, vérifiez que l’API du laboratoire et Statut sont présentes.
- Azure Cloud Shell en **Bash**. Si la session a expiré, redéfinissez la variable `GW` :

    ```bash
    GW="https://apim-fdx-NN-xx.azure-api.net"
    ```

## Repérer une tâche

Chaque tâche porte une référence de la forme **A3-3.3.1** : atelier, thématique, action et tâche. En cas de blocage, communiquez cette seule référence au formateur.

## Progression de l'atelier

| Étape | Thématique |
|---|---|
| 1 | Créer le produit Partenaires |
| 2 | Gérer l'abonnement et ses clés |
| 3 | Ajouter et éprouver les politiques |
| 4 | Publier une version v2 (optionnel) |
| 5 | Choisir un seuil pour un usage réel (optionnel) |

## Fichier de réponses

Seule l'étape 5 demande une prise de notes, dans `C:\APIM\reponses-atelier3.txt` :

```text
ATELIER 3 - Seuil de limitation

Limite retenue (appels par minute et par abonnement) :
Calcul :
Comportement attendu du client au depassement :
```

## Déroulé de l'atelier

### 1. Créer le produit Partenaires

#### Pourquoi cette étape

Les consommateurs s'abonnent à un produit, pas à une API. Le produit porte la visibilité, les conditions d'abonnement et les limites communes à toutes ses API.

#### 1.1. Créer le produit Partenaires publié, avec abonnement requis, sans approbation, contenant l’API du laboratoire et Statut

- **A3-1.1.1** — Dans l'instance, ouvrez **APIs** > **Products** > **+ Add**.
- **A3-1.1.2** — Renseignez le nom d'affichage `Partenaires`, l'ID `partenaires` et la description `Produit des consommateurs partenaires`. Cochez **Published** et **Requires subscription** ; laissez **Requires approval** décoché.
- **A3-1.1.3** — Dans la zone **APIs**, sélectionnez l’API du laboratoire et **Statut**, puis cliquez sur **Create**. Si le sélecteur se ferme après le premier choix, créez le produit et ouvrez **Overview** > **Add API**. Sélectionnez l’API manquante, puis cliquez sur **Select**.

#### 1.2. Rendre le produit visible du groupe Développeurs

- **A3-1.2.1** — Dans **Products**, ouvrez **Partenaires** > **Product** > **Visibility**. Si **Developers** est absent de la liste, cliquez sur **+ Add group**, sélectionnez **Developers**, puis cliquez sur **Select**. Vérifiez que le groupe apparaît. Cette association rend le produit visible à ses membres dans le portail des développeurs. [Création et publication d’un produit](https://learn.microsoft.com/en-us/azure/api-management/api-management-howto-add-products).

**Résultat attendu :** la liste des produits affiche **Partenaires** à l'état **Published** ; sa rubrique **APIs** liste l’API du laboratoire et Statut, et son contrôle d'accès les groupes **Administrators** et **Developers**. Les invités, c'est-à-dire les visiteurs anonymes du portail des développeurs, ne voient pas ce produit : vous le vérifierez à l'atelier 4.

### 2. Gérer l'abonnement et ses clés

#### Pourquoi cette étape

L'abonnement matérialise le droit d'un consommateur. Ses deux clés permettent de changer de secret sans interruption de service : c'est la rotation.

#### 2.1. Créer l'abonnement partenaire-NN d'étendue produit Partenaires

- **A3-2.1.1** — Ouvrez **APIs** > **Subscriptions** > **+ Add subscription**. Renseignez le nom `partenaire-NN`, le nom d'affichage `Partenaire NN`, la valeur **Product** du champ **Scope** et le produit **Partenaires**, puis cliquez sur **Create**.
- **A3-2.1.2** — Ouvrez le menu `...` de `partenaire-NN`, cliquez sur **Show/hide keys** et copiez la clé primaire.

#### 2.2. Appeler l’API du laboratoire et Statut avec la clé de partenaire-NN

- **A3-2.2.1** — Dans Cloud Shell, remplacez la clé d'accès total par celle de l'abonnement, puis appelez les deux API :

    ```bash
    KEY="<cle primaire de partenaire-NN>"
    curl -s -o /dev/null -w "%{http_code}\n" "$GW$ROUTE" -H "Ocp-Apim-Subscription-Key: $KEY"
    curl -s "$GW/statut/ping" -H "Ocp-Apim-Subscription-Key: $KEY"
    ```

#### 2.3. Faire tourner la clé primaire et vérifier le basculement sur la clé secondaire

- **A3-2.3.1** — Conservez l'ancienne clé, puis copiez la clé du champ **Secondary key** de `partenaire-NN` :

    ```bash
    OLDKEY="$KEY"
    KEY2="<cle secondaire de partenaire-NN>"
    ```

- **A3-2.3.2** — Dans le menu `...` de `partenaire-NN`, cliquez sur **Regenerate primary key**, confirmez avec **Yes**, puis attendez une dizaine de secondes.
- **A3-2.3.3** — Appelez Statut avec l'ancienne clé, puis avec la clé secondaire :

    ```bash
    curl -s -o /dev/null -w "%{http_code}\n" "$GW/statut/ping" -H "Ocp-Apim-Subscription-Key: $OLDKEY"
    curl -s -o /dev/null -w "%{http_code}\n" "$GW/statut/ping" -H "Ocp-Apim-Subscription-Key: $KEY2"
    ```

- **A3-2.3.4** — Copiez la nouvelle clé primaire et affectez-la à `KEY` : `KEY="<nouvelle cle primaire>"`.

**Résultat attendu :** avec la clé de `partenaire-NN`, les deux API répondent 200, car elles appartiennent toutes deux au produit. Après régénération, l'ancienne clé primaire renvoie **401** tandis que la clé secondaire renvoie **200** : un consommateur passé sur la clé secondaire avant la régénération n'aurait subi aucune interruption. Si l'ancienne clé fonctionne encore, attendez quelques secondes de plus : la propagation n'est pas instantanée.

### 3. Ajouter et éprouver les politiques

#### Pourquoi cette étape

La limitation de débit protège le service principal des rafales ; le quota encadre un volume. Une politique de sortie ajoute à chaque réponse un identifiant d'appel, que le consommateur peut citer au support.

#### 3.1. Ajouter rate-limit 5 appels par 60 s et quota 200 appels par heure au produit Partenaires

- **A3-3.1.1** — Ouvrez le produit **Partenaires**, puis **Product** > **Policies**. Dans **Inbound processing**, ouvrez l’éditeur de code avec l’icône crayon.
- **A3-3.1.2** — Remplacez la section `<inbound>` par le bloc suivant, puis cliquez sur **Save** :

    ```xml
    <inbound>
        <base />
        <rate-limit calls="5" renewal-period="60" />
        <quota calls="200" renewal-period="3600" />
    </inbound>
    ```

Le quota porte sur 200 appels par heure. Son dépassement se lit dans la réponse **403** et l’en-tête `Retry-After`. Pour isoler ce résultat lors d’un essai, utilisez un produit de test muni du quota seul et une opération avec un service principal qui répond. La rafale sur Statut à l’étape 3.3 vérifie la limite de débit à court terme. [Politique de quota par abonnement](https://learn.microsoft.com/en-us/azure/api-management/quota-policy).

#### 3.2. Ajouter l'en-tête X-Correlation-Id en sortie de toutes les opérations de l’API du laboratoire

- **A3-3.2.1** — Ouvrez l’API du laboratoire, sélectionnez **All operations**, puis l'éditeur de code `</>` de la zone **Outbound processing**.
- **A3-3.2.2** — Remplacez la section `<outbound>` par le bloc suivant, puis cliquez sur **Save** :

    ```xml
    <outbound>
        <base />
        <set-header name="X-Correlation-Id" exists-action="override">
            <value>@(context.RequestId.ToString())</value>
        </set-header>
    </outbound>
    ```

#### 3.3. Dépasser la limite avec huit appels rapides à Statut et lire la réponse 429

- **A3-3.3.1** — Attendez une minute sans appel, puis lancez huit appels successifs :

    ```bash
    for i in $(seq 1 8); do printf "Appel %s : " "$i"; curl -s -o /dev/null -w "%{http_code}\n" "$GW/statut/ping" -H "Ocp-Apim-Subscription-Key: $KEY"; done
    ```

- **A3-3.3.2** — Lancez immédiatement un appel détaillé :

    ```bash
    curl -i "$GW/statut/ping" -H "Ocp-Apim-Subscription-Key: $KEY"
    ```

#### 3.4. Vérifier l'en-tête X-Correlation-Id sur une réponse de l’API du laboratoire

- **A3-3.4.1** — Attendez la durée indiquée par `Retry-After`, puis affichez les en-têtes d'une réponse de l’API du laboratoire :

    ```bash
    curl -s -D - -o /dev/null "$GW$ROUTE" -H "Ocp-Apim-Subscription-Key: $KEY" | grep -i -E "HTTP/|x-correlation-id"
    ```

- **A3-3.4.2** — Dans **Test**, sélectionnez l’opération indiquée dans le tableau et envoyez la requête et lisez les en-têtes de la réponse.

**Résultat attendu :** la rafale commence par des **200**, puis le refus **429** apparaît. Le rang du premier refus peut varier sur la passerelle v2. Si les huit appels passent, enchaînez quelques appels rapides et vérifiez que vous utilisez la clé du produit. [Comportement de la politique rate-limit](https://learn.microsoft.com/en-us/azure/api-management/rate-limit-policy). L'appel détaillé affiche `HTTP/1.1 429`, un en-tête `Retry-After` en secondes et un message indiquant que la limite de débit est dépassée. L'appel à l’API du laboratoire renvoie **200** et un en-tête `x-correlation-id` contenant un identifiant unique, différent à chaque appel. Dans la console de test, l'en-tête est également présent, mais la limitation ne s'applique pas : la console utilise l'abonnement d'accès total, qui n'appartient pas au produit Partenaires, donc les politiques du produit ne s'exécutent pas. Si la politique est refusée à l'enregistrement, l'éditeur indique la ligne en erreur : vérifiez la fermeture des balises.

### 4. Publier une version v2 (optionnel)

#### Pourquoi cette étape

Une rupture de contrat impose une nouvelle version, que les consommateurs adoptent à leur rythme pendant que l'ancienne reste disponible. Le segment de chemin rend la version visible dans l'URL.

#### 4.1. Ajouter à Statut une version v2 en segment de chemin dans le produit Partenaires

- **A3-4.1.1** — Dans la liste des API, ouvrez le menu `...` de **Statut**, puis **Add version**.
- **A3-4.1.2** — Renseignez le nom `statut-v2`, choisissez **Path** et saisissez `v2` comme identificateur. Sélectionnez **Partenaires** si le champ **Products** est proposé, puis cliquez sur **Create**.
- **A3-4.1.3** — Ouvrez **Products** > **Partenaires** > **APIs** et contrôlez la présence de la version `v2`. Si elle manque, cliquez sur **+ Add**, sélectionnez la version `v2` de **Statut**, puis **Select**. La clé du produit donne alors accès à la nouvelle version. [Ajout d’une version à un produit](https://learn.microsoft.com/en-us/azure/api-management/api-management-get-started-publish-versions).

#### 4.2. Modifier l'exemple de réponse de la v2 et tester les deux versions

- **A3-4.2.1** — Dans la version **v2** de Statut, ouvrez **Design** > **Ping**. Dans **Frontend**, cliquez sur le crayon, puis ouvrez **Responses** > **200 OK**. Cliquez dans **Sample**, remplacez le JSON par le bloc suivant, puis enregistrez :

    ```json
    {"statut": "ok", "version": "v2"}
    ```

- **A3-4.2.2** — Après une minute sans appel, testez les deux versions :

    ```bash
    curl -s "$GW/statut/ping" -H "Ocp-Apim-Subscription-Key: $KEY"; echo
    curl -s "$GW/statut/v2/ping" -H "Ocp-Apim-Subscription-Key: $KEY"; echo
    ```

**Résultat attendu :** la liste des API regroupe Statut sous un ensemble de versions avec **Original** et **v2**. La version d'origine renvoie toujours `{"statut": "ok", "source": "simulation"}`, la v2 renvoie `{"statut": "ok", "version": "v2"}`. La version v2 a hérité de l'opération et de la politique de réponse simulée de l'original. Si la v2 renvoie 401, elle n'a pas été ajoutée au produit : ouvrez **Settings** de la v2 et ajoutez **Partenaires**.

### 5. Choisir un seuil pour un usage réel (optionnel)

#### Pourquoi cette étape

Les valeurs du laboratoire sont volontairement basses pour être atteintes à la main. En production, le seuil se déduit de l'usage mesuré et de la capacité du service principal.

#### 5.1. Calculer une limite par abonnement pour le cas fourni et la justifier

- **A3-5.1.1** — Créez `C:\APIM\reponses-atelier3.txt` avec la trame de la section « Fichier de réponses ».
- **A3-5.1.2** — Lisez le cas suivant : une API de consultation de stocks sert 8 consommateurs partenaires. Chacun appelle en moyenne 30 fois par minute, 70 fois par minute au 95e centile, et jusqu'à 110 fois par minute lors d'une synchronisation nocturne prévue au contrat. Le service principal supporte 1 200 appels par minute sans dégradation.
- **A3-5.1.3** — Proposez une limite d'appels par minute et par abonnement, notez votre calcul et le comportement attendu d'un client qui reçoit un 429, puis enregistrez.
- **A3-5.1.4** — Comparez à la section « Réponses de référence ».

**Résultat attendu :** une limite comprise entre l'usage légitime le plus élevé et la part de capacité de chaque consommateur, avec un calcul explicite.

## Erreurs fréquentes

| Symptôme | Cause probable | Correction |
|---|---|---|
| Jamais de 429 | Appels faits avec la clé d'accès total ou dans la console de test | Utiliser la clé de `partenaire-NN` dans curl |
| 429 dès le premier appel | Appels précédents dans la même minute | Attendre la valeur de `Retry-After` |
| 403 | Quota de 200 appels atteint | Attendre le renouvellement ou signaler la référence au formateur |
| En-tête de corrélation absent | Politique enregistrée sur une seule opération ou dans `<inbound>` | Vérifier **All operations** > **Outbound processing** |
| `/statut/v2/ping` en 404 | Identificateur ou schéma de version différent | Paramètres de la version v2 |

## Validation finale

- Le produit **Partenaires** est publié avec l’API du laboratoire et Statut. Si vous réalisez l’étape 4, il contient aussi Statut v2.
- L'abonnement `partenaire-NN` fonctionne avec sa nouvelle clé primaire.
- Huit appels rapides produisent des 200 puis des 429 avec `Retry-After`.
- Les réponses de l’API du laboratoire portent `X-Correlation-Id`.
- Si vous avez réalisé l’étape 5, `C:\APIM\reponses-atelier3.txt` contient un seuil justifié et comparé à la référence.

## Réponses de référence

- **Part de capacité par consommateur :** 1 200 / 8 = 150 appels par minute.
- **Usage légitime le plus élevé :** 110 appels par minute lors de la synchronisation nocturne contractuelle ; deux fois le 95e centile donne 140.
- **Limite retenue :** environ 140 appels par minute par abonnement (`<rate-limit calls="140" renewal-period="60" />`) : au-dessus de tout usage légitime, sous la part de capacité. Toute valeur entre 110 et 150 justifiée par ce raisonnement est acceptable.
- **Comportement attendu du client :** lire `Retry-After`, attendre la durée indiquée, puis réessayer avec un délai croissant, sans boucle de nouvelles tentatives immédiates.
- **Suivi :** réviser la limite à partir des 429 observés par abonnement (atelier 4).

## Pour aller plus loin (optionnel)

Ajoutez, dans la section `<inbound>` de l'opération **Ping** de la version d'origine de Statut, après `<base />`, une limitation par adresse IP à 3 appels par minute. Observez qu'elle s'ajoute à la limitation du produit et que l'opération v2, sans cette politique, n'est pas concernée :

```xml
<rate-limit-by-key calls="3" renewal-period="60" counter-key="@(context.Request.IpAddress)" />
```

Retirez ensuite cette politique pour retrouver le comportement de référence avant l'atelier 4.
