#Requires -Version 7.0
<# G22-444R · P1 编号完整事务 并发/崩溃/失败重试验证（T1–T10），仅在 sandbox 下运行 #>
$ErrorActionPreference = 'Stop'
$Base = 'D:\G22_CENTER\07_Deploy\G22-444R\sandbox'
$Pwsh = [Diagnostics.Process]::GetCurrentProcess().Path
. 'D:\G22_CENTER\07_Deploy\G22-444R\txn_lib.ps1'
$script:Res = @()
function Chk([string]$Case, [string]$Check, $Expected, $Actual) {
  $pass = ($Expected -eq $Actual)
  $script:Res += [pscustomobject]@{ Case = $Case; Check = $Check; Expected = "$Expected"; Actual = "$Actual"; Pass = $pass }
}
function New-Mem([string]$Name) {
  $d = Join-Path $Base $Name
  if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
  New-Item -ItemType Directory -Path (Join-Path $d '_registry') -Force | Out-Null
  $enc = New-Object Text.UTF8Encoding($false)
  [IO.File]::WriteAllText((Join-Path $d 'events.jsonl'), '', $enc)
  [IO.File]::WriteAllText((Join-Path $d '03_修改变更记录.md'), "# G22-444R 测试台账`r`n", $enc)
  [IO.File]::WriteAllText((Join-Path $d '_registry\id_reservations.jsonl'), '', $enc)
  return $d
}
function Run-One([string]$Root, [string]$Title, [string]$FaultPoint = 'none', [int]$LockTimeoutMs = 30000) {
  $out = & $Pwsh -NoProfile -File 'D:\G22_CENTER\07_Deploy\G22-444R\child_txn.ps1' -Mode one -Root $Root -Title $Title -FaultPoint $FaultPoint -LockTimeoutMs $LockTimeoutMs 2>&1
  $code = $LASTEXITCODE
  $json = $null
  foreach ($ln in @($out)) { if ("$ln".Trim().StartsWith('{')) { try { $json = "$ln" | ConvertFrom-Json } catch { } } }
  return [pscustomobject]@{ Exit = $code; Json = $json; Raw = ($out -join ' ') }
}
function Count-Id([string]$File, [string]$Id) { return ([regex]::Matches((Get-TextShared $File), [regex]::Escape($Id))).Count }

if (Test-Path -LiteralPath $Base) { Get-ChildItem -LiteralPath $Base -Directory | Where-Object { $_.Name -like 'T*' } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }

# ---------------- T1 3 进程并发 ----------------
$d = New-Mem 'T1'
$ps = @(); for ($i = 1; $i -le 3; $i++) { $ps += Start-Process -FilePath $Pwsh -ArgumentList @('-NoProfile', '-File', 'D:\G22_CENTER\07_Deploy\G22-444R\child_txn.ps1', '-Mode', 'one', '-Root', $d, '-Title', "T1-$i") -PassThru }
$ps | ForEach-Object { $_.WaitForExit() }
$exits = @($ps | ForEach-Object { $_.ExitCode })
$st = @(Get-TxnStates $d)
$evN = @((Get-TextShared (Join-Path $d 'events.jsonl')) -split "`n" | Where-Object { $_.Trim() }).Count
$lgN = ([regex]::Matches((Get-TextShared (Join-Path $d '03_修改变更记录.md')), '### CHG-')).Count
$cons = Test-TxnConsistency $d
[void](Chk 'T1' 'all-exit-0' '0,0,0' ($exits -join ','))
[void](Chk 'T1' 'txn-count' 3 $st.Count)
[void](Chk 'T1' 'ids-unique' 3 (@($st | Select-Object -ExpandProperty Id | Sort-Object -Unique).Count))
[void](Chk 'T1' 'events-lines' 3 $evN)
[void](Chk 'T1' 'ledger-headings' 3 $lgN)
[void](Chk 'T1' 'consistency-all-ok' 0 (@($cons.Rows | Where-Object { $_.Verdict -ne 'OK' }).Count))
[void](Chk 'T1' 'no-dup-ids' 0 @($cons.DuplicateIds).Count)

# ---------------- T2 10 进程并发 ----------------
$d = New-Mem 'T2'
$ps = @(); for ($i = 1; $i -le 10; $i++) { $ps += Start-Process -FilePath $Pwsh -ArgumentList @('-NoProfile', '-File', 'D:\G22_CENTER\07_Deploy\G22-444R\child_txn.ps1', '-Mode', 'one', '-Root', $d, '-Title', "T2-$i") -PassThru }
$ps | ForEach-Object { $_.WaitForExit() }
$exits = @($ps | ForEach-Object { $_.ExitCode })
$st = @(Get-TxnStates $d); $cons = Test-TxnConsistency $d
$evN = @((Get-TextShared (Join-Path $d 'events.jsonl')) -split "`n" | Where-Object { $_.Trim() }).Count
$lgN = ([regex]::Matches((Get-TextShared (Join-Path $d '03_修改变更记录.md')), '### CHG-')).Count
[void](Chk 'T2' 'all-exit-0' 10 (@($exits | Where-Object { $_ -eq 0 }).Count))
[void](Chk 'T2' 'txn-count' 10 $st.Count)
[void](Chk 'T2' 'ids-unique' 10 (@($st | Select-Object -ExpandProperty Id | Sort-Object -Unique).Count))
[void](Chk 'T2' 'events-lines' 10 $evN)
[void](Chk 'T2' 'ledger-headings' 10 $lgN)
[void](Chk 'T2' 'consistency-all-ok' 0 (@($cons.Rows | Where-Object { $_.Verdict -ne 'OK' }).Count))

# ---------------- T3 30 进程（3轮×10）+ 多轮压力 ----------------
$d = New-Mem 'T3'
$rounds = @()
for ($r = 1; $r -le 3; $r++) {
  $ps = @(); for ($i = 1; $i -le 10; $i++) { $ps += Start-Process -FilePath $Pwsh -ArgumentList @('-NoProfile', '-File', 'D:\G22_CENTER\07_Deploy\G22-444R\child_txn.ps1', '-Mode', 'one', '-Root', $d, '-Title', "T3-$r-$i") -PassThru }
  $ps | ForEach-Object { $_.WaitForExit() }
  $rounds += @($ps | ForEach-Object { $_.ExitCode })
}
$st = @(Get-TxnStates $d); $cons = Test-TxnConsistency $d
$evN = @((Get-TextShared (Join-Path $d 'events.jsonl')) -split "`n" | Where-Object { $_.Trim() }).Count
$lgN = ([regex]::Matches((Get-TextShared (Join-Path $d '03_修改变更记录.md')), '### CHG-')).Count
[void](Chk 'T3' 'all-exit-0' 30 (@($rounds | Where-Object { $_ -eq 0 }).Count))
[void](Chk 'T3' 'txn-count' 30 $st.Count)
[void](Chk 'T3' 'ids-unique' 30 (@($st | Select-Object -ExpandProperty Id | Sort-Object -Unique).Count))
[void](Chk 'T3' 'events-lines' 30 $evN)
[void](Chk 'T3' 'ledger-headings' 30 $lgN)
[void](Chk 'T3' 'consistency-all-ok' 0 (@($cons.Rows | Where-Object { $_.Verdict -ne 'OK' }).Count))

# ---------------- T4 预留后、事件写入前强制终止 ----------------
$d = New-Mem 'T4'
$r = Run-One $d 'T4-kill' 'kill-after-reserve'
$st = @(Get-TxnStates $d)
[void](Chk 'T4' 'child-killed-nonzero' $true ($r.Exit -ne 0))
[void](Chk 'T4' 'state-after-kill' 'RESERVED' $st[0].States)
[void](Chk 'T4' 'event-missing-before-repair' 0 (Count-Id (Join-Path $d 'events.jsonl') $st[0].Id))
$rep = Repair-TxnJournal $d
$cons = Test-TxnConsistency $d
[void](Chk 'T4' 'repair-count' 1 $rep.Count)
[void](Chk 'T4' 'event-once' 1 (Count-Id (Join-Path $d 'events.jsonl') $st[0].Id))
[void](Chk 'T4' 'ledger-once' 1 (Count-Id (Join-Path $d '03_修改变更记录.md') $st[0].Id))
[void](Chk 'T4' 'verdict-ok' 'OK' $cons.Rows[0].Verdict)
[void](Chk 'T4' 'reservation-present' $true $cons.Rows[0].Reservation)

# ---------------- T5 事件写入后、台账写入前终止 ----------------
$d = New-Mem 'T5'
$r = Run-One $d 'T5-kill' 'kill-after-event'
$st = @(Get-TxnStates $d)
[void](Chk 'T5' 'state' 'RESERVED>EVENT-WRITTEN' $st[0].States)
[void](Chk 'T5' 'event-before-repair' 1 (Count-Id (Join-Path $d 'events.jsonl') $st[0].Id))
[void](Chk 'T5' 'ledger-before-repair' 0 (Count-Id (Join-Path $d '03_修改变更记录.md') $st[0].Id))
$rep = Repair-TxnJournal $d; $cons = Test-TxnConsistency $d
[void](Chk 'T5' 'repair-count' 1 $rep.Count)
[void](Chk 'T5' 'event-not-duplicated' 1 (Count-Id (Join-Path $d 'events.jsonl') $st[0].Id))
[void](Chk 'T5' 'ledger-appended-once' 1 (Count-Id (Join-Path $d '03_修改变更记录.md') $st[0].Id))
[void](Chk 'T5' 'verdict-ok' 'OK' $cons.Rows[0].Verdict)

# ---------------- T6 台账写入后、DONE 写入前终止 ----------------
$d = New-Mem 'T6'
$r = Run-One $d 'T6-kill' 'kill-after-ledger'
$st = @(Get-TxnStates $d)
[void](Chk 'T6' 'state' 'RESERVED>EVENT-WRITTEN>LEDGER-WRITTEN' $st[0].States)
$rep = Repair-TxnJournal $d; $cons = Test-TxnConsistency $d
[void](Chk 'T6' 'repair-count' 1 $rep.Count)
[void](Chk 'T6' 'event-once' 1 (Count-Id (Join-Path $d 'events.jsonl') $st[0].Id))
[void](Chk 'T6' 'ledger-once' 1 (Count-Id (Join-Path $d '03_修改变更记录.md') $st[0].Id))
[void](Chk 'T6' 'verdict-ok' 'OK' $cons.Rows[0].Verdict)

# ---------------- T7 模拟事件写入失败 + 修复重试 ----------------
$d = New-Mem 'T7'
$r = Run-One $d 'T7-fail' 'event-fail'
$st = @(Get-TxnStates $d)
[void](Chk 'T7' 'exit-code' 4 $r.Exit)
[void](Chk 'T7' 'state' 'RESERVED>EVENT-FAILED' $st[0].States)
$rep = Repair-TxnJournal $d; $cons = Test-TxnConsistency $d
[void](Chk 'T7' 'repair-count' 1 $rep.Count)
[void](Chk 'T7' 'event-once-after-retry' 1 (Count-Id (Join-Path $d 'events.jsonl') $st[0].Id))
[void](Chk 'T7' 'verdict-ok' 'OK' $cons.Rows[0].Verdict)

# ---------------- T8 模拟台账写入失败 + 修复重试 ----------------
$d = New-Mem 'T8'
$r = Run-One $d 'T8-fail' 'ledger-fail'
$st = @(Get-TxnStates $d)
[void](Chk 'T8' 'exit-code' 4 $r.Exit)
[void](Chk 'T8' 'state' 'RESERVED>EVENT-WRITTEN>LEDGER-FAILED' $st[0].States)
[void](Chk 'T8' 'event-once-before-repair' 1 (Count-Id (Join-Path $d 'events.jsonl') $st[0].Id))
$rep = Repair-TxnJournal $d; $cons = Test-TxnConsistency $d
[void](Chk 'T8' 'ledger-once-after-retry' 1 (Count-Id (Join-Path $d '03_修改变更记录.md') $st[0].Id))
[void](Chk 'T8' 'event-not-duplicated' 1 (Count-Id (Join-Path $d 'events.jsonl') $st[0].Id))
[void](Chk 'T8' 'verdict-ok' 'OK' $cons.Rows[0].Verdict)

# ---------------- T9 Mutex 超时 ----------------
$d = New-Mem 'T9'
$hold = Start-Process -FilePath $Pwsh -ArgumentList @('-NoProfile', '-File', 'D:\G22_CENTER\07_Deploy\G22-444R\child_txn.ps1', '-Mode', 'hold-lock', '-Root', $d, '-Title', '6') -PassThru
Start-Sleep -Milliseconds 900
$r = Run-One $d 'T9-timeout' 'none' 1500
[void](Chk 'T9' 'exit-code-timeout' 3 $r.Exit)
[void](Chk 'T9' 'no-txn-created' 0 @(Get-TxnStates $d).Count)
[void](Chk 'T9' 'events-empty' 0 (Get-TextShared (Join-Path $d 'events.jsonl')).Trim().Length)
$hold.WaitForExit()

# ---------------- T10 恢复后再重试（幂等、无重复写入） ----------------
$d = New-Mem 'T10'
$null = Run-One $d 'T10-a' 'kill-after-event'
$null = Run-One $d 'T10-b' 'kill-after-reserve'
$rep1 = Repair-TxnJournal $d
$rep2 = Repair-TxnJournal $d
$cons = Test-TxnConsistency $d
$evN = @((Get-TextShared (Join-Path $d 'events.jsonl')) -split "`n" | Where-Object { $_.Trim() }).Count
$lgN = ([regex]::Matches((Get-TextShared (Join-Path $d '03_修改变更记录.md')), '### CHG-')).Count
$st = @(Get-TxnStates $d)
[void](Chk 'T10' 'first-repair' 2 $rep1.Count)
[void](Chk 'T10' 'second-repair-idempotent' 0 $rep2.Count)
[void](Chk 'T10' 'events-total' 2 $evN)
[void](Chk 'T10' 'ledger-total' 2 $lgN)
[void](Chk 'T10' 'all-done' 2 (@($st | Where-Object { $_.Done }).Count))
[void](Chk 'T10' 'consistency-all-ok' 0 (@($cons.Rows | Where-Object { $_.Verdict -ne 'OK' }).Count))
[void](Chk 'T10' 'ids-unique' 2 (@($st | Select-Object -ExpandProperty Id | Sort-Object -Unique).Count))

$csv = Join-Path 'D:\G22_CENTER\07_Deploy\G22-444R\evidence' 'p1_txn.csv'
[IO.File]::WriteAllText($csv, (($script:Res | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
$fail = @($script:Res | Where-Object { -not $_.Pass })
"P1-TOTAL=$($script:Res.Count) FAIL=$($fail.Count)"
$fail | ForEach-Object { "FAILED: $($_.Case)/$($_.Check) expected=$($_.Expected) actual=$($_.Actual)" }
if ($fail.Count -eq 0) { exit 0 } else { exit 1 }
