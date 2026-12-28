#Requires -Version 7.0
<# G22-444R-4 · check.ps1：生产零写入 + 正式 ACL 未解 + .guardtmp 未动 + 候选库结构与标记 + 证据行数与三轮复跑 + 盘点结论 + 文档齐全 #>
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-444R-4'
$res = @()
function A([string]$name, $expected, $actual) {
  $script:res += [pscustomobject]@{ Assert = $name; Expected = "$expected"; Actual = "$actual"; Pass = ("$expected" -eq "$actual") }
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
$txn = Get-Content -LiteralPath (Join-Path $root 'txn_lib4.ps1') -Raw -Encoding UTF8
$gv = Get-Content -LiteralPath (Join-Path $root 'guard_v6.ps1') -Raw -Encoding UTF8
foreach ($fn in @('Get-LedgerLineTable4', 'Get-LedgerParse4', 'Get-LedgerRecs4', 'Test-TxnFullConsistency4',
                  'Repair-TxnJournal4', 'Invoke-TxnLog4', 'Test-AbandonedErr', 'Get-EventRecs3',
                  'Get-ReservationRecs3', 'Get-JournalRecs3')) {
  [void](A "txn_lib4:$fn" 'True' ($txn -match ('function ' + [regex]::Escape($fn))))
}
foreach ($fn in @('Move-GuardOrphanToQuarantine4', 'Repair-GuardQuarantine4', 'Move-GuardOrphanToQuarantine3', 'Repair-GuardQuarantine3',
                  'Get-QProblemKey', 'Get-QProblemMap', 'Add-QProblemOnce', 'Clear-QProblemOnce', 'Get-QItemKnownProblems',
                  'Read-GuardText3', 'Remove-GuardGeneration3')) {
  [void](A "guard_v6:$fn" 'True' ($gv -match ('function ' + [regex]::Escape($fn))))
}
# v3 旧实现体必须已删除，只留抛错桩
[void](A 'guard_v6:single-move3-def' 1 ((Select-String -LiteralPath (Join-Path $root 'guard_v6.ps1') -Pattern '^function Move-GuardOrphanToQuarantine3 \{' | Measure-Object).Count))
[void](A 'guard_v6:single-repair3-def' 1 ((Select-String -LiteralPath (Join-Path $root 'guard_v6.ps1') -Pattern '^function Repair-GuardQuarantine3 \{' | Measure-Object).Count))
[void](A 'guard_v6:move3-throws' 'True' ($gv -match "Move-GuardOrphanToQuarantine3[\s\S]{0,200}GUARD6-DEPRECATED"))
[void](A 'guard_v6:repair3-throws' 'True' ($gv -match "Repair-GuardQuarantine3[\s\S]{0,200}GUARD6-DEPRECATED"))

# 5) 关键语义标记
foreach ($m in @('LEDGER-UNPARSABLE', 'LEDGER-TRUNCATED', 'LEDGER-COVERAGE-MISMATCH', 'AllRecordsAccounted',
                 'CoverageReconciled', 'LedgerCoverage', 'TXN-MISSING', 'RESERVATION-DONE-FAILED', 'JOURNAL-DONE-FAILED',
                 'TAKEOVER-REPAIR-BLOCKED', 'ADVISORY', '+RELEASE-FAILED')) {
  [void](A "txn_lib4:marker:$m" 'True' ($txn -match [regex]::Escape($m)))
}
foreach ($m in @('GUARD6-DEPRECATED', 'MOVED-DST-MISSING', 'MOVED-DST-LEN-MISMATCH', 'MOVED-DST-SHA-MISMATCH',
                 'MOVED-SRC-RESURFACED', 'RECOVERY-CLEARED', 'RECOVERY-CONFLICT', 'RECOVERY-BLOCKED', 'Unverified')) {
  [void](A "guard_v6:marker:$m" 'True' ($gv -match [regex]::Escape($m)))
}
[void](A 'guard_v6:reverse-check' 'True' ($gv -match '\$unverified -gt 0'))
[void](A 'guard_v6:stable-key' 'True' (($gv -match "'\{0\}\|\{1\}\|\{2\}\|\{3\}\|\{4\}\|\{5\}'")))

# 6) 证据：断言数与全绿（三轮）
foreach ($pair in @(@('p1_consistency_v4_run1.csv', 65), @('p1_consistency_v4_run2.csv', 65), @('p1_consistency_v4_run3.csv', 65),
                    @('p0_quarantine_v4_run1.csv', 78), @('p0_quarantine_v4_run2.csv', 78), @('p0_quarantine_v4_run3.csv', 78))) {
  $rows = @(Import-Csv -LiteralPath (Join-Path $root ('evidence\' + $pair[0])))
  [void](A "csv-rows:$($pair[0])" $pair[1] $rows.Count)
  [void](A "csv-all-pass:$($pair[0])" 0 (@($rows | Where-Object { $_.Pass -ne 'True' }).Count))
}
foreach ($lg in @(@('p1_run1.log', 'P1V4R1'), @('p1_run2.log', 'P1V4R2'), @('p1_run3.log', 'P1V4R3'),
                  @('p0_run1.log', 'P0V4R1'), @('p0_run2.log', 'P0V4R2'), @('p0_run3.log', 'P0V4R3'))) {
  $txt = Get-Content -LiteralPath (Join-Path $root ('evidence\' + $lg[0])) -Raw
  $ok = ($txt -match ("$($lg[1]) ASSERTIONS=\d+ FAIL=0")) -and ($txt -match 'EXITCODE=0')
  [void](A "rerun:$($lg[0])" 'True' $ok)
}
$ex = Get-Content -LiteralPath (Join-Path $root 'evidence\exit_codes_v4.txt') -Raw
[void](A 'exitcodes:all-zero' 'True' (($ex -match 'p1R1=0') -and ($ex -match 'p0R3=0') -and ($ex -notmatch '=[1-9]')))

# 7) mem 门禁
$mc = Get-Content -LiteralPath (Join-Path $root 'evidence\mem_check_result.txt') -Raw
$ms = Get-Content -LiteralPath (Join-Path $root 'evidence\mem_selfcheck_result.txt') -Raw
[void](A 'mem-check:pass' 'True' ($mc -match '完整性检查：PASS'))
[void](A 'mem-selfcheck:pass' 'True' ($ms -match 'selfcheck: PASS'))

# 8) 读者与旧入口盘点
$rf2 = @(Import-Csv -LiteralPath (Join-Path $root 'evidence\readers_files_v4.csv'))
$ri = @(Import-Csv -LiteralPath (Join-Path $root 'evidence\readers_inventory_v4.csv'))
$lc = @(Import-Csv -LiteralPath (Join-Path $root 'evidence\legacy_calls_v4.csv'))
[void](A 'readers:files-scanned' 17 $rf2.Count)
[void](A 'readers:lines' 33 $ri.Count)
[void](A 'readers:bypass-files' 9 (@($rf2 | Where-Object { $_.Class -eq 'BYPASS-CANDIDATE' -and [int]$_.ReaderLines -gt 0 }).Count))
[void](A 'readers:guarded-files' 2 (@($rf2 | Where-Object { $_.Class -like 'GUARDED*' }).Count))
[void](A 'legacy:calls' 0 $lc.Count)

# 9) 文档齐全
[void](A 'doc:REPORT' 'True' (Test-Path -LiteralPath (Join-Path $root 'REPORT.md')))
foreach ($d in @('01_根因与补正设计.md', '02_候选代码与差异.md', '03_故障注入与用例映射.md', '04_状态机.md',
                 '05_防护能力矩阵.md', '06_读者入口盘点.md', '07_BLOCKED与未测试清单.md', '08_交付清单与回滚.md')) {
  [void](A "doc:$d" 'True' (Test-Path -LiteralPath (Join-Path $root ('docs\' + $d))))
}

# 10) MANIFEST 与 SHA256SUMS 自洽
$man = @(Import-Csv -LiteralPath (Join-Path $root 'MANIFEST.csv'))
$sums = @(Get-Content -LiteralPath (Join-Path $root 'SHA256SUMS.txt') -Encoding UTF8 | Where-Object { $_.Trim() })
[void](A 'manifest:rows-eq-sums' $man.Count $sums.Count)
[void](A 'manifest:no-sandbox' 0 (@($man | Where-Object { $_.Path -like 'sandbox*' }).Count))

$fail = @($res | Where-Object { -not $_.Pass })
$out = @()
$out += "CHECK ASSERTIONS=$($res.Count) FAIL=$($fail.Count)"
$res | ForEach-Object { $out += ("{0}  {1}  expected={2} actual={3}" -f $(if ($_.Pass) { 'PASS' } else { 'FAIL' }), $_.Assert, $_.Expected, $_.Actual) }
if ($fail.Count -gt 0) { $out += 'CHECK: FAIL' } else { $out += 'CHECK: PASS' }
$txt = ($out -join "`r`n") + "`r`n"
[IO.File]::WriteAllText((Join-Path $root 'check_result.txt'), $txt, (New-Object Text.UTF8Encoding($false)))
$out | Select-Object -First 1
$out | Select-Object -Last 1
$fail | ForEach-Object { "FAILED: $($_.Assert) expected=$($_.Expected) actual=$($_.Actual)" }
if ($fail.Count -eq 0) { exit 0 } else { exit 1 }
