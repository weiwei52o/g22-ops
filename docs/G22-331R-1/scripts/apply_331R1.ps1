param(
    [switch]$Apply,
    [string]$Root = 'D:\G22_CENTER'
)
# G22-331R-1 apply script for watch_ch01.ps1 placement.
# DRY-RUN by default. Nothing is written unless -Apply is given.
# Read-only with respect to the game server: no process is started or stopped.

$ErrorActionPreference = 'Stop'
$Payload = Join-Path $PSScriptRoot '..\payload\05_Tools\Scripts\_tools\watch_ch01.ps1'
$Target  = Join-Path $Root '05_Tools\Scripts\_tools\watch_ch01.ps1'
$BackupDir = Join-Path $Root '07_Deploy\G22-331R-1\BACKUP'
$Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'

Write-Host ('[331R-1] payload = ' + [IO.Path]::GetFullPath($Payload))
Write-Host ('[331R-1] target  = ' + $Target)
if (-not (Test-Path -LiteralPath $Payload)) { Write-Host '[331R-1] ERROR payload missing'; exit 2 }
$srcHash = (Get-FileHash -LiteralPath $Payload -Algorithm SHA256).Hash
Write-Host ('[331R-1] payload SHA256 = ' + $srcHash)

$exists = Test-Path -LiteralPath $Target
Write-Host ('[331R-1] target currently exists: ' + $exists)
if ($exists) {
    $curHash = (Get-FileHash -LiteralPath $Target -Algorithm SHA256).Hash
    Write-Host ('[331R-1] target current SHA256 = ' + $curHash)
    if ($curHash -eq $srcHash) { Write-Host '[331R-1] already identical, nothing to do'; exit 0 }
    Write-Host ('[331R-1] will back up current target to ' + (Join-Path $BackupDir ('watch_ch01.ps1.bak_' + $Stamp)))
}
if (-not $Apply) {
    Write-Host '[331R-1] DRY-RUN: would copy payload to target (pass -Apply to execute)'
    exit 0
}

if ($exists) {
    if (-not (Test-Path -LiteralPath $BackupDir)) { New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null }
    $bk = Join-Path $BackupDir ('watch_ch01.ps1.bak_' + $Stamp)
    Copy-Item -LiteralPath $Target -Destination $bk -Force
    Write-Host ('[331R-1] backup written: ' + $bk)
}
Copy-Item -LiteralPath $Payload -Destination $Target -Force
$newHash = (Get-FileHash -LiteralPath $Target -Algorithm SHA256).Hash
Write-Host ('[331R-1] applied, new target SHA256 = ' + $newHash)
if ($newHash -ne $srcHash) { Write-Host '[331R-1] ERROR post-apply hash mismatch'; exit 1 }
Write-Host '[331R-1] OK'
exit 0

