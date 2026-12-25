# G22-383 候选包自检 check_383.ps1（只读，38 项）
$ErrorActionPreference = 'Stop'
$Out = '<DEPLOY-ROOT>\G22-383'
$EvDir = Join-Path $Out 'EVIDENCE'
$rows = New-Object System.Collections.Generic.List[string]
$fail = 0; $n = 0
function Chk($ok,$msg){ $script:n++; $script:rows.Add(('  {0,2}. {1}  {2}' -f $script:n, $(if($ok){'PASS'}else{'FAIL'}), $msg)); if(-not $ok){ $script:fail++ } }

$V2_CHARS = 12608
$V2_HASH  = 'CC4C64C9（前 8 位；完整值仅本地保留）'
$B382_HASH= 'FA5C6A5E（前 8 位；完整值仅本地保留）'
$jobs = @(
  @{ N='default.aspx'; Base='1FB1F854（前 8 位；完整值仅本地保留）'; Cand='5FB3E284（前 8 位；完整值仅本地保留）' },
  @{ N='dl.aspx';      Base='6DC589E5（前 8 位；完整值仅本地保留）'; Cand='7F25F14A（前 8 位；完整值仅本地保留）' },
  @{ N='dlzip.aspx';   Base='081C776F（前 8 位；完整值仅本地保留）'; Cand='A170C51D（前 8 位；完整值仅本地保留）' }
)
$rows.Add("G22-383 候选包自检  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  根=$Out")
$rows.Add('')

function Txt($p){ if (Test-Path -LiteralPath $p) { [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) } else { '' } }
$core2 = Txt (Join-Path $Out 'src\guard_block_v2.txt')
$core1 = Txt (Join-Path $Out 'src\guard_block_382.txt')

$rows.Add('---- A. 候选件与基线（1-12）----')
foreach ($j in $jobs) {
  $p = Join-Path $Out ('payload\gm\' + $j.N)
  Chk (Test-Path -LiteralPath $p) "候选件存在 payload\gm\$($j.N)"
  Chk ((Test-Path -LiteralPath $p) -and ((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -eq $j.Cand)) "候选哈希=登记值 $($j.N)"
  $b = Join-Path $Out ('work\' + $j.N + '.BASE382')
  Chk ((Test-Path -LiteralPath $b) -and ((Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash -eq $j.Base)) "构建基线副本=382 现役哈希 $($j.N)"
  $pb = (Get-Item -LiteralPath $p).Length; $bb = (Get-Item -LiteralPath $b).Length
  Chk ($pb -gt $bb) "候选体积大于基线 $($j.N)（$bb -> $pb）"
}

$rows.Add('---- B. 编码与结构（13-24）----')
foreach ($j in $jobs) {
  $p = Join-Path $Out ('payload\gm\' + $j.N); $b = Join-Path $Out ('work\' + $j.N + '.BASE382')
  $ab = [IO.File]::ReadAllBytes($p); $crlf = 0
  for ($i=1; $i -lt $ab.Length; $i++) { if ($ab[$i] -eq 10 -and $ab[$i-1] -eq 13) { $crlf++ } }
  $ab2 = [IO.File]::ReadAllBytes($b)
  $crlfB = 0
  for ($i=1; $i -lt $ab2.Length; $i++) { if ($ab2[$i] -eq 10 -and $ab2[$i-1] -eq 13) { $crlfB++ } }
  Chk ($crlf -eq $crlfB) "候选页未新增 CRLF $($j.N)（候选=$crlf 基线=$crlfB）"
  $bomC = ($ab.Length -ge 3 -and $ab[0] -eq 0xEF -and $ab[1] -eq 0xBB -and $ab[2] -eq 0xBF)
  $bomB = ($ab2.Length -ge 3 -and $ab2[0] -eq 0xEF -and $ab2[1] -eq 0xBB -and $ab2[2] -eq 0xBF)
  Chk ($bomC -eq $bomB) "BOM 与基线一致 $($j.N)（候选=$bomC 基线=$bomB）"
  $tx = Txt $p
  $c2 = ([regex]::Matches($tx, [regex]::Escape($core2.TrimEnd("`n")))).Count
  $c1 = ([regex]::Matches($tx, [regex]::Escape($core1.TrimEnd("`n")))).Count
  Chk ($c2 -eq 1) "v2 核心整块就位且唯一 $($j.N)（命中 $c2 次）"
  Chk ($c1 -eq 0) "379 旧核心已不存在 $($j.N)（命中 $c1 次）"
}

$rows.Add('---- C. 补丁内容与语义（25-33）----')
Chk (($core2.Length -eq $V2_CHARS) -and ((Get-FileHash -LiteralPath (Join-Path $Out 'src\guard_block_v2.txt') -Algorithm SHA256).Hash -eq $V2_HASH)) "v2 核心字符数与哈希=登记值（$($core2.Length) 字符）"
Chk (([regex]::Matches($core2, 'Append\(' + [char]39 + '\\t' + [char]39 + '\)')).Count -ge 3 -and ([regex]::Matches($core2, 'Append\(' + [char]39 + '\\n' + [char]39 + '\)')).Count -ge 1) 'state.tsv 仍为 tab 分隔四字段、行以 LF 结尾（Append(''\t'')×3 + Append(''\n'')×1）'
Chk ($core2.Contains('static string GmFailWrite(System.Collections.Generic.Dictionary<string, GmFailRec> map, string keepKey)')) 'D1 签名 = GmFailWrite(map, keepKey)（仍为 private static）'
Chk ($core2.Contains('GMFAIL_MAX_ENTRIES') -and $core2.Contains('keep.Count > GMFAIL_MAX_ENTRIES')) 'D1 满额判定使用 GMFAIL_MAX_ENTRIES（200）'
Chk ($core2.Contains('keepKey) { over--; continue; }') -and (([regex]::Matches($core2, 'keepKey')).Count -ge 3)) 'D1 淘汰时跳过本次变更项（keepKey 出现 >=3 处且带 continue 保护）'
Chk ($core2.Contains('GMFAIL_PERSIST_MIN') -and $core2.Contains('gmFailPersistBadUntil')) 'D2 常量与 gate 字段就位'
Chk ($core2.Contains('static bool GmFailWritable()')) 'D2 可写性探测函数就位'
Chk ($core2.Contains('static void GmFailMarkPersistBad(string why)')) 'D2 失败标记函数就位'
Chk ($core2.Contains('if (!GmFailWritable())') -and $core2.Contains('"fail-state-ro:"')) 'D2 读成功后再做可写性探测（fail-state-ro）'

$rows.Add('---- D. 测试与证据（34-38）----')
$e1p = Join-Path $Out 'work\bin\guardtest_383_v1.exe'; $e2p = Join-Path $Out 'work\bin\guardtest_383_v2.exe'
Chk ((Test-Path -LiteralPath $e1p) -and (Test-Path -LiteralPath $e2p)) 'v1/v2 两个测试程序均已编译（csc 4.8）'
$r2 = Txt (Join-Path $EvDir '03-guardtest-v2.txt'); $r1 = Txt (Join-Path $EvDir '03-guardtest-v1.txt')
$s2 = if ($r2 -match 'SUMMARY pass=\d+ fail=\d+') { $Matches[0] } else { '无结果' }
Chk ($r2 -match 'SUMMARY pass=(\d+) fail=0') ("v2 测试全通过（" + $s2 + "）")
Chk ($r1 -match 'SUMMARY pass=(\d+) fail=(\d+)' -and [int]$Matches[2] -ge 5) "v1 未打补丁时确有多项失败（对照证据）"
$r18 = Txt (Join-Path $EvDir '04-d2-acl.txt'); Chk ($r18 -match 'T18 结论：PASS') 'T18 目录权限拒绝实测 PASS'
# DIFF 存在且核心删除行仅 10 行（改动最小化证据）
$df = Txt (Join-Path $Out 'DIFF.txt')
$idx = $df.IndexOf('================ 二')
$corePart = if ($idx -gt 0) { $df.Substring(0, $idx) } else { $df }
$delCount = ($corePart -split "`n" | Where-Object { $_ -match '^-' -and $_ -notmatch '^---' }).Count
Chk ($df.Length -gt 0 -and $delCount -eq 10) "DIFF.txt 存在且核心删除行=10（实际 $delCount）"

$rows.Add('')
$rows.Add("CHECK 383 结论：FAIL=$fail  通过=$($n-$fail)/$n")
$txt = $rows -join "`r`n"
if (-not (Test-Path -LiteralPath $EvDir)) { New-Item -ItemType Directory -Path $EvDir -Force | Out-Null }
$txt | Set-Content -LiteralPath (Join-Path $EvDir '05-check383.txt') -Encoding utf8
$txt | Set-Content -LiteralPath (Join-Path $Out 'CHECK_383.txt') -Encoding utf8
$txt
exit $(if($fail -gt 0){1}else{0})
