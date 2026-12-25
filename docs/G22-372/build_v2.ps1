# G22-372 build_v2.ps1 —— 从 370 候选包派生出 v2 候选包（只写 07_Deploy\G22-372，不碰生产）
# 用法：pwsh -NoProfile -File build_v2.ps1
# 设计：370 的 payload 由 G22-369 手工改动而来，没有可重放的生成器；本脚本用「定长文本块替换 + 命中计数断言」
#       把 370 → 372 的四类修改变成可复核、可重跑的动作（重跑幂等：已是 v2 的文件不会再命中 v1 文本，脚本会报 SKIP）。
$ErrorActionPreference = 'Stop'
$Src = 'D:\G22_CENTER\07_Deploy\G22-370'
$Dst = 'D:\G22_CENTER\07_Deploy\G22-372'
$LF = "`n"

function Ensure-Dir($p) { if (-not (Test-Path -LiteralPath $p)) { New-Item -ItemType Directory -Path $p -Force | Out-Null } }
foreach ($d in @('payload\gm','payload\secrets','rollback\gm','rollback\disable','EVIDENCE')) { Ensure-Dir (Join-Path $Dst $d) }

# ---------- 1. 复制基线（payload / 回滚源） ----------
$gmFiles = @('dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs')
foreach ($f in $gmFiles) { Copy-Item -LiteralPath (Join-Path $Src "payload\gm\$f") -Destination (Join-Path $Dst "payload\gm\$f") -Force }
foreach ($s in @('gm.pass','gm.allow.txt')) { Copy-Item -LiteralPath (Join-Path $Src "payload\secrets\$s") -Destination (Join-Path $Dst "payload\secrets\$s") -Force }
foreach ($f in @($gmFiles + 'RechargeAdmin.aspx')) { Copy-Item -LiteralPath (Join-Path $Src "rollback\gm\$f.BEFORE") -Destination (Join-Path $Dst "rollback\gm\$f.BEFORE") -Force }
Write-Host "基线已复制：payload 4 件 + secrets 2 件 + BEFORE 5 件"

# ---------- 2. 文本块替换工具 ----------
$report = New-Object System.Collections.Generic.List[string]
function Read-Text($p) {
    $b = [IO.File]::ReadAllBytes($p)
    $hasBom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
    $s = if ($hasBom) { [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3) } else { [Text.Encoding]::UTF8.GetString($b) }
    return @{ Text = $s; Bom = $hasBom }
}
function Write-Text($p, $text, $bom) {
    $enc = New-Object Text.UTF8Encoding($bom)
    [IO.File]::WriteAllText($p, $text, $enc)
}
# 精确替换：oldText 必须出现 ex 次；newText 为替换值
function Rep($text, $oldText, $newText, $ex, $label) {
    $n = ([regex]::Matches($text, [regex]::Escape($oldText))).Count
    if ($n -ne $ex) { throw "替换失败[$label]：期望命中 $ex 次，实际 $n 次 —— 拒绝在未知基线上动手" }
    $report.Add(("  {0,-46} 命中 {1} 次  OK" -f $label, $n))
    return $text.Replace($oldText, $newText)
}
# 区间替换：从 startMarker 起到其后第一个 endMarker 止（含）
function RepSpan($text, $startMarker, $endMarker, $newText, $label) {
    $i = $text.IndexOf($startMarker)
    if ($i -lt 0) { throw "区间替换失败[$label]：找不到起始标记" }
    if ($text.IndexOf($startMarker, $i + 1) -ge 0) { throw "区间替换失败[$label]：起始标记不唯一" }
    $j = $text.IndexOf($endMarker, $i)
    if ($j -lt 0) { throw "区间替换失败[$label]：找不到结束标记" }
    $span = $text.Substring($i, $j + $endMarker.Length - $i)
    $report.Add(("  {0,-46} 区间 {1} 字符  OK" -f $label, $span.Length))
    return $text.Substring(0, $i) + $newText + $text.Substring($i + $span.Length)
}

# ---------- 3. 新代码块 ----------
$authLogNew = @'
    // 20261225 G22-372：审计写入失败不再静默吞掉 —— 主落点失败退到 ASP.NET 编译目录(必可写)，再失败留 AUTHLOG_ERR 并通过 Trace 暴露
    static string AUTHLOG_ERR = "";
    static void GmAuthLog(string result, string tag)
    {
        string line = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + " | " + tag + " | " + result + " | ip=" + Convert.ToString(System.Web.HttpContext.Current.Request.UserHostAddress) + "\r\n";
        try
        {
            System.IO.File.AppendAllText(System.IO.Path.Combine(GmDir(), "_gm_auth.log"), line, Encoding.UTF8);
            return;
        }
        catch (Exception ex1)
        {
            try
            {
                System.IO.File.AppendAllText(System.IO.Path.Combine(System.Web.HttpRuntime.CodegenDir, "g22_gm_auth.log"), line, Encoding.UTF8);
                AUTHLOG_ERR = "主审计目录不可写，已退到 CodegenDir（" + ex1.GetType().Name + "）";
            }
            catch (Exception ex2)
            {
                AUTHLOG_ERR = "审计双落点均失败（" + ex1.GetType().Name + " / " + ex2.GetType().Name + "）";
                System.Diagnostics.Trace.TraceError("G22-372 GM 审计写入失败: " + AUTHLOG_ERR);
            }
        }
    }
'@ -replace "`r`n", "`n"

$authLogNewRc = @'
    // 20261225 G22-372：审计写入失败不再静默吞掉 —— 主落点失败退到 ASP.NET 编译目录(必可写)，再失败留 AUTHLOG_ERR 并通过 Trace 暴露
    private static string AUTHLOG_ERR = "";
    private static void GmAuthLog(string tag)
    {
        string line = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + " | " + tag + " | ip=" + Convert.ToString(System.Web.HttpContext.Current.Request.UserHostAddress) + "\r\n";
        try
        {
            System.IO.File.AppendAllText(System.IO.Path.Combine(GmDir(), "_gm_auth.log"), line, System.Text.Encoding.UTF8);
            return;
        }
        catch (Exception ex1)
        {
            try
            {
                System.IO.File.AppendAllText(System.IO.Path.Combine(System.Web.HttpRuntime.CodegenDir, "g22_gm_auth.log"), line, System.Text.Encoding.UTF8);
                AUTHLOG_ERR = "主审计目录不可写，已退到 CodegenDir（" + ex1.GetType().Name + "）";
            }
            catch (Exception ex2)
            {
                AUTHLOG_ERR = "审计双落点均失败（" + ex1.GetType().Name + " / " + ex2.GetType().Name + "）";
                System.Diagnostics.Trace.TraceError("G22-372 GM 审计写入失败: " + AUTHLOG_ERR);
            }
        }
    }
'@ -replace "`r`n", "`n"

$oldAutoLog1 = '        if (allow.Length == 0) return true;   // 未配置=不限制（保持旧行为，避免误锁自己）'
function FailClosedLine($tag) {
    if ($tag) { return '        if (allow.Length == 0) { GmAuthLog("deny-noallow", "' + $tag + '"); return false; }   // 20261225 G22-372：fail-closed，白名单缺失/为空/读取失败一律拒绝（原为 fail-open）' }
    return '        if (allow.Length == 0) { GmAuthLog("deny-noallow"); return false; }   // 20261225 G22-372：fail-closed，白名单缺失/为空/读取失败一律拒绝（原为 fail-open）'
}

# ---------- 4. 四个页面打补丁 ----------
$report.Add("G22-372 build_v2  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$report.Add("")

# 4.1 dl.aspx
$p = Join-Path $Dst 'payload\gm\dl.aspx'
$r = Read-Text $p
$t = $r.Text
if ($t.Contains('G22-372：fail-closed')) { $report.Add("dl.aspx 已是 v2 → SKIP") }
else {
    $t = Rep $t $oldAutoLog1 (FailClosedLine 'dl') 1 'dl.aspx 白名单 fail-closed'
    $t = RepSpan $t '    static void GmAuthLog(string result, string tag)' "        catch (Exception) { }`n    }" $authLogNew 'dl.aspx GmAuthLog 重写'
    $banner = '    if (Authed() && AUTHLOG_ERR.Length > 0) Response.Write("<div style=""background:#fdecec;border:1px solid #f3c2c2;color:#a12f2f;padding:9px 13px;margin:10px;border-radius:6px"">审计日志异常：" + Server.HtmlEncode(AUTHLOG_ERR) + "</div>");' + "`n"
    $t = Rep $t ('    string okAct = Request["ok"] ?? "";   // 仅用于显示"刚做了什么"，不参与执行' + "`n") (('    string okAct = Request["ok"] ?? "";   // 仅用于显示"刚做了什么"，不参与执行' + "`n") + $banner) 1 'dl.aspx 审计异常横幅'
    Write-Text $p $t $r.Bom
}

# 4.2 default.aspx
$p = Join-Path $Dst 'payload\gm\default.aspx'
$r = Read-Text $p
$t = $r.Text
if ($t.Contains('G22-372：fail-closed')) { $report.Add("default.aspx 已是 v2 → SKIP") }
else {
    $t = Rep $t $oldAutoLog1 (FailClosedLine 'default') 1 'default.aspx 白名单 fail-closed'
    $t = RepSpan $t '    static void GmAuthLog(string result, string tag)' "        catch (Exception) { }`n    }" $authLogNew 'default.aspx GmAuthLog 重写'
    $anchor = '        if (!Authed()) { Response.Write(LoginHtml("")); return; }' + "`n"
    $banner = '        if (AUTHLOG_ERR.Length > 0) Response.Write("<div style=""background:#fdecec;border:1px solid #f3c2c2;color:#a12f2f;padding:9px 13px;border-radius:6px;margin-bottom:14px"">审计日志异常：" + E(AUTHLOG_ERR) + "</div>");' + "`n"
    $t = Rep $t $anchor ($anchor + $banner) 1 'default.aspx 审计异常横幅'
    Write-Text $p $t $r.Bom
}

# 4.3 dlzip.aspx
$p = Join-Path $Dst 'payload\gm\dlzip.aspx'
$r = Read-Text $p
$t = $r.Text
if ($t.Contains('G22-372：fail-closed')) { $report.Add("dlzip.aspx 已是 v2 → SKIP") }
else {
    $t = Rep $t $oldAutoLog1 (FailClosedLine 'dlzip') 1 'dlzip.aspx 白名单 fail-closed'
    $t = RepSpan $t '    static void GmAuthLog(string result, string tag)' "        catch (Exception) { }`n    }" $authLogNew 'dlzip.aspx GmAuthLog 重写'
    Write-Text $p $t $r.Bom
}

# 4.4 RechargeAdmin.aspx.cs
$p = Join-Path $Dst 'payload\gm\RechargeAdmin.aspx.cs'
$r = Read-Text $p
$t = $r.Text
if ($t.Contains('G22-372：fail-closed')) { $report.Add("RechargeAdmin.aspx.cs 已是 v2 → SKIP") }
else {
    $t = Rep $t '        if (allow.Length == 0) return true;' (FailClosedLine '') 1 'RechargeAdmin 白名单 fail-closed'
    $t = RepSpan $t '    private static void GmAuthLog(string tag)' "        catch (Exception) { }`n    }" $authLogNewRc 'RechargeAdmin GmAuthLog 重写'
    $anchor = '        if (!Logged) { BodyHtml = LoginForm(); return; }' + "`n"
    $banner = '        if (AUTHLOG_ERR.Length > 0) Msg("err", "审计日志异常：" + AUTHLOG_ERR);' + "`n"
    $t = Rep $t $anchor ($anchor + $banner) 1 'RechargeAdmin 审计异常横幅'
    Write-Text $p $t $r.Bom
}

$report.Add("")
foreach ($f in $gmFiles) {
    $p = Join-Path $Dst "payload\gm\$f"
    $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
    $len = (Get-Item -LiteralPath $p).Length
    $report.Add(("{0,-24} {1,8} B  {2}" -f $f, $len, $h))
}
$report.Add("")
$report.Add("说明：本脚本只写 $Dst，不触碰生产目录、不连数据库、不启停服务。")
$out = Join-Path $Dst 'EVIDENCE\build-v2.txt'
$report -join "`r`n" | Set-Content -LiteralPath $out -Encoding UTF8
$report -join "`r`n"
