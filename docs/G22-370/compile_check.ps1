# G22-370 编译级语法校验（只读）：BEFORE = 生产现状副本，AFTER = 370 候选包
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-370'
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

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add("G22-370 编译级语法校验（csc: $csc）")
$rows.Add("方法：抽出 <script runat=server> 代码块包成 System.Web.UI.Page 子类编译；BEFORE(生产现状)/AFTER(370候选) 同法各编一次，比较错误集合。")
$rows.Add("")

$pairs = @(
  @{ Name='dl.aspx';               Before="$root\rollback\gm\dl.aspx.BEFORE";               After="$root\payload\gm\dl.aspx" },
  @{ Name='dlzip.aspx';            Before="$root\rollback\gm\dlzip.aspx.BEFORE";            After="$root\payload\gm\dlzip.aspx" },
  @{ Name='default.aspx';          Before="$root\rollback\gm\default.aspx.BEFORE";          After="$root\payload\gm\default.aspx" },
  @{ Name='RechargeAdmin.aspx.cs'; Before="$root\rollback\gm\RechargeAdmin.aspx.cs.BEFORE"; After="$root\payload\gm\RechargeAdmin.aspx.cs" }
)

$fail = 0
foreach ($p in $pairs) {
    $n = $p.Name -replace '[^A-Za-z0-9]','_'
    if ($p.Name -like '*.cs') {
        $bt = [IO.File]::ReadAllText($p.Before, [Text.Encoding]::UTF8)
        $at = [IO.File]::ReadAllText($p.After,  [Text.Encoding]::UTF8)
        $bBody = ($bt -replace '(?s)^.*?public partial class RechargeAdmin : System.Web.UI.Page\s*\{','' ) -replace '(?s)\}\s*$',''
        $aBody = ($at -replace '(?s)^.*?public partial class RechargeAdmin : System.Web.UI.Page\s*\{','' ) -replace '(?s)\}\s*$',''
        $rb = Compile-One $bBody ($n + '_before')
        $ra = Compile-One $aBody ($n + '_after')
    } else {
        $rb = Compile-One (Extract-Block $p.Before) ($n + '_before')
        $ra = Compile-One (Extract-Block $p.After)  ($n + '_after')
    }
    $rows.Add("===== $($p.Name) =====")
    $rows.Add("BEFORE 编译: " + $(if($rb.Ok){'PASS（0 错误）'}else{'FAIL'}))
    if ($rb.Out) { $rows.Add("  BEFORE 输出: " + ($rb.Out -replace "`r`n"," ; ")) }
    $rows.Add("AFTER  编译: " + $(if($ra.Ok){'PASS（0 错误）'}else{'FAIL'}))
    if ($ra.Out) { $rows.Add("  AFTER  输出: " + ($ra.Out -replace "`r`n"," ; ")) }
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
    $rows.Add("")
}
$rows.Add("FAIL 计数 = $fail")
$rows -join "`r`n" | Set-Content -LiteralPath "$ev\compile-check.txt" -Encoding UTF8
$rows -join "`r`n"
