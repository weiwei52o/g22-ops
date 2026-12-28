#Requires -Version 7.0
<# G22-444R-2 · check.ps1：生产不变 + 交付齐全 + 证据行数 + 候选函数 + 门禁输入 #>
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-444R-2'
$res = @()
function A([string]$name, $expected, $actual) {
  $pass = ("$expected" -eq "$actual")
  $script:res += [pscustomobject]@{ Assert = $name; Expected = "$expected"; Actual = "$actual"; Pass = $pass }
}

# 1) 生产哈希钉（6 件）
$pins = @(
  @('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md', 751193, '8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0'),
  @('D:\g20s2\docs\G20魔改知识档案.md', 2414466, '00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF'),
  @('D:\G22_CENTER\03_Project_Memory\_registry\events.jsonl', 4338858, '75C0E7DC1F2C3ABEEE991018BA603E8D2F8FB45C80885360171B586E5ADF80FE'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1', 8786, '38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1', 9122, '2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1', 2741, 'F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717')
)
foreach ($p in $pins) {
  $fi = Get-Item -LiteralPath $p[0] -Force
  [void](A "hash:$($fi.Name)" $p[2] (Get-FileHash -LiteralPath $p[0] -Algorithm SHA256).Hash.ToUpper())
  [void](A "bytes:$($fi.Name)" $p[1] $fi.Length)
}

# 2) 正式 ACL 未被解除
$acl1 = (icacls 'D:\G22_CENTER\03_Project_Memory') -join ' '
$acl2 = (icacls 'D:\g20s2\docs') -join ' '
[void](A 'acl:memory-deny' 'True' ($acl1 -match 'DENY\)\(D,DC\)'))
[void](A 'acl:docs-deny' 'True' ($acl2 -match 'DENY\)\(D,DC\)'))

# 3) 8 个正式 .guardtmp 未删未移
$g = @(Get-ChildItem -LiteralPath 'D:\G22_CENTER\03_Project_Memory', 'D:\g20s2\docs' -Recurse -Force -Filter '*.guardtmp' -ErrorAction SilentlyContinue)
[void](A 'guardtmp:count' 8 $g.Count)
[void](A 'guardtmp:bytes' 7774745 (($g | Measure-Object Length -Sum).Sum))

# 4) 候选库函数齐备
$txn = Get-Content -LiteralPath (Join-Path $root 'txn_lib2.ps1') -Raw -Encoding UTF8
$gv = Get-Content -LiteralPath (Join-Path $root 'guard_v4.ps1') -Raw -Encoding UTF8
foreach ($fn in @('Test-TxnConsistency2', 'Repair-TxnJournal2', 'Invoke-TxnLog2', 'Test-AbandonedErr')) {
  [void](A "txn_lib2:$fn" 'True' ($txn -match ('function ' + $fn)))
}
foreach ($fn in @('Move-GuardOrphanToQuarantine2', 'Repair-GuardQuarantine2')) {
  [void](A "guard_v4:$fn" 'True' ($gv -match ('function ' + $fn)))
}
[void](A 'txn_lib2:exact-association' 'True' ($txn -match '\$_\.Txn -eq \$s\.Txn -and \$_\.Id -eq \$s\.Id'))
[void](A 'txn_lib2:takeover-repair-code' 'True' ($txn -match 'TAKEOVER-REPAIR-BLOCKED'))
[void](A 'txn_lib2:release-suffix' 'True' ($txn -match '\+RELEASE-FAILED'))

# 5) 证据与两轮复跑
foreach ($pair in @(@('p1_consistency_abandoned.csv', 76), @('p0_readonly_quarantine.csv', 50))) {
  $rows = @(Import-Csv -LiteralPath (Join-Path $root ('evidence\' + $pair[0])))
  [void](A "csv-rows:$($pair[0])" $pair[1] $rows.Count)
  [void](A "csv-all-pass:$($pair[0])" 0 (@($rows | Where-Object { $_.Pass -ne 'True' }).Count))
}
foreach ($rf in @('p1_run1.txt', 'p1_run2.txt')) {
  $txt = Get-Content -LiteralPath (Join-Path $root ('evidence\' + $rf)) -Raw
  [void](A "rerun:$rf" 'True' ($txt -match 'P1-TOTAL=76 FAIL=0' -and $txt -match 'EXIT=0'))
}
foreach ($rf in @('p0_run1.txt', 'p0_run2.txt')) {
  $txt = Get-Content -LiteralPath (Join-Path $root ('evidence\' + $rf)) -Raw
  [void](A "rerun:$rf" 'True' ($txt -match 'P0-TOTAL=50 FAIL=0' -and $txt -match 'EXIT=0'))
}
$mc = Get-Content -LiteralPath (Join-Path $root 'evidence\mem_check_result.txt') -Raw
$ms = Get-Content -LiteralPath (Join-Path $root 'evidence\mem_selfcheck_result.txt') -Raw
[void](A 'mem-check:pass' 'True' ($mc -match '完整性检查：PASS'))
[void](A 'mem-selfcheck:pass' 'True' ($ms -match 'selfcheck: PASS'))

# 6) 读者盘点
$rl = @(Import-Csv -LiteralPath (Join-Path $root 'evidence\readers_inventory.csv'))
[void](A 'readers:files' 5 $rl.Count)
[void](A 'readers:must-migrate' 4 (@($rl | Where-Object { $_.Class -eq '必须迁移' }).Count))
[void](A 'readers:keep' 1 (@($rl | Where-Object { $_.Class -eq '可保留' }).Count))

# 7) 文档齐全
$docs = @('REPORT.md', '01_P1事务一致性与预留状态补正.md', '02_AbandonedMutex接管流程与结果码.md', '03_ReadOnly重定级与防护能力矩阵.md', '04_隔离事务化与恢复状态机.md', '05_读者入口静态盘点.md', '06_差异表风险与回滚.md', '07_验收与复跑记录.md')
foreach ($d in $docs) { [void](A "doc:$d" 'True' (Test-Path -LiteralPath (Join-Path $root $d))) }

$fail = @($res | Where-Object { -not $_.Pass })
$out = @()
$out += "CHECK ASSERTIONS=$($res.Count) FAIL=$($fail.Count)"
$res | ForEach-Object { $out += ("{0}  {1}  expected={2} actual={3}" -f $(if ($_.Pass) { 'PASS' } else { 'FAIL' }), $_.Assert, $_.Expected, $_.Actual) }
if ($fail.Count -gt 0) { $out += 'CHECK: FAIL' } else { $out += 'CHECK: PASS' }
$txt = ($out -join "`r`n") + "`r`n"
[IO.File]::WriteAllText((Join-Path $root 'check_result.txt'), $txt, (New-Object Text.UTF8Encoding($false)))
$txt
if ($fail.Count -eq 0) { exit 0 } else { exit 1 }
