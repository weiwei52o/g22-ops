# G22-379 候选包构建 build_379.ps1
# 只读生产文件 -> 生成 payload 候选件（不写生产）：三个 GM 入口统一接入 _gm_fail 失败锁定
$ErrorActionPreference = 'Stop'
$Out  = '<DEPLOY-ROOT>\G22-379'
$Prod = '<SERVER-ROOT>\wwwroot\web\gm'
$Work = Join-Path $Out 'work'
$Pay  = Join-Path $Out 'payload\gm'
$EvDir= Join-Path $Out 'EVIDENCE'
foreach ($d in @($Work,$Pay,$EvDir)) { if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null } }

$rows = New-Object System.Collections.Generic.List[string]
$fail = 0
function Chk($ok,$msg){ $script:rows.Add(('  ' + $(if($ok){'PASS'}else{'FAIL'}) + '  ' + $msg)); if(-not $ok){ $script:fail++ } }

$BASE = @{
  'default.aspx' = '7895EE5C（前 8 位；完整值仅本地保留）'
  'dl.aspx'      = '4F7A2D3D（前 8 位；完整值仅本地保留）'   # 占位，下面实测覆盖
  'dlzip.aspx'   = '589DB609AEC79D4D'
}
function Read-Text([string]$path) {
  $b = [IO.File]::ReadAllBytes($path)
  $bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
  $off = if ($bom) { 3 } else { 0 }
  $txt = [Text.Encoding]::UTF8.GetString($b, $off, $b.Length - $off)
  [pscustomobject]@{ Text=$txt; Bom=$bom; Bytes=$b.Length; Hash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }
}
function Write-Text([string]$path, [string]$text, [bool]$bom) {
  $enc = New-Object Text.UTF8Encoding($bom)
  [IO.File]::WriteAllText($path, $text, $enc)
}
function Rep([string]$text, [string]$old, [string]$new, [string]$what) {
  $n = ([regex]::Matches($text, [regex]::Escape($old))).Count
  Chk ($n -eq 1) "锚点命中 1 次：$what（实际 $n）"
  if ($n -ne 1) { return $text }
  return $text.Replace($old, $new)
}
function Ins([string]$text, [string]$anchor, [string]$block, [string]$what) {
  $n = ([regex]::Matches($text, [regex]::Escape($anchor))).Count
  Chk ($n -eq 1) "插入锚点命中 1 次：$what（实际 $n）"
  if ($n -ne 1) { return $text }
  return $text.Replace($anchor, $block + $anchor)
}

$guard = [IO.File]::ReadAllText((Join-Path $Out 'src\guard_block.txt'), [Text.Encoding]::UTF8).Replace("`r`n","`n")
if (-not $guard.EndsWith("`n")) { $guard = $guard + "`n" }
Chk ($guard -match 'GMFAIL_THRESHOLD') '锁定核心块已载入'
Chk ($guard -notmatch "`r") '锁定核心块为纯 LF'

# ---------- 1. default.aspx ----------
$f = 'default.aspx'
$src = Join-Path $Prod $f
$o = Read-Text $src
Chk ($o.Hash -eq $BASE[$f]) "生产 $f 当前哈希=379 基线（实际 $($o.Hash.Substring(0,16))…）"
Copy-Item -LiteralPath $src -Destination (Join-Path $Work "$f.ORIG") -Force
$t = $o.Text
$t = Ins $t "    // ================= 主入口 =================" $guard 'default：插入锁定核心'
$oldLock = @'
            string ip = Convert.ToString(Request.UserHostAddress);
            bool locked = false; string lockMsg = "";
            lock (LOGIN_LOCK)
            {
                string st;
                if (LOGIN_FAIL.TryGetValue(ip, out st))
                {
                    string[] pp = st.Split('|');
                    long tk = 0;
                    if (pp.Length > 1) long.TryParse(pp[1], out tk);
                    if (tk > DateTime.Now.Ticks) { locked = true; lockMsg = new DateTime(tk).ToString("HH:mm:ss"); }
                }
            }
            if (locked) { GmAuthLog("login-locked", "default"); Response.Write(LoginHtml("密码连错太多次，已锁定到 " + lockMsg + "，稍后再试")); return; }   // 20261225 G22-378：锁定命中留审计
'@ -replace "`r`n","`n"
$newLock = @'
            string ip = GmIpNorm(Convert.ToString(Request.UserHostAddress));
            int lockRemain = 0; string lockWhy = "";
            if (GmFailLocked(ip, out lockRemain, out lockWhy))   // 20261225 G22-379：锁定状态改为落盘读取（应用池回收/站点重启后仍生效）
            {
                GmAuthLog("login-locked:" + lockWhy + ":" + (lockRemain / 60 + 1) + "min", "default");
                Response.Write(LoginHtml(lockWhy.StartsWith("fail-corrupt") ? "登录状态文件异常，已按安全策略临时拒绝（请用本机 <LOOPBACK> 进入并清理 _gm_fail）" : ("密码连错太多次，已锁定，约 " + (lockRemain / 60 + 1) + " 分钟后再试")));
                return;
            }
'@ -replace "`r`n","`n"
$t = Rep $t $oldLock $newLock 'default：锁定判断改落盘'
$t = Rep $t "                lock (LOGIN_LOCK) { LOGIN_FAIL.Remove(ip); }`n" "                GmFailClear(ip);   // 20261225 G22-379：登录成功清零计数与锁定`n" 'default：成功清零'
$oldBad = @'
            lock (LOGIN_LOCK)
            {
                string st; int cnt = 0;
                if (LOGIN_FAIL.TryGetValue(ip, out st)) { string[] pp = st.Split('|'); int.TryParse(pp[0], out cnt); }
                cnt++;
                long tk = 0;
                if (cnt >= 5) { tk = DateTime.Now.AddMinutes(5).Ticks; cnt = 0; }
                LOGIN_FAIL[ip] = cnt + "|" + tk;
            }
            GmAuthLog("login-bad", "default");   // 20261225 G22-378：登录失败留审计（原因分类=口令不符）
            Response.Write(LoginHtml("密码不对（同一 IP 连错 5 次锁 5 分钟）")); return;
'@ -replace "`r`n","`n"
$newBad = @'
            int lockSec = 0; string perr = "";
            GmFailRegister(ip, out lockSec, out perr);   // 20261225 G22-379：失败计数落盘（5 次触发，5/10/20/30 分钟指数退避）
            GmAuthLog("login-bad" + (lockSec > 0 ? ":locked" + (lockSec / 60) + "min" : "") + (perr.Length > 0 ? ":" + perr : ""), "default");
            Response.Write(LoginHtml(lockSec > 0 ? ("密码不对，本 IP 已锁定 " + (lockSec / 60) + " 分钟") : ("密码不对（同一 IP 连错 " + GMFAIL_THRESHOLD + " 次开始锁定）"))); return;
'@ -replace "`r`n","`n"
$t = Rep $t $oldBad $newBad 'default：失败计数改落盘'
Write-Text (Join-Path $Pay $f) $t $o.Bom

# ---------- 2. dl.aspx ----------
$f = 'dl.aspx'
$src = Join-Path $Prod $f
$o = Read-Text $src
$BASE[$f] = $o.Hash
Copy-Item -LiteralPath $src -Destination (Join-Path $Work "$f.ORIG") -Force
$t = $o.Text
$t = Ins $t "// ===== 20261225 G22-370：动作用 POST 表单提交（GET 不再能改数据），带 CSRF token =====" $guard 'dl：插入锁定核心'
$oldA = @'
    if (Request.Form["pw"] != null)
    {
        if (GMPASS.Length > 0 && Same(Request.Form["pw"], GMPASS))
        {
'@ -replace "`r`n","`n"
$newA = @'
    if (Request.Form["pw"] != null)
    {
        string dlip = GmIpNorm(Convert.ToString(Request.UserHostAddress));
        int dlRemain = 0; string dlWhy = "";
        if (GmFailLocked(dlip, out dlRemain, out dlWhy))   // 20261225 G22-379：与 default 同源锁定
        {
            GmAuthLog("login-locked:" + dlWhy, "dl");
            Response.StatusCode = 403;
            Response.Write(dlWhy.StartsWith("fail-corrupt") ? "登录状态文件异常，已临时拒绝（请用本机 <LOOPBACK> 进入并清理 _gm_fail）" : ("已锁定，约 " + (dlRemain / 60 + 1) + " 分钟后再试"));
            return;
        }
        if (GMPASS.Length > 0 && Same(Request.Form["pw"], GMPASS))
        {
'@ -replace "`r`n","`n"
$t = Rep $t $oldA $newA 'dl：入口加锁定检查'
$t = Rep $t "            Response.Cookies.Add(ck);`n            GmAuthLog(`"login-ok`", `"dl`");`n" "            Response.Cookies.Add(ck);`n            GmFailClear(dlip);   // 20261225 G22-379：成功清零`n            GmAuthLog(`"login-ok`", `"dl`");`n" 'dl：成功清零'
$t = Rep $t "        GmAuthLog(`"login-fail`", `"dl`");`n" "        int dlLock = 0; string dlErr = `"`";`n        GmFailRegister(dlip, out dlLock, out dlErr);   // 20261225 G22-379：失败计数落盘`n        GmAuthLog(`"login-fail`" + (dlLock > 0 ? `":locked`" + (dlLock / 60) + `"min`" : `"`") + (dlErr.Length > 0 ? `":`" + dlErr : `"`"), `"dl`");`n" 'dl：失败计数'
Write-Text (Join-Path $Pay $f) $t $o.Bom

# ---------- 3. dlzip.aspx ----------
$f = 'dlzip.aspx'
$src = Join-Path $Prod $f
$o = Read-Text $src
$BASE[$f] = $o.Hash
Copy-Item -LiteralPath $src -Destination (Join-Path $Work "$f.ORIG") -Force
$t = $o.Text
$t = Ins $t "    static uint[] crcTable;" $guard 'dlzip：插入锁定核心'
$oldZ = @'
    if (!IpAllowed()) { GmAuthLog("deny-ip", "dlzip"); Response.StatusCode = 404; Response.Write("Not Found"); return; }
    if (!Authed()) { GmAuthLog("no-cookie", "dlzip"); Response.StatusCode = 403; Response.Write("no auth"); return; }
'@ -replace "`r`n","`n"
$newZ = @'
    if (!IpAllowed()) { GmAuthLog("deny-ip", "dlzip"); Response.StatusCode = 404; Response.Write("Not Found"); return; }
    string zipip = GmIpNorm(Convert.ToString(Request.UserHostAddress));
    int zipRemain = 0; string zipWhy = "";
    if (GmFailLocked(zipip, out zipRemain, out zipWhy))   // 20261225 G22-379：与 default/dl 同源锁定
    {
        GmAuthLog("login-locked:" + zipWhy, "dlzip");
        Response.StatusCode = 403; Response.Write(zipWhy.StartsWith("fail-corrupt") ? "state-file-bad" : "locked"); return;
    }
    if (!Authed())
    {
        HttpCookie zc = Request.Cookies[COOKIE];
        if (zc != null && zc.Value != null && zc.Value.Length > 0)
        {
            int zLock = 0; string zErr = "";
            GmFailRegister(zipip, out zLock, out zErr);   // 20261225 G22-379：带了错 Cookie 才算无效凭据尝试；无 Cookie 属未登录，不计数
            GmAuthLog("bad-cookie" + (zLock > 0 ? ":locked" : "") + (zErr.Length > 0 ? ":" + zErr : ""), "dlzip");
        }
        else GmAuthLog("no-cookie", "dlzip");
        Response.StatusCode = 403; Response.Write("no auth"); return;
    }
    GmFailClear(zipip);   // 20261225 G22-379：有效 Cookie 通过即清零
'@ -replace "`r`n","`n"
$t = Rep $t $oldZ $newZ 'dlzip：入口加锁定 + 计数'
Write-Text (Join-Path $Pay $f) $t $o.Bom

# ---------- 4. 结构断言 ----------
foreach ($f in @('default.aspx','dl.aspx','dlzip.aspx')) {
  $c = Read-Text (Join-Path $Pay $f)
  $o = Read-Text (Join-Path $Work "$f.ORIG")
  Chk ($c.Bom -eq $o.Bom) "$f BOM 状态与原件一致（原件 BOM=$($o.Bom)）"
  Chk (([regex]::Matches($c.Text,"`r`n")).Count -eq ([regex]::Matches($o.Text,"`r`n")).Count) "$f 未新增 CRLF（原 $(([regex]::Matches($o.Text,"`r`n")).Count) 处）"
  Chk ($c.Bytes -gt $o.Bytes) "$f 体积增加：$($o.Bytes) -> $($c.Bytes) B"
  Chk (([regex]::Matches($c.Text,'GMFAIL_THRESHOLD')).Count -ge 2) "$f 含锁定核心（阈值常量 + 调用）"
  Chk (([regex]::Matches($c.Text,'static bool GmFailLocked')).Count -eq 1) "$f GmFailLocked 定义唯一"
  Chk (([regex]::Matches($c.Text,'GmFailRegister\(')).Count -ge 2) "$f 有失败计数调用"
  Chk (([regex]::Matches($c.Text,'static string GmFailWrite')).Count -eq 1 -and ([regex]::Matches($c.Text,'static bool GmFailRead')).Count -eq 1) "$f 锁定核心自带读写实现（不依赖外部类）"
}

$rows.Add("G22-379 构建完成  FAIL=$fail  时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$rows.Add('基线哈希（379 起始态 = 已部署的 377+378 版本）：')
foreach ($k in $BASE.Keys) { $rows.Add("  $k = $($BASE[$k])") }
$rows.Add('候选哈希：')
foreach ($f in @('default.aspx','dl.aspx','dlzip.aspx')) { $rows.Add("  $f = $((Get-FileHash -LiteralPath (Join-Path $Pay $f) -Algorithm SHA256).Hash)  $((Get-Item -LiteralPath (Join-Path $Pay $f)).Length) B") }
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $EvDir '01-build.txt') -Encoding utf8
$txt
exit $(if($fail -gt 0){1}else{0})
