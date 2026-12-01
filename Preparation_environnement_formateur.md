# Préparation de l'environnement - Azure API Management - Les Fondamentaux

Document réservé au formateur. Il décrit l'abonnement, les droits, la démonstration facultative et les replis nécessaires aux ateliers.

## Vue d'ensemble

| Élément | Préparation |
|---|---|
| Abonnement Azure de formation | Fournisseurs de ressources inscrits, quota d'instances API Management suffisant |
| Groupes `rg-apim-01` à `rg-apim-NN` | Un par participant, rôle Contributeur |
| Groupe `rg-apim-demo` | Facultatif, pour une démonstration ou un repli |
| Locataire Microsoft Entra ID | Création d'inscriptions d'applications autorisée, ou inscriptions préparées |
| Postes | Navigateur récent, accès sortant au portail Azure, à Cloud Shell, à `login.microsoftonline.com` et à `petstore3.swagger.io` |
| Liste des participants | Identifiant numérique distinct et compte de formation de chacun. Communiquer l’identifiant sur deux chiffres, par exemple 07. |

## Créneaux pratiques et refonte

Chaque participant commence avec son compte et son groupe de ressources vide. Faites vérifier la connexion et le changement de mot de passe avant le premier créneau si les comptes viennent d’être distribués. L’instance de démonstration est facultative et les participants créent leur propre instance.

| Atelier | Répartition cible | Point de passage |
|---|---|---|
| 1. Choisir et créer sa passerelle | 15 min pour vérifier les accès et repérer l’historique, 15 min pour configurer et contrôler le formulaire Basic v2, 30 min pour comparer deux scénarios et réviser chaque décision après un changement de contrainte, 20 min pour relever les preuves dans la vue d’ensemble, le journal et la passerelle, 10 min pour traiter l’incident simulé et vérifier les résultats. **Total 90 min.** | Basic v2 en ligne, deux choix justifiés et révisés, preuve de déploiement retrouvée et diagnostic expliqué |
| 2. Petstore et Statut | 10 min pour ouvrir la session, 20 min pour importer et tester Petstore, 20 min pour simuler Statut, 10 min de marge | Contraste 401/200 pour Petstore et 200 simulé pour Statut |
| 3. Produit et politiques | 15 min pour le produit et l’abonnement, 15 min pour la rotation, 20 min pour appliquer et tester les politiques, 10 min de marge | Clé de produit utilisable, limitation observable et en-tête de corrélation |
| 4. Sécurité et supervision | 20 min pour les inscriptions et la politique, 10 min pour les essais de jeton, 20 min pour raccorder la télémétrie et générer le trafic, 10 min pour la lecture des premiers journaux | Réponses 401/200 et collecte configurée. Relire les journaux après ingestion si nécessaire |
| 5. Services hébergés | 10 min pour préparer Cloud Shell et l’archive, 20 min pour Azure Functions, 15 min pour App Service, 15 min pour publier et tester les routes | Les deux routes répondent. La troisième route sur une machine virtuelle est un prolongement |

La refonte prévoit quatre créneaux de 90 minutes dans l’architecture pédagogique. La première ligne correspond au nouveau support participant. Les lignes 2 à 5 décrivent les supports existants avant leur refonte. Pour l’atelier 1, lancez Basic v2 avant la comparaison des niveaux. Lors de l’essai, relevez l’heure de soumission puis celle du passage à l’état en ligne. Chronométrez aussi les manipulations et l’exercice de comparaison afin de distinguer le temps de travail et l’attente Azure.

## 1. Abonnement et fournisseurs de ressources

Avant de distribuer les comptes, ouvrez **Subscriptions** > abonnement de formation > **Resource providers**. Recherchez `Microsoft.ApiManagement`. S’il n’est pas inscrit, sélectionnez **Register** depuis un compte disposant de l’autorisation d’inscription au niveau de l’abonnement. Vérifiez ensuite que son état est **Registered**, puis essayez un déploiement Basic v2 depuis un compte participant. La validation du formulaire seule ne détecte pas nécessairement `MissingSubscriptionRegistration`. [Inscrire un fournisseur de ressources Azure](https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/resource-providers-and-types#register-resource-provider).

Inscrire les fournisseurs utilisés, depuis Cloud Shell ou Azure CLI connecté à l'abonnement de formation :

```bash
for p in Microsoft.ApiManagement Microsoft.Insights Microsoft.OperationalInsights Microsoft.Web Microsoft.Storage Microsoft.Compute Microsoft.Network Microsoft.CloudShell; do
  az provider register --namespace $p
done
az provider list --query "[?registrationState=='Registered'].namespace" -o tsv
```

Vérifier dans la [comparaison des niveaux](https://learn.microsoft.com/en-us/azure/api-management/v2-service-tiers-overview) et dans le portail que le niveau **Basic v2** est proposé dans la région retenue. Créer une instance Basic v2 de test la veille, puis la supprimer, permet de confirmer la région et le quota.

## 2. Groupes de ressources et droits des participants

### Créer les comptes de la session

Utiliser le [script PowerShell](Creer-comptes-participants.ps1) sous Windows avec PowerShell 7.4 ou plus récent et Azure CLI. Le compte opérateur doit pouvoir créer des utilisateurs Microsoft Entra, créer les groupes de ressources et leur attribuer le rôle **Contributor**. Microsoft Graph PowerShell demande le consentement délégué pour `User.ReadWrite.All`. Utiliser un domaine vérifié du locataire de formation. [Création des comptes Entra](https://learn.microsoft.com/en-us/graph/api/user-post-users) · [Attribution des rôles Azure](https://learn.microsoft.com/en-us/azure/role-based-access-control/role-assignments-cli).

Depuis le dossier `Atelier`, installer le module Microsoft Graph une seule fois, puis ouvrir le script, adapter les six valeurs du début et le lancer :

~~~powershell
Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
.\Creer-comptes-participants.ps1
~~~

Utiliser un nom de session en minuscules avec des tirets et des identifiants distincts de 1 à 99. Chaque groupe doit être disponible. Le traitement s’arrête à la première erreur. En cas d’interruption, vérifier quels comptes et groupes existent déjà, compléter leurs droits avec les commandes ci-dessous, puis relancer le script avec les seuls identifiants restant à créer.

Le login suit le format `aamf-NN@<domaine>`. L’identifiant 7 donne par exemple `aamf-07@formation.onmicrosoft.com`. Le nom de session sert au nom d’affichage et au rangement des fichiers d’identifiants.

Les mots de passe temporaires sont chiffrés sous `%LOCALAPPDATA%\AAMF\Comptes` et lisibles par le même utilisateur Windows sur la même machine. Le mot de passe doit être changé à la première connexion. Pour récupérer celui d’un participant, utiliser le chemin affiché par le script :

~~~powershell
$credentialAamf = Import-Clixml -LiteralPath 'CHEMIN_DU_FICHIER.credential.clixml'
$credentialAamf.GetNetworkCredential().Password
~~~


Remettre par un canal privé l’identifiant, le compte, le mot de passe temporaire, le locataire, l’abonnement et la région. La langue préférée du compte est `en-US`. Le réglage du portail est vérifié dans l’atelier 1.

### Attribuer les groupes aux comptes déjà disponibles

```bash
REGION="francecentral"
SUB=$(az account show --query id -o tsv)
# Une ligne par participant : numero et compte
while read NN UPN; do
  az group create --name "rg-apim-$NN" --location "$REGION" --output none
  az role assignment create --assignee "$UPN" --role "Contributor" \
    --scope "/subscriptions/$SUB/resourceGroups/rg-apim-$NN" --output none
done <<'EOF'
01 aamf-01@formation.onmicrosoft.com
02 aamf-02@formation.onmicrosoft.com
EOF
```

Adapter la région et la liste. Attribuer des identifiants distincts aux participants actifs qui partagent un abonnement ou un annuaire. Réutiliser les mêmes identifiants pour les groupes, les inscriptions Entra et le nettoyage. Pour une démonstration facultative, le formateur utilise son propre accès à `rg-apim-demo`.

## 3. Instance de démonstration facultative

À préparer la veille dans `rg-apim-demo`, au niveau Basic v2 (ou Développeur pour réduire le coût, en le créant suffisamment tôt) :

1. Instance nommée de façon unique, par exemple `apim-demo-plb-<suffixe>` ; communiquer ce nom en séance.
2. API **Petstore** importée depuis `https://petstore3.swagger.io/api/v3/openapi.json`, suffixe `petstore`.
3. Un produit publié contenant Petstore, avec une politique `rate-limit`, et un abonnement de produit.
4. Une politique visible dans **Toutes les opérations** de Petstore, par exemple l'en-tête `X-Correlation-Id`.
5. Portail des développeurs publié, avec au moins un produit visible du groupe **Invités** pour que la vue anonyme présente une API.
6. Quelques centaines d'appels générés pour alimenter la métrique **Requêtes** :

    ```bash
    for i in $(seq 1 200); do curl -s -o /dev/null "$GW/petstore/store/inventory" -H "Ocp-Apim-Subscription-Key: $KEY"; sleep 1; done
    ```

## 4. Microsoft Entra ID (atelier 4)

Vérifier dans **Microsoft Entra ID** > **Paramètres utilisateur** que **Les utilisateurs peuvent inscrire des applications** vaut **Oui**. Sinon, créer à l'avance pour chaque participant `apim-fdx-NN-api` (URI `api://<ID>` exposé) et `apim-fdx-NN-client` (secret à durée courte), puis remettre au participant l'ID du locataire, les deux ID d'application et le secret par un canal privé.

## 5. Replis

| Incident | Repli |
|---|---|
| Basic v2 indisponible ou quota atteint | Créer les instances des participants à l'avance, au niveau Développeur, dans une région disponible |
| Petstore indisponible | Poursuivre avec l'API Statut ; ajouter `<mock-response status-code="200" content-type="application/json" />` sur l'opération Petstore utilisée, après avoir déclaré un exemple de réponse |
| Données de supervision en retard | Faire générer le trafic dès la tâche A4-5.4.1 et traiter le portail en attendant ; montrer les journaux de l'instance de démonstration |
| Quota de 200 appels atteint (403) | Relever temporairement le quota du produit du participant |

## 6. Points à vérifier avant la première session

Les ateliers n'ont pas encore été déroulés sur un abonnement réel. Vérifier en priorité :

- les libellés du portail Azure en anglais cités dans les ateliers (création de l'instance, réponses fictives, paramètres de diagnostic) ;
- le comportement de la console de test avec l'abonnement d'accès total face aux politiques du produit (atelier 3, tâche A3-3.4.2) ;
- la version des jetons émis pour `apim-fdx-NN-api` et leur acceptation par `validate-azure-ad-token` (atelier 4, tâche A4-3.3.1) ;
- le délai d'apparition des données dans Application Insights, l'analytique et `ApiManagementGatewayLogs`.

## 7. Nettoyage après la session

```bash
for NN in 01 02; do az group delete --name "rg-apim-$NN" --yes --no-wait; done
az group delete --name rg-apim-demo --yes --no-wait
```

Supprimer aussi les inscriptions d'applications `apim-fdx-*` du locataire. Ces suppressions sont définitives : les lancer après la remise des attestations.

## 8. Préparer le déploiement des trois services de l’atelier 5

- Remettre à chacun, par un canal privé, son compte, son annuaire, son identifiant d’abonnement, son numéro et sa région. Vérifier l’accès à Cloud Shell en Bash et le réglage **English**.
- Attribuer **Contributor** sur le groupe dédié, ou fournir un abonnement isolé si le participant doit créer son propre groupe. Préinscrire les fournisseurs de ressources.
- Confirmer dans la région le plan Basic v2, Flex Consumption avec Python 3.11, App Service Linux Basic B1 avec Node.js 24 et la taille de machine virtuelle `Standard_B2s`. Vérifier les quotas pour l’effectif.
- Vérifier que la politique autorise l’adresse publique de la machine virtuelle, le port 8080 temporaire et **Run Command**. Autoriser les connexions sortantes de la machine vers les dépôts Ubuntu et `mcr.microsoft.com`. Si l’accès public est interdit, prévoir une démonstration dans un environnement autorisé ou un parcours privé avec intégration réseau sortante de la passerelle.
- Réserver un créneau pour le déploiement des trois services. Faire un essai avec un compte participant et contrôler les appels directs, les appels via la passerelle et le retrait de la règle réseau. Coordonner la suppression des groupes de laboratoire et vérifier celle des plans App Service, disques et adresses publiques.
- Distribuer [l’archive des projets](aamf-projets.zip) avec le support et vérifier son import dans Cloud Shell depuis un compte participant.
