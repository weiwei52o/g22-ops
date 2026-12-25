# G22-370 rollback.ps1 —— 回滚到部署前（默认 DRY-RUN）
# 用法：
#   pwsh -NoProfile -File rollback.ps1            # 只检查
#   pwsh -NoProfile -File rollback.ps1 -Commit     # 真写（须授权）
# 说明：回滚 = 用 BEFORE（部署前生产原件）覆盖 4 件，旧页面内自带旧口令，故无需密钥目录即可恢复登录。
#       server_gmsecret 目录保留不删（内含新口令，无人读取）；彻底清理需另行授权。
param([switch]$Commit)
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-370'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$RB   = Join-Path $Root 'rollback\gm'
$Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$files = @('dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs')
$log = New-Object System.Collections.Generic.List[string]
function Say($s) { $log.Add($s); Write-Host $s }

Say ("G22-370 rollback.ps1  模式=" + $(if($Commit){'COMMIT（真写）'}else{'DRY-RUN（零写入）'}) + "  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$bad = 0
foreach ($f in $files) {
    $b = Join-Path $RB ($f + '.BEFORE')
    if (-not (Test-Path -LiteralPath $b)) { Say "缺少回滚源: $b"; $bad++ }
    else { Say ("{0,-24} BEFORE={1}" -f $f, (Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash.Substring(0,16)) }
}
if ($bad -gt 0) { Say "回滚源缺失 $bad 项 → 中止"; $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('rollback_' + $Stamp + '.log')) -Encoding UTF8; exit 2 }
if (-not $Commit) { Say ""; Say "DRY-RUN 结束：零写入。计划：用 rollback\gm\*.BEFORE 覆盖 4 件（并先备份当前现场到 rollback\pre_rb_<时间戳>）"; $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('rollback_' + $Stamp + '.log')) -Encoding UTF8; exit 0 }

$bk = Join-Path $Root ('rollback\pre_rb_' + $Stamp)
New-Item -ItemType Directory -Path $bk -Force | Out-Null
foreach ($f in $files) {
    Copy-Item -LiteralPath (Join-Path $Prod $f) -Destination (Join-Path $bk $f) -Force   # 先留现场
    Copy-Item -LiteralPath (Join-Path $RB ($f + '.BEFORE')) -Destination (Join-Path $Prod $f) -Force
    Say "已回滚 $f"
}
$bad2 = 0
foreach ($f in $files) {
    $h1 = (Get-FileHash -LiteralPath (Join-Path $RB ($f + '.BEFORE')) -Algorithm SHA256).Hash
    $h2 = (Get-FileHash -LiteralPath (Join-Path $Prod $f) -Algorithm SHA256).Hash
    if ($h1 -ne $h2) { Say "回滚后校验失败: $f"; $bad2++ }
}
Say ("回滚后校验：" + $(if($bad2 -eq 0){'PASS（4 件与 BEFORE 逐字节一致）'}else{"FAIL $bad2 项"}))
$log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('rollback_' + $Stamp + '.log')) -Encoding UTF8
if ($bad2 -ne 0) { exit 3 } else { exit 0 }
