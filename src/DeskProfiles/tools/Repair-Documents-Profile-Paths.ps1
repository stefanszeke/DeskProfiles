# Repair a previously copied Documents migration without deleting either tree.
# Run offline ONLY after exiting DeskProfiles normally.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
if (Get-Process DeskProfiles -ErrorAction SilentlyContinue) { throw 'DeskProfiles is running. Exit from its tray menu before repairing.' }
$data = Join-Path $env:LOCALAPPDATA 'DeskProfiles'
$settingsFile = Join-Path $data 'settings.json'
$legacyRoot = Join-Path $data 'whole-desktop-experiment\profiles'
$docs = [Environment]::GetFolderPath([Environment+SpecialFolder]::MyDocuments)
$documentsRoot = Join-Path $docs 'DeskProfiles Desktops\Profiles'
if (!(Test-Path -LiteralPath $settingsFile -PathType Leaf)) { throw "Missing settings: $settingsFile" }
$settings = Get-Content -LiteralPath $settingsFile -Raw | ConvertFrom-Json
$plan = @()
foreach ($profile in $settings.Profiles) {
    if ($profile.IsOriginalDesktop) { continue }
    $id = [string]$profile.DesktopFolderId
    if ([string]::IsNullOrWhiteSpace($id)) {
        $sha = [System.Security.Cryptography.SHA256]::Create()
        try { $id = ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes([string]$profile.Name))) -replace '-','').Substring(0,20) }
        finally { $sha.Dispose() }
    }
    if ($id -notmatch '^[a-fA-F0-9]{20}$|^[a-fA-F0-9]{32}$') { throw "Unexpected folder ID for $($profile.Name): $id" }
    $src = Join-Path $legacyRoot $id
    $dst = Join-Path $documentsRoot $id
    if (!(Test-Path -LiteralPath $dst -PathType Container)) { throw "Documents profile folder missing for '$($profile.Name)': $dst" }
    $plan += [pscustomobject]@{Profile=$profile; Source=$src; Target=$dst; Id=$id}
}
if (!$plan.Count) { throw 'No managed profiles found.' }
# Preflight all files, directories, and collisions BEFORE making any changes.
$copyPlan = New-Object 'System.Collections.Generic.List[object]'
foreach ($item in $plan) {
    foreach ($root in @($item.Source,$item.Target)) {
        if (!(Test-Path -LiteralPath $root)) { continue }
        $entries = @(Get-Item -LiteralPath $root -Force) + @(Get-ChildItem -LiteralPath $root -Force -Recurse)
        foreach ($entry in $entries) {
            if (($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw "Linked directory/file detected: $($entry.FullName). No changes made." }
        }
    }
    if (!(Test-Path -LiteralPath $item.Source -PathType Container)) { continue }
    foreach ($f in @(Get-ChildItem -LiteralPath $item.Source -File -Recurse -Force)) {
        $relative = $f.FullName.Substring($item.Source.Length).TrimStart('\')
        $target = Join-Path $item.Target $relative
        if (Test-Path -LiteralPath $target) {
            if (!(Test-Path -LiteralPath $target -PathType Leaf)) { throw "File/directory collision: $target" }
            if ((Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash) {
                throw "Different file already exists in Documents: $target. No changes made. Resolve manually first."
            }
        } else { $copyPlan.Add([pscustomobject]@{From=$f.FullName; To=$target}) }
    }
    foreach ($d in @(Get-ChildItem -LiteralPath $item.Source -Directory -Recurse -Force)) {
        $relative = $d.FullName.Substring($item.Source.Length).TrimStart('\')
        $target = Join-Path $item.Target $relative
        if ((Test-Path -LiteralPath $target) -and !(Test-Path -LiteralPath $target -PathType Container)) { throw "Directory/file collision: $target" }
    }
}
Write-Host 'Profiles to repair:'
$plan | ForEach-Object { Write-Host "  $($_.Profile.Name): $($_.Target)" }
Write-Host "Missing files to copy from AppData: $($copyPlan.Count)"
Write-Host 'No files will be removed. Existing Documents files will not be overwritten.'
if ((Read-Host 'Type REPAIR to continue') -cne 'REPAIR') { Write-Host 'Cancelled'; exit 0 }
foreach ($item in $plan) {
    if (!(Test-Path -LiteralPath $item.Source -PathType Container)) { continue }
    foreach ($d in @(Get-ChildItem -LiteralPath $item.Source -Directory -Recurse -Force)) {
        $relative = $d.FullName.Substring($item.Source.Length).TrimStart('\')
        [IO.Directory]::CreateDirectory((Join-Path $item.Target $relative)) | Out-Null
    }
}
foreach ($f in $copyPlan) {
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($f.To)) | Out-Null
    [IO.File]::Copy($f.From,$f.To,$false)
    if ((Get-FileHash -LiteralPath $f.From -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $f.To -Algorithm SHA256).Hash) {
        throw "Copy verification failed: $($f.To). Settings have NOT been updated."
    }
}
$backup = "$settingsFile.pre-documents-repair-$(Get-Date -Format yyyyMMdd-HHmmss).bak"
[IO.File]::Copy($settingsFile,$backup,$false)
foreach ($item in $plan) {
    $item.Profile | Add-Member -NotePropertyName DesktopFolderId -NotePropertyValue $item.Id -Force
    $item.Profile | Add-Member -NotePropertyName DesktopFolderPath -NotePropertyValue $item.Target -Force
}
$temp = "$settingsFile.documents-repair.tmp"
$settings | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $temp -Encoding utf8
$verifiedSettings = Get-Content -LiteralPath $temp -Raw | ConvertFrom-Json
foreach ($p in $verifiedSettings.Profiles) {
    if (!$p.IsOriginalDesktop -and !(Test-Path -LiteralPath ([string]$p.DesktopFolderPath) -PathType Container)) { throw "Verification failed for $($p.Name)" }
}
[IO.File]::Replace($temp,$settingsFile,($settingsFile+'.pre-repair.bak'))
Write-Host 'SUCCESS: Paths now point to Documents. Original AppData files are untouched.'
Write-Host "Settings backup: $backup"
Write-Host 'Launch the new RC4 or later EXE; do not launch any older Debug/Release copy.'
