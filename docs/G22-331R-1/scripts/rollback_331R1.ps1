param(
    [switch]$Apply,
    [string]$TargetDir = '',
    [string]$Root = 'D:\G22_CENTER',
    [string]$BackupDir = ''
)
# G22-331R-1 rollback script.
# DRY-RUN by default. -TargetDir / -BackupDir allow rehearsing the rollback on
# an isolated copy (used by the offline test) so that production is never
# touched while proving the rollback works.
#
# Rollback rule for this task:
#   * before this task the target did not exist  -> rollback = delete target
#   * if a file did exist (future re-apply case)  -> rollback = restore newest
#     BACKUP\watch_ch01.ps1.bak_<stamp> byte-for-byte
# Nothing else in 05_Tools\Scripts\_tools is touched.

$ErrorActionPreference = 'Stop'
$prodDir = Join-Path $Root '05_Tools\Scripts\_tools'
$dir = if ([string]::IsNullOrWhiteSpace($TargetDir)) { $prodDir } else { [IO.Path]::GetFullPath($TargetDir) }
$target = Join-Path $dir 'watch_ch01.ps1'
if ([string]::IsNullOrWhiteSpace($BackupDir)) { $BackupDir = Join-Path $Root '07_Deploy\G22-331R-1\BACKUP' }
$knownPlaced = '91C9E111AF9D260C3E1E171AEF82694E49D9907F63BC17E995B06D967672AF05'

Write-Host ('[331R-1-rollback] dir = ' + $dir)
Write-Host ('[331R-1-rollback] target = ' + $target)

if (-not (Test-Path -LiteralPath $target)) {
    Write-Host '[331R-1-rollback] NOTHING TO DO: target does not exist'
    exit 0
}
$cur = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
Write-Host ('[331R-1-rollback] current SHA256 = ' + $cur)

$bk = @()
if (Test-Path -LiteralPath $BackupDir) {
    $bk = @(Get-ChildItem -LiteralPath $BackupDir -File -Filter 'watch_ch01.ps1.bak_*' -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
}
if ($bk.Count -gt 0) {
    Write-Host ('[331R-1-rollback] plan: restore ' + $bk[0].FullName)
} else {
    Write-Host '[331R-1-rollback] plan: no backup exists -> delete target (it did not exist before this task)'
    if ($cur -ne $knownPlaced) {
        Write-Host '[331R-1-rollback] WARNING: target hash is not the G22-331R-1 placed hash; deleting anyway would lose an unknown file'
    }
}
if (-not $Apply) {
    Write-Host '[331R-1-rollback] DRY-RUN: nothing changed (pass -Apply to execute)'
    exit 0
}
if ($bk.Count -gt 0) {
    Copy-Item -LiteralPath $bk[0].FullName -Destination $target -Force
    $rh = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
    $bh = (Get-FileHash -LiteralPath $bk[0].FullName -Algorithm SHA256).Hash
    Write-Host ('[331R-1-rollback] restored, SHA256 = ' + $rh)
    if ($rh -ne $bh) { Write-Host '[331R-1-rollback] ERROR restored hash mismatch'; exit 1 }
    Write-Host '[331R-1-rollback] OK (restored to backup bytes)'
    exit 0
}
Remove-Item -LiteralPath $target -Force
if (Test-Path -LiteralPath $target) { Write-Host '[331R-1-rollback] ERROR target still present'; exit 1 }
Write-Host '[331R-1-rollback] OK (target removed, pre-task state restored)'
exit 0

