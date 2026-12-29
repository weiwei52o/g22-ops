# G22-461 候选修复包 apply（默认 DryRun；只有显式 -Apply 才写入）
# 目标：把 payload\ 下 7 个文件同步到 GameServer64_ch1 与 GameServer64_house 对应位置。
# 安全：改前哈希断言=BUILD_SUMMARY.OrigSHA256；改前备份到 _bak\G22-461_<ts>；改后哈希断言=NewSHA256。
param(
    [switch]$Apply,
    [switch]$AllowRunning,
    [string]$BackupRoot = 'D:\G22_CENTER\01_Server\Production\_bak'
)
$ErrorActionPreference = 'Stop'
$ProdRoot = 'D:\G22_CENTER\01_Server\Production'
$Pkg      = 'D:\G22_CENTER\07_Deploy\G22-461'
$Payload  = Join-Path $Pkg 'payload'
$Summary  = Import-Csv -LiteralPath (Join-Path $Payload 'BUILD_SUMMARY.csv')
$Servers  = @('GameServer64_ch1','GameServer64_house')

$busy = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(GameServer64|NpcClient|Coordinator64|LoginServer64|AuctionServer|DB_XMLServer|CashShopRealCoupon|Redis)' }
if ($busy -and -not $AllowRunning) {
    Write-Output "ABORT: server processes alive: $(($busy | Select-Object -ExpandProperty ProcessName -Unique) -join ', ')"
    exit 2
}
foreach ($row in $Summary) {
    $src = Join-Path $Payload $row.Rel
    $h = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
    if ($h -ne $row.NewSHA256) { Write-Output "ABORT: payload hash mismatch $($row.Rel) $h"; exit 3 }
    foreach ($srv in $Servers) {
        $dst = Join-Path $ProdRoot "$srv\$($row.Rel)"
        $cur = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
        if ($cur -eq $row.NewSHA256) { Write-Output "SKIP (already patched): $srv $($row.Rel)"; continue }
        if ($cur -ne $row.OrigSHA256) { Write-Output "ABORT: target pre-hash mismatch $srv $($row.Rel) cur=$cur expected=$($row.OrigSHA256)"; exit 4 }
        if (-not $Apply) { Write-Output "DRYRUN would patch: $srv $($row.Rel) ($($row.OrigBytes) -> $($row.NewBytes) B)"; continue }
        $bakDir = Join-Path $BackupRoot ("G22-461_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
        $bak = Join-Path $bakDir "$srv\$($row.Rel)"
        if (-not (Test-Path -LiteralPath (Split-Path -Parent $bak))) { New-Item -ItemType Directory -Force -Path (Split-Path -Parent $bak) | Out-Null }
        Copy-Item -LiteralPath $dst -Destination $bak -Force
        if ((Get-FileHash -LiteralPath $bak -Algorithm SHA256).Hash -ne $row.OrigSHA256) { Write-Output "ABORT: backup hash mismatch $bak"; exit 5 }
        Copy-Item -LiteralPath $src -Destination $dst -Force
        $new = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
        if ($new -ne $row.NewSHA256) { Write-Output "ABORT: post-patch hash mismatch $srv $($row.Rel) $new"; exit 6 }
        Write-Output "PATCHED: $srv $($row.Rel) backup=$bak"
    }
}
if ($Apply) { Write-Output 'APPLY_DONE (restart server & run verify.ps1 / in-game acceptance separately)' }
else { Write-Output 'DRYRUN_DONE (no writes; use -Apply after authorization)' }
exit 0
