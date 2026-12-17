param(
    [string]$OutputPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'dist\Matter Craft 1.0.9 - Prism.zip')
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$sourceRoot = Join-Path $repoRoot 'minecraft'
$stagingRoot = Join-Path $env:TEMP ('matter-craft-prism-' + [Guid]::NewGuid().ToString('N'))
$overridesRoot = Join-Path $stagingRoot 'overrides'
$manifestPath = Join-Path $stagingRoot 'manifest.json'
$excludedMod = 'mods\ntm-ce-2.5.0.2.jar'

if (-not (Test-Path -LiteralPath $sourceRoot -PathType Container)) {
    throw "Minecraft pack folder not found: $sourceRoot"
}

$manifest = @'
{
  "minecraft": {
    "version": "1.12.2",
    "modLoaders": [
      {
        "id": "forge-14.23.5.2864",
        "primary": true
      }
    ]
  },
  "manifestType": "minecraftModpack",
  "manifestVersion": 1,
  "name": "Matter Craft 1.0.9",
  "version": "1.0.9",
  "author": "Flaneya",
  "files": [
    {
      "projectID": 1312314,
      "fileID": 8022349,
      "required": true
    }
  ],
  "overrides": "overrides"
}
'@

try {
    New-Item -ItemType Directory -Path $overridesRoot -Force | Out-Null
    [System.IO.File]::WriteAllText($manifestPath, $manifest, (New-Object -TypeName System.Text.UTF8Encoding -ArgumentList $false))
    Copy-Item -LiteralPath (Join-Path $sourceRoot 'icons\icon_256.png') -Destination (Join-Path $stagingRoot 'icon.png')

    $trackedFiles = & git -C $repoRoot ls-files -- minecraft
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not list tracked pack files with git.'
    }

    $copiedCount = 0
    foreach ($trackedPath in $trackedFiles) {
        $relativePath = $trackedPath.Substring('minecraft/'.Length).Replace('/', '\')
        $normalizedPath = $relativePath.Replace('/', '\')

        if ($normalizedPath -ieq $excludedMod) {
            continue
        }
        if ($normalizedPath -match '(^|\\)\.index(\\|$)') {
            continue
        }

        $sourcePath = Join-Path $repoRoot $trackedPath
        $destination = Join-Path $overridesRoot $relativePath
        $destinationDirectory = Split-Path -Parent $destination
        New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null
        Copy-Item -LiteralPath $sourcePath -Destination $destination
        $copiedCount++
    }

    $outputDirectory = Split-Path -Parent $OutputPath
    if ($outputDirectory) {
        New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
    }
    if (Test-Path -LiteralPath $OutputPath) {
        Remove-Item -LiteralPath $OutputPath -Force
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    Add-Type -AssemblyName System.IO.Compression
    $archive = [System.IO.Compression.ZipFile]::Open($OutputPath, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        Get-ChildItem -LiteralPath $stagingRoot -File -Force -Recurse | ForEach-Object {
            $entryPath = $_.FullName.Substring($stagingRoot.Length + 1).Replace([char]92, '/')
            $entry = $archive.CreateEntry($entryPath, [System.IO.Compression.CompressionLevel]::NoCompression)
            $entryStream = $entry.Open()
            $sourceStream = [System.IO.File]::OpenRead($_.FullName)
            try {
                $sourceStream.CopyTo($entryStream)
            }
            finally {
                $sourceStream.Dispose()
                $entryStream.Dispose()
            }
        }
    }
    finally {
        $archive.Dispose()
    }

    Write-Output "Created $OutputPath"
    Write-Output "Copied $copiedCount tracked pack files; HBM Community Edition is referenced by CurseForge file ID 8022349."
}
finally {
    if (Test-Path -LiteralPath $stagingRoot) {
        Remove-Item -LiteralPath $stagingRoot -Recurse -Force
    }
}
