#Requires -Version 7.0
<#
  G22-444R-2 · 编号事务候选库 txn_lib2.ps1（v3.1.0-candidate）
  相对 G22-444R txn_lib.ps1 的补正：
   1) 一致性判定改为 (id, txn) 精确关联：事件行/台账段落/预留行/日志都按 txn 归并，
      编号只在别的事务上出现即判 TXN-MISMATCH，不再"出现过就算"；
   2) 预留状态机校验：RESERVED→DONE，缺 DONE / 重复 / 倒退 / txn 不匹配都不得判 OK；
   3) Repair 增加"预留仍是 RESERVED"的幂等补齐，不再只看编号存在；
   4) 明确 DONE 提交协议：先写预留 DONE（数据侧），后写 journal DONE（事务侧）；
      任一侧失败都落成可识别状态，二者不齐不得显示成功；
   5) AbandonedMutexException 按"已取得所有权"处理：接管后先核验/修复未完成事务再取号；
      超时、接管、释放失败使用不同结果码；
   6) 损坏/重复/截断预留行只上报，不猜测修复（BLOCKED）。
#>
$script:Txn2Version = '3.1.0-candidate'

function Get-Utf8NoBom2 { return (New-Object Text.UTF8Encoding($false)) }
function Get-TextShared2([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return '' }
  $fs = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
  try { $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8); return $sr.ReadToEnd() } finally { $fs.Dispose() }
}
function Add-TextAppend2([string]$Path, [string]$Text, [int]$Retries = 6) {
  $delay = 30
  for ($i = 1; $i -le $Retries; $i++) {
    try {
      $fs = [IO.File]::Open($Path, [IO.FileMode]::Append, [IO.FileAccess]::Write, [IO.FileShare]::ReadWrite)
      try { $b = (Get-Utf8NoBom2).GetBytes($Text); $fs.Write($b, 0, $b.Length); $fs.Flush($true) } finally { $fs.Dispose() }
      return $i
    } catch { if ($i -eq $Retries) { throw }; Start-Sleep -Milliseconds $delay; $delay = [Math]::Min(120, $delay * 2) }
  }
}
function Get-MemPaths2([string]$Root) {
  $reg = Join-Path $Root '_registry'
  if (-not (Test-Path -LiteralPath $reg)) { New-Item -ItemType Directory -Path $reg -Force | Out-Null }
  return [pscustomobject]@{
    Root = $Root; Events = Join-Path $Root 'events.jsonl'; Ledger = Join-Path $Root '03_修改变更记录.md'
    Journal = Join-Path $reg 'txn_journal.jsonl'; Reservations = Join-Path $reg 'id_reservations.jsonl'
  }
}
function Get-TxnMutexName2([string]$Root) {
  $h = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($Root.ToLowerInvariant()))
  return 'Global\G22_MemIdTxn2_' + ([BitConverter]::ToString($h) -replace '-', '').Substring(0, 16)
}
function Get-AllIds2([string]$Root) {
  $p = Get-MemPaths2 $Root; $ids = @()
  foreach ($f in @($p.Events, $p.Ledger, $p.Reservations, $p.Journal)) {
    $t = Get-TextShared2 $f
    if ($t) { $ids += @([regex]::Matches($t, '(?:CHG|BUG|FAIL|D|TEST|TODO|FIX|REV|INV|SKILL)-\d{8}-\d{3}') | ForEach-Object { $_.Value }) }
  }
  return $ids
}
function New-Id4([string]$Root, [string]$Prefix) {
  $d = Get-Date -Format 'yyyyMMdd'; $max = 0
  foreach ($i in (Get-AllIds2 $Root)) { if ($i -like "$Prefix-$d-*") { $n = [int]($i.Substring($i.Length - 3)); if ($n -gt $max) { $max = $n } } }
  return ('{0}-{1}-{2:D3}' -f $Prefix, $d, ($max + 1))
}
function Add-Journal2([string]$Root, $Obj) { [void](Add-TextAppend2 (Get-MemPaths2 $Root).Journal ((($Obj | ConvertTo-Json -Compress -Depth 6)) + "`n")) }
function Add-Reservation2([string]$Root, $Obj) { [void](Add-TextAppend2 (Get-MemPaths2 $Root).Reservations ((($Obj | ConvertTo-Json -Compress -Depth 6)) + "`n")) }

# ---------- 归并解析（按 txn 关联） ----------
function Get-EventEntries([string]$Root) {
  $out = @(); $i = 0
  foreach ($ln in ((Get-TextShared2 (Get-MemPaths2 $Root).Events) -split "`n")) {
    $i++; if (-not $ln.Trim()) { continue }
    try { $o = $ln | ConvertFrom-Json; $out += [pscustomobject]@{ Line = $i; Id = [string]$o.id; Txn = [string]$o.txn; Type = [string]$o.type } }
    catch { $out += [pscustomobject]@{ Line = $i; Id = 'CORRUPT'; Txn = 'CORRUPT'; Type = 'CORRUPT' } }
  }
  return $out
}
function Get-LedgerEntries([string]$Root) {
  $lines = @((Get-TextShared2 (Get-MemPaths2 $Root).Ledger) -split "`r?`n")
  $out = @()
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^###\s+((?:CHG|BUG|FAIL|D|TEST|TODO|FIX|REV|INV|SKILL)-\d{8}-\d{3})\s') {
      $id = $Matches[1]; $txn = ''
      for ($j = $i + 1; $j -le [Math]::Min($i + 4, $lines.Count - 1); $j++) {
        if ($lines[$j] -match '事务[：:]\s*([0-9a-f]{8,})') { $txn = $Matches[1]; break }
      }
      $out += [pscustomobject]@{ Line = $i + 1; Id = $id; Txn = $txn }
    }
  }
  return $out
}
function Get-ReservationEntries([string]$Root) {
  $out = @(); $i = 0
  foreach ($ln in ((Get-TextShared2 (Get-MemPaths2 $Root).Reservations) -split "`n")) {
    $i++; if (-not $ln.Trim()) { continue }
    try {
      $o = $ln | ConvertFrom-Json
      $out += [pscustomobject]@{ Line = $i; Id = [string]$o.id; Txn = [string]$o.txn; State = [string]$o.state; Parsed = $true }
    } catch { $out += [pscustomobject]@{ Line = $i; Id = 'CORRUPT'; Txn = 'CORRUPT'; State = 'UNPARSABLE'; Parsed = $false } }
  }
  return $out
}
function Get-JournalStates2([string]$Root) {
  $recs = @()
  foreach ($ln in ((Get-TextShared2 (Get-MemPaths2 $Root).Journal) -split "`n")) {
    if (-not $ln.Trim()) { continue }
    try { $recs += ($ln | ConvertFrom-Json) } catch { $recs += [pscustomobject]@{ txn = 'CORRUPT'; state = 'UNPARSABLE' } }
  }
  $byTxn = @{}
  foreach ($r in $recs) {
    if ($r.txn -eq 'CORRUPT') { continue }
    if (-not $byTxn.ContainsKey($r.txn)) { $byTxn[$r.txn] = @() }
    $byTxn[$r.txn] += $r
  }
  $out = @()
  foreach ($k in $byTxn.Keys) {
    $list = $byTxn[$k]; $first = @($list | Where-Object { $_.state -eq 'RESERVED' })[0]
    if (-not $first) { $first = $list[0] }
    $out += [pscustomobject]@{
      Txn = $k; Id = [string]$first.id; Type = [string]$first.type; Title = [string]$first.title
      EventLine = $first.event_line; LedgerText = $first.ledger_text
      States = (($list | ForEach-Object { $_.state }) -join '>'); Last = [string]$list[-1].state
    }
  }
  return $out
}

function Test-TxnConsistency2 {
  param([Parameter(Mandatory)][string]$Root)
  $ev = @(Get-EventEntries $Root); $lg = @(Get-LedgerEntries $Root); $rs = @(Get-ReservationEntries $Root); $js = @(Get-JournalStates2 $Root)
  $rsBad = @($rs | Where-Object { -not $_.Parsed }).Count
  $jBad = 0; foreach ($ln in ((Get-TextShared2 (Get-MemPaths2 $Root).Journal) -split "`n")) { if ($ln.Trim()) { try { $null = $ln | ConvertFrom-Json } catch { $jBad++ } } }
  $rows = @()
  # 全局：同一编号被不同 txn 使用
  $idTxn = @{}
  foreach ($x in ($ev + $lg + $rs)) { if ($x.Id -ne 'CORRUPT') { if (-not $idTxn.ContainsKey($x.Id)) { $idTxn[$x.Id] = @{} }; $idTxn[$x.Id][$x.Txn] = $true } }
  $collided = @($idTxn.Keys | Where-Object { $idTxn[$_].Keys.Count -gt 1 })
  foreach ($s in $js) {
    $p = @()
    $evM = @($ev | Where-Object { $_.Txn -eq $s.Txn -and $_.Id -eq $s.Id })
    $evOther = @($ev | Where-Object { $_.Id -eq $s.Id -and $_.Txn -ne $s.Txn })
    $lgM = @($lg | Where-Object { $_.Txn -eq $s.Txn -and $_.Id -eq $s.Id })
    $lgOther = @($lg | Where-Object { $_.Id -eq $s.Id -and $_.Txn -ne $s.Txn })
    $rsAll = @($rs | Where-Object { $_.Id -eq $s.Id -and $_.Txn -eq $s.Txn })
    $rsRes = @($rsAll | Where-Object { $_.State -eq 'RESERVED' })
    $rsDone = @($rsAll | Where-Object { $_.State -eq 'DONE' })
    if ($evM.Count -eq 0) { if ($evOther.Count -gt 0) { $p += 'EVENT-TXN-MISMATCH' } else { $p += 'NO-EVENT' } }
    if ($evM.Count -gt 1) { $p += 'EVENT-DUPLICATE' }
    if ($lgM.Count -eq 0) { if ($lgOther.Count -gt 0) { $p += 'LEDGER-TXN-MISMATCH' } else { $p += 'NO-LEDGER' } }
    if ($lgM.Count -gt 1) { $p += 'LEDGER-DUPLICATE' }
    if ($rsAll.Count -eq 0) { $p += 'RESERVATION-MISSING' }
    if ($rsRes.Count -gt 1) { $p += 'RESERVATION-RESERVED-DUPLICATE' }
    if ($rsDone.Count -gt 1) { $p += 'RESERVATION-DONE-DUPLICATE' }
    if ($rsRes.Count -ge 1 -and $rsDone.Count -ge 1) {
      $resLine = ($rsRes | Measure-Object Line -Minimum).Minimum; $doneLine = ($rsDone | Measure-Object Line -Maximum).Maximum
      if ($doneLine -lt $resLine) { $p += 'RESERVATION-REGRESSION' }
    }
    if ($rsRes.Count -ge 1 -and $rsDone.Count -eq 0) { $p += 'RESERVATION-STALE-RESERVED' }
    if ($rsDone.Count -ge 1 -and $rsRes.Count -eq 0) { $p += 'RESERVATION-DONE-WITHOUT-RESERVED' }
    if ($rsBad -gt 0 -or -not (@($rsAll | Where-Object { $_.Parsed }).Count -eq $rsAll.Count)) { $p += 'RESERVATION-UNPARSABLE' }
    if ($jBad -gt 0) { $p += 'JOURNAL-UNPARSABLE' }
    if ($collided -contains $s.Id) { $p += 'ID-COLLISION-DIFFERENT-TXN' }
    if ($s.Last -ne 'DONE') { $p += "JOURNAL-NOT-DONE($($s.Last))" }
    $ok = ($p.Count -eq 0)
    $rows += [pscustomobject]@{
      Txn = $s.Txn; Id = $s.Id; Event = $evM.Count; Ledger = $lgM.Count
      RsReserved = $rsRes.Count; RsDone = $rsDone.Count; JournalLast = $s.Last
      Problems = ($p -join ','); Verdict = $(if ($ok) { 'OK' } else { 'DEFECT' }); States = $s.States
    }
  }
  return [pscustomobject]@{ Rows = $rows; CollidedIds = $collided; Total = $rows.Count; Ok = @($rows | Where-Object { $_.Verdict -eq 'OK' }).Count; Unparsable = ($rsBad + $jBad) }
}

# ---------- 修复：幂等、按 txn 补齐，冲突不猜 ----------
function Repair-TxnJournal2 {
  param([Parameter(Mandatory)][string]$Root, [switch]$AssumeLocked)
  $p = Get-MemPaths2 $Root
  $mtx = $null; $got = $false; $takenOver = $false; $releaseFail = $false
  if (-not $AssumeLocked) {
    $mtx = New-Object Threading.Mutex($false, (Get-TxnMutexName2 $Root))
    try { $got = $mtx.WaitOne(30000) }
    catch { if (Test-AbandonedErr $_) { $got = $true; $takenOver = $true } else { $got = $false } }
    if (-not $got) { if ($mtx) { $mtx.Dispose() }; return [pscustomobject]@{ Ok = $false; Code = 'LOCK-TIMEOUT'; TakenOver = $false; Count = 0; Rows = @() } }
  }
  $rows = @(); $blocked = @()
  try {
    $cons = Test-TxnConsistency2 $Root
    foreach ($row in @($cons.Rows | Where-Object { $_.Verdict -ne 'OK' })) {
      $s = @(Get-JournalStates2 $Root | Where-Object { $_.Txn -eq $row.Txn })[0]
      $actions = @()
      if ($row.Problems -match 'ID-COLLISION|UNPARSABLE|REGRESSION|DONE-DUPLICATE|RESERVED-DUPLICATE') {
        Add-Journal2 $Root ([ordered]@{ txn = $row.Txn; id = $row.Id; state = 'REPAIR-BLOCKED'; detail = $row.Problems; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
        $blocked += [pscustomobject]@{ Txn = $row.Txn; Id = $row.Id; Reason = $row.Problems }
        continue
      }
      if (-not $s) { $blocked += [pscustomobject]@{ Txn = $row.Txn; Id = $row.Id; Reason = 'NO-JOURNAL' }; continue }
      # 1 事件
      if ($row.Event -eq 0) {
        if ($s.EventLine) { [void](Add-TextAppend2 $p.Events ($s.EventLine + "`n")); $actions += 'appended-event' }
        else { $blocked += [pscustomobject]@{ Txn = $row.Txn; Id = $row.Id; Reason = 'NO-EVENT-PAYLOAD' } ; continue }
      } elseif ($row.Event -gt 1) { Add-Journal2 $Root ([ordered]@{ txn = $row.Txn; id = $row.Id; state = 'REPAIR-BLOCKED'; detail = 'EVENT-DUPLICATE' }); $blocked += [pscustomobject]@{ Txn = $row.Txn; Id = $row.Id; Reason = 'EVENT-DUPLICATE' }; continue }
      # 2 台账
      if ($row.Ledger -eq 0) {
        if ($s.LedgerText) { [void](Add-TextAppend2 $p.Ledger $s.LedgerText); $actions += 'appended-ledger' }
        else { $blocked += [pscustomobject]@{ Txn = $row.Txn; Id = $row.Id; Reason = 'NO-LEDGER-PAYLOAD' }; continue }
      } elseif ($row.Ledger -gt 1) { Add-Journal2 $Root ([ordered]@{ txn = $row.Txn; id = $row.Id; state = 'REPAIR-BLOCKED'; detail = 'LEDGER-DUPLICATE' }); $blocked += [pscustomobject]@{ Txn = $row.Txn; Id = $row.Id; Reason = 'LEDGER-DUPLICATE' }; continue }
      # 3 预留：缺 RESERVED 补 RESERVED；有 RESERVED 无 DONE 补 DONE（核心补正）
      if ($row.RsReserved -eq 0) {
        Add-Reservation2 $Root ([ordered]@{ id = $row.Id; type = $(if ($s.Type) { $s.Type } else { 'CHG' }); txn = $s.Txn; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); state = 'RESERVED'; repaired = $true })
        $actions += 'appended-reserved'
      }
      if ($row.RsDone -eq 0) {
        Add-Reservation2 $Root ([ordered]@{ id = $row.Id; type = $(if ($s.Type) { $s.Type } else { 'CHG' }); txn = $s.Txn; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); state = 'DONE'; repaired = $true })
        $actions += 'appended-reserved-done'
      }
      # 4 journal DONE
      if ($row.JournalLast -ne 'DONE') {
        Add-Journal2 $Root ([ordered]@{ txn = $row.Txn; id = $row.Id; state = 'REPAIRED'; detail = ($actions -join ','); ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
        Add-Journal2 $Root ([ordered]@{ txn = $row.Txn; id = $row.Id; state = 'DONE'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); repaired = $true })
        $actions += 'journal-done'
      }
      $rows += [pscustomobject]@{ Txn = $row.Txn; Id = $row.Id; Prev = $row.Problems; Actions = ($actions -join '|') }
    }
    return [pscustomobject]@{ Ok = ($blocked.Count -eq 0); Code = $(if ($blocked.Count -eq 0) { 'REPAIRED' } else { 'REPAIR-PARTIAL' }); TakenOver = $takenOver; Count = $rows.Count; Rows = $rows; Blocked = $blocked; ReleaseOk = -not $releaseFail }
  } finally {
    if ($mtx -and $got) { try { [void]$mtx.ReleaseMutex() } catch { $releaseFail = $true } }
    if ($mtx) { $mtx.Dispose() }
  }
}

function Test-AbandonedErr {
  param([Parameter(Mandatory)]$Err)
  $e = $Err.Exception
  while ($null -ne $e) {
    if ($e -is [System.Threading.AbandonedMutexException]) { return $true }
    $e = $e.InnerException
  }
  return $false
}
# ---------- 事务：预留 DONE 先写，journal DONE 后写；接管先修复；单一出口 ----------
function Invoke-TxnLog2 {
  param(
    [Parameter(Mandatory)][string]$Root,
    [string]$Prefix = 'CHG',
    [string]$Title = '',
    [int]$LockTimeoutMs = 30000,
    [string]$FaultPoint = 'none'
  )
  $p = Get-MemPaths2 $Root
  $mtx = New-Object Threading.Mutex($false, (Get-TxnMutexName2 $Root))
  $got = $false; $takenOver = $false; $releaseFail = $false
  try { $got = $mtx.WaitOne($LockTimeoutMs) }
  catch { if (Test-AbandonedErr $_) { $got = $true; $takenOver = $true } else { $got = $false } }
  if (-not $got) { $mtx.Dispose(); return [pscustomobject]@{ Ok = $false; Code = 'LOCK-TIMEOUT'; Id = ''; Txn = ''; TakenOver = $false; ReleaseOk = $true } }
  $txn = [guid]::NewGuid().ToString('N').Substring(0, 12)
  $id = ''; $stage = 'LOCKED'
  $result = $null
  try {
    if ($takenOver -and $FaultPoint -ne 'skip-takeover-repair') {
      $stage = 'TAKEOVER-REPAIR'
      $rep = Repair-TxnJournal2 -Root $Root -AssumeLocked
      if (-not $rep.Ok) {
        $result = [pscustomobject]@{ Ok = $false; Code = 'TAKEOVER-REPAIR-BLOCKED'; Id = ''; Txn = ''; TakenOver = $true; ReleaseOk = $true; Blocked = $rep.Blocked }
        return $result
      }
    }
    $stage = 'ID'; $id = New-Id4 $Root $Prefix
    if ($FaultPoint -eq 'reserve-fail') { $result = [pscustomobject]@{ Ok = $false; Code = 'RESERVE-FAILED'; Id = $id; Txn = $txn; TakenOver = $takenOver; ReleaseOk = $true }; return $result }
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'
    $eventLine = (([ordered]@{ ts = $ts; type = $Prefix; id = $id; title = $Title; pid = $PID; txn = $txn; root = $Root }) | ConvertTo-Json -Compress)
    $ledgerText = "`r`n### $id $Title`r`n- 时间：$ts`r`n- 事务：$txn`r`n"
    Add-Journal2 $Root ([ordered]@{ txn = $txn; id = $id; type = $Prefix; title = $Title; state = 'RESERVED'; ts = $ts; pid = $PID; event_line = $eventLine; ledger_text = $ledgerText })
    Add-Reservation2 $Root ([ordered]@{ id = $id; type = $Prefix; txn = $txn; ts = $ts; pid = $PID; state = 'RESERVED' })
    if ($FaultPoint -eq 'kill-after-reserve') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    $stage = 'EVENT'
    try {
      if ($FaultPoint -eq 'event-fail') { throw 'INJECTED-EVENT-FAIL' }
      [void](Add-TextAppend2 $p.Events ($eventLine + "`n"))
      Add-Journal2 $Root ([ordered]@{ txn = $txn; id = $id; state = 'EVENT-WRITTEN'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
    } catch {
      Add-Journal2 $Root ([ordered]@{ txn = $txn; id = $id; state = 'EVENT-FAILED'; detail = "$($_.Exception.Message)" })
      $result = [pscustomobject]@{ Ok = $false; Code = 'EVENT-FAILED'; Id = $id; Txn = $txn; TakenOver = $takenOver; ReleaseOk = $true }; return $result
    }
    if ($FaultPoint -eq 'kill-after-event') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    $stage = 'LEDGER'
    try {
      if ($FaultPoint -eq 'ledger-fail') { throw 'INJECTED-LEDGER-FAIL' }
      [void](Add-TextAppend2 $p.Ledger $ledgerText)
      Add-Journal2 $Root ([ordered]@{ txn = $txn; id = $id; state = 'LEDGER-WRITTEN'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
    } catch {
      Add-Journal2 $Root ([ordered]@{ txn = $txn; id = $id; state = 'LEDGER-FAILED'; detail = "$($_.Exception.Message)" })
      $result = [pscustomobject]@{ Ok = $false; Code = 'LEDGER-FAILED'; Id = $id; Txn = $txn; TakenOver = $takenOver; ReleaseOk = $true }; return $result
    }
    if ($FaultPoint -eq 'kill-after-ledger') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    $stage = 'VERIFY'
    $evOk = @(Get-EventEntries $Root | Where-Object { $_.Txn -eq $txn -and $_.Id -eq $id }).Count -eq 1
    $lgOk = @(Get-LedgerEntries $Root | Where-Object { $_.Txn -eq $txn -and $_.Id -eq $id }).Count -eq 1
    if (-not ($evOk -and $lgOk)) {
      Add-Journal2 $Root ([ordered]@{ txn = $txn; id = $id; state = 'VERIFY-FAILED'; detail = "event=$evOk ledger=$lgOk" })
      $result = [pscustomobject]@{ Ok = $false; Code = 'VERIFY-FAILED'; Id = $id; Txn = $txn; TakenOver = $takenOver; ReleaseOk = $true }; return $result
    }
    Add-Journal2 $Root ([ordered]@{ txn = $txn; id = $id; state = 'VERIFIED'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
    if ($FaultPoint -eq 'kill-before-done') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    $stage = 'RESDONE'
    try {
      if ($FaultPoint -eq 'resdone-fail') { throw 'INJECTED-RESERVATION-DONE-FAIL' }
      Add-Reservation2 $Root ([ordered]@{ id = $id; type = $Prefix; txn = $txn; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID; state = 'DONE' })
    } catch {
      Add-Journal2 $Root ([ordered]@{ txn = $txn; id = $id; state = 'RESERVATION-DONE-FAILED'; detail = "$($_.Exception.Message)" })
      $result = [pscustomobject]@{ Ok = $false; Code = 'RESERVATION-DONE-FAILED'; Id = $id; Txn = $txn; TakenOver = $takenOver; ReleaseOk = $true }; return $result
    }
    $stage = 'JDONE'
    try {
      if ($FaultPoint -eq 'jdone-fail') { throw 'INJECTED-JOURNAL-DONE-FAIL' }
      Add-Journal2 $Root ([ordered]@{ txn = $txn; id = $id; state = 'DONE'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID })
      $result = [pscustomobject]@{ Ok = $true; Code = $(if ($takenOver) { 'DONE-AFTER-TAKEOVER' } else { 'DONE' }); Id = $id; Txn = $txn; TakenOver = $takenOver; ReleaseOk = $true }
    } catch {
      Add-Journal2 $Root ([ordered]@{ txn = $txn; id = $id; state = 'JOURNAL-DONE-FAILED'; detail = "$($_.Exception.Message)" })
      $result = [pscustomobject]@{ Ok = $false; Code = 'JOURNAL-DONE-FAILED'; Id = $id; Txn = $txn; TakenOver = $takenOver; ReleaseOk = $true }
    }
  } finally {
    if ($got) { try { [void]$mtx.ReleaseMutex() } catch { $releaseFail = $true } }
    $mtx.Dispose()
  }
  if ($releaseFail) {
    $result.ReleaseOk = $false
    $result.Code = "$($result.Code)+RELEASE-FAILED"
  }
  return $result
}
