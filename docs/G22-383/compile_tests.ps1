# G22-383 生成两个宿主（v1=379 现役核心 / v2=383 补丁核心）并编译两份测试程序
$ErrorActionPreference = 'Stop'
$Out = '<DEPLOY-ROOT>\G22-383'
$cc  = Join-Path $Out 'work\_cc'
$bin = Join-Path $Out 'work\bin'
$ev  = Join-Path $Out 'EVIDENCE'
foreach ($d in @($bin, (Join-Path $Out 'work\guardtest\_gmfail'))) { if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null } }
$csc = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$test = Join-Path $cc 'test_main.cs'

$header = @"
using System;
using System.Text;
using System.Collections.Generic;
// G22-383 测试宿主：{0}
public static class GuardHost
{{
    public static string GmDir()
    {{
        string e = Environment.GetEnvironmentVariable("G22_GM_DIR");
        if (e != null && e.Length > 0) return e;
        return @"<DEPLOY-ROOT>\G22-383\work\guardtest";
    }}
"@
$footer = "`n}`n"

$pairs = @(
  @{ Name = 'guard_host_v1.cs'; Core = 'src\guard_block_382.txt'; Note = 'G22-379 现役核心（8120 字符，未打补丁）'; Exe = 'guardtest_383_v1.exe' },
  @{ Name = 'guard_host_v2.cs'; Core = 'src\guard_block_v2.txt'; Note = 'G22-383 补丁核心（D1+D2）'; Exe = 'guardtest_383_v2.exe' }
)
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add("G22-383 编译  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  csc=$(Get-Item $csc | Select-Object -ExpandProperty VersionInfo | Select-Object -ExpandProperty FileVersion)")
$fail = 0
foreach ($p in $pairs) {
  $core = [IO.File]::ReadAllText((Join-Path $Out $p.Core), [Text.Encoding]::UTF8).Replace("`r`n", "`n").TrimEnd("`n")
  # 页面内核心是 private（同一类内可用）；测试宿主需把成员提升为 public 才能被测试类调用
  $core = $core -replace "(?m)^    static ", "    public static "   # publicize
  $core = $core -replace "(?m)^    class GmFailRec", "    public class GmFailRec"
  $hostSrc = ($header -f $p.Note) + "`n" + $core + $footer
  $hp = Join-Path $cc $p.Name
  [IO.File]::WriteAllText($hp, $hostSrc, (New-Object Text.UTF8Encoding($true)))
  $exe = Join-Path $bin $p.Exe
  $log = & $csc /nologo /optimize+ /warnaserror- /out:$exe $hp $test 2>&1
  $code = $LASTEXITCODE
  if ($code -ne 0) { $fail++ }
  $rows.Add(('  {0}: {1}  host={2} 编译退出={3}' -f $(if ($code -eq 0) { 'PASS' } else { 'FAIL' }), $p.Exe, $p.Name, $code))
  foreach ($l in $log) { $rows.Add('    ' + $l) }
  if (Test-Path -LiteralPath $exe) { $rows.Add('    exe=' + $exe + '  ' + (Get-Item $exe).Length + ' B  SHA256=' + (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash.Substring(0, 16) + '…') }
}
$rows.Add("编译 FAIL=$fail")
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $ev '02-compile.txt') -Encoding utf8
$txt
exit $(if ($fail -gt 0) { 1 } else { 0 })
