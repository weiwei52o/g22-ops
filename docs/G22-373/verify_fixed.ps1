# G22-373 verify_fixed.ps1 —— 由 372/verify.ps1 复制，仅修 $F/$f 变量名冲突（PowerShell 变量名大小写不敏感）（默认零副作用：不发任何 POST、不触发任何业务动作）
# 用法：
#   pwsh -NoProfile -File verify.ps1                 # 默认：只读文件 + 4 个无参数 GET
#   pwsh -NoProfile -File verify.ps1 -NoPost         # 同默认（显式声明）
#   pwsh -NoProfile -File verify.ps1 -AllowPost      # 才发「无 token 的 POST」负向探测（需单独授权）
#   pwsh -NoProfile -File verify.ps1 -AllowActionProbes  # 才发「GET 带动作参数」负向探测（需单独授权）
#   pwsh -NoProfile -File verify.ps1 -NoHttp         # 完全离线，只查文件与 ACL
# 结论：任一项 FAIL 都要如实登记，不得挑着报；未执行的层写 NOT RUN，不写 PASS。
param([switch]$NoPost, [switch]$AllowPost, [switch]$AllowActionProbes, [switch]$NoHttp)
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-372'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$Pay  = Join-Path $Root 'payload'
$SecCandidates = @('D:\g22\_newshop\server\server_gmsecret', 'D:\g22_newshop\server\server_gmsecret')
$Sec = ($SecCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1)
$AspTemp = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\Temporary ASP.NET Files\root'
$files = @('dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs')
$rows = New-Object System.Collections.Generic.List[string]
$P = 0; $F = 0; $S = 0
function Chk($name, $ok, $detail) {
    if ($ok) { $script:P++ } else { $script:F++ }
    $rows.Add(("{0,-50} {1}  {2}" -f $name, $(if($ok){'PASS'}else{'FAIL'}), $detail))
}
function Skip($name, $why) { $script:S++; $rows.Add(("{0,-50} {1}  {2}" -f $name, 'NOT RUN', $why)) }
$rows.Add("G22-372 verify.ps1  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$rows.Add("模式：NoPost=$NoPost AllowPost=$AllowPost AllowActionProbes=$AllowActionProbes NoHttp=$NoHttp")
$rows.Add("")

# ---- 0. 应用池身份（授权依据） ----
try {
    $owner = (Get-Acl -LiteralPath $AspTemp).Owner
    Chk '站点根应用编译目录属主 = IIS APPPOOL\DefaultAppPool' ($owner -eq 'IIS APPPOOL\DefaultAppPool') $owner
} catch { Chk '读取站点根应用编译目录属主' $false $_.Exception.Message }
$poolSid = ''
try { $poolSid = (New-Object System.Security.Principal.NTAccount('IIS APPPOOL\DefaultAppPool')).Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { }
Chk 'DefaultAppPool SID 可解析' ($poolSid -ne '') $poolSid

# ---- 1. 文件级 ----
$oldPass = $null
try { $oldPass = (Select-String -LiteralPath (Join-Path $Root 'rollback\gm\default.aspx.BEFORE') -Pattern 'const string GMPASS\s*=\s*"([^"]+)"').Matches[0].Groups[1].Value } catch { }
foreach ($fn in $files) {
    $pp = Join-Path (Join-Path $Pay 'gm') $fn
    $pf = Join-Path $Prod $fn
    if (-not (Test-Path -LiteralPath $pf)) { Chk "生产存在 $fn" $false '未找到'; continue }
    $h1 = (Get-FileHash -LiteralPath $pp -Algorithm SHA256).Hash
    $h2 = (Get-FileHash -LiteralPath $pf -Algorithm SHA256).Hash
    Chk "$fn 与候选包一致" ($h1 -eq $h2) $h2.Substring(0,16)
    if ($oldPass) { Chk "$fn 不含硬编码旧口令" (-not ([IO.File]::ReadAllText($pf)).Contains($oldPass)) '(布尔比对，不输出明文)' }
}
# ---- 2. 凭据与 ACL ----
if (-not $Sec) { Chk '密钥目录存在' $false '两个候选路径都不存在' }
else {
    Chk '密钥目录在 web 根之外' ($Sec -notlike '*wwwroot*') $Sec
    $gp = Join-Path $Sec 'gm.pass'
    if (-not (Test-Path -LiteralPath $gp)) { Chk 'gm.pass 存在' $false $gp }
    else {
        $len = (Get-Item -LiteralPath $gp).Length
        Chk 'gm.pass 长度 24B（无换行）' ($len -eq 24) "$len B"
        $h1 = (Get-FileHash -LiteralPath (Join-Path (Join-Path $Pay 'secrets') 'gm.pass') -Algorithm SHA256).Hash
        $h2 = (Get-FileHash -LiteralPath $gp -Algorithm SHA256).Hash
        Chk 'gm.pass 与候选包一致' ($h1 -eq $h2) $h2.Substring(0,16)
    }
    $ap = Join-Path $Sec 'gm.allow.txt'
    if (-not (Test-Path -LiteralPath $ap)) { Chk 'gm.allow.txt 存在' $false $ap }
    else {
        $allow = Get-Content -LiteralPath $ap -Raw
        Chk '白名单 = 127.0.0.1,::1,192.168.1.*' ($allow -match '127\.0\.0\.1,::1,192\.168\.1\.\*') 'ok'
        Chk '白名单未越界到 10.*' (-not ($allow -match '(^|,)10\.')) 'ok'
    }
    function Get-AceList($path) {
        $o = New-Object System.Collections.Generic.List[object]
        foreach ($a in (Get-Acl -LiteralPath $path).Access) {
            $sid = ''
            try { $sid = $a.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { $sid = "?$($a.IdentityReference)" }
            $o.Add([pscustomobject]@{ Sid = $sid; Rights = $a.FileSystemRights; Allow = ($a.AccessControlType -eq 'Allow') })
        }
        return $o
    }
    $dA = Get-AceList $Sec
    $rows.Add("  icacls(dir): " + ((& icacls $Sec 2>&1 | Out-String).Trim() -replace "`r`n", ' | '))
    Chk '目录 ACE 含 DefaultAppPool 且可读' (@($dA | Where-Object { $_.Sid -eq $poolSid -and $_.Allow -and (($_.Rights -band [System.Security.AccessControl.FileSystemRights]::Read) -eq [System.Security.AccessControl.FileSystemRights]::Read) }).Count -gt 0) $poolSid
    Chk '目录 ACE 无 Authenticated Users' (@($dA | Where-Object { $_.Sid -eq 'S-1-5-11' -and $_.Allow }).Count -eq 0) 'S-1-5-11'
    Chk '目录 ACE 无 Users' (@($dA | Where-Object { $_.Sid -eq 'S-1-5-32-545' -and $_.Allow }).Count -eq 0) 'S-1-5-32-545'
    $lg = Join-Path $Sec '_gm_auth.log'
    if (-not (Test-Path -LiteralPath $lg)) { Chk '_gm_auth.log 已预创建' $false '缺失 → 审计落点不可用' }
    else {
        $fA = Get-AceList $lg
        $rows.Add("  icacls(_gm_auth.log): " + ((& icacls $lg 2>&1 | Out-String).Trim() -replace "`r`n", ' | '))
        Chk '_gm_auth.log 授予 DefaultAppPool 写权限' (@($fA | Where-Object { $_.Sid -eq $poolSid -and $_.Allow -and (($_.Rights -band [System.Security.AccessControl.FileSystemRights]::Write) -eq [System.Security.AccessControl.FileSystemRights]::Write) }).Count -gt 0) $poolSid
        Chk '_gm_auth.log 无 Authenticated Users 写' (@($fA | Where-Object { $_.Sid -eq 'S-1-5-11' -and $_.Allow }).Count -eq 0) 'S-1-5-11'
    }
}
# ---- 3. HTTP 只读层（无参数 GET，零业务动作） ----
if ($NoHttp) {
    Skip 'HTTP 只读层' '-NoHttp 指定跳过'
} else {
    $base = 'http://127.0.0.1:18085'
    function Probe($url, $method = 'GET', $body = $null) {
        try {
            $a = @{ Uri = $url; Method = $method; UseBasicParsing = $true; TimeoutSec = 15; MaximumRedirection = 0 }
            if ($body) { $a.Body = $body }
            $r = Invoke-WebRequest @a
            return @{ Code = [int]$r.StatusCode; Body = $r.Content; Headers = $r.Headers }
        } catch {
            $resp = $_.Exception.Response
            if ($resp) { return @{ Code = [int]$resp.StatusCode; Body = ''; Headers = @{} } }
            return @{ Code = -1; Body = $_.Exception.Message; Headers = @{} }
        }
    }
    $r1 = Probe "$base/gm/default.aspx"
    Chk 'GET default.aspx 200（能读到白名单=白名单文件对工作进程可读）' ($r1.Code -eq 200) "code=$($r1.Code)"
    Chk '登录页含 CSRF token 脚本' ($r1.Body -like '*GM_CSRF*') ''
    $sc = ($r1.Headers['Set-Cookie'] -join ';')
    Chk 'gm_csrf Cookie HttpOnly' ($sc -match 'gm_csrf=[0-9a-f]{32}.*HttpOnly') ''
    Chk 'gm_csrf Cookie SameSite=Lax' ($sc -match 'SameSite=Lax') ''
    $r2 = Probe "$base/gm/dl.aspx"
    Chk 'GET dl.aspx 200（能读到白名单）' ($r2.Code -eq 200) "code=$($r2.Code)"
    Chk 'dl.aspx 页面含 csrf 隐藏域' ($r2.Body -match 'name="csrf" value="[0-9a-f]{32}"') ''
    Chk 'dl.aspx 无 GET 动作链接' (-not ($r2.Body -match '<a href="\?a=')) ''
    $r5 = Probe "$base/gm/dlzip.aspx"
    Chk '未认证访问 dlzip.aspx 403' ($r5.Code -eq 403) "code=$($r5.Code)"
    $r6 = Probe "$base/gm/RechargeAdmin.aspx"
    Chk 'RechargeAdmin 200（能读到白名单）' ($r6.Code -eq 200) "code=$($r6.Code)"
    Chk 'RechargeAdmin 不再接受 ?k= 登录' (-not ($r6.Body -match 'name=''k''|name="k"')) ''

    # 负向门禁层：默认不跑
    if ($AllowActionProbes) {
        $r3 = Probe "$base/gm/dl.aspx?a=reset&c=ZZTEST"
        Chk 'GET 动作（无 token）被拒 403' ($r3.Code -eq 403) "code=$($r3.Code)"
    } else { Skip 'GET 动作负向探测' '需 -AllowActionProbes 且获授权；本次未执行' }
    if ($AllowPost -and -not $NoPost) {
        $r4 = Probe "$base/gm/dl.aspx" 'POST' @{ a = 'reset'; c = 'ZZTEST' }
        Chk 'POST 动作（无 token）被拒 403' ($r4.Code -eq 403) "code=$($r4.Code)"
    } else { Skip 'POST 动作负向探测' '默认不发 POST；需 -AllowPost 且获授权' }
}
$rows.Add("")
$rows.Add("PASS=$P  FAIL=$F  NOT RUN=$S")
$out = 'D:\G22_CENTER\07_Deploy\G22-373\EVIDENCE\05-verify-output.txt'
$rows -join "`r`n" | Set-Content -LiteralPath $out -Encoding UTF8
$rows -join "`r`n"
if ($F -gt 0) { exit 1 } else { exit 0 }
