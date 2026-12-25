# G22-370 apply.ps1 —— GM 凭据外置 + CSRF + ?k= 移除 候选包落地（默认 DRY-RUN，零写入）
# 用法：
#   pwsh -NoProfile -File apply.ps1                 # 只检查，绝不写（默认）
#   pwsh -NoProfile -File apply.ps1 -Commit          # 真写（须幽幽明确授权；建议管理员会话执行以设 ACL）
# 设计要点：
#   1) 口令外置到 server_gmsecret\gm.pass，每次请求读文件 → 换口令即时生效，不回收应用池/不重启站点
#   2) 不改 web.config / 不碰 _master 下 Launcher* 与 updates*（玩家下载链路）/ 不连数据库 / 不启停服务
#   3) 任一前置校验不过立即中止（fail-closed），不写半个文件
#   4) 目录 ACL：去掉继承，仅 SYSTEM/Administrators 完全控制 + IIS_IUSRS 只读
param([switch]$Commit)

$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-370'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$SecCandidates = @('D:\g22\_newshop\server\server_gmsecret', 'D:\g22_newshop\server\server_gmsecret')
$Pay  = Join-Path $Root 'payload'
$RB   = Join-Path $Root 'rollback'
$Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$files = @('dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs')

# 目标密钥目录：优先已存在者；都不存在则用首选路径（本次创建）
$Sec = ($SecCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1)
if (-not $Sec) { $Sec = $SecCandidates[0] }

$log = New-Object System.Collections.Generic.List[string]
function Say($s) { $log.Add($s); Write-Host $s }

Say ("G22-370 apply.ps1  模式=" + $(if($Commit){'COMMIT（真写）'}else{'DRY-RUN（零写入）'}) + "  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Say ("目标密钥目录: $Sec")
Say ("是否管理员: " + ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
Say ""

# ---------- 1. 前置校验 ----------
$bad = 0
foreach ($f in $files) {
    $pp = Join-Path (Join-Path $Pay 'gm') $f
    $pf = Join-Path $Prod $f
    $bf = Join-Path (Join-Path $RB 'gm') ($f + '.BEFORE')
    foreach ($x in @($pp, $pf, $bf)) { if (-not (Test-Path -LiteralPath $x)) { Say "缺少文件: $x"; $bad++ } }
    if ($bad -eq 0) {
        $hPay = (Get-FileHash -LiteralPath $pp -Algorithm SHA256).Hash
        $hProd = (Get-FileHash -LiteralPath $pf -Algorithm SHA256).Hash
        $hBef = (Get-FileHash -LiteralPath $bf -Algorithm SHA256).Hash
        if ($hProd -ne $hBef) { Say "生产 $f 与 BEFORE 不一致（现场已漂移），中止"; $bad++ }
        Say ("{0,-24} prod={1}  payload={2}" -f $f, $hProd.Substring(0,16), $hPay.Substring(0,16))
    }
}
foreach ($s in @('gm.pass','gm.allow.txt')) {
    $sp = Join-Path (Join-Path $Pay 'secrets') $s
    if (-not (Test-Path -LiteralPath $sp)) { Say "缺少密钥材料: $sp"; $bad++ }
}
$passRaw = Get-Content -LiteralPath (Join-Path (Join-Path $Pay 'secrets') 'gm.pass') -Raw
if ($passRaw.Length -ne 24) { Say "payload gm.pass 长度异常（应 24，实为 $($passRaw.Length)）"; $bad++ }
$allowRaw = (Get-Content -LiteralPath (Join-Path (Join-Path $Pay 'secrets') 'gm.allow.txt') -Raw)
if ($allowRaw -notmatch '127\.0\.0\.1,::1,192\.168\.1\.\*') { Say "payload 白名单内容不符合 127.0.0.1,::1,192.168.1.*"; $bad++ }
if ($Sec -like '*wwwroot*') { Say "密钥目录落在 wwwroot 内，中止：$Sec"; $bad++ }
if ($bad -gt 0) { Say ""; Say "前置校验失败 $bad 项 → 中止，未做任何写入"; $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('apply_' + $Stamp + '.log')) -Encoding UTF8; exit 2 }
Say ""
Say "前置校验：PASS（4 件生产现状与 BEFORE 逐字节一致；密钥材料齐备；密钥目录在 web 根之外）"
Say "守卫：本脚本不写 _master\Launcher*、_master\updates*、web.config、数据库；不启停任何服务。"

if (-not $Commit) {
    Say ""
    Say "DRY-RUN 结束：零写入。计划动作："
    Say ("  ① 备份现场 4 件 → " + (Join-Path $RB ('at_' + $Stamp)))
    Say ("  ② 建目录并写 gm.pass / gm.allow.txt → $Sec")
    Say "  ③ icacls 收紧目录与文件 ACL（需管理员会话；非管理员时该步记录 PENDING 并退出码 4）"
    Say ("  ④ 覆盖 4 件 → $Prod")
    Say "  ⑤ 写后校验哈希 / 口令长度 / 白名单内容"
    $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('apply_' + $Stamp + '.log')) -Encoding UTF8
    exit 0
}

# ---------- 2. 备份现场 ----------
$bk = Join-Path $RB ('at_' + $Stamp)
New-Item -ItemType Directory -Path (Join-Path $bk 'gm') -Force | Out-Null
foreach ($f in $files) { Copy-Item -LiteralPath (Join-Path $Prod $f) -Destination (Join-Path (Join-Path $bk 'gm') $f) -Force }
Say ""
Say "已备份现场 4 件 → $bk\gm"

# ---------- 3. 写密钥材料 ----------
if (-not (Test-Path -LiteralPath $Sec)) { New-Item -ItemType Directory -Path $Sec -Force | Out-Null }
Copy-Item -LiteralPath (Join-Path (Join-Path $Pay 'secrets') 'gm.pass')      -Destination (Join-Path $Sec 'gm.pass')      -Force
Copy-Item -LiteralPath (Join-Path (Join-Path $Pay 'secrets') 'gm.allow.txt') -Destination (Join-Path $Sec 'gm.allow.txt') -Force
Say "已写入密钥材料 → $Sec"

# ---------- 4. ACL ----------
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$aclOk = $false
if ($isAdmin) {
    & icacls $Sec /inheritance:r /grant:r 'SYSTEM:(OI)(CI)F' 'Administrators:(OI)(CI)F' 'IIS_IUSRS:(OI)(CI)R' | Out-Null
    $aclOk = ($LASTEXITCODE -eq 0)
    Say ("ACL 已设置（exit=$LASTEXITCODE）：SYSTEM/Administrators=F，IIS_IUSRS=R，继承已移除")
    & icacls $Sec | ForEach-Object { Say ("  " + $_) }
} else {
    Say "!! 当前会话非管理员：ACL 未设置（PENDING ADMIN）。gm.pass 仍可被 IIS 读取，但继承权限未收紧。"
}

# ---------- 5. 写页面 ----------
foreach ($f in $files) {
    Copy-Item -LiteralPath (Join-Path (Join-Path $Pay 'gm') $f) -Destination (Join-Path $Prod $f) -Force
    Say "已写入 $f"
}

# ---------- 6. 写后校验 ----------
$bad2 = 0
foreach ($f in $files) {
    $h1 = (Get-FileHash -LiteralPath (Join-Path (Join-Path $Pay 'gm') $f) -Algorithm SHA256).Hash
    $h2 = (Get-FileHash -LiteralPath (Join-Path $Prod $f) -Algorithm SHA256).Hash
    if ($h1 -ne $h2) { Say "写后校验失败: $f"; $bad2++ }
}
$passLen = (Get-Item -LiteralPath (Join-Path $Sec 'gm.pass')).Length
if ($passLen -ne 24) { Say "gm.pass 长度异常: $passLen"; $bad2++ }
$allowNow = Get-Content -LiteralPath (Join-Path $Sec 'gm.allow.txt') -Raw
if ($allowNow -notmatch '127\.0\.0\.1,::1,192\.168\.1\.\*') { Say "gm.allow.txt 内容异常"; $bad2++ }
Say ""
Say ("写后校验：" + $(if($bad2 -eq 0){'PASS（4 件与 payload 逐字节一致；gm.pass 24B；白名单含 127.0.0.1,::1,192.168.1.*）'}else{"FAIL $bad2 项 → 立即执行 rollback.ps1 -Commit"}))
Say "提示：页面动态编译，换文件后首次请求自动重编译；口令逐请求读文件，无需回收应用池。"
Say "提示：旧口令与其签发的全部旧 Cookie 立即失效，需重新登录 /gm。"
$log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('apply_' + $Stamp + '.log')) -Encoding UTF8
if ($bad2 -ne 0) { exit 3 }
if (-not $aclOk) { exit 4 }
exit 0
