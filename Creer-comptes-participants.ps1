#Requires -Version 7.4
# Modifier ces valeurs, puis lancer les commandes dans PowerShell sous Windows.
$tenant = 'e6fef7c8-bf13-42b0-b21f-2eeaeb1174d0'
$subscription = '68ab3878-7036-44e7-a31e-b44492683714'
$domain = 'lthoboislive.onmicrosoft.com'
$session = 'novembre'
$region = 'francecentral'
$participants = 5

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

if (-not (Get-Module -ListAvailable Microsoft.Graph.Authentication)) {
    throw 'Module Microsoft Graph absent. Dans PowerShell 7, lancez Install-Module Microsoft.Graph.Authentication -Scope CurrentUser, puis relancez le script.'
}
Import-Module Microsoft.Graph.Authentication

az login --tenant $tenant --output none
az account set --subscription $subscription
if ((az account show --query tenantId -o tsv) -ne $tenant) {
    throw 'Le locataire de cet abonnement ne correspond pas à la valeur de $tenant.'
}
Connect-MgGraph -TenantId $tenant -Scopes 'User.ReadWrite.All' -ContextScope Process -NoWelcome

$folder = Join-Path $env:LOCALAPPDATA "AAMF/Comptes/$tenant/$subscription/$session"
New-Item -ItemType Directory -Path $folder -Force | Out-Null

foreach ($id in $participants) {
    $nn = '{0:00}' -f $id
    $alias = "aamf-$nn"
    $login = "$alias@$domain"
    $group = "rg-apim-$nn"
    if ((az group exists --name $group --subscription $subscription -o tsv) -eq 'true') {
        throw "Le groupe $group existe déjà. Vérifiez son affectation avant de continuer."
    }

    $password = 'Az9!' + [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(20))
    $user = Invoke-MgGraphRequest -Method POST -Uri 'https://graph.microsoft.com/v1.0/users' -ContentType 'application/json' -Body (@{
        accountEnabled = $true
        displayName = "AAMF $session - Participant $nn"
        mailNickname = $alias
        userPrincipalName = $login
        preferredLanguage = 'en-US'
        passwordProfile = @{ password = $password; forceChangePasswordNextSignIn = $true }
    } | ConvertTo-Json -Depth 3)
    $credentialFile = Join-Path $folder "$alias.credential.clixml"
    [pscredential]::new($login, (ConvertTo-SecureString $password -AsPlainText -Force)) | Export-Clixml -LiteralPath $credentialFile
    $password = $null

    $scope = az group create --name $group --location $region --subscription $subscription --query id -o tsv
    az role assignment create --assignee-object-id $user.id --assignee-principal-type User `
        --role Contributor --scope $scope --subscription $subscription --output none
    Write-Host "$nn | $login | $group | $credentialFile"
}

$cred = Import-Clixml -LiteralPath 'C:\Users\lthob\AppData\Local\AAMF\Comptes\e6fef7c8-bf13-42b0-b21f-2eeaeb1174d0\68ab3878-7036-44e7-a31e-b44492683714\novembre\aamf-novembre-01.credential.clixml'
$cred.UserName
$cred.GetNetworkCredential().Password

$cred = Import-Clixml -LiteralPath 'C:\Users\lthob\AppData\Local\AAMF\Comptes\e6fef7c8-bf13-42b0-b21f-2eeaeb1174d0\68ab3878-7036-44e7-a31e-b44492683714\novembre\aamf-novembre-02.credential.clixml'
$cred.UserName
$cred.GetNetworkCredential().Password

$cred = Import-Clixml -LiteralPath 'C:\Users\lthob\AppData\Local\AAMF\Comptes\e6fef7c8-bf13-42b0-b21f-2eeaeb1174d0\68ab3878-7036-44e7-a31e-b44492683714\novembre\aamf-novembre-03.credential.clixml'
$cred.UserName
$cred.GetNetworkCredential().Password

$cred = Import-Clixml -LiteralPath 'C:\Users\lthob\AppData\Local\AAMF\Comptes\e6fef7c8-bf13-42b0-b21f-2eeaeb1174d0\68ab3878-7036-44e7-a31e-b44492683714\novembre\aamf-novembre-04.credential.clixml'
$cred.UserName
$cred.GetNetworkCredential().Password

$cred = Import-Clixml -LiteralPath 'C:\Users\lthob\AppData\Local\AAMF\Comptes\e6fef7c8-bf13-42b0-b21f-2eeaeb1174d0\68ab3878-7036-44e7-a31e-b44492683714\novembre\aamf-05.credential.clixml'
$cred.UserName
$cred.GetNetworkCredential().Password
