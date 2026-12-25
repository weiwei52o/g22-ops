# G22-379 离线校验 check_379.ps1
# 1) 三个候选页的 <script runat="server"> 块 + 渲染块编译（csc）
# 2) 锁定核心单元测试（真实文件 + 并发 + 损坏 + 归一化 + 上限 + 过期回收）
# 3) 静态断言：原有安全函数未被删、白名单未放宽、无口令明文
$ErrorActionPreference = 'Stop'
$Out  = '<DEPLOY-ROOT>\G22-379'
$Pay  = Join-Path $Out 'payload\gm'
$Work = Join-Path $Out 'work'
$CC   = Join-Path $Work '_cc'
$EvDir= Join-Path $Out 'EVIDENCE'
foreach ($d in @($CC,$EvDir)) { if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null } }
$csc = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$rows = New-Object System.Collections.Generic.List[string]
$fail = 0
function Chk($ok,$msg){ $script:rows.Add(('  ' + $(if($ok){'PASS'}else{'FAIL'}) + '  ' + $msg)); if(-not $ok){ $script:fail++ } }
function Compile([string]$srcFile,[string]$outDll,[string]$extra){
  $refs = @('System.dll','System.Web.dll','System.Data.dll','System.Core.dll','System.Xml.dll','System.Configuration.dll') |
          ForEach-Object { "/r:C:\Windows\Microsoft.NET\Framework64\v4.0.30319\$_" }
  $args = @('/nologo','/target:library','/langversion:5',"/out:$outDll") + $refs + @($srcFile)
  if ($extra) { $args = @('/nologo',"/target:$extra",'/langversion:5',"/out:$outDll") + $refs + @($srcFile) }
  $o = & $csc @args 2>&1
  [pscustomobject]@{ Ok = ($LASTEXITCODE -eq 0); Out = ($o -join "`r`n") }
}

$rows.Add("G22-379 离线校验  时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")

# ---------- A. 三页编译 ----------
$rows.Add('')
$rows.Add('---- A. .aspx <script runat="server"> + 渲染块编译（csc /langversion:5，与站点 .NET 4.0 对齐） ----')
foreach ($f in @('default.aspx','dl.aspx','dlzip.aspx')) {
  $raw = [IO.File]::ReadAllText((Join-Path $Pay $f), [Text.Encoding]::UTF8)
  $m = [regex]::Match($raw, '(?s)<script\s+runat="server">(.*?)</script>')
  Chk ($m.Success) "$f 抽取 server script 块"
  $script = $m.Groups[1].Value
  $after  = $raw.Substring($m.Index + $m.Length)

  # 渲染区变换：HTML 文本 -> Response.Write("...")；<%= expr %> -> Response.Write(expr)；<% code %> -> code
  $sb = New-Object Text.StringBuilder
  $i = 0
  $rx = [regex]'(?s)<%(--)?([=]?)(.*?)%>'
  $last = 0
  foreach ($mm in $rx.Matches($after)) {
    if ($mm.Index -gt $last) {
      $txt = $after.Substring($last, $mm.Index - $last)
      $txt = $txt -replace '\\','\\' -replace '"','\"' -replace "`r",'' -replace "`n",'\n'
      if ($txt.Trim().Length -gt 0) { $sb.AppendLine('        Response.Write("' + $txt + '");') | Out-Null }
    }
    $kind = $mm.Groups[1].Value + $mm.Groups[2].Value
    $body = $mm.Groups[3].Value
    if ($kind -eq '--') { }
    elseif ($kind -eq '=') { $sb.AppendLine('        Response.Write(' + $body + ');') | Out-Null }
    else { $sb.AppendLine($body) | Out-Null }
    $last = $mm.Index + $mm.Length
  }
  if ($last -lt $after.Length) {
    $txt = $after.Substring($last) -replace '\\','\\' -replace '"','\"' -replace "`r",'' -replace "`n",'\n'
    if ($txt.Trim().Length -gt 0) { $sb.AppendLine('        Response.Write("' + $txt + '");') | Out-Null }
  }
  $cs = @"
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
public class PageUnderTest : System.Web.UI.Page
{
$script
    public void __Render()
    {
$($sb.ToString())
    }
}
"@
  $csFile = Join-Path $CC ($f + '.cs')
  [IO.File]::WriteAllText($csFile, $cs, (New-Object Text.UTF8Encoding($false)))
  $r = Compile $csFile (Join-Path $CC ($f + '.dll')) $null
  Chk $r.Ok "$f 编译通过"
  if (-not $r.Ok) { $rows.Add('    ' + ($r.Out -replace "`r`n","`r`n    ")) }
}

# ---------- B. 锁定核心单元测试 ----------
$rows.Add('')
$rows.Add('---- B. 锁定核心单元测试（真实文件、并发、损坏、归一化、上限、过期回收） ----')
$guard = [IO.File]::ReadAllText((Join-Path $Out 'src\guard_block.txt'), [Text.Encoding]::UTF8).Replace("`r`n","`n")
$guardPub = [regex]::Replace($guard, '(?m)^    static ', '    public static ')
$guardPub = [regex]::Replace($guardPub, '(?m)^    class GmFailRec', '    public class GmFailRec')
$testDir = Join-Path $Work 'guardtest'
if (Test-Path -LiteralPath $testDir) { Remove-Item -LiteralPath $testDir -Recurse -Force }
New-Item -ItemType Directory -Path (Join-Path $testDir '_gmfail') -Force | Out-Null
$testDirCs = $testDir.Replace('\','\\')
$hostCs = @"
using System;
using System.Text;
using System.Collections.Generic;
public static class GuardHost
{
    public static string GmDir() { return @"$testDir"; }
$guardPub
}
"@
$mainCs = @'
using System;
using System.IO;
using System.Text;
using System.Threading;
using System.Collections.Generic;

public static class TestMain
{
    static int pass = 0, fail = 0;
    static void Ok(bool c, string name) { if (c) { pass++; Console.WriteLine("PASS  " + name); } else { fail++; Console.WriteLine("FAIL  " + name); } }
    static string StatePath() { return Path.Combine(GuardHost.GmDir(), "_gmfail", "state.tsv"); }
    static void Reset() { if (File.Exists(StatePath())) File.Delete(StatePath()); string[] tmp = Directory.GetFiles(Path.Combine(GuardHost.GmDir(), "_gmfail"), "*.tmp"); foreach (string t in tmp) File.Delete(t); }
    static string[] Lines() { return File.Exists(StatePath()) ? File.ReadAllText(StatePath(), new UTF8Encoding(false)).Replace("\r", "").Split(new char[] { '\n' }, StringSplitOptions.RemoveEmptyEntries) : new string[0]; }
    static long Until(string ip) { foreach (string l in Lines()) { string[] f = l.Split('\t'); if (f[0] == ip) return long.Parse(f[3]); } return 0; }
    static int Fails(string ip) { foreach (string l in Lines()) { string[] f = l.Split('\t'); if (f[0] == ip) return int.Parse(f[1]); } return -1; }
    static int Locks(string ip) { foreach (string l in Lines()) { string[] f = l.Split('\t'); if (f[0] == ip) return int.Parse(f[2]); } return -1; }
    static void Expire(string ip) {
        string[] ls = Lines(); List<string> outp = new List<string>();
        foreach (string l in ls) { string[] f = l.Split('\t'); if (f[0] == ip) { f[3] = "0"; } outp.Add(string.Join("\t", f)); }
        File.WriteAllText(StatePath(), string.Join("\n", outp.ToArray()) + (outp.Count > 0 ? "\n" : ""), new UTF8Encoding(false));
    }

    public static int Main()
    {
        string ip = "203.0.113.7";
        // T1 阈值 5
        Reset();
        int sec; string err; bool lk; int rem; string why;
        for (int i = 0; i < 4; i++) { GuardHost.GmFailRegister(ip, out sec, out err); }
        lk = GuardHost.GmFailLocked(ip, out rem, out why);
        Ok(!lk && Fails(ip) == 4, "T1 连错 4 次不锁定（计数=4）");
        GuardHost.GmFailRegister(ip, out sec, out err);
        lk = GuardHost.GmFailLocked(ip, out rem, out why);
        Ok(lk && rem > 0 && rem <= 300, "T1 第 5 次触发锁定，剩余 " + rem + " 秒");
        Ok(Fails(ip) == 0 && Locks(ip) == 1, "T1 触发后计数归零、锁定级别=1");

        // T2 指数退避 5/10/20/30 封顶
        int[] want = new int[] { 300, 600, 1200, 1800, 1800 };
        bool esc = true; string trace = "";
        for (int k = 0; k < want.Length; k++) {
            if (k > 0) { Expire(ip); for (int i = 0; i < 5; i++) { GuardHost.GmFailRegister(ip, out sec, out err); } }
            GuardHost.GmFailLocked(ip, out rem, out why);
            trace += rem + "/";
            if (Math.Abs(rem - want[k]) > 1) esc = false;   // 剩余秒数是 ticks 截断，允许 ±1
        }
        Ok(esc, "T2 退避序列 5/10/20/30/30 分钟（实测 " + trace.TrimEnd('/') + " 秒）");

        // T3 成功清零
        GuardHost.GmFailClear(ip);
        Ok(Fails(ip) == -1 && !GuardHost.GmFailLocked(ip, out rem, out why), "T3 认证成功清空该 IP 记录与锁定");

        // T4 损坏 fail-closed
        Reset();
        File.WriteAllText(StatePath(), "garbage-line-without-tabs\n", new UTF8Encoding(false));
        lk = GuardHost.GmFailLocked("198.51.100.9", out rem, out why);
        Ok(lk && why.StartsWith("fail-corrupt"), "T4 状态文件损坏 => fail-closed（" + why + "）");
        Ok(!GuardHost.GmFailLocked("<LOOPBACK>", out rem, out why), "T4 损坏时本机回环仍放行（管理员恢复通道）");
        Reset();

        // T5 并发不丢计数：12 次并发失败 => 锁定 2 次、剩余计数 2
        Reset();
        string cip = "198.51.100.77";
        int n = 12;
        Thread[] th = new Thread[n];
        for (int i = 0; i < n; i++) { th[i] = new Thread(delegate() { int s2; string e2; GuardHost.GmFailRegister(cip, out s2, out e2); }); }
        for (int i = 0; i < n; i++) th[i].Start();
        for (int i = 0; i < n; i++) th[i].Join();
        Ok(Locks(cip) == 2 && Fails(cip) == 2, "T5 12 线程并发失败无丢失（锁定级别=" + Locks(cip) + " 余数=" + Fails(cip) + "，期望 2/2）");
        string[] tmps = Directory.GetFiles(Path.Combine(GuardHost.GmDir(), "_gmfail"), "*.tmp");
        Ok(tmps.Length == 0, "T5 并发后无临时文件残留（" + tmps.Length + " 个）");

        // T6 归一化与豁免
        Ok(GuardHost.GmIpNorm("::ffff:<LOOPBACK>") == "<LOOPBACK>", "T6 IPv4-mapped 归一");
        Ok(GuardHost.GmIpNorm("::1") == "<LOOPBACK>", "T6 ::1 归一为 <LOOPBACK>");
        Ok(GuardHost.GmIpNorm("2001:DB8::1%eth0") == "2001:db8::1", "T6 IPv6 zone-id 剥离并小写");
        Ok(GuardHost.GmIpExempt("<LOOPBACK>") && !GuardHost.GmIpExempt("<LAN-HOST-B>"), "T6 仅回环豁免");

        // T7 本机豁免不写记录
        Reset();
        for (int i = 0; i < 10; i++) { GuardHost.GmFailRegister("<LOOPBACK>", out sec, out err); }
        Ok(!GuardHost.GmFailLocked("<LOOPBACK>", out rem, out why) && Lines().Length == 0, "T7 回环 10 次失败不计数、不落盘");

        // T8 条目上限 200
        Reset();
        for (int i = 0; i < 250; i++) { GuardHost.GmFailRegister("10.1." + (i / 250) + "." + i, out sec, out err); }
        Ok(Lines().Length <= 200, "T8 条目上限生效（实际 " + Lines().Length + " 行 ≤ 200）");

        // T9 过期回收
        Reset();
        GuardHost.GmFailRegister("203.0.113.200", out sec, out err);   // fails=1 保留
        GuardHost.GmFailClear("203.0.113.201");
        File.WriteAllText(StatePath(), "203.0.113.202\t0\t1\t" + (DateTime.UtcNow.AddHours(-48).Ticks) + "\n203.0.113.203\t2\t0\t0\n", new UTF8Encoding(false));
        GuardHost.GmFailRegister("203.0.113.204", out sec, out err);   // 触发一次写，顺便回收过期
        string all = File.ReadAllText(StatePath(), new UTF8Encoding(false));
        Ok(all.IndexOf("203.0.113.202") < 0 && all.IndexOf("203.0.113.203") >= 0, "T9 过期锁定记录被回收、正常计数保留");

        // T10 空状态文件 = 空库（正常）
        Reset();
        File.WriteAllText(StatePath(), "", new UTF8Encoding(false));
        Ok(!GuardHost.GmFailLocked("203.0.113.10", out rem, out why), "T10 空文件视为空状态，不误判损坏");

        // T11 状态目录缺失 => fail-closed
        Reset();
        string dir = Path.Combine(GuardHost.GmDir(), "_gmfail");
        Directory.Delete(dir, true);
        Ok(GuardHost.GmFailLocked("203.0.113.11", out rem, out why) && why.StartsWith("fail-corrupt"), "T11 状态目录缺失 => fail-closed（" + why + "）");
        Directory.CreateDirectory(dir);

        Console.WriteLine("SUMMARY pass=" + pass + " fail=" + fail);
        return fail == 0 ? 0 : 1;
    }
}
'@
[IO.File]::WriteAllText((Join-Path $CC 'guard_host.cs'), $hostCs, (New-Object Text.UTF8Encoding($false)))
[IO.File]::WriteAllText((Join-Path $CC 'guard_test.cs'), $mainCs, (New-Object Text.UTF8Encoding($false)))
$refs = @('/r:C:\Windows\Microsoft.NET\Framework64\v4.0.30319\System.dll')
$exe = Join-Path $CC 'guardtest.exe'
$o = & $csc @('/nologo','/target:exe','/langversion:5',"/out:$exe") $refs (Join-Path $CC 'guard_host.cs') (Join-Path $CC 'guard_test.cs') 2>&1
Chk ($LASTEXITCODE -eq 0) '测试宿主编译通过'
if ($LASTEXITCODE -ne 0) { $rows.Add('    ' + (($o -join "`r`n") -replace "`r`n","`r`n    ")) }
else {
  $run = & $exe 2>&1
  $rc = $LASTEXITCODE
  foreach ($ln in $run) {
    $rows.Add('  ' + $ln)
    if ($ln -like 'FAIL*') { $fail++ }
  }
  Chk ($rc -eq 0) '锁定核心全部单元测试通过'
}

# ---------- C. 静态断言 ----------
$rows.Add('')
$rows.Add('---- C. 静态断言（不得删原有安全逻辑、不得引入口令明文） ----')
foreach ($f in @('default.aspx','dl.aspx','dlzip.aspx')) {
  $t = [IO.File]::ReadAllText((Join-Path $Pay $f), [Text.Encoding]::UTF8)
  $or = [IO.File]::ReadAllText((Join-Path $Work "$f.ORIG"), [Text.Encoding]::UTF8)
  Chk (([regex]::Matches($t,'static string AllowClean')).Count -eq ([regex]::Matches($or,'static string AllowClean')).Count) "$f AllowClean 未被改动"
  Chk (([regex]::Matches($t,'static bool IpAllowed')).Count -eq 1) "$f IpAllowed 唯一"
  Chk (([regex]::Matches($t,'void GmAuthLog')).Count -eq 1) "$f GmAuthLog 唯一"
  Chk ($t -notmatch 'gm\.pass\s*=\s*"') "$f 未硬编码口令"
  Chk ($t -notmatch 'Wangxin') "$f 不含口令明文"
  Chk (([regex]::Matches($t,'AllowClean\(GmSecret\("gm\.allow\.txt"\)\)')).Count -ge 1) "$f 白名单仍走 AllowClean（fail-closed 不变）"
}
# 三页锁定核心逐字一致
$b1 = ([regex]::Match([IO.File]::ReadAllText((Join-Path $Pay 'default.aspx')), '(?s)    // ===== 20261225 G22-379：GM 失败锁定统一核心.*?\n    // 认证成功：清掉该 IP.*?\n    \}\n')).Value
foreach ($f in @('dl.aspx','dlzip.aspx')) {
  $t = [IO.File]::ReadAllText((Join-Path $Pay $f))
  Chk ($b1.Length -gt 3000 -and $t.IndexOf($b1.TrimEnd("`n")) -ge 0) "$f 锁定核心与 default.aspx 逐字一致（$($b1.Length) 字符）"
}

$rows.Add('')
$rows.Add("结论 FAIL=$fail")
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $EvDir '02-check.txt') -Encoding utf8
$txt
exit $(if($fail -gt 0){1}else{0})
