# G22-372 apply.ps1 —— GM 凭据外置 + CSRF + ?k= 移除 v2 落地（默认 DRY-RUN，零写入）
# 用法：
#   pwsh -NoProfile -File apply.ps1                       # 只检查，绝不写（默认）
#   pwsh -NoProfile -File apply.ps1 -Commit               # 真写（须幽幽明确授权；ACL 段须管理员会话）
#   pwsh -NoProfile -File apply.ps1 -Commit -AppPool X    # 应用池名不是 DefaultAppPool 时显式指定
# 相对 370 的修正（G22-372）：
#   1) 目录 ACL 直接授 IIS APPPOOL\<池>:(OI)(CI)R —— 370 只授 IIS_IUSRS，而本机该组 0 成员，收紧后工作进程读不到口令
#   2) 预创建 _gm_auth.log 并只给工作进程身份 (M)，不再给整个密钥目录写权限
#   3) 落地前强制核对「实际处理站点的应用池身份」= 要授权的池，否则 exit 6（防止再次把权限授给错的身份）
#   4) 落地后按 SID 逐条核对 ACE（读权限在池身份上、Authenticated Users/Users 不在），不过则 exit 5
# 设计要点：
#   - 口令外置，每次请求读文件 → 换口令即时生效，不回收应用池/不重启站点
#   - 不改 web.config / 不碰 _master 下 Launcher* 与 updates*（玩家下载链路）/ 不连数据库 / 不启停服务
#   - 任一前置校验不过立即中止（fail-closed），不写半个文件
# 退出码：0 成功；2 前置校验失败；3 写后校验失败；4 非管理员（ACL 未做）；5 ACL 核对失败；6 应用池身份不符
param([switch]$Commit, [string]$AppPool = 'DefaultAppPool', [switch]$SkipIdentityCheck)

$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-372'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$SecCandidates = @('D:\g22\_newshop\server\server_gmsecret', 'D:\g22_newshop\server\server_gmsecret')
$AspTemp = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\Temporary ASP.NET Files\root'
$Pay  = Join-Path $Root 'payload'
$RB   = Join-Path $Root 'rollback'
$Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$files = @('dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs')
$PoolId = "IIS APPPOOL\$AppPool"

# 目标密钥目录：优先已存在者；都不存在则用首选路径（本次创建）
$Sec = ($SecCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1)
if (-not $Sec) { $Sec = $SecCandidates[0] }

$log = New-Object System.Collections.Generic.List[string]
function Say($s) { $log.Add($s); Write-Host $s }

Say ("G22-372 apply.ps1  模式=" + $(if($Commit){'COMMIT（真写）'}else{'DRY-RUN（零写入）'}) + "  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Say ("目标密钥目录: $Sec")
Say ("授权身份: $PoolId")
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Say ("是否管理员: $isAdmin")
Say ""

# ---------- 0. 应用池身份核对（只读；防止把权限授给错的身份） ----------
$idOk = $false
$poolSid = ''
try { $poolSid = (New-Object System.Security.Principal.NTAccount($PoolId)).Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { $poolSid = '' }
if (Test-Path -LiteralPath $AspTemp) {
    $owner = (Get-Acl -LiteralPath $AspTemp).Owner
    Say ("ASP.NET 站点根应用编译目录属主: $owner")
    $idOk = ($owner -eq $PoolId)
} else {
    Say "!! 找不到 $AspTemp，无法核对应用池身份（多为从未编译过/站点未启动）"
}
Say ("池身份 SID: " + $(if($poolSid){$poolSid}else{'（解析失败：本机无此应用池）'}))
if ($idOk) { Say "身份核对：PASS —— /gm 确实由 $PoolId 处理" }
else { Say "身份核对：FAIL —— 属主与 $PoolId 不一致，授权会落空" }
Say ""
if (-not $idOk -and -not $SkipIdentityCheck) {
    Say "中止（exit 6）：应用池身份核对不通过。确认后用 -AppPool <池名> 或 -SkipIdentityCheck 重试。"
    $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('apply_' + $Stamp + '.log')) -Encoding UTF8
    exit 6
}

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
if ($allowRaw -match '(^|,)10\.') { Say "payload 白名单含 10.* 网段（越界），中止"; $bad++ }
if ($Sec -like '*wwwroot*') { Say "密钥目录落在 wwwroot 内，中止：$Sec"; $bad++ }
# 旧口令不得随新包回流
$oldPass = (Select-String -LiteralPath (Join-Path (Join-Path $RB 'gm') 'default.aspx.BEFORE') -Pattern 'const string GMPASS\s*=\s*"([^"]+)"').Matches[0].Groups[1].Value
$leak = 0
foreach ($f in $files) { if (([IO.File]::ReadAllText((Join-Path (Join-Path $Pay 'gm') $f))).Contains($oldPass)) { $leak++ } }
Say ("payload 含旧口令的文件数: $leak（应为 0）")
if ($leak -gt 0) { $bad++ }
if ($bad -gt 0) { Say ""; Say "前置校验失败 $bad 项 → 中止，未做任何写入"; $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('apply_' + $Stamp + '.log')) -Encoding UTF8; exit 2 }
Say ""
Say "前置校验：PASS（4 件生产现状与 BEFORE 逐字节一致；密钥材料齐备；白名单未越界；payload 无旧口令）"
Say "守卫：本脚本不写 _master\Launcher*、_master\updates*、web.config、数据库；不启停任何服务。"

if (-not $Commit) {
    Say ""
    Say "DRY-RUN 结束：零写入。计划动作："
    Say ("  ① 备份现场 4 件 → " + (Join-Path $RB ('at_' + $Stamp)))
    Say ("  ② 建目录并写 gm.pass / gm.allow.txt → $Sec")
    Say ("  ③ icacls 收紧：& icacls `"$Sec`" /inheritance:r /grant:r 'SYSTEM:(OI)(CI)F' 'Administrators:(OI)(CI)F' '" + $PoolId + ":(OI)(CI)R' 'IIS_IUSRS:(OI)(CI)R'")
    Say ("  ④ 预创建 `"$Sec\_gm_auth.log`" 并只授 " + $PoolId + ":(M)（继承移除）")
    Say "  ⑤ 覆盖 4 件 → $Prod"
    Say "  ⑥ 写后校验哈希 / 口令长度 / 白名单内容 / ACE 按 SID 逐条核对"
    Say ("  前置：ACL 需管理员会话（当前 IsAdmin=$isAdmin）" + $(if($isAdmin){''}else{'；非管理员执行 -Commit 会在 ACL 段记 PENDING 并 exit 4'}))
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
$aclOk = $false
if ($isAdmin) {
    & icacls $Sec /inheritance:r /grant:r 'SYSTEM:(OI)(CI)F' 'Administrators:(OI)(CI)F' "${PoolId}:(OI)(CI)R" 'IIS_IUSRS:(OI)(CI)R' | Out-Null
    $dirExit = $LASTEXITCODE
    if (-not (Test-Path -LiteralPath (Join-Path $Sec '_gm_auth.log'))) { New-Item -ItemType File -Path (Join-Path $Sec '_gm_auth.log') -Force | Out-Null }
    & icacls (Join-Path $Sec '_gm_auth.log') /inheritance:r /grant:r 'SYSTEM:F' 'Administrators:F' "${PoolId}:(M)" | Out-Null
    $fileExit = $LASTEXITCODE
    Say ("ACL 已设置：目录 exit=$dirExit，审计日志 exit=$fileExit")
    Say "  目录：SYSTEM/Administrators=F；$PoolId=R；IIS_IUSRS=R（兜底）；继承已移除"
    Say "  _gm_auth.log：SYSTEM/Administrators=F；$PoolId=M（仅此身份可写）"

    # ---- 按 SID 逐条核对 ----
    function Get-AceList($path) {
        $out = New-Object System.Collections.Generic.List[object]
        $acl = Get-Acl -LiteralPath $path
        foreach ($a in $acl.Access) {
            $sid = ''
            try { $sid = $a.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { $sid = "?$($a.IdentityReference)" }
            $out.Add([pscustomobject]@{ Sid = $sid; Rights = $a.FileSystemRights; Allow = ($a.AccessControlType -eq 'Allow') })
        }
        return $out
    }
    $dAces = Get-AceList $Sec
    $fAces = Get-AceList (Join-Path $Sec '_gm_auth.log')
    foreach ($a in $dAces) { Say ("    [dir ] " + $a.Sid + "  " + $a.Rights + $(if($a.Allow){''}else{'  (DENY)'})) }
    foreach ($a in $fAces) { Say ("    [file] " + $a.Sid + "  " + $a.Rights + $(if($a.Allow){''}else{'  (DENY)'})) }
    $authedSid = 'S-1-5-11'; $usersSid = 'S-1-5-32-545'
    $dirPoolRead = @($dAces | Where-Object { $_.Sid -eq $poolSid -and $_.Allow -and (($_.Rights -band [System.Security.AccessControl.FileSystemRights]::Read) -eq [System.Security.AccessControl.FileSystemRights]::Read) }).Count -gt 0
    $filePoolWrite = @($fAces | Where-Object { $_.Sid -eq $poolSid -and $_.Allow -and (($_.Rights -band [System.Security.AccessControl.FileSystemRights]::Write) -eq [System.Security.AccessControl.FileSystemRights]::Write) }).Count -gt 0
    $dirNoAuthed = @($dAces | Where-Object { $_.Sid -eq $authedSid -and $_.Allow }).Count -eq 0
    $dirNoUsers  = @($dAces | Where-Object { $_.Sid -eq $usersSid -and $_.Allow }).Count -eq 0
    $fileNoAuthed = @($fAces | Where-Object { $_.Sid -eq $authedSid -and $_.Allow }).Count -eq 0
    Say ("  核对：目录 " + $PoolId + " 有读=" + $dirPoolRead + "；审计日志 " + $PoolId + " 有写=" + $filePoolWrite + "；无 Authenticated Users=" + ($dirNoAuthed -and $fileNoAuthed) + "；目录无 Users=" + $dirNoUsers)
    $aclOk = ($dirExit -eq 0 -and $fileExit -eq 0 -and $poolSid -ne '' -and $dirPoolRead -and $filePoolWrite -and $dirNoAuthed -and $dirNoUsers)
} else {
    Say "!! 当前会话非管理员：ACL 未设置（PENDING ADMIN）。口令目录仍为继承权限，属未完成状态。"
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
foreach ($f in $files) { if (([IO.File]::ReadAllText((Join-Path $Prod $f))).Contains($oldPass)) { Say "生产 $f 仍含旧口令"; $bad2++ } }
Say ""
Say ("写后校验：" + $(if($bad2 -eq 0){'PASS（4 件与 payload 逐字节一致；gm.pass 24B；白名单正确；生产件无旧口令）'}else{"FAIL $bad2 项 → 立即执行 rollback.ps1 -Mode Disable -Commit"}))
Say "提示：页面动态编译，换文件后首次请求自动重编译；口令逐请求读文件，无需回收应用池。"
Say "提示：旧口令与其签发的全部旧 Cookie 立即失效，需重新登录 /gm。"
$log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ('apply_' + $Stamp + '.log')) -Encoding UTF8
if ($bad2 -ne 0) { exit 3 }
if (-not $aclOk) { if ($isAdmin) { exit 5 } else { exit 4 } }
exit 0
