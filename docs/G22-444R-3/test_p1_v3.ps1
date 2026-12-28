#Requires -Version 7.0
<#
  G22-444R-3 · P1 事务全量一致性 + Mutex 单一出口/释放失败 故障注入
  产出：evidence\p1_consistency_v3.csv（Case,Check,Expected,Actual,Pass）+ 控制台摘要
  用法：pwsh -NoProfile -File test_p1_v3.ps1 [-Round N]
#>
param([int]$Round = 1)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'txn_lib3.ps1')
$script:Sand = Join-Path $here 'sandbox'
$script:Results = @()
function T([string]$case, [string]$check, $exp, $act) {
  $ok = ("$exp" -eq "$act")
  $script:Results += [pscustomobject]@{ Case = $case; Check = $check; Expected = "$exp"; Actual = "$act"; Pass = $ok }
  if (-not $ok) { Write-Host ("  FAIL [{0}] {1} expected={2} actual={3}" -f $case, $check, $exp, $act) -ForegroundColor Red }
}
function New-R3([string]$Name) {
  $d = Join-Path $script:Sand ('p1\' + $Name + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
  New-Item -ItemType Directory -Path $d -Force | Out-Null
  [void](Get-MemPaths3 $d)
  return $d
}
function PutL([string]$Path, [string[]]$Lines) { [IO.File]::WriteAllText($Path, (($Lines -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false))) }
function PutJ([string]$Root, $Objs) { PutL (Get-MemPaths3 $Root).Journal @($Objs | ForEach-Object { ($_ | ConvertTo-Json -Compress -Depth 6) }) }
function PutRs([string]$Root, $Objs) { PutL (Get-MemPaths3 $Root).Reservations @($Objs | ForEach-Object { ($_ | ConvertTo-Json -Compress -Depth 6) }) }
function PutEv([string]$Root, $Objs) { PutL (Get-MemPaths3 $Root).Events @($Objs | ForEach-Object { ($_ | ConvertTo-Json -Compress -Depth 6) }) }
function PutLg([string]$Root, [string[]]$Lines) { [IO.File]::WriteAllText((Get-MemPaths3 $Root).Ledger, (($Lines -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding($false))) }
function Ln([string]$Path) { if (-not (Test-Path -LiteralPath $Path)) { return 0 }; return @(((Get-Content -LiteralPath $Path -Raw) -split "`n") | Where-Object { $_.Trim() }).Count }
function RowOf($Full, [string]$Txn) { return @($Full.Rows | Where-Object { $_.Txn -eq $Txn }) }
$ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'
$pwshExe = (Get-Process -Id $PID).Path
$child = Join-Path $here 'child_txn3.ps1'

Write-Host "== P1 Round $Round ==" -ForegroundColor Cyan

# ---------- A 组：四源反向盘点与总量对账 ----------
# A01 干净事务
$r = New-R3 'a01-clean'
$res = Invoke-TxnLog3 -Root $r -Title 'clean'
T 'A01' 'invoke.code' 'DONE' $res.Code
$f = Test-TxnFullConsistency3 -Root $r
T 'A01' 'invoke.releaseok' 'True' $res.ReleaseOk
T 'A01' 'full.reconciled' 'True' $f.Reconciled
T 'A01' 'full.ok' '1' $f.Ok
T 'A01' 'full.rows' '1' $f.Total

# A02 事件孤儿（有事件无 journal）
$r = New-R3 'a02-event-orphan'
PutJ $r @([ordered]@{ txn = 'aaa100000001'; id = 'CHG-20261228-001'; state = 'RESERVED' }, [ordered]@{ txn = 'aaa100000001'; id = 'CHG-20261228-001'; state = 'DONE' })
PutRs $r @([ordered]@{ id = 'CHG-20261228-001'; type = 'CHG'; txn = 'aaa100000001'; state = 'RESERVED' }, [ordered]@{ id = 'CHG-20261228-001'; type = 'CHG'; txn = 'aaa100000001'; state = 'DONE' })
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-001'; txn = 'aaa100000001' }, [ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-777'; txn = 'bbb200000002' })
PutLg $r @('', '### CHG-20261228-001 x', '- 事务：aaa100000001')
$f = Test-TxnFullConsistency3 -Root $r
$row = @(RowOf $f 'bbb200000002')
T 'A02' 'rows.found' '1' $row.Count
T 'A02' 'problem.event-no-journal' 'True' ($row[0].Problems -match 'EVENT-NO-JOURNAL')
T 'A02' 'reconciled' 'True' $f.Reconciled

# A03 预留孤儿
$r = New-R3 'a03-rs-orphan'
PutJ $r @([ordered]@{ txn = 'ccc300000003'; id = 'CHG-20261228-003'; state = 'DONE' })
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-003'; txn = 'ccc300000003' })
PutLg $r @('', '### CHG-20261228-003 x', '- 事务：ccc300000003')
PutRs $r @([ordered]@{ id = 'CHG-20261228-003'; txn = 'ccc300000003'; state = 'RESERVED' }, [ordered]@{ id = 'CHG-20261228-003'; txn = 'ccc300000003'; state = 'DONE' }, [ordered]@{ id = 'CHG-20261228-999'; txn = 'ddd400000004'; state = 'RESERVED' })
$f = Test-TxnFullConsistency3 -Root $r
$row = @(RowOf $f 'ddd400000004')
T 'A03' 'problem.reservation-no-journal' 'True' ($row[0].Problems -match 'RESERVATION-NO-JOURNAL')
T 'A03' 'verdict.defect' 'DEFECT' $row[0].Verdict

# A04 台账孤儿
$r = New-R3 'a04-ledger-orphan'
PutJ $r @([ordered]@{ txn = 'eee500000005'; id = 'CHG-20261228-005'; state = 'DONE' })
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-005'; txn = 'eee500000005' })
PutRs $r @([ordered]@{ id = 'CHG-20261228-005'; txn = 'eee500000005'; state = 'RESERVED' }, [ordered]@{ id = 'CHG-20261228-005'; txn = 'eee500000005'; state = 'DONE' })
PutLg $r @('', '### CHG-20261228-005 x', '- 事务：eee500000005', '', '### CHG-20261228-888 y', '- 事务：fff600000006')
$f = Test-TxnFullConsistency3 -Root $r
$row = @(RowOf $f 'fff600000006')
T 'A04' 'problem.ledger-no-journal' 'True' ($row[0].Problems -match 'LEDGER-NO-JOURNAL')
T 'A04' 'reconciled' 'True' $f.Reconciled

# A05 journal 独有（三类缺失）
$r = New-R3 'a05-journal-only'
PutJ $r @([ordered]@{ txn = 'ggg700000007'; id = 'CHG-20261228-007'; state = 'RESERVED' }, [ordered]@{ txn = 'ggg700000007'; id = 'CHG-20261228-007'; state = 'DONE' })
$f = Test-TxnFullConsistency3 -Root $r
$row = @(RowOf $f 'ggg700000007')
T 'A05' 'no-event' 'True' ($row[0].Problems -match 'JOURNAL-NO-EVENT')
T 'A05' 'no-ledger' 'True' ($row[0].Problems -match 'JOURNAL-NO-LEDGER')
T 'A05' 'no-reservation' 'True' ($row[0].Problems -match 'JOURNAL-NO-RESERVATION')
$before = Ln (Get-MemPaths3 $r).Journal
$rep = Repair-TxnJournal3 -Root $r
T 'A05' 'repair.blocked' 'REPAIR-BLOCKED' $rep.Code
T 'A05' 'repair.no-write' $before (Ln (Get-MemPaths3 $r).Journal)
$rep2 = Repair-TxnJournal3 -Root $r
T 'A05' 'repair.idempotent' 'REPAIR-BLOCKED' $rep2.Code

# A06 同编号不同 txn
$r = New-R3 'a06-collision'
PutJ $r @([ordered]@{ txn = 'hhh800000008'; id = 'CHG-20261228-008'; state = 'RESERVED' }, [ordered]@{ txn = 'hhh800000008'; id = 'CHG-20261228-008'; state = 'DONE' })
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-008'; txn = 'hhh800000008' })
PutLg $r @('', '### CHG-20261228-008 x', '- 事务：hhh800000008')
PutRs $r @([ordered]@{ id = 'CHG-20261228-008'; txn = 'hhh800000008'; state = 'RESERVED' }, [ordered]@{ id = 'CHG-20261228-008'; txn = 'iii900000009'; state = 'DONE' })
$f = Test-TxnFullConsistency3 -Root $r
T 'A06' 'problem.collision' 'True' ((@($f.Rows | Where-Object { $_.Problems -match 'ID-COLLISION-DIFFERENT-TXN' })).Count -ge 1)
$j0 = Ln (Get-MemPaths3 $r).Journal; $s0 = Ln (Get-MemPaths3 $r).Reservations
$rep = Repair-TxnJournal3 -Root $r
T 'A06' 'repair.blocked' 'REPAIR-BLOCKED' $rep.Code
T 'A06' 'journal.untouched' $j0 (Ln (Get-MemPaths3 $r).Journal)
T 'A06' 'reservations.untouched' $s0 (Ln (Get-MemPaths3 $r).Reservations)

# A07 有 DONE 无 RESERVED（禁止回填 RESERVED）
$r = New-R3 'a07-done-no-reserved'
PutJ $r @([ordered]@{ txn = 'fa1000000010'; id = 'CHG-20261228-010'; state = 'RESERVED' }, [ordered]@{ txn = 'fa1000000010'; id = 'CHG-20261228-010'; state = 'DONE' })
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-010'; txn = 'fa1000000010' })
PutLg $r @('', '### CHG-20261228-010 x', '- 事务：fa1000000010')
PutRs $r @([ordered]@{ id = 'CHG-20261228-010'; txn = 'fa1000000010'; state = 'DONE' })
$f = Test-TxnFullConsistency3 -Root $r
$row = @(RowOf $f 'fa1000000010')
T 'A07' 'problem.done-no-reserved' 'True' ($row[0].Problems -match 'RESERVATION-DONE-WITHOUT-RESERVED')
$s0 = Ln (Get-MemPaths3 $r).Reservations
$rep = Repair-TxnJournal3 -Root $r
T 'A07' 'repair.blocked' 'REPAIR-BLOCKED' $rep.Code
T 'A07' 'no-reserved-appended' $s0 (Ln (Get-MemPaths3 $r).Reservations)
$rsLines = @(Get-Content -LiteralPath (Get-MemPaths3 $r).Reservations | Where-Object { $_.Trim() })
T 'A07' 'no-reserved-state-line' '0' (@($rsLines | Where-Object { $_ -match '"state":"RESERVED"' }).Count)

# A08 重复 RESERVED
$r = New-R3 'a08-dup-reserved'
PutJ $r @([ordered]@{ txn = 'fb1100000011'; id = 'CHG-20261228-011'; state = 'RESERVED' }, [ordered]@{ txn = 'fb1100000011'; id = 'CHG-20261228-011'; state = 'DONE' })
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-011'; txn = 'fb1100000011' })
PutLg $r @('', '### CHG-20261228-011 x', '- 事务：fb1100000011')
PutRs $r @([ordered]@{ id = 'CHG-20261228-011'; txn = 'fb1100000011'; state = 'RESERVED' }, [ordered]@{ id = 'CHG-20261228-011'; txn = 'fb1100000011'; state = 'RESERVED' }, [ordered]@{ id = 'CHG-20261228-011'; txn = 'fb1100000011'; state = 'DONE' })
$f = Test-TxnFullConsistency3 -Root $r
$row = @(RowOf $f 'fb1100000011')
T 'A08' 'problem.dup-reserved' 'True' ($row[0].Problems -match 'RESERVATION-RESERVED-DUPLICATE')
T 'A08' 'verdict.blocked' 'BLOCKED' $row[0].Verdict

# A09 重复事件
$r = New-R3 'a09-dup-event'
PutJ $r @([ordered]@{ txn = 'fc1200000012'; id = 'CHG-20261228-012'; state = 'RESERVED' }, [ordered]@{ txn = 'fc1200000012'; id = 'CHG-20261228-012'; state = 'DONE' })
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-012'; txn = 'fc1200000012' }, [ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-012'; txn = 'fc1200000012' })
PutLg $r @('', '### CHG-20261228-012 x', '- 事务：fc1200000012')
PutRs $r @([ordered]@{ id = 'CHG-20261228-012'; txn = 'fc1200000012'; state = 'RESERVED' }, [ordered]@{ id = 'CHG-20261228-012'; txn = 'fc1200000012'; state = 'DONE' })
$f = Test-TxnFullConsistency3 -Root $r
$row = @(RowOf $f 'fc1200000012')
T 'A09' 'problem.dup-event' 'True' ($row[0].Problems -match 'EVENT-DUPLICATE')

# A10 截断/不可解析 journal 行必须进入盘点且对账不漏
$r = New-R3 'a10-truncated'
PutL (Get-MemPaths3 $r).Journal @('{"txn":"t9","state":"RES')
$f = Test-TxnFullConsistency3 -Root $r
T 'A10' 'unparsable-row' '1' (@($f.Rows | Where-Object { $_.Problems -match 'JOURNAL-UNPARSABLE' }).Count)
T 'A10' 'reconciled' 'True' $f.Reconciled
T 'A10' 'journal-source' '1' $f.Accounting.JournalSource

# A11 预留只有 RESERVED（可修：按顺序补 DONE）
$r = New-R3 'a11-stale-reserved'
PutJ $r @([ordered]@{ txn = 'fd1300000013'; id = 'CHG-20261228-013'; state = 'RESERVED' }, [ordered]@{ txn = 'fd1300000013'; id = 'CHG-20261228-013'; state = 'VERIFIED' }, [ordered]@{ txn = 'fd1300000013'; id = 'CHG-20261228-013'; state = 'DONE' })
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-013'; txn = 'fd1300000013' })
PutLg $r @('', '### CHG-20261228-013 x', '- 事务：fd1300000013')
PutRs $r @([ordered]@{ id = 'CHG-20261228-013'; txn = 'fd1300000013'; state = 'RESERVED' })
$f = Test-TxnFullConsistency3 -Root $r
T 'A11' 'problem.stale' 'True' ((@(RowOf $f 'fd1300000013'))[0].Problems -match 'RESERVATION-STALE-RESERVED')
$rep = Repair-TxnJournal3 -Root $r
T 'A11' 'repair.repaired' 'REPAIRED' $rep.Code
$states = @(Get-Content -LiteralPath (Get-MemPaths3 $r).Reservations | Where-Object { $_.Trim() } | ForEach-Object { ($_ | ConvertFrom-Json).state })
T 'A11' 'order.reserved-first' 'RESERVED' $states[0]
T 'A11' 'order.done-last' 'DONE' $states[-1]
T 'A11' 'states.count' '2' $states.Count
$s1 = Ln (Get-MemPaths3 $r).Reservations
$rep2 = Repair-TxnJournal3 -Root $r
T 'A11' 'second.repair-none' 'REPAIR-NONE' $rep2.Code
T 'A11' 'second.no-write' $s1 (Ln (Get-MemPaths3 $r).Reservations)
T 'A11' 'now-ok' '0' ((Test-TxnFullConsistency3 -Root $r).Defect + (Test-TxnFullConsistency3 -Root $r).Blocked.Count)

# A12 事件/台账缺失但有 payload（可修）
$r = New-R3 'a12-payload-repair'
$evLine = ([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-014'; title = 'payload'; txn = 'fe1400000014' } | ConvertTo-Json -Compress)
$lgText = "`r`n### CHG-20261228-014 payload`r`n- 事务：fe1400000014`r`n"
PutJ $r @([ordered]@{ txn = 'fe1400000014'; id = 'CHG-20261228-014'; state = 'RESERVED'; event_line = $evLine; ledger_text = $lgText }, [ordered]@{ txn = 'fe1400000014'; id = 'CHG-20261228-014'; state = 'DONE' })
PutRs $r @([ordered]@{ id = 'CHG-20261228-014'; txn = 'fe1400000014'; state = 'RESERVED' }, [ordered]@{ id = 'CHG-20261228-014'; txn = 'fe1400000014'; state = 'DONE' })
$f = Test-TxnFullConsistency3 -Root $r
T 'A12' 'defect.not-blocked' 'DEFECT' ((@(RowOf $f 'fe1400000014'))[0].Verdict)
$rep = Repair-TxnJournal3 -Root $r
T 'A12' 'repair.repaired' 'REPAIRED' $rep.Code
$f2 = Test-TxnFullConsistency3 -Root $r
T 'A12' 'event.count' '1' ((@(RowOf $f2 'fe1400000014'))[0].Event)
T 'A12' 'ledger.count' '1' ((@(RowOf $f2 'fe1400000014'))[0].Ledger)
T 'A12' 'verdict.ok' 'OK' ((@(RowOf $f2 'fe1400000014'))[0].Verdict)
$rep2 = Repair-TxnJournal3 -Root $r
T 'A12' 'second.repair-none' 'REPAIR-NONE' $rep2.Code

# A13 状态倒退（DONE 之后又有 RESERVED）
$r = New-R3 'a13-regression'
PutJ $r @([ordered]@{ txn = 'ff1500000015'; id = 'CHG-20261228-015'; state = 'RESERVED' }, [ordered]@{ txn = 'ff1500000015'; id = 'CHG-20261228-015'; state = 'DONE' })
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-015'; txn = 'ff1500000015' })
PutLg $r @('', '### CHG-20261228-015 x', '- 事务：ff1500000015')
PutRs $r @([ordered]@{ id = 'CHG-20261228-015'; txn = 'ff1500000015'; state = 'DONE' }, [ordered]@{ id = 'CHG-20261228-015'; txn = 'ff1500000015'; state = 'RESERVED' })
$f = Test-TxnFullConsistency3 -Root $r
T 'A13' 'problem.regression' 'True' ((@(RowOf $f 'ff1500000015'))[0].Problems -match 'RESERVATION-REGRESSION')

# A14 混合根总量对账（含孤儿/截断/干净事务）
$r = New-R3 'a14-mixed'
$null = Invoke-TxnLog3 -Root $r -Title 'ok-one'
Add-Content -LiteralPath (Get-MemPaths3 $r).Events -Value ('{"ts":"' + $ts + '","type":"CHG","id":"CHG-20261228-501","txn":"ac2100000021"}')
Add-Content -LiteralPath (Get-MemPaths3 $r).Reservations -Value ('{"id":"CHG-20261228-502","txn":"ac2200000022","state":"RESERVED"}')
Add-Content -LiteralPath (Get-MemPaths3 $r).Ledger -Value "`r`n### CHG-20261228-503 orphan`r`n- 事务：ac2300000023"
Add-Content -LiteralPath (Get-MemPaths3 $r).Journal -Value '{"txn":"ac2400000024","state":"DO'
$f = Test-TxnFullConsistency3 -Root $r
T 'A14' 'reconciled' 'True' $f.Reconciled
T 'A14' 'ev.source=attr' $f.Accounting.EventSource $f.Accounting.EventAttributed
T 'A14' 'lg.source=attr' $f.Accounting.LedgerSource $f.Accounting.LedgerAttributed
T 'A14' 'rs.source=attr' $f.Accounting.ReservationSource $f.Accounting.ReservationAttributed
T 'A14' 'jn.source=attr' $f.Accounting.JournalSource $f.Accounting.JournalAttributed
T 'A14' 'defects-and-blocked' 'True' (($f.Defect + $f.Blocked.Count) -ge 3)

# A15 台账记录缺 txn 字段（历史遗留）→ 只提示 ADVISORY，不进修复队列
$r = New-R3 'a15-advisory'
PutJ $r @([ordered]@{ txn = 'ad2500000025'; id = 'CHG-20261228-025'; state = 'RESERVED' }, [ordered]@{ txn = 'ad2500000025'; id = 'CHG-20261228-025'; state = 'DONE' })
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-025'; txn = 'ad2500000025' })
PutLg $r @('', '### CHG-20261228-025 x', '- 事务：aa')   # 事务号短于 8 位十六进制，解析不到
PutRs $r @([ordered]@{ id = 'CHG-20261228-025'; txn = 'ad2500000025'; state = 'RESERVED' }, [ordered]@{ id = 'CHG-20261228-025'; txn = 'ad2500000025'; state = 'DONE' })
$f = Test-TxnFullConsistency3 -Root $r
T 'A15' 'problem.txn-missing' 'True' ((@(RowOf $f 'ad2500000025'))[0].Problems -match 'TXN-MISSING')
T 'A15' 'verdict.advisory' 'ADVISORY' ((@(RowOf $f 'ad2500000025'))[0].Verdict)
$rep = Repair-TxnJournal3 -Root $r
T 'A15' 'repair.none' 'REPAIR-NONE' $rep.Code
T 'A15' 'reconciled' 'True' $f.Reconciled

# ---------- B 组：Mutex 单一出口 / abandoned 接管 / 释放失败 ----------
# B01 正常提交
$r = New-R3 'b01-normal'
$res = Invoke-TxnLog3 -Root $r -Title 'b01'
T 'B01' 'code' 'DONE' $res.Code
T 'B01' 'stage' 'JDONE' $res.Stage
T 'B01' 'releaseok' 'True' $res.ReleaseOk
$f = Test-TxnFullConsistency3 -Root $r
T 'B01' 'consistency.ok' '1' $f.Ok

# B02 普通超时（子进程持锁不放）
$r = New-R3 'b02-timeout'
$keeper = New-Object Threading.Mutex($false, (Get-TxnMutexName3 $r))
$marker = Join-Path $r 'held.txt'
$p = Start-Process -FilePath $pwshExe -ArgumentList @('-NoProfile', '-File', $child, '-Root', $r, '-Mode', 'hold', '-HoldMs', '60000', '-Marker', $marker) -PassThru
$waited = 0; while (-not (Test-Path -LiteralPath $marker) -and $waited -lt 100) { Start-Sleep -Milliseconds 100; $waited++ }
$res = Invoke-TxnLog3 -Root $r -Title 'b02' -LockTimeoutMs 800
T 'B02' 'code.timeout' 'LOCK-TIMEOUT' $res.Code
T 'B02' 'releaseok.true' 'True' $res.ReleaseOk
T 'B02' 'takenover.false' 'False' $res.TakenOver
T 'B02' 'no-event-written' 'False' (Test-Path -LiteralPath (Get-MemPaths3 $r).Events)
try { Stop-Process -Id $p.Id -Force } catch { }; try { $p.WaitForExit(3000) } catch { }

# B03 abandoned 接管（子进程持有后强杀）
$r = New-R3 'b03-abandoned'
$keeper = New-Object Threading.Mutex($false, (Get-TxnMutexName3 $r))
$marker = Join-Path $r 'held.txt'
$p = Start-Process -FilePath $pwshExe -ArgumentList @('-NoProfile', '-File', $child, '-Root', $r, '-Mode', 'hold', '-HoldMs', '60000', '-Marker', $marker) -PassThru
$waited = 0; while (-not (Test-Path -LiteralPath $marker) -and $waited -lt 100) { Start-Sleep -Milliseconds 100; $waited++ }
Stop-Process -Id $p.Id -Force
try { $p.WaitForExit(3000) } catch { }
Start-Sleep -Milliseconds 300
$res = Invoke-TxnLog3 -Root $r -Title 'b03'
T 'B03' 'takenover.true' 'True' $res.TakenOver
T 'B03' 'code.takeover' 'DONE-AFTER-TAKEOVER' $res.Code
T 'B03' 'releaseok' 'True' $res.ReleaseOk

# B04 abandoned 接管 + 待补 RESERVED（child 预留后被杀）
$r = New-R3 'b04-abandoned-reserved'
$keeper = New-Object Threading.Mutex($false, (Get-TxnMutexName3 $r))
$marker = Join-Path $r 'held.txt'
$p = Start-Process -FilePath $pwshExe -ArgumentList @('-NoProfile', '-File', $child, '-Root', $r, '-Mode', 'reserve-then-hold', '-HoldMs', '60000', '-Marker', $marker) -PassThru
$waited = 0; while (-not (Test-Path -LiteralPath $marker) -and $waited -lt 100) { Start-Sleep -Milliseconds 100; $waited++ }
Stop-Process -Id $p.Id -Force
try { $p.WaitForExit(3000) } catch { }
Start-Sleep -Milliseconds 300
$f0 = Test-TxnFullConsistency3 -Root $r
T 'B04' 'pre.stale-reserved' 'True' ((@(RowOf $f0 'deadbeef0001'))[0].Problems -match 'RESERVATION-STALE-RESERVED')
$res = Invoke-TxnLog3 -Root $r -Title 'b04'
T 'B04' 'takeover.code' 'DONE-AFTER-TAKEOVER' $res.Code
$f1 = Test-TxnFullConsistency3 -Root $r
$repairRow = @(RowOf $f1 'deadbeef0001')
T 'B04' 'repaired-unit-rsdone' '1' $repairRow[0].RsDone
T 'B04' 'unit-not-defect' 'OK' $repairRow[0].Verdict
T 'B04' 'no-orphans-left' '0' $f1.Blocked.Count
$evCount = @(Get-Content -LiteralPath (Get-MemPaths3 $r).Events | Where-Object { $_.Trim() }).Count
T 'B04' 'events.total' '2' $evCount
T 'B04' 'recovered-unit-event' '1' $repairRow[0].Event
T 'B04' 'new-txn-event' '1' ((@(RowOf $f1 $res.Txn))[0].Event)
$lgCount = @(Get-Content -LiteralPath (Get-MemPaths3 $r).Ledger | Where-Object { $_ -match '^### ' }).Count
T 'B04' 'ledger.blocks' '2' $lgCount

# B05 abandoned 接管 + 存在不可修单元（DONE 无 RESERVED）→ 必须阻断，不分配新编号
$r = New-R3 'b05-takeover-blocked'
PutJ $r @([ordered]@{ txn = 'ab1600000016'; id = 'CHG-20261228-016'; state = 'RESERVED' }, [ordered]@{ txn = 'ab1600000016'; id = 'CHG-20261228-016'; state = 'DONE' })
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-016'; txn = 'ab1600000016' })
PutLg $r @('', '### CHG-20261228-016 x', '- 事务：ab1600000016')
PutRs $r @([ordered]@{ id = 'CHG-20261228-016'; txn = 'ab1600000016'; state = 'DONE' })
$keeper = New-Object Threading.Mutex($false, (Get-TxnMutexName3 $r))
$marker = Join-Path $r 'held.txt'
$p = Start-Process -FilePath $pwshExe -ArgumentList @('-NoProfile', '-File', $child, '-Root', $r, '-Mode', 'hold', '-HoldMs', '60000', '-Marker', $marker) -PassThru
$waited = 0; while (-not (Test-Path -LiteralPath $marker) -and $waited -lt 100) { Start-Sleep -Milliseconds 100; $waited++ }
Stop-Process -Id $p.Id -Force
try { $p.WaitForExit(3000) } catch { }
Start-Sleep -Milliseconds 300
$ev0 = Ln (Get-MemPaths3 $r).Events
$res = Invoke-TxnLog3 -Root $r -Title 'b05'
T 'B05' 'code.blocked' 'TAKEOVER-REPAIR-BLOCKED' $res.Code
T 'B05' 'ok.false' 'False' $res.Ok
T 'B05' 'no-new-id' '' $res.Id
T 'B05' 'no-event-appended' $ev0 (Ln (Get-MemPaths3 $r).Events)

# B06 释放失败（测试缝）→ 结果码必须带 +RELEASE-FAILED，不得报 DONE
$r = New-R3 'b06-release-fail'
$script:SimReleaseFail = $true
$res = Invoke-TxnLog3 -Root $r -Title 'b06'
$script:SimReleaseFail = $false
T 'B06' 'code.suffix' 'DONE+RELEASE-FAILED' $res.Code
T 'B06' 'ok.false' 'False' $res.Ok
T 'B06' 'releaseok.false' 'False' $res.ReleaseOk

# B07 事件写入失败 → EVENT-FAILED，随后修复
$r = New-R3 'b07-event-fail'
$res = Invoke-TxnLog3 -Root $r -Title 'b07' -FaultPoint 'event-fail'
T 'B07' 'code' 'EVENT-FAILED' $res.Code
T 'B07' 'ok.false' 'False' $res.Ok
$f = Test-TxnFullConsistency3 -Root $r
T 'B07' 'defect-pending' 'True' ($f.Defect -ge 1)
$rep = Repair-TxnJournal3 -Root $r
T 'B07' 'repair.repaired' 'REPAIRED' $rep.Code
$f2 = Test-TxnFullConsistency3 -Root $r
T 'B07' 'event.now-1' '1' ((@($f2.Rows | Where-Object { $_.Txn -eq $res.Txn }))[0].Event)
T 'B07' 'all-ok' '0' ($f2.Defect + $f2.Blocked.Count)
$rep2 = Repair-TxnJournal3 -Root $r
T 'B07' 'repair.idempotent' 'REPAIR-NONE' $rep2.Code

# B08 预留 DONE 写入失败
$r = New-R3 'b08-resdone-fail'
$res = Invoke-TxnLog3 -Root $r -Title 'b08' -FaultPoint 'resdone-fail'
T 'B08' 'code' 'RESERVATION-DONE-FAILED' $res.Code
$rep = Repair-TxnJournal3 -Root $r
T 'B08' 'repair.repaired' 'REPAIRED' $rep.Code
$f2 = Test-TxnFullConsistency3 -Root $r
T 'B08' 'all-ok' '0' ($f2.Defect + $f2.Blocked.Count)
T 'B08' 'reserved-before-done' 'True' ((@($f2.Rows | Where-Object { $_.Txn -eq $res.Txn }))[0].States -match 'DONE')

# B09 journal DONE 写入失败
$r = New-R3 'b09-jdone-fail'
$res = Invoke-TxnLog3 -Root $r -Title 'b09' -FaultPoint 'jdone-fail'
T 'B09' 'code' 'JOURNAL-DONE-FAILED' $res.Code
T 'B09' 'code.not-done' 'True' (-not ($res.Code -match '^DONE'))
$rep = Repair-TxnJournal3 -Root $r
T 'B09' 'repair.repaired' 'REPAIRED' $rep.Code
$f2 = Test-TxnFullConsistency3 -Root $r
T 'B09' 'all-ok' '0' ($f2.Defect + $f2.Blocked.Count)

# B10 修复路径释放失败
$r = New-R3 'b10-repair-release-fail'
$null = Invoke-TxnLog3 -Root $r -Title 'b10' -FaultPoint 'resdone-fail'
$script:SimReleaseFail = $true
$rep = Repair-TxnJournal3 -Root $r
$script:SimReleaseFail = $false
T 'B10' 'code.suffix' 'REPAIRED+RELEASE-FAILED' $rep.Code
T 'B10' 'ok.false' 'False' $rep.Ok
T 'B10' 'releaseok.false' 'False' $rep.ReleaseOk

# B11 校验失败（事件重复）→ VERIFY-FAILED 且不写 DONE
$r = New-R3 'b11-verify-fail'
$res = Invoke-TxnLog3 -Root $r -Title 'b11' -FaultPoint 'verify-fail'
T 'B11' 'code' 'VERIFY-FAILED' $res.Code
$f = Test-TxnFullConsistency3 -Root $r
T 'B11' 'dup-detected' 'True' ((@($f.Rows | Where-Object { $_.Txn -eq $res.Txn }))[0].Problems -match 'EVENT-DUPLICATE')
$states = @(Get-Content -LiteralPath (Get-MemPaths3 $r).Journal | ForEach-Object { ($_ | ConvertFrom-Json).state })
T 'B11' 'no-done-state' '0' (@($states | Where-Object { $_ -eq 'DONE' }).Count)

# B12 释放失败下仍不得误报 DONE-AFTER-TAKEOVER
$r = New-R3 'b12-takeover-release-fail'
$keeper = New-Object Threading.Mutex($false, (Get-TxnMutexName3 $r))
$marker = Join-Path $r 'held.txt'
$p = Start-Process -FilePath $pwshExe -ArgumentList @('-NoProfile', '-File', $child, '-Root', $r, '-Mode', 'hold', '-HoldMs', '60000', '-Marker', $marker) -PassThru
$waited = 0; while (-not (Test-Path -LiteralPath $marker) -and $waited -lt 100) { Start-Sleep -Milliseconds 100; $waited++ }
Stop-Process -Id $p.Id -Force
try { $p.WaitForExit(3000) } catch { }
Start-Sleep -Milliseconds 300
$script:SimReleaseFail = $true
$res = Invoke-TxnLog3 -Root $r -Title 'b12'
$script:SimReleaseFail = $false
T 'B12' 'code.suffix' 'DONE-AFTER-TAKEOVER+RELEASE-FAILED' $res.Code
T 'B12' 'ok.false' 'False' $res.Ok

# ---------- 汇总 ----------
$fail = @($script:Results | Where-Object { -not $_.Pass }).Count
$csv = Join-Path $here ('evidence\p1_consistency_v3_run' + $Round + '.csv')
$script:Results | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding utf8
Write-Host ("P1R{0} ASSERTIONS={1} FAIL={2} CSV={3}" -f $Round, $script:Results.Count, $fail, $csv) -ForegroundColor Cyan
if ($fail -eq 0) { Write-Host 'P1: PASS' -ForegroundColor Green; exit 0 } else { Write-Host 'P1: FAIL' -ForegroundColor Red; exit 1 }
