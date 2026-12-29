# G22-461 候选修复包 rollback（默认 DryRun；-Apply 才写入）
# 回滚源：rollback\<server>\<rel>（交付包内自带的字节级原件，哈希已登记）
param([switch]$Apply, [switch]$AllowRunning)
$ErrorActionPreference = 'Stop'
$ProdRoot = 'D:\G22_CENTER\01_Server\Production'
$Pkg      = 'D:\G22_CENTER\07_Deploy\G22-461'
$Payload  = Join-Path $Pkg 'payload'
$Summary  = Import-Csv -LiteralPath (Join-Path $Payload 'BUILD_SUMMARY.csv')
$Servers  = @('GameServer64_ch1','GameServer64_house')
$busy = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(GameServer64|NpcClient|Coordinator64|LoginServer64|AuctionServer|DB_XMLServer|CashShopRealCoupon|Redis)' }
if ($busy -and -not $AllowRunning) { Write-Output "ABORT: server processes alive: $(($busy | Select-Object -ExpandProperty ProcessName -Unique) -join ', ')"; exit 2 }
foreach ($row in $Summary) {
    foreach ($srv in $Servers) {
        $src = Join-Path $Pkg "rollback\$srv\$($row.Rel)"
        $dst = Join-Path $ProdRoot "$srv\$($row.Rel)"
        if (-not (Test-Path -LiteralPath $src)) { Write-Output "ABORT: rollback copy missing $src"; exit 3 }
        if ((Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash -ne $row.OrigSHA256) { Write-Output "ABORT: rollback copy hash mismatch $src"; exit 4 }
        $cur = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
        if ($cur -eq $row.OrigSHA256) { Write-Output "SKIP (already original): $srv $($row.Rel)"; continue }
        if ($cur -ne $row.NewSHA256) { Write-Output "ABORT: target is neither orig nor staged: $srv $($row.Rel) $cur"; exit 5 }
        if (-not $Apply) { Write-Output "DRYRUN would restore: $srv $($row.Rel)"; continue }
        Copy-Item -LiteralPath $src -Destination $dst -Force
        if ((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash -ne $row.OrigSHA256) { Write-Output "ABORT: post-rollback hash mismatch $srv $($row.Rel)"; exit 6 }
        Write-Output "RESTORED: $srv $($row.Rel)"
    }
}
if ($Apply) { Write-Output 'ROLLBACK_DONE' } else { Write-Output 'DRYRUN_DONE (no writes)' }
exit 0
