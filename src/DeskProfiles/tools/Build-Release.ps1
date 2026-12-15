param(
    [ValidateSet('win-x64','win-arm64')][string]$Runtime = 'win-x64'
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$projectDir = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$project = Join-Path $projectDir 'DeskProfiles.csproj'
$version = '1.0.0-rc.6'
$distRoot = Join-Path $projectDir 'dist'
$packageName = "DeskProfiles-$version-$Runtime-portable"
$stage = Join-Path $distRoot $packageName
$archive = Join-Path $distRoot "$packageName.zip"

# This is intentional: overwriting an in-use single-file EXE fails, and we must
# never force-kill a desktop manager (which bypasses its restore-on-exit path).
$running = @(Get-Process -Name 'DeskProfiles' -ErrorAction SilentlyContinue)
if ($running.Count -gt 0) {
    throw 'DeskProfiles is still running. Choose Exit from its tray menu, confirm Original Desktop and retry. Do NOT force-kill it to publish.'
}

if (!(Test-Path -LiteralPath $distRoot)) { New-Item -ItemType Directory -Path $distRoot | Out-Null }
if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
New-Item -ItemType Directory -Path $stage | Out-Null

Write-Host "Publishing DeskProfiles $version for $Runtime ..."
dotnet publish $project -c Release -r $Runtime --self-contained true `
    -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true `
    -o $stage
if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed ($LASTEXITCODE)" }
if (!(Test-Path -LiteralPath (Join-Path $stage 'DeskProfiles.exe'))) { throw 'Publish succeeded but DeskProfiles.exe is missing.' }

Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Restore-OriginalDesktop.ps1') -Destination (Join-Path $stage 'Restore-OriginalDesktop.ps1')
Copy-Item -LiteralPath (Join-Path $projectDir 'RELEASE-README.md') -Destination (Join-Path $stage 'README.txt')

# Checksums travel with the release ZIP. Exclude the checksum file itself.
$checksums = @(
    Get-ChildItem -LiteralPath $stage -File | Sort-Object Name | ForEach-Object {
        $hash = Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256
        "{0}  {1}" -f $hash.Hash, $_.Name
    }
)
$checksums | Set-Content -LiteralPath (Join-Path $stage 'SHA256SUMS.txt') -Encoding ascii
if (Test-Path -LiteralPath $archive) { Remove-Item -LiteralPath $archive -Force }
Compress-Archive -LiteralPath $stage -DestinationPath $archive -CompressionLevel Optimal
Write-Host "Release candidate ZIP: $archive"
Write-Host "Portable executable: $(Join-Path $stage 'DeskProfiles.exe')"
Write-Host 'IMPORTANT: This is a release candidate. Validate using RELEASE-TEST-PLAN.md before calling it stable.'
