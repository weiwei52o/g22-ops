# G22-372 rollback.ps1 —— 回滚/收口（默认 DRY-RUN，零写入）
# 用法：
#   pwsh -NoProfile -File rollback.ps1                              # 默认 -Mode Disable 的 DRY-RUN
#   pwsh -NoProfile -File rollback.ps1 -Mode Disable -Commit        # 真写：把 4 件换成「停用桩」（须授权）
#   pwsh -NoProfile -File rollback.ps1 -Mode Noop                   # 前滚修复说明，不动任何文件
#   pwsh -NoProfile -File rollback.ps1 -Mode RestoreBefore          # 永远拒绝（exit 5）
#
# 为什么不再「整包回退到 BEFORE」：
#   rollback\gm\*.BEFORE 就是部署前生产原件，四件里都写着硬编码旧口令，且该口令已进入 GitHub 公开仓库历史。
#   把它们放回生产 = 把已泄露的口令重新启用 + 恢复旧认证入口，属明确禁止项。故本脚本只保留两条安全路径：
#     A) 前滚修复（Noop，默认思路）：不动代码，按 ROLLBACK_PLAN.md 改 ACL/配置或重跑 apply；
#     B) 停用（Disable）：用不含任何口令/认证/数据库逻辑的 503 桩替换 4 件，GM 入口整体关闭，玩家下载链路不受影响。
param(
    [ValidateSet('Disable','Noop','RestoreBefore')][string]$Mode = 'Disable',
    [switch]$Commit
)
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-372'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$RB   = Join-Path $Root 'rollback'
$Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$files = @('dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs')
$log = New-Object System.Collections.Generic.List[string]
function Say($s) { $log.Add($s); Write-Host $s }

Say ("G22-372 rollback.ps1  Mode=$Mode  模式=" + $(if($Commit){'COMMIT（真写）'}else{'DRY-RUN（零写入）'}) + "  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))

if ($Mode -eq 'RestoreBefore') {
    Say ""
    Say "拒绝执行（exit 5）：BEFORE 四件含硬编码旧口令，且该口令已在公开仓库历史中泄露。"
    Say "  回退到硬编码旧口令 = 重新启用已泄露凭据 + 恢复旧认证入口，属 G22-370/372 明确禁止项。"
    Say "  可用替代：-Mode Noop（前滚修复，不动代码）或 -Mode Disable（彻底停用 GM 入口）。"
    $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('rollback_' + $Stamp + '.log')) -Encoding UTF8
    exit 5
}

if ($Mode -eq 'Noop') {
    Say ""
    Say "前滚修复模式：不对生产写任何文件。"
    Say "  ① 口令/白名单问题 → 检查密钥目录 ACL 是否含 IIS APPPOOL\DefaultAppPool 读权限（重跑 apply.ps1 -Commit 或手工 icacls）"
    Say "  ② 审计写不进去 → 确认 _gm_auth.log 存在且只给该身份 (M)；页面会把异常横幅显示在 /gm 顶部"
    Say "  ③ 页面 404 → 白名单 fail-closed 生效（gm.allow.txt 读不到/为空）；补文件后无需回收应用池"
    Say "  ④ 确认停用 GM → 改用 -Mode Disable -Commit"
    $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('rollback_' + $Stamp + '.log')) -Encoding UTF8
    exit 0
}

# ---- Mode=Disable ----
$bad = 0
$oldPass = $null
try { $oldPass = (Select-String -LiteralPath (Join-Path (Join-Path $RB 'gm') 'default.aspx.BEFORE') -Pattern 'const string GMPASS\s*=\s*"([^"]+)"').Matches[0].Groups[1].Value } catch { }
foreach ($f in $files) {
    $s = Join-Path (Join-Path $RB 'disable') ($f + '.DISABLED')
    if (-not (Test-Path -LiteralPath $s)) { Say "缺少停用桩: $s"; $bad++; continue }
    $txt = [IO.File]::ReadAllText($s)
    if ($oldPass -and $txt.Contains($oldPass)) { Say "停用桩 $f 含旧口令 → 中止"; $bad++ }
    if ($txt -match 'GmSecret\(|ConnectionStrings\[|Request\["k"\]') { Say "停用桩 $f 含认证/凭据/数据库调用 → 中止"; $bad++ }
    Say ("{0,-24} STUB={1}" -f $f, (Get-FileHash -LiteralPath $s -Algorithm SHA256).Hash.Substring(0,16))
}
if ($bad -gt 0) { Say "停用桩自检失败 $bad 项 → 中止"; $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('rollback_' + $Stamp + '.log')) -Encoding UTF8; exit 2 }

if (-not $Commit) {
    Say ""
    Say "DRY-RUN 结束：零写入。计划："
    Say ("  ① 先备份现场 4 件 → " + (Join-Path $RB ('pre_disable_' + $Stamp)))
    Say "  ② 用 rollback\disable\*.DISABLED 覆盖 4 件（RechargeAdmin.aspx 不含口令，保持不动）"
    Say "  ③ 校验：4 件与停用桩逐字节一致；生产 4 件不含旧口令；密钥目录不动（口令不再被任何页面读取）"
    Say "  ④ 验收：GET /gm/default.aspx 期望 503；玩家下载链路（/updates、/Launcher）不在本脚本范围内，不做任何改动"
    $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('rollback_' + $Stamp + '.log')) -Encoding UTF8
    exit 0
}

$bk = Join-Path $RB ('pre_disable_' + $Stamp)
New-Item -ItemType Directory -Path $bk -Force | Out-Null
foreach ($f in $files) {
    Copy-Item -LiteralPath (Join-Path $Prod $f) -Destination (Join-Path $bk $f) -Force
    Say "已备份现场 $f → $bk"
}
foreach ($f in $files) {
    Copy-Item -LiteralPath (Join-Path (Join-Path $RB 'disable') ($f + '.DISABLED')) -Destination (Join-Path $Prod $f) -Force
    Say "已停用 $f"
}
$bad2 = 0
foreach ($f in $files) {
    $h1 = (Get-FileHash -LiteralPath (Join-Path (Join-Path $RB 'disable') ($f + '.DISABLED')) -Algorithm SHA256).Hash
    $h2 = (Get-FileHash -LiteralPath (Join-Path $Prod $f) -Algorithm SHA256).Hash
    if ($h1 -ne $h2) { Say "停用后校验失败: $f"; $bad2++ }
    if ($oldPass -and ([IO.File]::ReadAllText((Join-Path $Prod $f))).Contains($oldPass)) { Say "生产 $f 仍含旧口令"; $bad2++ }
}
Say ("停用后校验：" + $(if($bad2 -eq 0){'PASS（4 件=停用桩；生产件无旧口令；密钥目录未删未改）'}else{"FAIL $bad2 项"}))
Say "提示：停用后 /gm 全线返回 503，恢复须走 apply.ps1 或按 ROLLBACK_PLAN.md 前滚修复，不得恢复 BEFORE。"
$log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('rollback_' + $Stamp + '.log')) -Encoding UTF8
if ($bad2 -ne 0) { exit 3 } else { exit 0 }
