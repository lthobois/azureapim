$ErrorActionPreference = 'Stop'

$sourceFiles = @(
    'function-python/function_app.py'
    'function-python/host.json'
    'function-python/requirements.txt'
    'function-python/openapi.yaml'
    'appservice-node/server.js'
    'vm-docker-csharp/Dockerfile'
    'vm-docker-csharp/Health.csproj'
    'vm-docker-csharp/Program.cs'
    'vm-docker-csharp/setup-vm.sh'
)

foreach ($relativePath in $sourceFiles) {
    if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $relativePath) -PathType Leaf)) {
        throw "Fichier source introuvable : $relativePath"
    }
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$destination = Join-Path (Split-Path -Parent $PSScriptRoot) 'aamf-projets.zip'
$tempArchive = Join-Path ([IO.Path]::GetTempPath()) ("aamf-" + [guid]::NewGuid() + ".zip")
try {
    $archive = [IO.Compression.ZipFile]::Open($tempArchive, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($relativePath in $sourceFiles) {
            $source = Join-Path $PSScriptRoot $relativePath
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $source, $relativePath) | Out-Null
        }
    } finally {
        $archive.Dispose()
    }
    Copy-Item -LiteralPath $tempArchive -Destination $destination -Force
} finally {
    if (Test-Path -LiteralPath $tempArchive) {
        Remove-Item -LiteralPath $tempArchive
    }
}
Write-Output $destination
