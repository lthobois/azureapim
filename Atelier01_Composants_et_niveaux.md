# Atelier 1 - Choisir et créer sa passerelle Azure API Management

Vous préparez une passerelle pour publier une interface de programmation d’application (API). À partir du compte et du groupe de ressources fournis, vous créez une instance Azure API Management Basic v2. Vous terminez en retrouvant l’instance et en identifiant les trois composants que vous utiliserez dans la suite de la formation.

**Résultat attendu.** Une instance Basic v2 en ligne dans votre groupe, son adresse de passerelle retrouvée dans le portail et un incident simulé expliqué.

## Environnement

- Navigateur et accès au [portail Azure](https://portal.azure.com).
- Compte, annuaire, abonnement, identifiant numérique unique et région communiqués par le formateur. Le groupe de ressources est préparé avec le compte. Vous y créez la passerelle dans cet atelier. Dans tout le parcours, `NN` désigne l’identifiant sur deux chiffres. Par exemple, pour l’identifiant `7`, ouvrez `rg-apim-07`.

Chaque référence, comme **A1-1.2.1**, identifie l’atelier, la thématique, l’action et la tâche à indiquer en cas de blocage.

## Déroulé de l’atelier

### 1. Configurer l’accès au portail

#### 1.1. Se connecter et sélectionner l’annuaire et l’abonnement de formation

- **A1-1.1.1** — Ouvrez une fenêtre de navigation privée et connectez-vous au [portail Azure](https://portal.azure.com) avec le compte de formation fourni, au format `aamf-NN@<domaine>`. Pour l’identifiant 7, repérez le numéro `07` dans le compte fourni. Le nom exact peut inclure un identifiant de session. Utilisez le domaine communiqué par le formateur et suivez les étapes d’authentification affichées.
- **A1-1.1.2** — En haut à droite, ouvrez la roue dentée **Settings** > **Directories + subscriptions** (**Répertoires + abonnements**). Dans **All directories** (**Tous les répertoires**), repérez le domaine de formation. Si la ligne indique **Current** (**Actuel**), fermez les paramètres. Sinon, cliquez sur **Switch** dans cette ligne, attendez le rechargement et contrôlez le domaine sous votre compte.
- **A1-1.1.3** — Dans la barre de recherche, sélectionnez le service **Subscriptions** (**Abonnements**), ouvrez l’abonnement fourni et comparez son identifiant à celui communiqué. Si l’abonnement manque, retournez dans **Directories + subscriptions** et vérifiez le filtre actif ainsi que ses critères sous **Advanced filters** (**Filtres avancés**). Le portail applique ce filtre à ses listes de ressources.

#### 1.2. Régler la langue du portail sur English

- **A1-1.2.1** — Ouvrez **Settings** > **Language + region** (**Langue + région** en français). Si nécessaire, choisissez **English** dans **Language**, cliquez sur **Apply** (**Appliquer**), puis confirmez avec **OK**. Après rechargement, vérifiez que **Home**, **Resource groups** ou **Create a resource** s’affiche en anglais. Si le navigateur traduit automatiquement la page, désactivez sa traduction pour `portal.azure.com`. [Préférences du portail Azure](https://learn.microsoft.com/en-us/azure/azure-portal/set-preferences#language--region).

### 2. Préparer l’espace de déploiement et repérer les composants

#### 2.1. Retrouver le groupe rg-apim-NN préparé et vérifier son accès

- **A1-2.1.1** — Recherchez **Resource groups**, puis ouvrez `rg-apim-NN` avec votre numéro. Vérifiez le champ **Subscription**. Ouvrez **Access control (IAM)** (*Identity and Access Management*, gestion des identités et des accès) > **Check access** > **View my access** (**Contrôle d’accès (IAM)** > **Vérifier l’accès** > **Afficher mon accès** dans le portail français). Dans les affectations, vérifiez **Contributor** (**Contributeur**) au niveau du groupe ou le rôle équivalent annoncé.
- **A1-2.1.2** — Dans le groupe, ouvrez **Overview** et vérifiez que vous pouvez afficher la liste de ses ressources. Une liste vide est attendue au départ. Si le groupe est introuvable, vérifiez le numéro, l’annuaire et le filtre d’abonnement de l’étape précédente, puis signalez cette référence si le groupe reste inaccessible.
- **A1-2.1.3** — Dans la liste **Resource groups**, comparez les colonnes **Subscription** et **Location** avec les indications de formation, puis revenez dans votre groupe. Repérez **Deployments** dans le menu et ouvrez-le. Cet écran conserve l’historique des opérations de création dans le groupe. Revenez à **Overview** avant de continuer.

#### 2.2. Associer les trois composants Azure API Management à leur usage

- **A1-2.2.1** — Dans la recherche globale, sélectionnez **API Management services** dans la catégorie **Services**. En français, recherchez **Gestion des API** et ouvrez **Services Gestion des API**. Vérifiez le filtre **Subscription** et repérez **Create**. Une liste vide est attendue avant le premier déploiement. Associez chacun de ces besoins à un composant : configurer les règles d’exposition, acheminer un appel, consulter le catalogue et s’abonner.
- **A1-2.2.2** — Comparez avec la référence : le **plan de gestion** sert à configurer l’instance, la **passerelle** traite et achemine les appels, le **portail des développeurs** donne accès au catalogue et aux abonnements. Vous testerez votre passerelle à l’atelier 2 et publierez le portail à l’atelier 4.

### 3. Déployer la passerelle Basic v2

#### 3.1. Lancer la création d'une instance Basic v2 nommée apim-fdx-NN-initiales dans rg-apim-NN

- **A1-3.1.1** — Dans la recherche globale, sélectionnez **API Management services** dans **Services** (**Services Gestion des API** dans le portail français). Vérifiez le filtre **Subscription**, puis cliquez sur **Create** dans la barre d’actions. Attendez l’apparition du formulaire **Create API Management service**.
- **A1-3.1.2** — Dans l'onglet **Basics**, renseignez :

    - **Subscription** : celui de la formation ; **Resource group** : `rg-apim-NN` ;
    - **Region** : ouvrez la liste et filtrez sur le nom communiqué par le formateur, par exemple `France` pour afficher **(Europe) France Central**. Le formulaire peut présélectionner **East US** même si le groupe est en **France Central** ;
    - **Resource name** : `apim-fdx-NN-xx`, avec vos initiales en minuscules pour `xx` ;
    - **Organization name** : `Formation APIM NN` ;
    - **Administrator email** : votre adresse de formation. Cette adresse reçoit les notifications du service ;
    - **Pricing tier** : **Basic v2**, **Units** : `1`.

    Le formulaire peut présélectionner **Standard v2**. Sélectionnez explicitement **Basic v2**, libellé **Essentiel v2** en français. Le niveau classique **Basic** est affiché séparément sous **De base**.

- **A1-3.1.3** — Ouvrez l’onglet des compléments (**Add-ons** ou **Monitor + secure**, **Compléments** en français). Laissez **Enable Application Insights** décoché. Vous créerez et connecterez la destination de télémétrie dans l’atelier 4. Laissez **Virtual network** sur **None** dans **Networking** si le champ est proposé et conservez les réglages réseau du laboratoire.
- **A1-3.1.4** — Ouvrez **Managed identity**, puis activez **System assigned managed identity**. Cette identité appartient à l’instance. L’attribution d’un rôle sur un service cible constitue une opération distincte.
- **A1-3.1.5** — Cliquez sur **Review + create** (bouton **Vérifier + créer**, onglet **Vérifier + installer** dans le portail français). Attendez la réussite de la validation et relisez l’abonnement, le groupe, la région, le nom et **Basic v2** avec une unité. Si Azure signale une erreur, ouvrez l’onglet concerné et corrigez le champ indiqué, puis relancez la validation.
#### 3.2. Contrôler le récapitulatif et lancer le déploiement

Faites ce contrôle juste avant de soumettre la création. Il permet de reconnaître les valeurs qu’Azure peut présélectionner et qui ne correspondent pas au laboratoire.

- **A1-3.2.1** — Dans le récapitulatif **Review + create**, ouvrez **Previous** pour revenir aux onglets si besoin. Retrouvez les réglages suivants et comparez-les à la fiche. Si une valeur diffère, corrigez-la et revenez au récapitulatif.

  | Contrôle | Valeur du laboratoire | Conséquence d’un écart |
  |---|---|---|
  | Groupe et abonnement | Votre groupe `rg-apim-NN` et l’abonnement fourni | La ressource peut se retrouver hors de votre périmètre. |
  | Région | Région de formation | La disponibilité du niveau dépend de la région. |
  | Niveau et unités | Basic v2, une unité | La capacité et le coût changent. |
  | Application Insights | Désactivé | La supervision est configurée à l’atelier 4. |
  | Réseau et identité | Connectivité **None**, identité système activée | La connectivité de l’instance change. Activer l’identité crée un principal associé à l’instance et les droits restent à attribuer sur chaque ressource cible. |

- **A1-3.2.2** — Sur le récapitulatif validé, cliquez sur **Create** (**Créer**) une seule fois. Attendez la page du déploiement en cours, puis passez à la vérification de la passerelle. [Création d’une instance Azure API Management](https://learn.microsoft.com/en-us/azure/api-management/get-started-create-service-instance).

### 4. Vérifier que la passerelle est prête

#### 4.1. Contrôler l’état de Basic v2 et conserver l’adresse de la passerelle

- **A1-4.1.1** — Ouvrez **Notifications**, puis le déploiement de l’étape 3. Attendez **Your deployment is complete**, puis cliquez sur **Go to resource**. Si Azure ouvre le groupe de ressources, sélectionnez l’instance dans la liste. Si vous avez fermé la notification, ouvrez **Resource groups** > `rg-apim-NN` > **Deployments** pour retrouver le déploiement.
- **A1-4.1.2** — Dans **Overview**, vérifiez **Basic v2** et l’état **Online**. Gardez le nom réel de l’instance et **Gateway URL** pour les autres ateliers. Pour `07` et les initiales `lt`, le nom est `apim-fdx-07-lt`.
- **A1-4.1.3** — En cas d’échec, ouvrez **Deployment details** et lisez le premier détail d’opération en échec. Si le nom est pris, conservez `NN` et changez le suffixe. En cas de défaut de droits ou de quota, communiquez cette référence et le code d’erreur.
- **A1-4.1.4** — Si le détail affiche `MissingSubscriptionRegistration` pour `Microsoft.ApiManagement`, communiquez cette référence au formateur. L’inscription du fournisseur se fait au niveau de l’abonnement. Une fois l’inscription confirmée par le formateur, reprenez la création avec les mêmes paramètres.

#### 4.2. Relier les trois composants à des écrans ou adresses de l’instance

- **A1-4.2.1** — Dans **Overview**, repérez **Gateway URL** et le champ **Developer portal URL**. La première adresse sert aux applications qui envoient des requêtes à l’API. Si la seconde affiche `---`, le portail des développeurs est désactivé. Vous le publierez à l’atelier 4 pour que les développeurs puissent consulter le catalogue.
- **A1-4.2.2** — Dans le menu de l’instance, ouvrez **APIs**. Repérez où vous ajouterez une API au prochain atelier. Revenez dans **Overview**, puis ouvrez **Resource group** et vérifiez que l’instance figure dans le bon groupe. Les écrans Azure que vous venez d’utiliser appartiennent au plan de gestion.
- **A1-4.2.3** — Dans un nouvel onglet, ouvrez **Gateway URL** seule. Une réponse `404` indique que vous avez atteint une adresse qui répond et que la racine ne correspond à aucune opération exposée. À l’atelier 2, vous ajouterez le suffixe de l’API et le chemin de son opération. Si le navigateur affiche une erreur de connexion, vérifiez l’adresse copiée et l’état de l’instance dans Azure.

#### 4.3. Retrouver une preuve de déploiement et diagnostiquer un incident simulé

- **A1-4.3.1** — Revenez dans **Resource groups** > votre groupe > **Deployments**. Ouvrez l’entrée réussie de création de l’instance. Repérez la durée dans la liste, puis ouvrez **Deployment details** et retrouvez l’opération qui cible votre instance. Comparez son nom et son état avec **Overview**. La ligne de déploiement prouve que l’opération de création a abouti. La réponse de la passerelle prouve que son adresse répond.
- **A1-4.3.2** — Dans votre groupe, ouvrez **Activity log**. Repérez la période du déploiement et cherchez une opération d’écriture liée à votre instance, par exemple **Updated Managed Service Identity**. Ouvrez l’événement et distinguez l’heure, l’état et la ressource cible. Une entrée **Validate Deployment** confirme seulement la validation des paramètres. Si vous ne trouvez pas d’opération liée à l’instance, utilisez la ligne **Succeeded** du déploiement comme preuve et poursuivez.
- **A1-4.3.3** — Traitez ce cas simulé à partir des écrans que vous venez d’ouvrir. Le formulaire passe **Review + create**, puis le déploiement affiche `Failed` et **Error details** contient `MissingSubscriptionRegistration` pour `Microsoft.ApiManagement`. Si une tentative en échec existe déjà dans votre groupe, vous pouvez ouvrir **Error details** pour comparer son code. Identifiez l’indice, l’écran à utiliser et la correction à demander. Comparez avec la réponse de référence.

## Validation finale

- Votre instance Basic v2 affiche **Online** et vous avez retrouvé **Gateway URL**.
- Vous retrouvez le déploiement réussi dans **Deployments** et expliquez le `404` à la racine de la passerelle.
- Le portail est en anglais, le groupe est visible et vous avez associé chaque composant à son usage.

## Réponse de référence

**Incident simulé.** Le détail d’opération dans **Resource groups** > **Deployments** affiche `MissingSubscriptionRegistration`. Le formateur doit faire inscrire le fournisseur au niveau de l’abonnement. Une fois l’état **Registered** confirmé, le participant peut relancer la création avec les mêmes réglages.
