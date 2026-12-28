#Requires -Version 7.0
<# G22-444R-2 · P1 事务一致性与 AbandonedMutex 接管验证（A1–A10 / B1–B7），仅 sandbox #>
$ErrorActionPreference = 'Stop'
$Base = 'D:\G22_CENTER\07_Deploy\G22-444R-2\sandbox'
$Pwsh = [Diagnostics.Process]::GetCurrentProcess().Path
$Child = 'D:\G22_CENTER\07_Deploy\G22-444R-2\child_txn2.ps1'
. 'D:\G22_CENTER\07_Deploy\G22-444R-2\txn_lib2.ps1'
$script:Results = @(); $script:Keepers = @{}
function Chk([string]$Case, [string]$Check, $Expected, $Actual) {
  $pass = ("$Expected" -eq "$Actual")
  $script:Results += [pscustomobject]@{ Case = $Case; Check = $Check; Expected = "$Expected"; Actual = "$Actual"; Pass = $pass }
}
function New-Mem([string]$Name) {
  $d = Join-Path $Base $Name
  if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
  New-Item -ItemType Directory -Path (Join-Path $d '_registry') -Force | Out-Null
  $enc = New-Object Text.UTF8Encoding($false)
  [IO.File]::WriteAllText((Join-Path $d 'events.jsonl'), '', $enc)
  [IO.File]::WriteAllText((Join-Path $d '03_修改变更记录.md'), "# G22-444R-2 测试台账`r`n", $enc)
  [IO.File]::WriteAllText((Join-Path $d '_registry\id_reservations.jsonl'), '', $enc)
  $script:Keepers[$d] = New-Object System.Threading.Mutex($false, (Get-TxnMutexName2 $d))
  return $d
}
function Keep-Mutex2([string]$Root) { return ,(New-Object System.Threading.Mutex($false, (Get-TxnMutexName2 $Root))) }
function Run-One([string]$Root, [string]$Title = 't', [string]$FaultPoint = 'none', [int]$LockTimeoutMs = 30000) {
  $out = & $Pwsh -NoProfile -File $Child -Mode one -Root $Root -Title $Title -FaultPoint $FaultPoint -LockTimeoutMs $LockTimeoutMs 2>&1
  $code = $LASTEXITCODE; $json = $null
  foreach ($ln in @($out)) { $s = "$ln".Trim(); if ($s.StartsWith('{')) { try { $json = $s | ConvertFrom-Json } catch { } } }
  return [pscustomobject]@{ Exit = $code; Json = $json; Raw = ($out -join ' ') }
}
function Count-Id([string]$File, [string]$Id) { return ([regex]::Matches((Get-TextShared2 $File), [regex]::Escape($Id))).Count }

if (Test-Path -LiteralPath $Base) { Get-ChildItem -LiteralPath $Base -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'A*' -or $_.Name -like 'B*' } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }

# ================= A1 3 进程：精确关联基线 =================
$d = New-Mem 'A1'
$ps = @(); for ($i = 1; $i -le 3; $i++) { $ps += Start-Process -FilePath $Pwsh -ArgumentList @('-NoProfile', '-File', $Child, '-Mode', 'one', '-Root', $d, '-Title', "A1-$i") -PassThru }
$ps | ForEach-Object { $_.WaitForExit() }
$cons = Test-TxnConsistency2 $d
[void](Chk 'A1' 'exit-all-0' '0,0,0' (@($ps | ForEach-Object { $_.ExitCode }) -join ','))
[void](Chk 'A1' 'txn-count' 3 $cons.Total)
[void](Chk 'A1' 'all-ok' 3 $cons.Ok)
[void](Chk 'A1' 'collided-ids' 0 @($cons.CollidedIds).Count)

# ================= A2 kill-before-done → 预留 DONE 缺失可识别可修 =================
$d = New-Mem 'A2'
$r = Run-One $d 'A2' 'kill-before-done'
$cons = Test-TxnConsistency2 $d
$row = $cons.Rows[0]
[void](Chk 'A2' 'child-killed' $true ($r.Exit -ne 0))
[void](Chk 'A2' 'defect-detected' 'DEFECT' $row.Verdict)
[void](Chk 'A2' 'stale-reserved-flagged' $true ($row.Problems -match 'RESERVATION-STALE-RESERVED'))
[void](Chk 'A2' 'journal-not-done-flagged' $true ($row.Problems -match 'JOURNAL-NOT-DONE'))
[void](Chk 'A2' 'event-present' 1 $row.Event)
$rep = Repair-TxnJournal2 $d
$cons2 = Test-TxnConsistency2 $d
[void](Chk 'A2' 'repair-count' 1 $rep.Count)
[void](Chk 'A2' 'after-repair-ok' 'OK' $cons2.Rows[0].Verdict)
[void](Chk 'A2' 'reserved-done-count' 1 $cons2.Rows[0].RsDone)
$rep2 = Repair-TxnJournal2 $d
[void](Chk 'A2' 'second-repair-zero' 0 $rep2.Count)

# ================= A3 预留 DONE 写入失败 =================
$d = New-Mem 'A3'
$r = Run-One $d 'A3' 'resdone-fail'
$st = @(Get-JournalStates2 $d)[0]
[void](Chk 'A3' 'exit-code' 4 $r.Exit)
[void](Chk 'A3' 'result-code' 'RESERVATION-DONE-FAILED' $r.Json.Code)
[void](Chk 'A3' 'journal-last' 'RESERVATION-DONE-FAILED' $st.Last)
[void](Chk 'A3' 'stale-reserved-present' $true ((Test-TxnConsistency2 $d).Rows[0].Problems -match 'RESERVATION-STALE-RESERVED'))
$rep = Repair-TxnJournal2 $d
[void](Chk 'A3' 'repair-fixes' 'OK' (Test-TxnConsistency2 $d).Rows[0].Verdict)
[void](Chk 'A3' 'reserved-done-exactly-1' 1 (Test-TxnConsistency2 $d).Rows[0].RsDone)

# ================= A4 journal DONE 写入失败（预留 DONE 已成） =================
$d = New-Mem 'A4'
$r = Run-One $d 'A4' 'jdone-fail'
$row = (Test-TxnConsistency2 $d).Rows[0]
[void](Chk 'A4' 'exit-code' 4 $r.Exit)
[void](Chk 'A4' 'result-code' 'JOURNAL-DONE-FAILED' $r.Json.Code)
[void](Chk 'A4' 'reserved-done-present' 1 $row.RsDone)
[void](Chk 'A4' 'defect' 'DEFECT' $row.Verdict)
$rep = Repair-TxnJournal2 $d
$row2 = (Test-TxnConsistency2 $d).Rows[0]
[void](Chk 'A4' 'after-ok' 'OK' $row2.Verdict)
[void](Chk 'A4' 'reserved-done-not-duplicated' 1 $row2.RsDone)

# ================= A5 手工删除预留 DONE 行 =================
$d = New-Mem 'A5'
$null = Run-One $d 'A5'
$resFile = Join-Path $d '_registry\id_reservations.jsonl'
$lines = @([IO.File]::ReadAllLines($resFile, [Text.Encoding]::UTF8) | Where-Object { $_ -match '"state":"DONE"' -eq $false })
[IO.File]::WriteAllText($resFile, (($lines -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false)))
$row = (Test-TxnConsistency2 $d).Rows[0]
[void](Chk 'A5' 'stale-flagged' $true ($row.Problems -match 'RESERVATION-STALE-RESERVED'))
$rep = Repair-TxnJournal2 $d
$row2 = (Test-TxnConsistency2 $d).Rows[0]
[void](Chk 'A5' 'repair-ok' 'OK' $row2.Verdict)
[void](Chk 'A5' 'repair-actions-has-done' $true ($rep.Rows[0].Actions -match 'appended-reserved-done'))

# ================= A6 同编号不同 txn（篡改事件 txn） =================
$d = New-Mem 'A6'
$null = Run-One $d 'A6-a'
$null = Run-One $d 'A6-b'
$ev = Join-Path $d 'events.jsonl'
$txt = [IO.File]::ReadAllText($ev, [Text.Encoding]::UTF8)
$ls = @($txt -split "`n")
$obj = $ls[0] | ConvertFrom-Json
$fake = $obj.PSObject.Copy(); $fake.txn = 'deadbeef0001'
$ls[0] = ($fake | ConvertTo-Json -Compress)
[IO.File]::WriteAllText($ev, (($ls -join "`n")), (New-Object Text.UTF8Encoding($false)))
$cons = Test-TxnConsistency2 $d
[void](Chk 'A6' 'collision-detected' $true (@($cons.CollidedIds).Count -ge 1))
$rep = Repair-TxnJournal2 $d
[void](Chk 'A6' 'repair-blocked' $true (@($rep.Blocked).Count -ge 1))
[void](Chk 'A6' 'no-writes-on-blocked' 0 $rep.Count)

# ================= A7 重复 RESERVED =================
$d = New-Mem 'A7'
$null = Run-One $d 'A7'
$rf = Join-Path $d '_registry\id_reservations.jsonl'
$dup = @([IO.File]::ReadAllLines($rf, [Text.Encoding]::UTF8) | Where-Object { $_ -match '"state":"RESERVED"' })[0]
[IO.File]::AppendAllText($rf, $dup + "`n", (New-Object Text.UTF8Encoding($false)))
$row = (Test-TxnConsistency2 $d).Rows[0]
[void](Chk 'A7' 'dup-reserved-flagged' $true ($row.Problems -match 'RESERVATION-RESERVED-DUPLICATE'))
$rep = Repair-TxnJournal2 $d
[void](Chk 'A7' 'blocked' $true (@($rep.Blocked).Count -ge 1))

# ================= A8 状态倒退（DONE 行排到 RESERVED 之前） =================
$d = New-Mem 'A8'
$null = Run-One $d 'A8'
$rf = Join-Path $d '_registry\id_reservations.jsonl'
$all = @([IO.File]::ReadAllLines($rf, [Text.Encoding]::UTF8) | Where-Object { $_.Trim() })
$resLines = @($all | Where-Object { $_ -match '"state":"RESERVED"' })[0]
$done = @($all | Where-Object { $_ -match '"state":"DONE"' })[0]
[IO.File]::WriteAllText($rf, ($done + "`n" + $resLines + "`n"), (New-Object Text.UTF8Encoding($false)))
$row = (Test-TxnConsistency2 $d).Rows[0]
[void](Chk 'A8' 'regression-flagged' $true ($row.Problems -match 'RESERVATION-REGRESSION'))
$rep = Repair-TxnJournal2 $d
[void](Chk 'A8' 'blocked' $true (@($rep.Blocked).Count -ge 1))

# ================= A9 截断预留行 =================
$d = New-Mem 'A9'
$null = Run-One $d 'A9'
$rf = Join-Path $d '_registry\id_reservations.jsonl'
[IO.File]::AppendAllText($rf, '{"id":"CHG-2026', (New-Object Text.UTF8Encoding($false)))
$cons = Test-TxnConsistency2 $d
$row = $cons.Rows[0]
[void](Chk 'A9' 'unparsable-flagged' $true ($row.Problems -match 'RESERVATION-UNPARSABLE'))
$rep = Repair-TxnJournal2 $d
[void](Chk 'A9' 'blocked-no-guess' $true (@($rep.Blocked).Count -ge 1))
[void](Chk 'A9' 'no-new-writes' 0 $rep.Count)

# ================= A10 三次修复幂等 =================
$d = New-Mem 'A10'
$null = Run-One $d 'A10' 'kill-after-ledger'
$r1 = Repair-TxnJournal2 $d; $r2 = Repair-TxnJournal2 $d; $r3 = Repair-TxnJournal2 $d
[void](Chk 'A10' 'first' 1 $r1.Count)
[void](Chk 'A10' 'second-zero' 0 $r2.Count)
[void](Chk 'A10' 'third-zero' 0 $r3.Count)
[void](Chk 'A10' 'final-ok' 1 (Test-TxnConsistency2 $d).Ok)

# ================= B1 持锁强杀 → 接管 =================
$d = New-Mem 'B1'
$p = Start-Process -FilePath $Pwsh -ArgumentList @('-NoProfile', '-File', $Child, '-Mode', 'hold-kill', '-Root', $d) -PassThru
$p.WaitForExit()
$r = Run-One $d 'B1-after'
[void](Chk 'B1' 'takeover-code' 'DONE-AFTER-TAKEOVER' $r.Json.Code)
[void](Chk 'B1' 'taken-over-flag' 'True' $r.Json.TakenOver)
[void](Chk 'B1' 'txn-written' 1 (Test-TxnConsistency2 $d).Total)

# ================= B2 持锁中被杀（预留后）→ 接管先修复 =================
$d = New-Mem 'B2'
$null = Run-One $d 'B2-kill' 'kill-after-reserve'
$priorId = (Get-JournalStates2 $d)[0].Id; $priorTxn = (Get-JournalStates2 $d)[0].Txn
$r = Run-One $d 'B2-after'
$cons = Test-TxnConsistency2 $d
[void](Chk 'B2' 'takeover-code' 'DONE-AFTER-TAKEOVER' $r.Json.Code)
[void](Chk 'B2' 'prior-repaired-done' 'OK' (@($cons.Rows | Where-Object { $_.Txn -eq $priorTxn })[0].Verdict))
[void](Chk 'B2' 'prior-event-once' 1 (Count-Id (Join-Path $d 'events.jsonl') $priorId))
[void](Chk 'B2' 'prior-ledger-once' 1 (Count-Id (Join-Path $d '03_修改变更记录.md') $priorId))
[void](Chk 'B2' 'all-ok' 2 $cons.Ok)
[void](Chk 'B2' 'new-id-distinct' $true ($r.Json.Id -ne $priorId))
[void](Chk 'B2' 'no-id-collision' 0 @($cons.CollidedIds).Count)

# ================= B3 事件后被杀 → 接管 =================
$d = New-Mem 'B3'
$null = Run-One $d 'B3-kill' 'kill-after-event'
$priorTxn = (Get-JournalStates2 $d)[0].Txn
$r = Run-One $d 'B3-after'
$row = @((Test-TxnConsistency2 $d).Rows | Where-Object { $_.Txn -eq $priorTxn })[0]
[void](Chk 'B3' 'takeover' 'DONE-AFTER-TAKEOVER' $r.Json.Code)
[void](Chk 'B3' 'prior-ok' 'OK' $row.Verdict)
[void](Chk 'B3' 'no-event-dup' 1 $row.Event)
[void](Chk 'B3' 'no-ledger-dup' 1 $row.Ledger)

# ================= B4 台账后被杀 → 接管 =================
$d = New-Mem 'B4'
$null = Run-One $d 'B4-kill' 'kill-after-ledger'
$priorTxn = (Get-JournalStates2 $d)[0].Txn
$r = Run-One $d 'B4-after'
$row = @((Test-TxnConsistency2 $d).Rows | Where-Object { $_.Txn -eq $priorTxn })[0]
[void](Chk 'B4' 'takeover' 'DONE-AFTER-TAKEOVER' $r.Json.Code)
[void](Chk 'B4' 'prior-ok' 'OK' $row.Verdict)
[void](Chk 'B4' 'reserved-done-1' 1 $row.RsDone)

# ================= B5 DONE 前被杀 → 接管 =================
$d = New-Mem 'B5'
$null = Run-One $d 'B5-kill' 'kill-before-done'
$priorTxn = (Get-JournalStates2 $d)[0].Txn
$r = Run-One $d 'B5-after'
$row = @((Test-TxnConsistency2 $d).Rows | Where-Object { $_.Txn -eq $priorTxn })[0]
[void](Chk 'B5' 'takeover' 'DONE-AFTER-TAKEOVER' $r.Json.Code)
[void](Chk 'B5' 'prior-ok' 'OK' $row.Verdict)
[void](Chk 'B5' 'journal-done' 'DONE' $row.JournalLast)

# ================= B6 普通超时 ≠ 接管 =================
$d = New-Mem 'B6'
$hold = Start-Process -FilePath $Pwsh -ArgumentList @('-NoProfile', '-File', $Child, '-Mode', 'hold-lock', '-Root', $d, '-Title', '5') -PassThru
Start-Sleep -Milliseconds 900
$r = Run-One $d 'B6-timeout' 'none' 1200
[void](Chk 'B6' 'timeout-code' 'LOCK-TIMEOUT' $r.Json.Code)
[void](Chk 'B6' 'not-taken-over' 'False' $r.Json.TakenOver)
[void](Chk 'B6' 'no-txn' 0 (Test-TxnConsistency2 $d).Total)
[void](Chk 'B6' 'events-empty' 0 (Get-TextShared2 (Join-Path $d 'events.jsonl')).Trim().Length)
$hold.WaitForExit()

# ================= B7 接管后再次运行：无重复 =================
$d = New-Mem 'B7'
$null = Run-One $d 'B7-kill' 'kill-after-event'
$null = Run-One $d 'B7-after'
$r2 = Run-One $d 'B7-again'
$cons = Test-TxnConsistency2 $d
$evN = @((Get-TextShared2 (Join-Path $d 'events.jsonl')) -split "`n" | Where-Object { $_.Trim() }).Count
$lgN = ([regex]::Matches((Get-TextShared2 (Join-Path $d '03_修改变更记录.md')), '### CHG-')).Count
$rep = Repair-TxnJournal2 $d
[void](Chk 'B7' 'third-run-done' 'DONE' $r2.Json.Code)
[void](Chk 'B7' 'events-3' 3 $evN)
[void](Chk 'B7' 'ledger-3' 3 $lgN)
[void](Chk 'B7' 'ids-unique-3' 3 (@($cons.Rows | Select-Object -ExpandProperty Id | Sort-Object -Unique).Count))
[void](Chk 'B7' 'all-ok-3' 3 $cons.Ok)
[void](Chk 'B7' 'explicit-repair-zero' 0 $rep.Count)

# ================= A11 journal 已 DONE、预留 DONE 未成功 =================
$d = New-Mem 'A11'
$null = Run-One $d 'A11'
$rf = Join-Path $d '_registry\id_reservations.jsonl'
$keep2 = @([IO.File]::ReadAllLines($rf, [Text.Encoding]::UTF8) | Where-Object { $_ -match '"state":"DONE"' -eq $false })
[IO.File]::WriteAllText($rf, (($keep2 -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false)))
$row = (Test-TxnConsistency2 $d).Rows[0]
[void](Chk 'A11' 'journal-done-but-not-reserved-not-ok' 'DEFECT' $row.Verdict)
[void](Chk 'A11' 'journal-last-done' 'DONE' $row.JournalLast)
[void](Chk 'A11' 'stale-flagged' $true ($row.Problems -match 'RESERVATION-STALE-RESERVED'))
$rep = Repair-TxnJournal2 $d
[void](Chk 'A11' 'repair-unblocks' 'OK' (Test-TxnConsistency2 $d).Rows[0].Verdict)
$csv = Join-Path 'D:\G22_CENTER\07_Deploy\G22-444R-2\evidence' 'p1_consistency_abandoned.csv'
[IO.File]::WriteAllText($csv, (($script:Results | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
$fail = @($script:Results | Where-Object { -not $_.Pass })
"P1-TOTAL=$($script:Results.Count) FAIL=$($fail.Count)"
$fail | ForEach-Object { "FAILED: $($_.Case)/$($_.Check) expected=$($_.Expected) actual=$($_.Actual)" }
if ($fail.Count -eq 0) { exit 0 } else { exit 1 }
