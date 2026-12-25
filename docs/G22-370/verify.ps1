# G22-370 verify.ps1 —— 部署后验收（只读探测，不写任何文件到生产）
# 用法：pwsh -NoProfile -File verify.ps1
# 结论：任一项 FAIL 都要如实登记，不得挑着报
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-370'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$Pay  = Join-Path $Root 'payload'
$SecCandidates = @('D:\g22\_newshop\server\server_gmsecret', 'D:\g22_newshop\server\server_gmsecret')
$Sec = ($SecCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1)
$files = @('dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs')
$rows = New-Object System.Collections.Generic.List[string]
$P = 0; $F = 0
function Chk($name, $ok, $detail) {
    if ($ok) { $script:P++ } else { $script:F++ }
    $rows.Add(("{0,-46} {1}  {2}" -f $name, $(if($ok){'PASS'}else{'FAIL'}), $detail))
}
$rows.Add("G22-370 verify.ps1  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$rows.Add("")

# ---- 1. 文件级 ----
foreach ($f in $files) {
    $pp = Join-Path (Join-Path $Pay 'gm') $f
    $pf = Join-Path $Prod $f
    if (-not (Test-Path -LiteralPath $pf)) { Chk "生产存在 $f" $false '未找到'; continue }
    $h1 = (Get-FileHash -LiteralPath $pp -Algorithm SHA256).Hash
    $h2 = (Get-FileHash -LiteralPath $pf -Algorithm SHA256).Hash
    Chk "$f 与候选包一致" ($h1 -eq $h2) $h2.Substring(0,16)
}
# ---- 2. 凭据 ----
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
    else { Chk '白名单 = 127.0.0.1,::1,192.168.1.*' ((Get-Content -LiteralPath $ap -Raw) -match '127\.0\.0\.1,::1,192\.168\.1\.\*') 'ok' }
    $rows.Add("  icacls: " + ((& icacls $Sec 2>&1 | Out-String).Trim() -replace "`r`n", ' | '))
}
# ---- 3. HTTP 行为 ----
$base = 'http://127.0.0.1:18085'
function Probe($url, $method = 'GET', $body = $null, $sess = $null) {
    try {
        $a = @{ Uri = $url; Method = $method; UseBasicParsing = $true; TimeoutSec = 15 }
        if ($body) { $a.Body = $body }
        if ($sess) { $a.WebSession = $sess }
        $r = Invoke-WebRequest @a
        return @{ Code = [int]$r.StatusCode; Body = $r.Content; Headers = $r.Headers }
    } catch {
        $resp = $_.Exception.Response
        if ($resp) { return @{ Code = [int]$resp.StatusCode; Body = ''; Headers = @{} } }
        return @{ Code = -1; Body = $_.Exception.Message; Headers = @{} }
    }
}
$r1 = Probe "$base/gm/default.aspx"
Chk 'GET default.aspx 200' ($r1.Code -eq 200) "code=$($r1.Code)"
Chk '登录页含 CSRF token 脚本' ($r1.Body -like '*GM_CSRF*') ''
$sc = ($r1.Headers['Set-Cookie'] -join ';')
Chk 'gm_csrf Cookie HttpOnly' ($sc -match 'gm_csrf=[0-9a-f]{32}.*HttpOnly') ''
Chk 'gm_csrf Cookie SameSite=Lax' ($sc -match 'SameSite=Lax') ''

$s = New-Object Microsoft.PowerShell.Commands.WebRequestSession
$r2 = Probe "$base/gm/dl.aspx" 'GET' $null $s
Chk 'GET dl.aspx 200' ($r2.Code -eq 200) "code=$($r2.Code)"
Chk 'dl.aspx 页面含 csrf 隐藏域' ($r2.Body -match 'name="csrf" value="[0-9a-f]{32}"') ''
Chk 'dl.aspx 无 GET 动作链接' (-not ($r2.Body -match '<a href="\?a=')) ''
$r3 = Probe "$base/gm/dl.aspx?a=reset&c=ZZTEST" 'GET' $null $s
Chk 'GET 动作（无 token）被拒 403' ($r3.Code -eq 403) "code=$($r3.Code)"
$r4 = Probe "$base/gm/dl.aspx" 'POST' @{ a = 'reset'; c = 'ZZTEST' } $s
Chk 'POST 动作（无 token）被拒 403' ($r4.Code -eq 403) "code=$($r4.Code)"
$r5 = Probe "$base/gm/dlzip.aspx"
Chk '未认证访问 dlzip.aspx 403' ($r5.Code -eq 403) "code=$($r5.Code)"
$r6 = Probe "$base/gm/RechargeAdmin.aspx"
Chk 'RechargeAdmin 200' ($r6.Code -eq 200) "code=$($r6.Code)"
Chk 'RechargeAdmin 不再接受 ?k= 登录' (-not ($r6.Body -match 'name=''k''|name="k"')) ''
$r7 = Probe "$base/gm/RechargeAdmin.aspx?k=anything" 'GET'
Chk 'GET RechargeAdmin?k=… 不产生登录态' ($r7.Body -notmatch '退出|批量对账') "code=$($r7.Code)"

$rows.Add("")
$rows.Add("PASS=$P  FAIL=$F")
$out = Join-Path $Root 'EVIDENCE\verify.txt'
$rows -join "`r`n" | Set-Content -LiteralPath $out -Encoding UTF8
$rows -join "`r`n"
if ($F -gt 0) { exit 1 } else { exit 0 }
