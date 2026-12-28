#Requires -Version 7.0
<#
  G22-444R · 编号完整事务补正候选库 txn_lib.ps1（v3.0.0-candidate）
  相对 G22-444 id_alloc.ps1 的补正点：
   1) 互斥锁覆盖"取号→事件→台账→核验→DONE"整段，只有 DONE 落盘后才释放（不再提前释放）；
   2) 先落 RESERVED 日志（含事件/台账payload），崩溃后可从日志幂等补齐；
   3) 每步状态写 txn_journal.jsonl（RESERVED/EVENT-WRITTEN/LEDGER-WRITTEN/DONE 及各类失败态）；
   4) Repair-TxnJournal 幂等修复：缺事件补事件、缺台账补台账、核验引用后补 DONE；重复调用不重复写；
   5) Test-TxnConsistency 提供 事件/台账/预留 三方核对；占号损坏或重复单独上报。
  仅用于临时目录验证。
#>
$script:TxnVersion = '3.0.0-candidate'

function Get-Utf8NoBom { return (New-Object Text.UTF8Encoding($false)) }
function Get-TextShared([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return '' }
  $fs = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
  try { $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8); return $sr.ReadToEnd() } finally { $fs.Dispose() }
}
function Add-TextAppend([string]$Path, [string]$Text, [int]$Retries = 6) {
  $delay = 30
  for ($i = 1; $i -le $Retries; $i++) {
    try {
      $fs = [IO.File]::Open($Path, [IO.FileMode]::Append, [IO.FileAccess]::Write, [IO.FileShare]::ReadWrite)
      try { $b = (Get-Utf8NoBom).GetBytes($Text); $fs.Write($b, 0, $b.Length); $fs.Flush($true) } finally { $fs.Dispose() }
      return $i
    } catch {
      if ($i -eq $Retries) { throw }
      Start-Sleep -Milliseconds $delay; $delay = [Math]::Min(120, $delay * 2)
    }
  }
}
function Get-MemPaths([string]$Root) {
  $reg = Join-Path $Root '_registry'
  if (-not (Test-Path -LiteralPath $reg)) { New-Item -ItemType Directory -Path $reg -Force | Out-Null }
  return [pscustomobject]@{
    Root = $Root
    Events = Join-Path $Root 'events.jsonl'
    Ledger = Join-Path $Root '03_修改变更记录.md'
    Journal = Join-Path $reg 'txn_journal.jsonl'
    Reservations = Join-Path $reg 'id_reservations.jsonl'
  }
}
function Get-TxnMutexName([string]$Root) {
  $h = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($Root.ToLowerInvariant()))
  return 'Global\G22_MemIdTxn_' + ([BitConverter]::ToString($h) -replace '-', '').Substring(0, 16)
}
function Get-AllIds3([string]$Root) {
  $ids = @()
  foreach ($f in @((Get-MemPaths $Root).Events, (Get-MemPaths $Root).Ledger, (Get-MemPaths $Root).Reservations, (Get-MemPaths $Root).Journal)) {
    $t = Get-TextShared $f
    if ($t) { $ids += @([regex]::Matches($t, '(?:CHG|BUG|FAIL|D|TEST|TODO|FIX|REV|INV|SKILL)-\d{8}-\d{3}') | ForEach-Object { $_.Value }) }
  }
  return $ids
}
function New-Id3([string]$Root, [string]$Prefix) {
  $d = Get-Date -Format 'yyyyMMdd'
  $all = Get-AllIds3 $Root
  $max = 0
  foreach ($i in $all) {
    if ($i -like "$Prefix-$d-*") { $n = [int]($i.Substring($i.Length - 3)); if ($n -gt $max) { $max = $n } }
  }
  return ('{0}-{1}-{2:D3}' -f $Prefix, $d, ($max + 1))
}
function Add-Journal([string]$Root, $Obj) {
  $line = ($Obj | ConvertTo-Json -Compress -Depth 5) + "`n"
  [void](Add-TextAppend (Get-MemPaths $Root).Journal $line)
}
function Get-JournalRecords([string]$Root) {
  $t = Get-TextShared (Get-MemPaths $Root).Journal
  $recs = @()
  foreach ($ln in ($t -split "`n")) {
    if (-not $ln.Trim()) { continue }
    try { $recs += ($ln | ConvertFrom-Json) } catch { $recs += [pscustomobject]@{ txn = 'CORRUPT'; state = 'JOURNAL-UNPARSABLE'; raw = $ln } }
  }
  return $recs
}
function Get-TxnStates([string]$Root) {
  $recs = Get-JournalRecords $Root
  $byTxn = @{}
  foreach ($r in $recs) {
    if ($r.txn -eq 'CORRUPT') { continue }
    if (-not $byTxn.ContainsKey($r.txn)) { $byTxn[$r.txn] = @() }
    $byTxn[$r.txn] += $r
  }
  $out = @()
  foreach ($k in $byTxn.Keys) {
    $list = $byTxn[$k]
    $first = @($list | Where-Object { $_.state -eq 'RESERVED' })[0]
    if (-not $first) { $first = $list[0] }
    $out += [pscustomobject]@{
      Txn = $k; Id = $first.id; Type = $first.type; Title = $first.title
      EventLine = $first.event_line; LedgerText = $first.ledger_text
      States = (($list | ForEach-Object { $_.state }) -join '>')
      Last = $list[-1].state
      Done = [bool](@($list | Where-Object { $_.state -eq 'DONE' }).Count)
    }
  }
  return $out
}

function Invoke-TxnLog {
  param(
    [Parameter(Mandatory)][string]$Root,
    [string]$Prefix = 'CHG',
    [string]$Title = '',
    [int]$LockTimeoutMs = 30000,
    [string]$FaultPoint = 'none'
  )
  $p = Get-MemPaths $Root
  $mtx = New-Object Threading.Mutex($false, (Get-TxnMutexName $Root))
  $got = $false
  try { $got = $mtx.WaitOne($LockTimeoutMs) } catch { $got = $false }
  if (-not $got) { $mtx.Dispose(); return [pscustomobject]@{ Ok = $false; Code = 'LOCK-TIMEOUT'; Id = '' } }
  $id = ''; $txn = [guid]::NewGuid().ToString('N').Substring(0, 12)
  try {
    $id = New-Id3 $Root $Prefix
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'
    $eventRec = [ordered]@{ ts = $ts; type = $Prefix; id = $id; title = $Title; pid = $PID; txn = $txn; root = $Root }
    $eventLine = ($eventRec | ConvertTo-Json -Compress)
    $ledgerText = "`r`n### $id $Title`r`n- 时间：$ts`r`n- 事务：$txn`r`n"
    Add-Journal $Root ([ordered]@{ txn = $txn; id = $id; type = $Prefix; title = $Title; state = 'RESERVED'; ts = $ts; pid = $PID; event_line = $eventLine; ledger_text = $ledgerText })
    # 预留记录（审计用，与事件/台账三方核对）
    [void](Add-TextAppend $p.Reservations ((([ordered]@{ id = $id; prefix = $Prefix; date = (Get-Date -Format 'yyyyMMdd'); txn = $txn; ts = $ts; pid = $PID; state = 'RESERVED' }) | ConvertTo-Json -Compress) + "`n"))
    if ($FaultPoint -eq 'kill-after-reserve') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    # 事件
    try {
      if ($FaultPoint -eq 'event-fail') { throw 'INJECTED-EVENT-FAIL' }
      [void](Add-TextAppend $p.Events ($eventLine + "`n"))
      Add-Journal $Root ([ordered]@{ txn = $txn; id = $id; state = 'EVENT-WRITTEN'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID })
    } catch {
      Add-Journal $Root ([ordered]@{ txn = $txn; id = $id; state = 'EVENT-FAILED'; detail = "$($_.Exception.Message)"; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
      return [pscustomobject]@{ Ok = $false; Code = 'EVENT-FAILED'; Id = $id; Txn = $txn }
    }
    if ($FaultPoint -eq 'kill-after-event') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    # 台账
    try {
      if ($FaultPoint -eq 'ledger-fail') { throw 'INJECTED-LEDGER-FAIL' }
      [void](Add-TextAppend $p.Ledger $ledgerText)
      Add-Journal $Root ([ordered]@{ txn = $txn; id = $id; state = 'LEDGER-WRITTEN'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID })
    } catch {
      Add-Journal $Root ([ordered]@{ txn = $txn; id = $id; state = 'LEDGER-FAILED'; detail = "$($_.Exception.Message)"; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
      return [pscustomobject]@{ Ok = $false; Code = 'LEDGER-FAILED'; Id = $id; Txn = $txn }
    }
    if ($FaultPoint -eq 'kill-after-ledger') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    # 核验引用关系
    $evOk = (Get-TextShared $p.Events).Contains($id)
    $lgOk = (Get-TextShared $p.Ledger).Contains($id)
    if (-not ($evOk -and $lgOk)) {
      Add-Journal $Root ([ordered]@{ txn = $txn; id = $id; state = 'VERIFY-FAILED'; detail = "event=$evOk ledger=$lgOk" })
      return [pscustomobject]@{ Ok = $false; Code = 'VERIFY-FAILED'; Id = $id; Txn = $txn }
    }
    Add-Journal $Root ([ordered]@{ txn = $txn; id = $id; state = 'VERIFIED'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
    if ($FaultPoint -eq 'done-fail') {
      Add-Journal $Root ([ordered]@{ txn = $txn; id = $id; state = 'DONE-FAILED'; detail = 'INJECTED-DONE-FAIL' })
      return [pscustomobject]@{ Ok = $false; Code = 'DONE-FAILED'; Id = $id; Txn = $txn }
    }
    Add-Journal $Root ([ordered]@{ txn = $txn; id = $id; state = 'DONE'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID })
    [void](Add-TextAppend $p.Reservations ((([ordered]@{ id = $id; prefix = $Prefix; txn = $txn; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID; state = 'DONE' }) | ConvertTo-Json -Compress) + "`n"))
    return [pscustomobject]@{ Ok = $true; Code = 'DONE'; Id = $id; Txn = $txn }
  } finally {
    try { [void]$mtx.ReleaseMutex() } catch { }
    $mtx.Dispose()
  }
}

function Repair-TxnJournal {
  param([Parameter(Mandatory)][string]$Root)
  $p = Get-MemPaths $Root
  $mtx = New-Object Threading.Mutex($false, (Get-TxnMutexName $Root))
  $got = $false
  try { $got = $mtx.WaitOne(30000) } catch { $got = $false }
  if (-not $got) { return [pscustomobject]@{ Ok = $false; Code = 'LOCK-TIMEOUT'; Rows = @() } }
  $rows = @()
  try {
    $states = @(Get-TxnStates $Root | Where-Object { -not $_.Done })
    foreach ($s in $states) {
      $actions = @(); $dupGuard = @{}
      $evText = Get-TextShared $p.Events; $lgText = Get-TextShared $p.Ledger
      if (-not $evText.Contains($s.Id)) {
        if ($s.EventLine) { [void](Add-TextAppend $p.Events ($s.EventLine + "`n")); $actions += 'appended-event' }
      } else { $actions += 'event-present' }
      if (-not $lgText.Contains($s.Id)) {
        if ($s.LedgerText) { [void](Add-TextAppend $p.Ledger $s.LedgerText); $actions += 'appended-ledger' }
      } else { $actions += 'ledger-present' }
      $evOk = (Get-TextShared $p.Events).Contains($s.Id); $lgOk = (Get-TextShared $p.Ledger).Contains($s.Id)
      if ($evOk -and $lgOk) {
        Add-Journal $Root ([ordered]@{ txn = $s.Txn; id = $s.Id; state = 'REPAIRED'; detail = ($actions -join ','); ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
        Add-Journal $Root ([ordered]@{ txn = $s.Txn; id = $s.Id; state = 'DONE'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); repaired = $true })
        if (-not (Get-TextShared $p.Reservations).Contains($s.Id)) {
          [void](Add-TextAppend $p.Reservations ((([ordered]@{ id = $s.Id; prefix = $(if ($s.Type) { $s.Type } else { 'CHG' }); txn = $s.Txn; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); state = 'RESERVED-REPAIRED' }) | ConvertTo-Json -Compress) + "`n"))
          [void](Add-TextAppend $p.Reservations ((([ordered]@{ id = $s.Id; prefix = $(if ($s.Type) { $s.Type } else { 'CHG' }); txn = $s.Txn; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); state = 'DONE-REPAIRED' }) | ConvertTo-Json -Compress) + "`n"))
          $actions += 'appended-reservation'
        }
        $actions += 'done'
      } else {
        Add-Journal $Root ([ordered]@{ txn = $s.Txn; id = $s.Id; state = 'REPAIR-BLOCKED'; detail = "event=$evOk ledger=$lgOk" })
        $actions += 'repair-blocked'
      }
      $rows += [pscustomobject]@{ Txn = $s.Txn; Id = $s.Id; PrevStates = $s.States; Actions = ($actions -join ' | ') }
    }
    return [pscustomobject]@{ Ok = $true; Code = 'REPAIRED'; Count = @($states).Count; Rows = $rows }
  } finally { try { [void]$mtx.ReleaseMutex() } catch { }; $mtx.Dispose() }
}

function Test-TxnConsistency {
  param([Parameter(Mandatory)][string]$Root)
  $p = Get-MemPaths $Root
  $ev = Get-TextShared $p.Events; $lg = Get-TextShared $p.Ledger; $rs = Get-TextShared $p.Reservations
  $states = @(Get-TxnStates $Root)
  $rows = @()
  foreach ($s in $states) {
    $evOk = $ev.Contains($s.Id); $lgOk = $lg.Contains($s.Id); $rsOk = $rs.Contains($s.Id)
    $verdict = if ($evOk -and $lgOk -and $s.Done) { 'OK' } elseif ($s.Done -and -not ($evOk -and $lgOk)) { 'DONE-BUT-MISSING-PAYLOAD' } else { 'INCOMPLETE' }
    $rows += [pscustomobject]@{ Txn = $s.Txn; Id = $s.Id; Event = $evOk; Ledger = $lgOk; Reservation = $rsOk; Done = $s.Done; Verdict = $verdict; States = $s.States }
  }
  $dupIds = @($states | Group-Object Id | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name })
  return [pscustomobject]@{ Rows = $rows; DuplicateIds = $dupIds; Total = $rows.Count }
}
