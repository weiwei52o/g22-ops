#Requires -Version 7.0
# G22-370 候选包生成器（不写生产；只读生产/369 候选，产出 370 候选包）
$ErrorActionPreference = 'Stop'
$D    = 'D:\G22_CENTER\07_Deploy\G22-370'
$SRC  = 'D:\G22_CENTER\07_Deploy\G22-369\payload\gm'          # 369 已去口令的候选页（基线）
$PROD = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'    # 生产现状（只读，取旧口令指纹用于比对）
$OUT  = "$D\payload\gm"

function Read-Text([string]$p) {
    $b = [IO.File]::ReadAllBytes($p)
    $bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
    $enc = New-Object Text.UTF8Encoding($false)
    $off = if ($bom) { 3 } else { 0 }
    return [pscustomobject]@{ Text = $enc.GetString($b, $off, $b.Length - $off); Bom = $bom }
}
function Write-Text([string]$p, [string]$text, [bool]$bom) {
    $enc = New-Object Text.UTF8Encoding($bom)
    [IO.File]::WriteAllText($p, $text, $enc)
}
function Rep([string]$text, [string]$old, [string]$new, [string]$tag) {
    $n = ([regex]::Matches($text, [regex]::Escape($old))).Count
    if ($n -ne 1) { throw "替换命中数=$n（应为 1）：$tag" }
    return $text.Replace($old, $new)
}
function RepR([string]$text, [string]$pattern, [string]$new, [string]$tag) {
    $n = ([regex]::Matches($text, $pattern)).Count
    if ($n -ne 1) { throw "正则替换命中数=$n（应为 1）：$tag" }
    return [regex]::Replace($text, $pattern, { param($m) $new })
}

# ---------- 公共代码块 ----------
$GMDIR_ASPX = @'
static readonly string[] GMSECS = new string[] { @"D:\g22\_newshop\server\server_gmsecret", @"D:\g22_newshop\server\server_gmsecret" };
    // 依次找第一个存在的目录；都不存在时返回首选路径（写入失败即 fail-closed，口令读空 => 拒绝登录）
    static string GmDir()
    {
        foreach (string d in GMSECS) { try { if (System.IO.Directory.Exists(d)) return d; } catch (Exception) { } }
        return GMSECS[0];
    }
'@

$GMDIR_CS = @'
private static readonly string[] GmSecDirs = new string[] { @"D:\g22\_newshop\server\server_gmsecret", @"D:\g22_newshop\server\server_gmsecret" };
    private static string GmDir()
    {
        foreach (string d in GmSecDirs) { try { if (System.IO.Directory.Exists(d)) return d; } catch (Exception) { } }
        return GmSecDirs[0];
    }
'@

$CSRF_ASPX = @'
// ===== 20261225 G22-370：CSRF 双提交（页面内 token <-> HttpOnly Cookie，常量时间比对）=====
    const string CSRF_CK = "gm_csrf";
    string Csrf()
    {
        HttpCookie c = Request.Cookies[CSRF_CK];
        if (c != null && c.Value != null && c.Value.Length == 32) return c.Value;
        byte[] b = new byte[16];
        using (RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider()) rng.GetBytes(b);
        StringBuilder sb = new StringBuilder();
        foreach (byte x in b) sb.Append(x.ToString("x2"));
        string t = sb.ToString();
        HttpCookie n = new HttpCookie(CSRF_CK, t);
        n.Path = "/gm"; n.HttpOnly = true; n.SameSite = System.Web.SameSiteMode.Lax;
        Response.Cookies.Add(n);
        return t;
    }
    bool CsrfOk()
    {
        HttpCookie c = Request.Cookies[CSRF_CK];
        if (c == null || c.Value == null) return false;
        string f = Request.Form["csrf"];
        if (f == null || f.Length == 0) f = Request["csrf"];
        if (f == null) f = "";
        string y = c.Value;
        if (f.Length != y.Length) return false;
        int d = 0;
        for (int i = 0; i < f.Length; i++) d |= (f[i] ^ y[i]);
        return d == 0;
    }
'@

$CSRF_CS = @'
// ===== 20261225 G22-370：CSRF 双提交（页面内 token <-> HttpOnly Cookie，常量时间比对）=====
    private const string CSRF_CK = "gm_csrf";
    private string Csrf()
    {
        HttpCookie c = Request.Cookies[CSRF_CK];
        if (c != null && c.Value != null && c.Value.Length == 32) return c.Value;
        byte[] b = new byte[16];
        using (System.Security.Cryptography.RNGCryptoServiceProvider rng = new System.Security.Cryptography.RNGCryptoServiceProvider()) rng.GetBytes(b);
        StringBuilder sb = new StringBuilder();
        foreach (byte x in b) sb.Append(x.ToString("x2"));
        string t = sb.ToString();
        HttpCookie n = new HttpCookie(CSRF_CK, t);
        n.Path = "/gm"; n.HttpOnly = true; n.SameSite = System.Web.SameSiteMode.Lax;
        Response.Cookies.Add(n);
        return t;
    }
    private bool CsrfOk()
    {
        HttpCookie c = Request.Cookies[CSRF_CK];
        if (c == null || c.Value == null) return false;
        string f = Request.Form["csrf"];
        if (f == null || f.Length == 0) f = Request["csrf"];
        if (f == null) f = "";
        string y = c.Value;
        if (f.Length != y.Length) return false;
        int d = 0;
        for (int i = 0; i < f.Length; i++) d |= (f[i] ^ y[i]);
        return d == 0;
    }
'@

$ACT_DL = @'
// ===== 20261225 G22-370：动作用 POST 表单提交（GET 不再能改数据），带 CSRF token =====
    string Act(string code, string act, string label, string confirmText, string color)
    {
        string col = (color == null || color.Length == 0) ? "#8fc4ff" : color;
        string onclick = (confirmText == null || confirmText.Length == 0) ? "" : " onclick=\"return confirm('" + confirmText + "')\"";
        return "<form method=\"post\" style=\"display:inline;margin:0\">"
             + "<input type=\"hidden\" name=\"csrf\" value=\"" + Csrf() + "\" />"
             + "<input type=\"hidden\" name=\"a\" value=\"" + act + "\" />"
             + "<input type=\"hidden\" name=\"c\" value=\"" + E(code) + "\" />"
             + "<button type=\"submit\" style=\"background:none;border:0;padding:0;margin-right:10px;cursor:pointer;font:inherit;color:" + col + "\"" + onclick + ">" + label + "</button></form>";
    }
'@

$ACT_RC = @'
// ===== 20261225 G22-370：动作改 POST 表单（GET 不再能改数据），带 CSRF token =====
    private string PostBtn(string act, string pname, string pval, string label, bool red)
    {
        string extra = (pname == null || pname.Length == 0) ? "" :
            "<input type='hidden' name='" + pname + "' value='" + HttpUtility.HtmlEncode(pval) + "' />";
        return "<form method='post' action='RechargeAdmin.aspx' style='display:inline'>" +
               "<input type='hidden' name='csrf' value='" + Csrf() + "' />" +
               "<input type='hidden' name='act' value='" + act + "' />" + extra +
               "<button class='btn" + (red ? " red" : "") + "' type='submit'>" + label + "</button></form>";
    }
'@

# ---------- 1. dl.aspx ----------
$f = 'dl.aspx'; $r = Read-Text "$SRC\$f"; $t = $r.Text
$t = Rep $t 'const string GMSEC = @"D:\g22\_newshop\server\_gmsecret";' $GMDIR_ASPX "$f-secdir"
$t = Rep $t 'System.IO.Path.Combine(GMSEC, file)' 'System.IO.Path.Combine(GmDir(), file)' "$f-secfile"
$t = Rep $t 'System.IO.Path.Combine(GMSEC, "_gm_auth.log")' 'System.IO.Path.Combine(GmDir(), "_gm_auth.log")' "$f-authlog"
$t = Rep $t '    string NewCode()' ($CSRF_ASPX + "`r`n" + $ACT_DL + "    string NewCode()") "$f-csrf-block"
$t = Rep $t '    string a = Request["a"] ?? "";' ('    string a = Request["a"] ?? "";' + "`r`n" + @'
    // G22-370：任何动作都必须 POST + CSRF token（旧 GET 链接一律失效）
    if (a.Length > 0 && !CsrfOk())
    {
        GmAuthLog("deny-csrf", "dl");
        Response.StatusCode = 403;
        Response.Write("CSRF 校验失败：请刷新页面后重试");
        Response.End();
        return;
    }
'@) "$f-gate"
$t = Rep $t '            ck.HttpOnly = true;' ('            ck.HttpOnly = true;' + "`r`n" + '            ck.SameSite = System.Web.SameSiteMode.Lax;') "$f-samesite"
$t = Rep $t '<form method="post"><div class="row"><input type="password" name="pw" placeholder="管理密码" /><button type="submit">进入</button></div></form>' '<form method="post"><input type="hidden" name="csrf" value="<%= Csrf() %>" /><div class="row"><input type="password" name="pw" placeholder="管理密码" /><button type="submit">进入</button></div></form>' "$f-login-form"
$t = Rep $t @'
<form method="get" class="row">
     <input type="hidden" name="a" value="add" />
'@ @'
<form method="post" class="row">
     <input type="hidden" name="csrf" value="<%= Csrf() %>" />
     <input type="hidden" name="a" value="add" />
'@ "$f-add-form"
# 表格动作：GET 链接 -> POST 表单
$t = Rep $t '<a href="?a=<%= dch ? "devoff" : "devon" %>&c=<%= E(code) %>" class="<%= dch ? "wait" : "" %>" style="margin:0"><%= dch ? "内测" : "正式" %></a>' '<%= Act(code, dch ? "devoff" : "devon", dch ? "内测" : "正式", "", dch ? "#f0b465" : "#8fc4ff") %>' "$f-link-dev"
$t = Rep $t '<% if (!en) { %><a href="?a=approve&c=<%= E(code) %>" style="color:#5ad18a;font-weight:700">放行</a><% } %>' '<% if (!en) { %><%= Act(code, "approve", "放行", "", "#5ad18a") %><% } %>' "$f-link-approve"
$t = Rep $t '<a href="?a=toggle&c=<%= E(code) %>"><%= en ? "锁定" : "解锁" %></a>' '<%= Act(code, "toggle", en ? "锁定" : "解锁", "", "") %>' "$f-link-toggle"
$t = Rep $t '<a href="?a=unfp&c=<%= E(code) %>" onclick="return confirm(''确认给他换机/重装？解绑后下一台用这个码的电脑会自动占住。'')">解绑机器</a>' '<%= Act(code, "unfp", "解绑机器", "确认给他换机/重装？解绑后下一台用这个码的电脑会自动占住。", "") %>' "$f-link-unfp"
$t = Rep $t '<a href="?a=unbind&c=<%= E(code) %>">解绑IP</a>' '<%= Act(code, "unbind", "解绑IP", "", "") %>' "$f-link-unbind"
$t = Rep $t '<a href="?a=reset&c=<%= E(code) %>">清零</a>' '<%= Act(code, "reset", "清零", "", "") %>' "$f-link-reset"
$t = Rep $t '<a href="?a=del&c=<%= E(code) %>" onclick="return confirm(''删除后他立刻下不了，确定？'')">删除</a>' '<%= Act(code, "del", "删除", "删除后他立刻下不了，确定？", "") %>' "$f-link-del"
# 发版命令提示改为带 csrf
$t = Rep $t "<code>Invoke-WebRequest http://127.0.0.1:18085/gm/dl.aspx -Method POST -Body @{a='publish'} -WebSession `$s</code>" "<code>`$t=`$s.Cookies.GetCookies('http://127.0.0.1:18085')['gm_csrf'].Value<br/>Invoke-WebRequest http://127.0.0.1:18085/gm/dl.aspx -Method POST -Body @{a='publish';csrf=`$t} -WebSession `$s</code>" "$f-publish-hint"
Write-Text "$OUT\$f" $t $r.Bom
"OK $f  $($r.Text.Length) -> $($t.Length)"

# ---------- 2. dlzip.aspx（只下载，无状态变更：仅换密钥目录）----------
$f = 'dlzip.aspx'; $r = Read-Text "$SRC\$f"; $t = $r.Text
$t = Rep $t 'const string GMSEC = @"D:\g22\_newshop\server\_gmsecret";' $GMDIR_ASPX "$f-secdir"
$t = Rep $t 'System.IO.Path.Combine(GMSEC, file)' 'System.IO.Path.Combine(GmDir(), file)' "$f-secfile"
$t = Rep $t 'System.IO.Path.Combine(GMSEC, "_gm_auth.log")' 'System.IO.Path.Combine(GmDir(), "_gm_auth.log")' "$f-authlog"
Write-Text "$OUT\$f" $t $r.Bom
"OK $f  $($r.Text.Length) -> $($t.Length)"

# ---------- 3. default.aspx ----------
$f = 'default.aspx'; $r = Read-Text "$SRC\$f"; $t = $r.Text
$t = Rep $t 'const string GMSEC = @"D:\g22\_newshop\server\_gmsecret";' $GMDIR_ASPX "$f-secdir"
$t = Rep $t 'System.IO.Path.Combine(GMSEC, file)' 'System.IO.Path.Combine(GmDir(), file)' "$f-secfile"
$t = Rep $t 'System.IO.Path.Combine(GMSEC, "_gm_auth.log")' 'System.IO.Path.Combine(GmDir(), "_gm_auth.log")' "$f-authlog"
$t = Rep $t '    string Head()' ($CSRF_ASPX + "`r`n    string Head()") "$f-csrf-block"
$t = Rep $t '        string op = F("op");' ('        string op = F("op");' + "`r`n" + @'
        // G22-370：POST 动作必须带 CSRF token（页面脚本自动填充），否则拒绝
        if (op.Length > 0 && !CsrfOk())
        {
            Response.StatusCode = 403;
            Response.Write("CSRF 校验失败：请刷新页面后重试");
            return;
        }
'@) "$f-gate"
$t = Rep $t 'c.Expires = DateTime.Now.AddHours(12); c.HttpOnly = true; c.Path = "/gm";' 'c.Expires = DateTime.Now.AddHours(12); c.HttpOnly = true; c.Path = "/gm"; c.SameSite = System.Web.SameSiteMode.Lax;' "$f-samesite"
$t = Rep $t 'return "<!DOCTYPE html><html><head><meta charset=''utf-8''/><meta name=''viewport''' 'return "<!DOCTYPE html><html><head><meta charset=''utf-8''/><script>var GM_CSRF=''" + Csrf() + "'';(function(){document.addEventListener(''submit'',function(e){var f=e.target;if(!f||f.tagName!==''FORM'')return;var m=(f.getAttribute(''method'')||''get'').toLowerCase();if(m!==''post'')return;if(!f.querySelector(''input[name=csrf]'')){var i=document.createElement(''input'');i.type=''hidden'';i.name=''csrf'';i.value=GM_CSRF;f.appendChild(i);}},true);})();" + "</scr" + "ipt>" + "<meta name=''viewport''' "$f-js"
$t = Rep $t '服务器 _gmsecret\\gm.pass' '服务器 server_gmsecret\\gm.pass' "$f-footer"
Write-Text "$OUT\$f" $t $r.Bom
"OK $f  $($r.Text.Length) -> $($t.Length)"

# ---------- 4. RechargeAdmin.aspx.cs ----------
$f = 'RechargeAdmin.aspx.cs'; $r = Read-Text "$SRC\$f"; $t = $r.Text
$t = Rep $t 'private const string GmSecDir = @"D:\g22\_newshop\server\_gmsecret";' $GMDIR_CS "$f-secdir"
$t = Rep $t 'System.IO.Path.Combine(GmSecDir, file)' 'System.IO.Path.Combine(GmDir(), file)' "$f-secfile"
$t = Rep $t 'System.IO.Path.Combine(GmSecDir, "_gm_auth.log")' 'System.IO.Path.Combine(GmDir(), "_gm_auth.log")' "$f-authlog"
# 删除 ?k= 本机一键进入
$t = Rep $t @'
        // 本机一键进入：http://127.0.0.1:18085/gm/RechargeAdmin.aspx?k=口令 （仅本机请求生效，外网仍需输口令）
        if (!Logged && Request.IsLocal && (Request["k"] ?? "") == AdminPw) { Session["RC_ADMIN"] = "1"; }
'@ @'
        // 20261225 G22-370：原先的「本机 query 带口令一键进入」入口已整段移除（口令进 URL 会被 IIS 日志、浏览器历史、Referer 记录），一律走表单登录
'@ "$f-remove-k"
$t = Rep $t '    private void Msg(string kind, string text)' ($CSRF_CS + "`r`n" + $ACT_RC + "`r`n    private void Msg(string kind, string text)") "$f-csrf-block"
$t = Rep $t '        string act = (Request["act"] ?? "").Trim();' ('        string act = (Request["act"] ?? "").Trim();' + "`r`n" + '        // G22-370：任何动作都必须带 CSRF token，否则拒绝（GET 链接不再能改数据）' + "`r`n" + '        if (act.Length > 0 && !CsrfOk()) { Response.StatusCode = 403; Response.Write("CSRF 校验失败：请刷新页面后重试"); return; }') "$f-gate"
$t = Rep $t '"<input type=''hidden'' name=''act'' value=''login'' />" +' '"<input type=''hidden'' name=''csrf'' value=''" + Csrf() + "'' />" + "<input type=''hidden'' name=''act'' value=''login'' />" +' "$f-login-csrf"
$t = RepR $t '\.Append\("</td><td><a class=''btn'' href=''RechargeAdmin\.aspx\?act=confirm&id="\)\.Append\(id\)\s*\.Append\("''>确认到账</a><a class=''btn red'' href=''RechargeAdmin\.aspx\?act=reject&id="\)\.Append\(id\)\s*\.Append\("''>驳回</a></td></tr>"\);' '.Append("</td><td>").Append(PostBtn("confirm", "id", id.ToString(), "确认到账", false)).Append(PostBtn("reject", "id", id.ToString(), "驳回", true)).Append("</td></tr>");' "$f-confirm-links"
$t = RepR $t '\.Append\("</td><td><a class=''btn red'' href=''RechargeAdmin\.aspx\?act=void&cardid="\)\.Append\(r\.GetInt32\(0\)\)\s*\.Append\("''>作废</a></td></tr>"\);' '.Append("</td><td>").Append(PostBtn("void", "cardid", r.GetInt32(0).ToString(), "作废", true)).Append("</td></tr>");' "$f-void-link"
$t = RepR $t '"<div style=''margin-top:12px''><a class=''btn'' href=''RechargeAdmin\.aspx\?act=csv''>导出全部未使用卡密 CSV</a></div></div>"\);' '"<div style=''margin-top:12px''>").Append(PostBtn("csv", "", "", "导出全部未使用卡密 CSV", false)).Append("</div></div>");' "$f-csv-link"
$t = RepR $t '"<div class=''card''><a class=''btn'' href=''RechargeAdmin\.aspx\?act=logout''>退出口令</a> "\);' '"<div class=''card''>").Append(PostBtn("logout", "", "", "退出口令", false)).Append(" ");' "$f-logout-link"
$t = Rep $t 'sb.Append("<input type=''hidden'' name=''act'' value=''batch'' />");' 'sb.Append("<input type=''hidden'' name=''csrf'' value=''" + Csrf() + "'' />"); sb.Append("<input type=''hidden'' name=''act'' value=''batch'' />");' "$f-batch-csrf"
$t = Rep $t 'sb.Append("<input type=''hidden'' name=''act'' value=''gen'' />");' 'sb.Append("<input type=''hidden'' name=''csrf'' value=''" + Csrf() + "'' />"); sb.Append("<input type=''hidden'' name=''act'' value=''gen'' />");' "$f-gen-csrf"
Write-Text "$OUT\$f" $t $r.Bom
"OK $f  $($r.Text.Length) -> $($t.Length)"

# ---------- 5. 新口令 + 白名单 ----------
$old = (Select-String -LiteralPath "$PROD\default.aspx" -Pattern 'const string GMPASS\s*=\s*"([^"]+)"').Matches[0].Groups[1].Value
$passPath = "$D\payload\secrets\gm.pass"
if ((Test-Path -LiteralPath $passPath) -and ((Get-Content -LiteralPath $passPath -Raw).Trim().Length -eq 24)) {
    $pw = (Get-Content -LiteralPath $passPath -Raw).Trim()
    if ($pw -eq $old) { throw '已存在的 gm.pass 与旧口令相同，必须重新生成' }
    "沿用已生成的新口令（长度 24，与旧口令不同=True）"
} else {
    $alpha = 'ABCDEFGHJKMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789'
    $bytes = New-Object byte[] 24
    [System.Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
    $pw = -join ($bytes | ForEach-Object { $alpha[$_ % $alpha.Length] })
    if ($pw -eq $old -or $pw.Length -ne 24) { throw '新口令生成异常' }
    [IO.File]::WriteAllText($passPath, $pw, (New-Object Text.UTF8Encoding($false)))
    "新口令已生成（长度 24，与旧口令不同=$($pw -ne $old)），只写入 payload\secrets\gm.pass"
}

$allow = @'
# G22 /gm 访问白名单（逗号分隔；支持 1.2.3.* 前缀通配；空/不存在=不限制）
# 20261225 G22-370：仅本机 + 局域网；不开放公网 GM 入口（要开需单独授权并追加出口 IP）
127.0.0.1,::1,192.168.1.*
'@
[IO.File]::WriteAllText("$D\payload\secrets\gm.allow.txt", $allow.TrimStart("`r","`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
"白名单已写入（127.0.0.1,::1,192.168.1.*）"

# ---------- 6. 自检 ----------
$bad = @()
foreach ($n in 'dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs') {
    $c = [IO.File]::ReadAllText("$OUT\$n")
    if ($c.Contains($old)) { $bad += "$n 仍含旧口令" }
    if ($c.Contains($pw))  { $bad += "$n 泄漏新口令" }
}
$rc = [IO.File]::ReadAllText("$OUT\RechargeAdmin.aspx.cs")
if ($rc.Contains('Request["k"]') -or $rc.Contains('?k=')) { $bad += 'RechargeAdmin 仍有 ?k= 入口' }
foreach ($n in 'dl.aspx','default.aspx','RechargeAdmin.aspx.cs') {
    $c = [IO.File]::ReadAllText("$OUT\$n")
    if (-not $c.Contains('CsrfOk()')) { $bad += "$n 缺 CSRF 校验" }
    if (-not $c.Contains('CSRF_CK'))  { $bad += "$n 缺 CSRF token" }
}
$dl = [IO.File]::ReadAllText("$OUT\dl.aspx")
if ($dl -match '<a href="\?a=') { $bad += 'dl.aspx 仍有 GET 动作链接' }
foreach ($n in 'default.aspx','dl.aspx','dlzip.aspx') {
    $c = [IO.File]::ReadAllText("$OUT\$n")
    $k = ([regex]::Matches($c, '</script>')).Count
    if ($k -ne 1) { $bad += "$n 中 </script> 出现 $k 次（应恰好 1 次，否则服务端代码块被提前截断）" }
}
if ($bad.Count -gt 0) { throw ('自检失败：' + ($bad -join '；')) }
"自检 PASS：4 件无旧口令/无新口令泄漏；RechargeAdmin 无 ?k= 入口；三页含 CSRF；dl.aspx 无 GET 动作链接"
