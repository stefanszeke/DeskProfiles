# Offline, verified, non-destructive migration of managed profile desktops.
# Run ONLY after exiting DeskProfiles through its tray menu.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$running = Get-Process -Name DeskProfiles -ErrorAction SilentlyContinue
if ($running) { throw 'DeskProfiles is running. Exit through its tray menu and retry. Do not force-close it.' }
$data = Join-Path $env:LOCALAPPDATA 'DeskProfiles'
$settingsPath = Join-Path $data 'settings.json'
if (!(Test-Path -LiteralPath $settingsPath -PathType Leaf)) { throw "Settings not found: $settingsPath" }
$docs = [Environment]::GetFolderPath([Environment+SpecialFolder]::MyDocuments)
if ([string]::IsNullOrWhiteSpace($docs)) { throw 'Windows Documents location is unavailable.' }
$destinationRoot = Join-Path $docs 'DeskProfiles Desktops\Profiles'
$legacyRoot = Join-Path $data 'whole-desktop-experiment\profiles'
# Read a separate mutable settings object and do not write any settings until ALL profile trees verify.
$settings = Get-Content -LiteralPath $settingsPath -Raw | ConvertFrom-Json
$plan = [System.Collections.Generic.List[object]]::new()
foreach ($p in $settings.Profiles) {
    if ($p.IsOriginalDesktop) { continue }
    $id = [string]$p.DesktopFolderId
    if ([string]::IsNullOrWhiteSpace($id)) {
        $hasher = [System.Security.Cryptography.SHA256]::Create()
        try { $bytes = $hasher.ComputeHash([Text.Encoding]::UTF8.GetBytes([string]$p.Name)) }
        finally { $hasher.Dispose() }
        $id = ([BitConverter]::ToString($bytes) -replace '-', '').Substring(0,20)
    }
    if ($id -notmatch '^[a-zA-Z0-9_-]{1,64}$') { throw "Invalid folder identifier for $($p.Name)" }
    $source = if (![string]::IsNullOrWhiteSpace([string]$p.DesktopFolderPath)) { [string]$p.DesktopFolderPath } else { Join-Path $legacyRoot $id }
    $target = Join-Path $destinationRoot $id
    $source = [IO.Path]::GetFullPath($source); $target = [IO.Path]::GetFullPath($target)
    if ($source.Equals($target,[StringComparison]::OrdinalIgnoreCase)) { Write-Host "Already migrated: $($p.Name)"; continue }
    if (!( $source.StartsWith(([IO.Path]::GetFullPath($legacyRoot).TrimEnd('\') + '\'), [StringComparison]::OrdinalIgnoreCase) )) { throw "Unexpected source path for '$($p.Name)': $source" }
    if (Test-Path -LiteralPath $target) { throw "Destination exists. Refusing to overwrite: $target" }
    $plan.Add([pscustomobject]@{ Profile=$p; Source=$source; Target=$target })
}
if ($plan.Count -eq 0) { Write-Host 'Nothing to migrate.'; exit 0 }
Write-Host 'The following Desktop profiles will be COPIED (originals retained):'
$plan | ForEach-Object { Write-Host "  $($_.Profile.Name): $($_.Source) -> $($_.Target)" }
Write-Host 'Original Windows Desktop is never moved. Both settings and source folders are preserved.'
$confirmation = Read-Host 'Type MIGRATE to start copying and SHA-256 verification'
if ($confirmation -cne 'MIGRATE') { Write-Host 'Cancelled. Nothing changed.'; exit 0 }
function Assert-NoLinks([string]$folder) {
    if (!(Test-Path -LiteralPath $folder)) { return }
    $all = @((Get-Item -LiteralPath $folder -Force)) + @(Get-ChildItem -LiteralPath $folder -Force -Recurse)
    foreach ($entry in $all) {
        if (($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw "Reparse point/junction encountered; migration stopped to avoid copying linked external data: $($entry.FullName)"
        }
    }
}
function Compare-Trees([string]$src,[string]$dst) {
    $sourceFiles = @(Get-ChildItem -LiteralPath $src -File -Recurse -Force)
    $targetFiles = @(Get-ChildItem -LiteralPath $dst -File -Recurse -Force)
    if ($sourceFiles.Count -ne $targetFiles.Count) { throw "File count mismatch: $src" }
    $srcDirs = @(Get-ChildItem -LiteralPath $src -Directory -Recurse -Force)
    $dstDirs = @(Get-ChildItem -LiteralPath $dst -Directory -Recurse -Force)
    if ($srcDirs.Count -ne $dstDirs.Count) { throw "Folder count mismatch: $src" }
    foreach ($file in $sourceFiles) {
        $relative = $file.FullName.Substring($src.Length).TrimStart('\')
        $copy = Join-Path $dst $relative
        if (!(Test-Path -LiteralPath $copy -PathType Leaf)) { throw "Missing copied file: $copy" }
        if ($file.Length -ne (Get-Item -LiteralPath $copy).Length) { throw "Length mismatch: $relative" }
        if ((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $copy -Algorithm SHA256).Hash) { throw "Hash mismatch: $relative" }
    }
    foreach ($dir in $srcDirs) {
        $relative = $dir.FullName.Substring($src.Length).TrimStart('\')
        if (!(Test-Path -LiteralPath (Join-Path $dst $relative) -PathType Container)) { throw "Missing copied folder: $relative" }
    }
}
# Complete preflight before making any changes.
foreach ($entry in $plan) {
    Assert-NoLinks $entry.Source
    if ((Test-Path -LiteralPath $entry.Source) -and !(Test-Path -LiteralPath $entry.Source -PathType Container)) { throw "Source is not a directory: $($entry.Source)" }
}
try {
    foreach ($entry in $plan) {
        Write-Host "Copying $($entry.Profile.Name)..."
        [IO.Directory]::CreateDirectory($entry.Target) | Out-Null
        if (Test-Path -LiteralPath $entry.Source -PathType Container) {
            foreach ($dir in @(Get-ChildItem -LiteralPath $entry.Source -Directory -Recurse -Force)) {
                $rel = $dir.FullName.Substring($entry.Source.Length).TrimStart('\')
                [IO.Directory]::CreateDirectory((Join-Path $entry.Target $rel)) | Out-Null
            }
            foreach ($file in @(Get-ChildItem -LiteralPath $entry.Source -File -Recurse -Force)) {
                $rel = $file.FullName.Substring($entry.Source.Length).TrimStart('\')
                [IO.File]::Copy($file.FullName,(Join-Path $entry.Target $rel),$false)
            }
            Compare-Trees $entry.Source $entry.Target
        }
        Write-Host "Verified: $($entry.Profile.Name)"
    }
    # Keep a timestamped settings backup separate from DeskProfiles' own .bak.
    $backup = "$settingsPath.pre-documents-migration-$(Get-Date -Format yyyyMMdd-HHmmss).bak"
    [IO.File]::Copy($settingsPath,$backup,$false)
    foreach ($entry in $plan) {
        $entry.Profile | Add-Member -NotePropertyName DesktopFolderPath -NotePropertyValue $entry.Target -Force
    }
    $temporary = "$settingsPath.documents-migration.tmp"
    $settings | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $temporary -Encoding utf8
    $null = Get-Content -LiteralPath $temporary -Raw | ConvertFrom-Json
    [IO.File]::Replace($temporary,$settingsPath,($settingsPath + ".migration-previous.bak"))
    Write-Host "SUCCESS. New profile desktops: $destinationRoot"
    Write-Host "Settings backup: $backup"
    Write-Host 'Old AppData profile folders were NOT deleted. Keep them until you have thoroughly tested the release.'
} catch {
    Write-Error "Migration failed: $($_.Exception.Message). Settings remain unchanged unless failure occurred during their final replacement. Old Desktop files remain untouched."
    throw
}
