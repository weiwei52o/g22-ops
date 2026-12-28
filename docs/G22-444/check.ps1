#Requires -Version 7.0
<#
  G22-444 check：断言式门禁（只读；不写生产，只写本目录 check_result.txt）
  任一条 FAIL 即 exit 1。
#>
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-444')
$ErrorActionPreference = 'Continue'
$utf8 = New-Object Text.UTF8Encoding($false)
$log = New-Object Collections.Generic.List[string]
$fail = 0
function Assert([string]$id, [string]$what, [bool]$ok, [string]$detail = '') {
  $tag = if ($ok) { 'PASS' } else { 'FAIL'; }
  if (-not $ok) { $script:fail++ }
  $line = "[{0}] {1,-6} {2} {3}" -f $id, $tag, $what, $detail
  $script:log.Add($line); $line
}
function HashOf([string]$p) { return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }

# 1 文档齐备
$docs = @('REPORT.md', '01_缺陷分析_原子写入.md', '02_缺陷分析_编号并发.md', '03_最小修复设计与权限矩阵.md', '04_故障注入与并发验证记录.md', '05_guardtmp逐件取证表.md', '06_脚本差异说明.md', '07_回滚方案与风险清单.md', '08_验收结论.md')
$missing = @($docs | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Root $_)) })
Assert 'A01' '9 份文档齐备' ($missing.Count -eq 0) "missing=$($missing -join ',')"

# 2 证据行数
$expect = @{ 'p0_acl_matrix.csv' = 5; 'p0_acl_delete.csv' = 2; 'p0_faultinjection.csv' = 7; 'p1_concurrency.csv' = 7; 'p2_guardtmp.csv' = 8 }
foreach ($k in $expect.Keys) {
  $p = Join-Path $Root "evidence\$k"
  $n = 0
  if (Test-Path -LiteralPath $p) { $n = @(Import-Csv -LiteralPath $p).Count }
  Assert 'A02' "证据行数 $k" ($n -eq $expect[$k]) "rows=$n expect=$($expect[$k])"
}

# 3 故障注入 7/7 全 PASS
$fi = Join-Path $Root 'evidence\p0_faultinjection.csv'
if (Test-Path -LiteralPath $fi) {
  $r = @(Import-Csv -LiteralPath $fi)
  $bad = @($r | Where-Object { $_.Pass -ne 'True' })
  Assert 'A03' '故障注入 7 项全部 Pass=True' ($r.Count -eq 7 -and $bad.Count -eq 0) ("count=$($r.Count) bad=" + ($bad.Id -join ','))
}

# 4 并发 7/7 全 PASS，且对照组确有撞号
$pc = Join-Path $Root 'evidence\p1_concurrency.csv'
if (Test-Path -LiteralPath $pc) {
  $r = @(Import-Csv -LiteralPath $pc)
  $bad = @($r | Where-Object { $_.Pass -ne 'True' })
  $ctl = @($r | Where-Object { $_.Id -eq 'P1-T1' })
  Assert 'A04' '并发 7 项全部 Pass=True' ($r.Count -eq 7 -and $bad.Count -eq 0) ("count=$($r.Count) bad=" + ($bad.Id -join ','))
  Assert 'A05' '对照组 P1-T1 确实撞号（缺陷真实存在）' ($ctl.Count -eq 1 -and $ctl[0].Observed -match 'dup=[1-9]') $ctl[0].Observed
}

# 5 guardtmp 8/8 同哈希
$gt = Join-Path $Root 'evidence\p2_guardtmp.csv'
if (Test-Path -LiteralPath $gt) {
  $r = @(Import-Csv -LiteralPath $gt)
  $bad = @($r | Where-Object { $_.SameHash -ne 'True' -or $_.Class -ne 'COMPLETE-SAME-AS-TARGET' })
  Assert 'A06' '8 个 guardtmp 全部 COMPLETE-SAME-AS-TARGET' ($r.Count -eq 8 -and $bad.Count -eq 0) ("count=$($r.Count) bad=" + ($bad.Target -join ','))
}

# 6 生产哈希钉（与 443R 收尾一致）
$pins = @(
  @('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md', 751193, '8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0'),
  @('D:\g20s2\docs\G20魔改知识档案.md', 2414466, '00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF'),
  @('D:\G22_CENTER\03_Project_Memory\_registry\events.jsonl', 4338858, '75C0E7DC1F2C3ABEEE991018BA603E8D2F8FB45C80885360171B586E5ADF80FE'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1', 8786, '38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1', 9122, '2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1', 2741, 'F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717')
)
$i = 0
foreach ($p in $pins) {
  $i++
  $ok = $false; $det = 'missing'
  if (Test-Path -LiteralPath $p[0]) {
    $h = HashOf $p[0]; $b = (Get-Item -LiteralPath $p[0]).Length
    $ok = ($h -eq $p[2] -and $b -eq $p[1])
    $det = "bytes=$b hash=$($h.Substring(0,12))…"
  }
  Assert ("B0$i") "生产哈希钉 $(Split-Path -Leaf $p[0])" $ok $det
}

# 7 guardtmp 数量与总量
$g = @(Get-ChildItem -LiteralPath 'D:\G22_CENTER\03_Project_Memory' -Recurse -Filter '*.guardtmp' -ErrorAction SilentlyContinue) +
     @(Get-ChildItem -LiteralPath 'D:\g20s2\docs' -Filter '*.guardtmp' -ErrorAction SilentlyContinue)
$sum = ($g | Measure-Object -Property Length -Sum).Sum
Assert 'C01' 'guardtmp 仍为 8 个且总量 7,774,745 B' ($g.Count -eq 8 -and $sum -eq 7774745) "count=$($g.Count) bytes=$sum"

# 8 ACL 仍 DENY
$acl1 = (icacls 'D:\G22_CENTER\03_Project_Memory') -join "`n"
$acl2 = (icacls 'D:\g20s2\docs') -join "`n"
Assert 'C02' '03_Project_Memory 仍含 (DENY)(D,DC)' ($acl1 -match 'DENY\)\s*\(D,DC\)') ''
Assert 'C03' 'g20s2\docs 仍含 (DENY)(D,DC)' ($acl2 -match 'DENY\)\s*\(D,DC\)') ''

# 9 无游戏进程（零启停自证）
$procs = @(Get-Process | Where-Object { $_.ProcessName -match '^(Auction|Coordinator|Mabi|CashShop|Login)' })
Assert 'C04' '无游戏服务进程（本轮零启停）' ($procs.Count -eq 0) "procs=$($procs.ProcessName -join ',')"

# 10 候选库关键实现存在、且不退回就地截断写
$gv = Join-Path $Root 'guard_v2.ps1'
$ia = Join-Path $Root 'id_alloc.ps1'
$gvt = if (Test-Path -LiteralPath $gv) { [IO.File]::ReadAllText($gv, [Text.Encoding]::UTF8) } else { '' }
$iat = if (Test-Path -LiteralPath $ia) { [IO.File]::ReadAllText($ia, [Text.Encoding]::UTF8) } else { '' }
Assert 'D01' 'guard_v2 存在代际发布与提交标记' ($gvt -match 'gen-publish' -and $gvt -match '\.ok') ''
Assert 'D02' 'guard_v2 不把就地截断写作为成功路径' (-not ($gvt -match "\`$method\s*=\s*'inplace-truncate'")) ''
Assert 'D03' 'id_alloc 有互斥+占号+共享读写' ($iat -match 'Get-NextId2' -and $iat -match 'id_reservations' -and $iat -match 'Add-TextAppend' -and $iat -match 'Get-TextShared') ''

# 11 MANIFEST / SHA256SUMS 存在
Assert 'E01' 'MANIFEST.csv 与 SHA256SUMS.txt 存在' ((Test-Path -LiteralPath (Join-Path $Root 'MANIFEST.csv')) -and (Test-Path -LiteralPath (Join-Path $Root 'SHA256SUMS.txt'))) ''

$n = $log.Count
$log.Add("---- G22-444 check：FAIL=$fail / 共 $n 条 ----")
$log | ForEach-Object { $_ }
[IO.File]::WriteAllText((Join-Path $Root 'check_result.txt'), (($log -join "`r`n") + "`r`n"), $utf8)
if ($fail -gt 0) { exit 1 } else { exit 0 }
