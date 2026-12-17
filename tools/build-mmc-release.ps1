param(
    [string]$OutputPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'dist\Matter Craft 1.0.9 MMC.zip')
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$sourceRoot = Join-Path $repoRoot 'minecraft'
$stagingRoot = Join-Path $env:TEMP ('matter-craft-mmc-' + [Guid]::NewGuid().ToString('N'))
$instanceConfig = @'
[General]
ConfigVersion=1.3
InstanceType=OneSix
name=Matter Craft v1.0.9
iconKey=mattercraft
'@

if (-not (Test-Path -LiteralPath $sourceRoot -PathType Container)) {
    throw "Minecraft pack folder not found: $sourceRoot"
}

try {
    New-Item -ItemType Directory -Path (Join-Path $stagingRoot 'minecraft') -Force | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $stagingRoot 'instance.cfg'), $instanceConfig, (New-Object -TypeName System.Text.UTF8Encoding -ArgumentList $false))
    Copy-Item -LiteralPath (Join-Path $repoRoot 'mmc-pack.json') -Destination (Join-Path $stagingRoot 'mmc-pack.json')
    $launcherIcon = Join-Path $sourceRoot 'icons\icon_256.png'
    Copy-Item -LiteralPath $launcherIcon -Destination (Join-Path $stagingRoot 'mattercraft.png')
    Copy-Item -LiteralPath $launcherIcon -Destination (Join-Path $stagingRoot 'icon.png')

    $trackedFiles = & git -C $repoRoot ls-files -- minecraft
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not list tracked pack files with git.'
    }

    $copiedCount = 0
    foreach ($trackedPath in $trackedFiles) {
        $relativePath = $trackedPath.Substring('minecraft/'.Length).Replace('/', '\')
        $sourcePath = Join-Path $repoRoot $trackedPath
        $destination = Join-Path (Join-Path $stagingRoot 'minecraft') $relativePath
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
    Write-Output "Copied $copiedCount pack files into a native MultiMC/Prism archive."
}
finally {
    if (Test-Path -LiteralPath $stagingRoot) {
        Remove-Item -LiteralPath $stagingRoot -Recurse -Force
    }
}
