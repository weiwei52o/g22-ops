# G22-373 compile_check_v3.ps1 —— 离线编译校验 + AllowClean 语义实测（只读，不碰生产）
$ErrorActionPreference = 'Stop'
$Out  = 'D:\G22_CENTER\07_Deploy\G22-373'
$Pay  = Join-Path $Out 'fix_v3\payload\gm'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$Ev   = Join-Path $Out 'EVIDENCE'
$tmp  = Join-Path $Out '_compile_tmp'
if (-not (Test-Path -LiteralPath $tmp)) { New-Item -ItemType Directory -Path $tmp -Force | Out-Null }

$csc = @(
  'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe',
  'C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe'
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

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
    return @{ Ok = (Test-Path -LiteralPath $dll); Out = $out.Trim() }
}
function Compile-Render($path, $name) {
    $t = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
    $sb = [regex]::Match($t, '(?s)<script\s+runat="server">(.*?)</script>')
    if (-not $sb.Success) { return @{ Ok = $true; Out = ''; Blocks = 0 } }
    $body = New-Object Text.StringBuilder
    $n = 0
    foreach ($b in [regex]::Matches($t, '(?s)<%(?!@|--)(.*?)%>')) {
        $c = $b.Groups[1].Value
        $n++
        if ($c.TrimStart().StartsWith('=')) { [void]$body.AppendLine('Response.Write(' + $c.TrimStart().Substring(1) + ');') }
        else { [void]$body.AppendLine($c) }
    }
    if ($n -eq 0) { return @{ Ok = $true; Out = ''; Blocks = 0 } }
    $code = $sb.Groups[1].Value + "`r`n public void RenderBlock() {`r`n" + $body.ToString() + "`r`n}"
    $r = Compile-One $code ($name + '_render')
    $r.Blocks = $n
    return $r
}

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add("G22-373 v3 编译级校验  csc=$csc  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$rows.Add("对象：生产现状(v2) 与 v3 候选包 3 件，各自编译 script 块与全部渲染块")
$rows.Add("")
$fail = 0
foreach ($f in 'default.aspx','dl.aspx','dlzip.aspx') {
    $before = Join-Path $Prod $f
    $after  = Join-Path $Pay  $f
    $n = $f -replace '[^A-Za-z0-9]','_'
    $rb = Compile-One (Extract-Block $before) ($n + '_v2')
    $ra = Compile-One (Extract-Block $after)  ($n + '_v3')
    $rrb = Compile-Render $before ($n + '_v2')
    $rra = Compile-Render $after  ($n + '_v3')
    $rows.Add("===== $f =====")
    $rows.Add("  v2 生产 编译: " + $(if($rb.Ok){'PASS'}else{'FAIL'}) + $(if($rb.Out){'  ' + ($rb.Out -replace "`r`n",' ; ')}else{''}))
    $rows.Add("  v3 候选 编译: " + $(if($ra.Ok){'PASS'}else{'FAIL'}) + $(if($ra.Out){'  ' + ($ra.Out -replace "`r`n",' ; ')}else{''}))
    $rows.Add("  v2 渲染块($($rrb.Blocks)): " + $(if($rrb.Ok){'PASS'}else{'FAIL'}) + $(if($rrb.Out){'  ' + ($rrb.Out -replace "`r`n",' ; ')}else{''}))
    $rows.Add("  v3 渲染块($($rra.Blocks)): " + $(if($rra.Ok){'PASS'}else{'FAIL'}) + $(if($rra.Out){'  ' + ($rra.Out -replace "`r`n",' ; ')}else{''}))
    if (-not $ra.Ok -or -not $rra.Ok) { $fail++ }
    $rows.Add("")
}

# ---- AllowClean 语义实测：从 v3 文件里原样抽出函数，编成 exe，用真实白名单文件跑一遍 ----
$src = [IO.File]::ReadAllText((Join-Path $Pay 'default.aspx'), [Text.Encoding]::UTF8)
$m = [regex]::Match($src, '(?s)// 20261225 G22-373.*?static string AllowClean\(string s\)\s*\{.*?\n    \}')
$rows.Add("===== AllowClean 语义实测 =====")
if (-not $m.Success) { $rows.Add("  !! 未能从 v3 抽出 AllowClean 源码"); $fail++ }
else {
    $fn = $m.Value
    $test = @'
using System;
using System.Text;
using System.IO;
public class AllowCleanTest
{
'@ + $fn + @'
    public static void Main(string[] a)
    {
        string path = @"D:\g22\_newshop\server\server_gmsecret\gm.allow.txt";
        StringBuilder o = new StringBuilder();
        string raw = "";
        try { raw = File.ReadAllText(path, Encoding.UTF8); } catch (Exception ex) { o.AppendLine("读文件失败: " + ex.GetType().Name); }
        string clean = AllowClean(raw);
        o.AppendLine("clean=[" + clean + "]");
        o.AppendLine("127.0.0.1   => " + IpIn(clean, "127.0.0.1"));
        o.AppendLine("<LAN-HOST>=> " + IpIn(clean, "<LAN-HOST>"));
        o.AppendLine("8.8.8.8     => " + IpIn(clean, "8.8.8.8"));
        o.AppendLine("空串(全注释)=> 长度=" + AllowClean("# a,b\r\n# c").Length + "（应为 0 => fail-closed）");
        o.AppendLine("无注释原样  => [" + AllowClean("1.2.3.4,5.6.7.*") + "]");
        System.IO.File.WriteAllText(@"D:\G22_CENTER\07_Deploy\G22-373\EVIDENCE\10-allowclean-test.txt", o.ToString(), new UTF8Encoding(true));
        Console.WriteLine(o.ToString());
    }
    static bool IpIn(string allow, string ip)
    {
        if (allow.Length == 0) return false;
        foreach (string s in allow.Split(','))
        {
            string t = s.Trim();
            if (t.Length == 0) continue;
            if (t.EndsWith("*")) { if (ip.StartsWith(t.Substring(0, t.Length - 1), StringComparison.OrdinalIgnoreCase)) return true; }
            else if (string.Equals(ip, t, StringComparison.OrdinalIgnoreCase)) return true;
        }
        return false;
    }
}
'@
    $cs = Join-Path $tmp 'AllowCleanTest.cs'
    $exe = Join-Path $tmp 'AllowCleanTest.exe'
    [IO.File]::WriteAllText($cs, $test, (New-Object Text.UTF8Encoding($false)))
    if (Test-Path -LiteralPath $exe) { Remove-Item -LiteralPath $exe -Force }
    $co = & $csc /nologo /out:$exe $cs 2>&1 | Out-String
    if (-not (Test-Path -LiteralPath $exe)) { $rows.Add("  测试程序编译 FAIL: " + ($co -replace "`r`n",' ; ')); $fail++ }
    else { $rows.Add("  测试程序编译: PASS  → 已生成 $exe（需管理员运行以读取受 ACL 保护的白名单）") }
}
$rows.Add("")
$rows.Add("FAIL 计数 = $fail")
$rows -join "`r`n" | Set-Content -LiteralPath (Join-Path $Ev '09b-compile-check-v3.txt') -Encoding UTF8
$rows -join "`r`n"
exit $(if($fail -gt 0){1}else{0})
