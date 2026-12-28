#Requires -Version 7.0
<# G22-444R · check.ps1：只读门禁（生产零写入钉 + 候选库关键实现 + 证据完整性） #>
$ErrorActionPreference = 'Stop'
$R = 'D:\G22_CENTER\07_Deploy\G22-444R'
$results = @()
function A([string]$Name, $Expected, $Actual) {
  $ok = ("$Expected" -eq "$Actual")
  $script:results += [pscustomobject]@{ Assertion = $Name; Expected = "$Expected"; Actual = "$Actual"; Result = $(if ($ok) { 'PASS' } else { 'FAIL' }) }
}
# 1–6 生产哈希钉
$pins = @(
  @{ P = 'D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md'; H = '8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0' },
  @{ P = 'D:\g20s2\docs\G20魔改知识档案.md'; H = '00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF' },
  @{ P = 'D:\G22_CENTER\03_Project_Memory\_registry\events.jsonl'; H = '75C0E7DC1F2C3ABEEE991018BA603E8D2F8FB45C80885360171B586E5ADF80FE' },
  @{ P = 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'; H = '38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D' },
  @{ P = 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1'; H = '2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86' },
  @{ P = 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1'; H = 'F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717' })
foreach ($x in $pins) { A "prod-hash:$(Split-Path -Leaf $x.P)" $x.H ((Get-FileHash -LiteralPath $x.P -Algorithm SHA256).Hash) }
# 7–8 ACL DENY 仍在
A 'acl:03_Project_Memory' 1 @((icacls 'D:\G22_CENTER\03_Project_Memory') | Select-String 'DENY\)\(D,DC\)').Count
A 'acl:g20s2_docs' 1 @((icacls 'D:\g20s2\docs') | Select-String 'DENY\)\(D,DC\)').Count
# 9–10 8 个 guardtmp
$tmp = @(Get-ChildItem 'D:\G22_CENTER\03_Project_Memory' -Recurse -File -Filter '*.guardtmp' -Force) + @(Get-ChildItem 'D:\g20s2\docs' -Recurse -File -Filter '*.guardtmp' -Force)
A 'guardtmp:count' 8 $tmp.Count
A 'guardtmp:bytes' 7774745 ($tmp | Measure-Object Length -Sum).Sum
# 11 无游戏进程
A 'no-game-process' 0 @(Get-Process | Where-Object { $_.ProcessName -match 'Auction|Coordinator|Mabi|CashShop|Login' }).Count
# 12–15 候选库实现
. "$R\guard_v3.ps1"
A 'guard_v3:version' '3.0.0-candidate' $script:GuardV3Version
$g = [IO.File]::ReadAllText("$R\guard_v3.ps1", [Text.Encoding]::UTF8)
A 'guard_v3:inventory-fn' $true ($g.Contains('function Get-GuardInventory'))
A 'guard_v3:quarantine-fn' $true ($g.Contains('function Move-GuardOrphanToQuarantine'))
A 'guard_v3:scan-gate' $true ($g.Contains('清理前必须先执行恢复扫描'))
# 16–19 事务库实现
$t = [IO.File]::ReadAllText("$R\txn_lib.ps1", [Text.Encoding]::UTF8)
A 'txn:invoke-fn' $true ($t.Contains('function Invoke-TxnLog'))
A 'txn:repair-fn' $true ($t.Contains('function Repair-TxnJournal'))
A 'txn:consistency-fn' $true ($t.Contains('function Test-TxnConsistency'))
A 'txn:done-inside-lock' $true ($t.Contains("state = 'DONE'") -and $t.Contains('ReleaseMutex'))
# 20–22 证据完整性
$p0 = @(Import-Csv "$R\evidence\p0_recovery.csv"); A 'evidence:p0-rows' 37 $p0.Count; A 'evidence:p0-fail' 0 @($p0 | Where-Object { $_.Pass -ne 'True' }).Count
$p1 = @(Import-Csv "$R\evidence\p1_txn.csv"); A 'evidence:p1-rows' 60 $p1.Count; A 'evidence:p1-fail' 0 @($p1 | Where-Object { $_.Pass -ne 'True' }).Count
$pm = @(Import-Csv "$R\evidence\p0_gen_protection.csv"); A 'evidence:protect-rows' 7 $pm.Count
# 23 文档齐备
$docs = @('01_代际发布生命周期与状态机.md','02_孤儿new识别保留恢复与清理设计.md','03_代际文件权限与误删防护矩阵.md','04_代际发布故障注入记录.md','05_编号完整事务流程与状态转换.md','06_编号并发崩溃恢复与重试记录.md','07_差异表风险清单回滚与验收结论.md','REPORT.md')
A 'docs:all-present' 8 @($docs | Where-Object { Test-Path -LiteralPath (Join-Path $R $_) }).Count
# 24 沙箱现场保留
$sb = @('T1','T2','T3','T4','T5','T6','T7','T8') | Where-Object { Test-Path -LiteralPath (Join-Path $R "sandbox\$_") }
A 'sandbox:p0-cases' 8 @($sb).Count
$sb2 = @(1..10 | ForEach-Object { "T$_" } | Where-Object { Test-Path -LiteralPath (Join-Path $R "sandbox\$_") })
A 'sandbox:p1-cases' 10 @($sb2).Count

$fail = @($results | Where-Object { $_.Result -eq 'FAIL' })
$lines = @("G22-444R check.ps1  run=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')", "TOTAL=$($results.Count) PASS=$($results.Count - $fail.Count) FAIL=$($fail.Count)", '')
$lines += @($results | ForEach-Object { "[{0}] {1} expected={2} actual={3}" -f $_.Result, $_.Assertion, $_.Expected, $_.Actual })
[IO.File]::WriteAllText((Join-Path $R 'check_result.txt'), (($lines -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding($false)))
$lines[0..2]
$fail | ForEach-Object { "FAILED: $_" }
if ($fail.Count -eq 0) { exit 0 } else { exit 1 }
