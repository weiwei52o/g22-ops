# G22-372 compile_check.ps1 —— 编译级语法校验（只读）：BEFORE(生产现状副本) vs AFTER(372 候选包) vs 停用桩
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-372'
$ev   = Join-Path $root 'EVIDENCE'
$tmp  = Join-Path $root '_compile_tmp'
if (-not (Test-Path -LiteralPath $tmp)) { New-Item -ItemType Directory -Path $tmp -Force | Out-Null }

$csc = @(
  'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe',
  'C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe'
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $csc) { throw '找不到 csc.exe' }

$refs = @('System.dll','System.Web.dll','System.Data.dll','System.Core.dll','System.Xml.dll') |
        ForEach-Object { '/r:' + (Join-Path 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319' $_) }

$usings = @'
using System;
using System.Data;
using System.Data.SqlClient;
using System.Text;
using System.Security.Cryptography;
using System.Web;
using System.Web.Configuration;
using System.Collections.Generic;
using System.IO;
using System.Text.RegularExpressions;
using System.Diagnostics;
using System.Net;
using System.Net.NetworkInformation;
'@

function Extract-Block($path) {
    $t = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
    $m = [regex]::Match($t, '<script\s+runat="server">')
    if (-not $m.Success) { return $null }
    $start = $m.Index + $m.Length
    $end = $t.LastIndexOf('</script>')
    if ($end -le $start) { return $null }
    return $t.Substring($start, $end - $start)
}
function Compile-One($code, $name) {
    $cs = Join-Path $tmp ($name + '.cs')
    $dll = Join-Path $tmp ($name + '.dll')
    [IO.File]::WriteAllText($cs, $usings + "`r`nnamespace G22Chk { public class Probe : System.Web.UI.Page {`r`n" + $code + "`r`n} }`r`n", (New-Object Text.UTF8Encoding($false)))
    if (Test-Path -LiteralPath $dll) { Remove-Item -LiteralPath $dll -Force }
    $out = & $csc /nologo /target:library /langversion:5 /out:$dll $refs $cs 2>&1 | Out-String
    $ok = Test-Path -LiteralPath $dll
    return @{ Ok = $ok; Out = $out.Trim() }
}
# 渲染块(<% %> / <%= %>)校验：把 script 块 + 全部渲染块顺序拼进同一个方法体编译（IIS 实际也是这样把它们放进同一页类）
function Compile-Render($path, $name) {
    $t = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
    $sb = [regex]::Match($t, '(?s)<script\s+runat="server">(.*?)</script>')
    if (-not $sb.Success) { return @{ Ok = $true; Out = '' } }
    $body = New-Object Text.StringBuilder
    $n = 0
    foreach ($b in [regex]::Matches($t, '(?s)<%(?!@|--)(.*?)%>')) {
        $c = $b.Groups[1].Value
        $n++
        if ($c.TrimStart().StartsWith('=')) { [void]$body.AppendLine('Response.Write(' + $c.TrimStart().Substring(1) + ');') }
        else { [void]$body.AppendLine($c) }
    }
    if ($n -eq 0) { return @{ Ok = $true; Out = '' } }
    $code = $sb.Groups[1].Value + "`r`n public void RenderBlock() {`r`n" + $body.ToString() + "`r`n}"
    $r = Compile-One $code ($name + '_render')
    $r.Blocks = $n
    return $r
}

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add("G22-372 编译级语法校验（csc: $csc）")
$rows.Add("方法：抽出 <script runat=server> 代码块包成 System.Web.UI.Page 子类编译；BEFORE(生产现状)/AFTER(372候选)/STUB(停用桩) 同法各编一次，比较错误集合。")
$rows.Add("")

$pairs = @(
  @{ Name='dl.aspx';               Before="$root\rollback\gm\dl.aspx.BEFORE";               After="$root\payload\gm\dl.aspx";               Stub="$root\rollback\disable\dl.aspx.DISABLED" },
  @{ Name='dlzip.aspx';            Before="$root\rollback\gm\dlzip.aspx.BEFORE";            After="$root\payload\gm\dlzip.aspx";            Stub="$root\rollback\disable\dlzip.aspx.DISABLED" },
  @{ Name='default.aspx';          Before="$root\rollback\gm\default.aspx.BEFORE";          After="$root\payload\gm\default.aspx";          Stub="$root\rollback\disable\default.aspx.DISABLED" },
  @{ Name='RechargeAdmin.aspx.cs'; Before="$root\rollback\gm\RechargeAdmin.aspx.cs.BEFORE"; After="$root\payload\gm\RechargeAdmin.aspx.cs"; Stub="$root\rollback\disable\RechargeAdmin.aspx.cs.DISABLED" }
)

$fail = 0
foreach ($p in $pairs) {
    $n = $p.Name -replace '[^A-Za-z0-9]','_'
    if ($p.Name -like '*.cs') {
        $bt = [IO.File]::ReadAllText($p.Before, [Text.Encoding]::UTF8)
        $at = [IO.File]::ReadAllText($p.After,  [Text.Encoding]::UTF8)
        $st = [IO.File]::ReadAllText($p.Stub,   [Text.Encoding]::UTF8)
        $bBody = ($bt -replace '(?s)^.*?public partial class RechargeAdmin : System.Web.UI.Page\s*\{','' ) -replace '(?s)\}\s*$',''
        $aBody = ($at -replace '(?s)^.*?public partial class RechargeAdmin : System.Web.UI.Page\s*\{','' ) -replace '(?s)\}\s*$',''
        $sBody = ($st -replace '(?s)^.*?public partial class RechargeAdmin : System.Web.UI.Page\s*\{','' ) -replace '(?s)\}\s*$',''
        $rb = Compile-One $bBody ($n + '_before')
        $ra = Compile-One $aBody ($n + '_after')
        $rs = Compile-One $sBody ($n + '_stub')
    } else {
        $rb = Compile-One (Extract-Block $p.Before) ($n + '_before')
        $ra = Compile-One (Extract-Block $p.After)  ($n + '_after')
        $rs = Compile-One (Extract-Block $p.Stub)   ($n + '_stub')
        $rrb = Compile-Render $p.Before ($n + '_before')
        $rra = Compile-Render $p.After  ($n + '_after')
    }
    $rows.Add("===== $($p.Name) =====")
    $rows.Add("BEFORE 编译: " + $(if($rb.Ok){'PASS（0 错误）'}else{'FAIL'}))
    if ($rb.Out) { $rows.Add("  BEFORE 输出: " + ($rb.Out -replace "`r`n"," ; ")) }
    $rows.Add("AFTER  编译: " + $(if($ra.Ok){'PASS（0 错误）'}else{'FAIL'}))
    if ($ra.Out) { $rows.Add("  AFTER  输出: " + ($ra.Out -replace "`r`n"," ; ")) }
    $rows.Add("STUB   编译: " + $(if($rs.Ok){'PASS（0 错误）'}else{'FAIL'}))
    if ($rs.Out) { $rows.Add("  STUB   输出: " + ($rs.Out -replace "`r`n"," ; ")) }
    if (-not $rb.Ok -and -not $ra.Ok) {
        $same = ($rb.Out -replace ($n + '_before'),'X') -eq ($ra.Out -replace ($n + '_after'),'X')
        $rows.Add("  结论：BEFORE 本来就不通过；AFTER 错误集合" + $(if($same){'与 BEFORE 一致 → 本次改动未新增错误'}else{'与 BEFORE 不同 → 需要人工核对'}))
        if (-not $same) { $fail++ }
    } elseif ($rb.Ok -and -not $ra.Ok) {
        $rows.Add("  结论：BEFORE 通过而 AFTER 不通过 → 本次改动引入编译错误"); $fail++
    } elseif ($rb.Ok -and $ra.Ok) {
        $rows.Add("  结论：BEFORE/AFTER 均 0 错误通过")
    } else {
        $rows.Add("  结论：BEFORE 不通过、AFTER 通过（改动反而修好了语法）")
    }
    if (-not $rs.Ok) { $rows.Add("  结论：停用桩编译失败 → 回滚路径不可用"); $fail++ }
    if ($p.Name -notlike '*.cs') {
        $rows.Add("RENDER BEFORE: " + $(if($rrb.Ok){'PASS（0 错误）'}else{'FAIL'}) + "  渲染块数=$($rrb.Blocks)")
        if ($rrb.Out) { $rows.Add("  RENDER BEFORE 输出: " + ($rrb.Out -replace "`r`n"," ; ")) }
        $rows.Add("RENDER AFTER : " + $(if($rra.Ok){'PASS（0 错误）'}else{'FAIL'}) + "  渲染块数=$($rra.Blocks)")
        if ($rra.Out) { $rows.Add("  RENDER AFTER  输出: " + ($rra.Out -replace "`r`n"," ; ")) }
        if (-not $rra.Ok) { $rows.Add("  结论：渲染块(<% %>) 编译失败 → 页面会 500，必须修"); $fail++ }
    }
    $rows.Add("")
}
$rows.Add("FAIL 计数 = $fail")
$rows -join "`r`n" | Set-Content -LiteralPath "$ev\compile-check.txt" -Encoding UTF8
$rows -join "`r`n"
