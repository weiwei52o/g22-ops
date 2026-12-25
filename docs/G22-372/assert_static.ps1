# G22-372 assert_static.ps1 —— 部署前静态断言（不写生产、不打印任何口令）
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-372'
$Pay  = Join-Path $Root 'payload'
$RB   = Join-Path $Root 'rollback'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$rows = New-Object System.Collections.Generic.List[string]
$P = 0; $F = 0
function A($name, $ok, $detail = '') {
    if ($ok) { $script:P++ } else { $script:F++ }
    $rows.Add(("{0,-56} {1}  {2}" -f $name, $(if($ok){'PASS'}else{'FAIL'}), $detail))
}
$newPass = (Get-Content -LiteralPath (Join-Path $Pay 'secrets\gm.pass') -Raw)
$oldPass = (Select-String -LiteralPath (Join-Path $RB 'gm\default.aspx.BEFORE') -Pattern 'const string GMPASS\s*=\s*"([^"]+)"').Matches[0].Groups[1].Value

$rows.Add("G22-372 静态断言  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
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
foreach ($n in $names) {
    A "$n 口令目录不含 wwwroot" (-not ($T[$n] -match 'GMSECS?[^\r\n]*wwwroot')) ''
    A "$n 走 GmDir() 双路径回退" ($T[$n] -match 'GmDir\(\)') ''
    A "$n 无残留 server\_gmsecret 旧路径" (-not ($T[$n] -match 'server\\\\_gmsecret')) ''
}

# 3. 【G22-372】白名单 fail-closed
foreach ($n in $names) {
    A "$n 白名单为空/读失败一律拒绝" ($T[$n] -match 'if \(allow\.Length == 0\) \{ GmAuthLog\("deny-noallow"[^}]*return false; \}') ''
    A "$n 已删除 fail-open 分支" (-not ($T[$n] -match 'if \(allow\.Length == 0\) return true;')) ''
    A "$n 保留精确/前缀匹配" ($T[$n] -match 'EndsWith\("\*"\)') ''
}

# 4. 【G22-372】审计失败不静默
foreach ($n in $names) {
    A "$n 有 AUTHLOG_ERR 状态位" ($T[$n] -match 'AUTHLOG_ERR') ''
    A "$n 审计二落点 = CodegenDir" ($T[$n] -match 'HttpRuntime\.CodegenDir') ''
    A "$n 双失败走 Trace 上报" ($T[$n] -match 'Trace\.TraceError') ''
    A "$n 主审计写入失败走 catch(ex1) 而非空吞" ($T[$n] -match 'return;\s*\}\s*catch \(Exception ex1\)') ''
}
A 'default.aspx 审计异常横幅' ($T['default.aspx'] -match '审计日志异常：') ''
A 'dl.aspx 审计异常横幅' ($T['dl.aspx'] -match '审计日志异常：') ''
A 'RechargeAdmin 审计异常横幅' ($T['RechargeAdmin.aspx.cs'] -match '审计日志异常：') ''

# 5. CSRF 与动作门禁（370 基线不得回退）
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
A 'RechargeAdmin 四处表单带 csrf（>=4）' ($cc -ge 4) "count=$cc"

# 6. Cookie 强化
A 'default.aspx gm_auth SameSite=Lax' ($T['default.aspx'] -match 'Path = "/gm"; c\.SameSite = System\.Web\.SameSiteMode\.Lax') ''
A 'dl.aspx g22dl SameSite=Lax' ($T['dl.aspx'] -match 'ck\.SameSite = System\.Web\.SameSiteMode\.Lax') ''
A 'gm_csrf HttpOnly + Path=/gm' ($T['dl.aspx'] -match 'n\.Path = "/gm"; n\.HttpOnly = true' -or $T['dl.aspx'] -match 'n\.HttpOnly = true') ''

# 7. 服务端脚本块完整性
foreach ($n in @('default.aspx','dl.aspx','dlzip.aspx')) {
    $k = ([regex]::Matches($T[$n], '</script>')).Count
    A "$n 中 </script> 恰好 1 次" ($k -eq 1) "count=$k"
}

# 8. 【G22-372】渲染块引号配对（编译校验在 compile_check.ps1 里做整块编译，这里只做引号奇偶兜底）
foreach ($n in @('dl.aspx','dlzip.aspx','default.aspx')) {
    $txt = $T[$n]
    $bad = 0
    foreach ($m in [regex]::Matches($txt, '(?s)<%(?!@|--)(.*?)%>')) {
        $q = ([regex]::Matches($m.Groups[1].Value, '"')).Count
        if (($q % 2) -ne 0) { $bad++ }
    }
    A "$n 渲染块引号成对" ($bad -eq 0) "不成对块=$bad"
    A "$n 无 "" 拼接错误残留" (-not ($txt -match '=""')) ''
}

# 9. 【G22-372】脚本自身断言
$ap = [IO.File]::ReadAllText((Join-Path $Root 'apply.ps1'))
$vf = [IO.File]::ReadAllText((Join-Path $Root 'verify.ps1'))
$rbTxt = [IO.File]::ReadAllText((Join-Path $Root 'rollback.ps1'))
A 'apply.ps1 授权对象为 IIS APPPOOL\<池>' ($ap.Contains('IIS APPPOOL\$AppPool')) ''
A 'apply.ps1 授池 READ、保留 IIS_IUSRS 兜底' ($ap.Contains('${PoolId}:(OI)(CI)R') -and $ap.Contains('IIS_IUSRS:(OI)(CI)R')) ''
A 'apply.ps1 预创建 _gm_auth.log' ($ap.Contains('_gm_auth.log')) ''
A 'apply.ps1 审计日志只授池 (M)' ($ap.Contains('${PoolId}:(M)')) ''
A 'apply.ps1 落地前核对应用池身份（exit 6）' ($ap.Contains('Temporary ASP.NET Files\root') -and $ap.Contains('exit 6')) ''
A 'apply.ps1 按 SID 核对 ACE（exit 5）' ($ap.Contains('S-1-5-11') -and $ap.Contains('exit 5')) ''
A 'apply.ps1 拒白名单越界 10.*' ($ap.Contains('(^|,)10\.')) ''
A 'verify.ps1 默认不发 POST' ($vf.Contains('$AllowPost') -and ([regex]::Matches($vf, "'POST'")).Count -eq 1) ''
A 'verify.ps1 POST 仅在 -AllowPost 下执行' ($vf.Contains('if ($AllowPost -and -not $NoPost)')) ''
A 'verify.ps1 动作 GET 默认不发' ($vf.Contains('$AllowActionProbes')) ''
A 'rollback.ps1 拒绝恢复 BEFORE（exit 5）' ($rbTxt.Contains("Mode -eq 'RestoreBefore'") -and $rbTxt.Contains('exit 5')) ''
A 'rollback.ps1 不用 BEFORE 覆盖生产' (-not ($rbTxt -match "\.BEFORE'\)\)\s*-Destination")) ''
A 'rollback.ps1 走停用桩 DISABLED' ($rbTxt.Contains('.DISABLED')) ''
foreach ($s in @('apply.ps1','rollback.ps1')) {
    $c = [IO.File]::ReadAllText((Join-Path $Root $s))
    A "$s 不写 web.config" (-not ($c -match 'Copy-Item[^\r\n]*web\.config')) ''
    A "$s 不写 Launcher*/updates*" (-not ($c -match 'Copy-Item[^\r\n]*(Launcher|updates)')) ''
    A "$s 不启停服务" (-not ($c -match 'iisreset|Restart-Service|Stop-Service|Start-Service')) ''
}

# 10. 【G22-372】停用桩自身
foreach ($n in $names) {
    $s = Join-Path (Join-Path $RB 'disable') ($n + '.DISABLED')
    A "停用桩存在 $n" (Test-Path -LiteralPath $s) ''
    if (Test-Path -LiteralPath $s) {
        $t = [IO.File]::ReadAllText($s)
        A "停用桩 $n 无口令" (-not $t.Contains($oldPass) -and -not $t.Contains($newPass)) ''
        A "停用桩 $n 无认证/凭据/数据库调用" (-not ($t -match 'GmSecret\(|ConnectionStrings\[|Request\["k"\]|SqlConnection')) ''
    }
}

$rows.Add("")
$rows.Add("PASS=$P  FAIL=$F")
New-Item -ItemType Directory -Force -Path (Join-Path $Root 'EVIDENCE') | Out-Null
$rows -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root 'EVIDENCE\static-assertions.txt') -Encoding UTF8
$rows -join "`r`n"
if ($F -gt 0) { exit 1 } else { exit 0 }
