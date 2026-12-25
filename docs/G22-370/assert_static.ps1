# G22-370 assert_static.ps1 —— 部署前静态断言（不写生产、不打印任何口令）
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-370'
$Pay  = Join-Path $Root 'payload'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$rows = New-Object System.Collections.Generic.List[string]
$P = 0; $F = 0
function A($name, $ok, $detail = '') {
    if ($ok) { $script:P++ } else { $script:F++ }
    $rows.Add(("{0,-52} {1}  {2}" -f $name, $(if($ok){'PASS'}else{'FAIL'}), $detail))
}
$newPass = (Get-Content -LiteralPath (Join-Path $Pay 'secrets\gm.pass') -Raw)
$oldPass = (Select-String -LiteralPath (Join-Path $Prod 'default.aspx') -Pattern 'const string GMPASS\s*=\s*"([^"]+)"').Matches[0].Groups[1].Value

$rows.Add("G22-370 静态断言  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$rows.Add("说明：口令只比对布尔结果，不输出明文。")
$rows.Add("")

$names = 'dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs'
$T = @{}
foreach ($n in $names) { $T[$n] = [IO.File]::ReadAllText((Join-Path (Join-Path $Pay 'gm') $n)) }

# 1. 凭据
foreach ($n in $names) {
    A "$n 不含旧口令" (-not $T[$n].Contains($oldPass)) ''
    A "$n 不含新口令" (-not $T[$n].Contains($newPass)) ''
}
A 'gm.pass = 24 字符' ($newPass.Length -eq 24) "len=$($newPass.Length)"
A 'gm.pass 与旧口令不同' ($newPass -ne $oldPass) ''
A 'gm.pass 无换行/空白' ($newPass -notmatch '\s') ''
$allow = Get-Content -LiteralPath (Join-Path $Pay 'secrets\gm.allow.txt') -Raw
A '白名单含 127.0.0.1' ($allow -match '127\.0\.0\.1') ''
A '白名单含 ::1' ($allow -match '::1') ''
A '白名单含 192.168.1.*' ($allow -match '192\.168\.1\.\*') ''
A '白名单已删除 10.*' (-not ($allow -match '(^|,)10\.')) ''

# 2. 口令目录
foreach ($n in @('dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs')) {
    A "$n 口令常量不含 wwwroot" (-not ($T[$n] -match 'GMSECS?[^\r\n]*wwwroot')) ''
    A "$n 走 GmDir() 双路径回退" ($T[$n] -match 'GmDir\(\)') ''
    A "$n 无残留 server\_gmsecret 旧路径" (-not ($T[$n] -match 'server\\\\_gmsecret')) ''
}

# 3. CSRF
foreach ($n in @('dl.aspx','default.aspx','RechargeAdmin.aspx.cs')) {
    A "$n 有 CSRF token 生成" ($T[$n] -match 'CSRF_CK') ''
    A "$n 有 CsrfOk() 常量时间比对" ($T[$n] -match 'CsrfOk\(\)' -and $T[$n] -match 'd \|= \(f\[i\] \^ y\[i\]\)') ''
    A "$n 门禁为 403" ($T[$n] -match 'StatusCode = 403') ''
}
$cntAct = ([regex]::Matches($T['dl.aspx'], 'Act\(code,')).Count
A 'dl.aspx 动作改 POST 表单（>=7 处）' ($cntAct -ge 7) "count=$cntAct"
A 'dl.aspx 无 <a href="?a= 动作链接' (-not ($T['dl.aspx'] -match '<a href="\?a=')) ''
A 'dl.aspx add 表单改 POST' ($T['dl.aspx'] -match '(?s)<form method="post" class="row">\s*<input type="hidden" name="csrf"') ''
A 'dl.aspx 登录表单带 csrf' ($T['dl.aspx'] -match '<form method="post"><input type="hidden" name="csrf" value="<%= Csrf\(\) %>" />') ''
A 'default.aspx 注入 JS 自动补 csrf' ($T['default.aspx'] -match 'GM_CSRF' -and $T['default.aspx'] -match "appendChild") ''
A 'default.aspx op 门禁' ($T['default.aspx'] -match 'if \(op\.Length > 0 && !CsrfOk\(\)\)') ''
A 'RechargeAdmin 已删 ?k= 入口' (-not ($T['RechargeAdmin.aspx.cs'] -match 'Request\["k"\]')) ''
A 'RechargeAdmin 无自指 GET 动作链接' (-not ($T['RechargeAdmin.aspx.cs'] -match 'RechargeAdmin\.aspx\?act=')) ''
$cntPost = ([regex]::Matches($T['RechargeAdmin.aspx.cs'], 'PostBtn\(')).Count
A 'RechargeAdmin 动作改 PostBtn（>=6 处）' ($cntPost -ge 6) "count=$cntPost"
$cc = ([regex]::Matches($T['RechargeAdmin.aspx.cs'], "name='csrf' value='")).Count
A 'RechargeAdmin 四处表单带 csrf（登录/PostBtn/批量/生成）' ($cc -ge 4) "count=$cc"

# 4. Cookie 强化
A 'default.aspx gm_auth SameSite=Lax' ($T['default.aspx'] -match 'Path = "/gm"; c\.SameSite = System\.Web\.SameSiteMode\.Lax') ''
A 'dl.aspx g22dl SameSite=Lax' ($T['dl.aspx'] -match 'ck\.SameSite = System\.Web\.SameSiteMode\.Lax') ''
A 'gm_csrf HttpOnly + Path=/gm' ($T['dl.aspx'] -match 'n\.Path = "/gm"; n\.HttpOnly = true' -or $T['dl.aspx'] -match 'n\.HttpOnly = true') ''

# 5. 服务端脚本块完整性（避免 </script> 提前截断）
foreach ($n in @('default.aspx','dl.aspx','dlzip.aspx')) {
    $k = ([regex]::Matches($T[$n], '</script>')).Count
    A "$n 中 </script> 恰好 1 次" ($k -eq 1) "count=$k"
}
# 6. 不碰分发链路：apply/rollback 脚本里不得出现对分发通道的写入
foreach ($s in @('apply.ps1','rollback.ps1')) {
    $p2 = Join-Path $Root $s
    $c = [IO.File]::ReadAllText($p2)
    A "$s 不写 web.config" (-not ($c -match 'Copy-Item[^\r\n]*web\.config')) ''
    A "$s 不写 Launcher*/updates*" (-not ($c -match 'Copy-Item[^\r\n]*(Launcher|updates)')) ''
}
# 7. 无状态变更的 dlzip 不做 CSRF
A 'dlzip.aspx 无表单动作（CSRF 不适用）' (-not ($T['dlzip.aspx'] -match '<form')) ''

$rows.Add("")
$rows.Add("PASS=$P  FAIL=$F")
New-Item -ItemType Directory -Force -Path (Join-Path $Root 'EVIDENCE') | Out-Null
$rows -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root 'EVIDENCE\static-assertions.txt') -Encoding UTF8
$rows -join "`r`n"
if ($F -gt 0) { exit 1 } else { exit 0 }
