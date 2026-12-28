#Requires -Version 7.0
<# G22-444R-3 · check.ps1：生产零写入 + 正式 ACL 未解 + .guardtmp 未动 + 候选库结构与标记 + 证据行数与两轮复跑 + 盘点结论 + 文档齐全 #>
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-444R-3'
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

# 4) 候选库结构（函数齐备）
$txn = Get-Content -LiteralPath (Join-Path $root 'txn_lib3.ps1') -Raw -Encoding UTF8
$gv = Get-Content -LiteralPath (Join-Path $root 'guard_v5.ps1') -Raw -Encoding UTF8
foreach ($fn in @('Test-TxnFullConsistency3', 'Repair-TxnJournal3', 'Invoke-TxnLog3', 'Test-AbandonedErr',
                  'Get-EventRecs3', 'Get-LedgerRecs3', 'Get-ReservationRecs3', 'Get-JournalRecs3')) {
  [void](A "txn_lib3:$fn" 'True' ($txn -match ('function ' + [regex]::Escape($fn))))
}
foreach ($fn in @('Move-GuardOrphanToQuarantine3', 'Repair-GuardQuarantine3', 'Move-GuardOrphanToQuarantine', 'Read-GuardText3', 'Remove-GuardGeneration3')) {
  [void](A "guard_v5:$fn" 'True' ($gv -match ('function ' + [regex]::Escape($fn))))
}

# 5) 关键语义标记
foreach ($m in @('TXN-MISSING', 'RESERVATION-DONE-FAILED', 'JOURNAL-DONE-FAILED', 'TAKEOVER-REPAIR-BLOCKED', 'ADVISORY')) {
  [void](A "txn-lib3:marker:$m" 'True' ($txn -match [regex]::Escape($m)))
}
[void](A 'txn-lib3:release-suffix' 'True' ($txn -match [regex]::Escape('+RELEASE-FAILED')))
[void](A 'txn-lib3:single-exit' 'True' (($txn -match '\$result\.Code') -and ($txn -match '\$result\.ReleaseOk\s*=\s*\$false')))
[void](A 'txn-lib3:no-reserved-after-done' 'True' ($txn -match 'NO-RESERVED-AFTER-DONE|RsReserved'))
foreach ($m in @('GUARD5-DEPRECATED', 'RECORD-RECOVERED', 'DST-CONTENT-MISMATCH', 'BOTH-MISSING', 'RECOVERY-BLOCKED', 'RECOVERY-CONFLICT', 'SRC-DST-DUPLICATE', 'MANIFEST-TRUNCATED')) {
  [void](A "guard-v5:marker:$m" 'True' ($gv -match [regex]::Escape($m)))
}
[void](A 'guard-v5:old-entry-throws' 'True' ((Select-String -LiteralPath (Join-Path $root 'guard_v5.ps1') -Pattern 'throw\s+.GUARD5-DEPRECATED' | Measure-Object).Count -ge 1))

# 6) 候选库字节与哈希（与报告一致）
$expect = @(
  @('txn_lib3.ps1', 24872, 'E29CEC83569A182624C65CFD197FF16BEC4B81B561D065140BD69C1440678536'),
  @('guard_v5.ps1', 30911, '6F7886E062A5E730E0B03DC966A77C09702F83F9B12D074480CE01F2FE680914')
)
foreach ($e in $expect) {
  $fp = Join-Path $root $e[0]
  [void](A "cand:bytes:$($e[0])" $e[1] (Get-Item -LiteralPath $fp).Length)
  [void](A "cand:sha:$($e[0])" $e[2] (Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash.ToUpper())
}

# 7) 证据：断言行数与全绿
foreach ($pair in @(@('p1_consistency_v3_run1.csv', 107), @('p1_consistency_v3_run2.csv', 107), @('p0_quarantine_v3_run1.csv', 76), @('p0_quarantine_v3_run2.csv', 76))) {
  $rows = @(Import-Csv -LiteralPath (Join-Path $root ('evidence\' + $pair[0])))
  [void](A "csv-rows:$($pair[0])" $pair[1] $rows.Count)
  [void](A "csv-all-pass:$($pair[0])" 0 (@($rows | Where-Object { $_.Pass -ne 'True' }).Count))
}

# 8) 两轮复跑日志 + 第三轮 exit code
foreach ($rf in @(@('p1_run1.txt', 'P1R1', 107), @('p1_run2.txt', 'P1R2', 107), @('p0_run1.txt', 'P0R1', 76), @('p0_run2.txt', 'P0R2', 76))) {
  $txt = Get-Content -LiteralPath (Join-Path $root ('evidence\' + $rf[0])) -Raw
  $ok = ($txt -match ("$($rf[1]) ASSERTIONS=$($rf[2]) FAIL=0")) -and ($txt -match '(P1|P0): PASS')
  [void](A "rerun:$($rf[0])" 'True' $ok)
}
$ex = Get-Content -LiteralPath (Join-Path $root 'evidence\exit_codes_run3.txt') -Raw
[void](A 'exitcode:p1-run3' 'True' ($ex -match 'P1 run3 exit=0'))
[void](A 'exitcode:p0-run3' 'True' ($ex -match 'P0 run3 exit=0'))

# 9) mem 门禁
$mc = Get-Content -LiteralPath (Join-Path $root 'evidence\mem_check_result.txt') -Raw
$ms = Get-Content -LiteralPath (Join-Path $root 'evidence\mem_selfcheck_result.txt') -Raw
[void](A 'mem-check:pass' 'True' ($mc -match '完整性检查：PASS'))
[void](A 'mem-selfcheck:pass' 'True' ($ms -match 'selfcheck: PASS'))

# 10) 读者与旧入口盘点
$rf2 = @(Import-Csv -LiteralPath (Join-Path $root 'evidence\readers_files_v3.csv'))
$ri = @(Import-Csv -LiteralPath (Join-Path $root 'evidence\readers_inventory_v3.csv'))
$lc = @(Import-Csv -LiteralPath (Join-Path $root 'evidence\legacy_calls_v3.csv'))
[void](A 'readers:files-scanned' 17 $rf2.Count)
[void](A 'readers:lines' 33 $ri.Count)
[void](A 'readers:bypass-files' 9 (@($rf2 | Where-Object { $_.Class -eq 'BYPASS-CANDIDATE' -and [int]$_.ReaderLines -gt 0 }).Count))
[void](A 'readers:guarded-files' 2 (@($rf2 | Where-Object { $_.Class -like 'GUARDED*' }).Count))
[void](A 'legacy:calls' 0 $lc.Count)

# 11) 文档齐全
$docs = @('REPORT.md')
foreach ($d in @('01_事务全量反向盘点与状态机.md', '02_Mutex单一出口与释放失败矩阵.md', '03_隔离崩溃窗口与恢复状态机.md',
                 '04_代际文件误删防护能力矩阵.md', '05_读者入口与旧入口调用关系.md', '06_差异表风险与回滚.md',
                 '07_验收与两轮复跑记录.md', '08_BLOCKED与未测试清单.md')) {
  [void](A "doc:$d" 'True' (Test-Path -LiteralPath (Join-Path $root ('docs\' + $d))))
}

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
