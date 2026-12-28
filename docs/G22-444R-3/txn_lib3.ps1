#Requires -Version 7.0
<#
  G22-444R-3 · 编号事务候选库 txn_lib3.ps1（v3.2.0-candidate）
  相对 txn_lib2.ps1（v3.1.0, 27e85a4）的补正：
    1) 全量反向盘点：不再以 journal 为唯一检查起点。events / ledger / reservations / journal
       四类记录各自解析成带行号的记录集，逐条归入"单元"，每条源记录都必须落在某个单元行里，
       允许的例外只有显式 UNPARSABLE 行；盘点后做总量对账（Attributed 之和 == 源记录数）。
    2) 新增孤儿与交叉判别：RESERVATION-NO-JOURNAL / EVENT-NO-JOURNAL / LEDGER-NO-JOURNAL /
       JOURNAL-NO-EVENT / JOURNAL-NO-LEDGER / JOURNAL-NO-RESERVATION / TXN-MISSING(<src>) /
       ID-COLLISION-DIFFERENT-TXN / RESERVATION-DONE-WITHOUT-RESERVED / REGRESSION /
       重复 / 截断不可解析，全部单列。
    3) 修复规则：已有 DONE 之后不得再追加 RESERVED（DONE 缺 RESERVED 一律 REPAIR-BLOCKED，
       交人处置），只补缺失的 RESERVED（在 DONE 之前）与缺失的 DONE；不可无损判断的只写
       REPAIR-BLOCKED，不覆盖不猜测。
    4) Mutex 单一出口：Invoke-TxnLog3 / Repair-TxnJournal3 全部提前返回改为设置结果状态 +
       单一出口释放，释放失败在出口后追加 +RELEASE-FAILED，不会被提前构造的结果吞掉。
    5) 结果码区分：DONE / DONE-AFTER-TAKEOVER / LOCK-TIMEOUT / TAKEOVER-REPAIR-BLOCKED /
       EVENT-FAILED / LEDGER-FAILED / VERIFY-FAILED / RESERVATION-DONE-FAILED /
       JOURNAL-DONE-FAILED / REPAIRED / REPAIR-PARTIAL / REPAIR-BLOCKED，均可叠加 +RELEASE-FAILED。
  测试缝：$script:SimReleaseFail = $true 时，出口处强制置 releaseFail（仅测试用，生产不置位）。
#>
$script:TxnLib3Version = '3.2.0-candidate'
$script:SimReleaseFail = $false

function Get-Utf8NoBom3 { return (New-Object Text.UTF8Encoding($false)) }
function Get-TextShared3([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return '' }
  $fs = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
  try { $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8); return $sr.ReadToEnd() } finally { $fs.Dispose() }
}
function Add-TextAppend3([string]$Path, [string]$Text, [int]$Retries = 6) {
  $delay = 30
  for ($i = 1; $i -le $Retries; $i++) {
    try {
      $fs = [IO.File]::Open($Path, [IO.FileMode]::Append, [IO.FileAccess]::Write, [IO.FileShare]::ReadWrite)
      try { $b = (Get-Utf8NoBom3).GetBytes($Text); $fs.Write($b, 0, $b.Length); $fs.Flush($true) } finally { $fs.Dispose() }
      return $i
    } catch { if ($i -eq $Retries) { throw }; Start-Sleep -Milliseconds $delay; $delay = [Math]::Min(120, $delay * 2) }
  }
}
function Get-MemPaths3([string]$Root) {
  $reg = Join-Path $Root '_registry'
  if (-not (Test-Path -LiteralPath $reg)) { New-Item -ItemType Directory -Path $reg -Force | Out-Null }
  return [pscustomobject]@{
    Root = $Root; Events = Join-Path $Root 'events.jsonl'; Ledger = Join-Path $Root '03_修改变更记录.md'
    Journal = Join-Path $reg 'txn_journal.jsonl'; Reservations = Join-Path $reg 'id_reservations.jsonl'
  }
}
function Get-TxnMutexName3([string]$Root) {
  $h = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($Root.ToLowerInvariant()))
  return 'Global\G22_MemIdTxn3_' + ([BitConverter]::ToString($h) -replace '-', '').Substring(0, 16)
}
function Get-AllIds3([string]$Root) {
  $p = Get-MemPaths3 $Root; $ids = @()
  foreach ($f in @($p.Events, $p.Ledger, $p.Reservations, $p.Journal)) {
    $t = Get-TextShared3 $f
    if ($t) { $ids += @([regex]::Matches($t, '(?:CHG|BUG|FAIL|D|TEST|TODO|FIX|REV|INV|SKILL)-\d{8}-\d{3}') | ForEach-Object { $_.Value }) }
  }
  return $ids
}
function New-Id5([string]$Root, [string]$Prefix) {
  $d = Get-Date -Format 'yyyyMMdd'; $max = 0
  foreach ($i in (Get-AllIds3 $Root)) { if ($i -like "$Prefix-$d-*") { $n = [int]($i.Substring($i.Length - 3)); if ($n -gt $max) { $max = $n } } }
  return ('{0}-{1}-{2:D3}' -f $Prefix, $d, ($max + 1))
}
function Add-Journal3([string]$Root, $Obj) { [void](Add-TextAppend3 (Get-MemPaths3 $Root).Journal ((($Obj | ConvertTo-Json -Compress -Depth 6)) + "`n")) }
function Add-Reservation3([string]$Root, $Obj) { [void](Add-TextAppend3 (Get-MemPaths3 $Root).Reservations ((($Obj | ConvertTo-Json -Compress -Depth 6)) + "`n")) }

function Test-AbandonedErr {
  param([Parameter(Mandatory)]$Err)
  $e = $Err.Exception
  while ($null -ne $e) {
    if ($e -is [System.Threading.AbandonedMutexException]) { return $true }
    $e = $e.InnerException
  }
  return $false
}

# ================= 解析层：四类记录，逐行带号，不可解析也要留痕 =================
function Get-EventRecs3([string]$Root) {
  $out = @(); $i = 0
  foreach ($ln in ((Get-TextShared3 (Get-MemPaths3 $Root).Events) -split "`n")) {
    $i++; if (-not $ln.Trim()) { continue }
    try {
      $o = $ln | ConvertFrom-Json
      $out += [pscustomobject]@{ Source = 'EVENT'; Line = $i; Parsed = $true; Id = [string]$o.id; Txn = [string]$o.txn; Type = [string]$o.type; State = '' }
    } catch {
      $out += [pscustomobject]@{ Source = 'EVENT'; Line = $i; Parsed = $false; Id = ''; Txn = ''; Type = ''; State = '' }
    }
  }
  return $out
}
function Get-LedgerRecs3([string]$Root) {
  $lines = @((Get-TextShared3 (Get-MemPaths3 $Root).Ledger) -split "`r?`n")
  $out = @()
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^###\s+((?:CHG|BUG|FAIL|D|TEST|TODO|FIX|REV|INV|SKILL)-\d{8}-\d{3})\s') {
      $id = $Matches[1]; $txn = ''
      for ($j = $i + 1; $j -le [Math]::Min($i + 4, $lines.Count - 1); $j++) {
        if ($lines[$j] -match '事务[：:]\s*([0-9a-f]{8,})') { $txn = $Matches[1]; break }
      }
      $out += [pscustomobject]@{ Source = 'LEDGER'; Line = $i + 1; Parsed = $true; Id = $id; Txn = $txn; Type = ''; State = '' }
    }
  }
  return $out
}
function Get-ReservationRecs3([string]$Root) {
  $out = @(); $i = 0
  foreach ($ln in ((Get-TextShared3 (Get-MemPaths3 $Root).Reservations) -split "`n")) {
    $i++; if (-not $ln.Trim()) { continue }
    try {
      $o = $ln | ConvertFrom-Json
      $out += [pscustomobject]@{ Source = 'RESERVATION'; Line = $i; Parsed = $true; Id = [string]$o.id; Txn = [string]$o.txn; Type = [string]$o.type; State = [string]$o.state }
    } catch {
      $out += [pscustomobject]@{ Source = 'RESERVATION'; Line = $i; Parsed = $false; Id = ''; Txn = ''; Type = ''; State = 'UNPARSABLE' }
    }
  }
  return $out
}
function Get-JournalRecs3([string]$Root) {
  $out = @(); $i = 0
  foreach ($ln in ((Get-TextShared3 (Get-MemPaths3 $Root).Journal) -split "`n")) {
    $i++; if (-not $ln.Trim()) { continue }
    try {
      $o = $ln | ConvertFrom-Json
      $out += [pscustomobject]@{ Source = 'JOURNAL'; Line = $i; Parsed = $true; Id = [string]$o.id; Txn = [string]$o.txn; Type = [string]$o.type; State = [string]$o.state; Obj = $o }
    } catch {
      $out += [pscustomobject]@{ Source = 'JOURNAL'; Line = $i; Parsed = $false; Id = ''; Txn = ''; Type = ''; State = 'UNPARSABLE'; Obj = $null }
    }
  }
  return $out
}

# ================= 全量盘点：四类记录 → 单元行，逐条归属，总量对账 =================
function Test-TxnFullConsistency3 {
  param([Parameter(Mandatory)][string]$Root)
  $ev = @(Get-EventRecs3 $Root); $lg = @(Get-LedgerRecs3 $Root)
  $rs = @(Get-ReservationRecs3 $Root); $jn = @(Get-JournalRecs3 $Root)
  # id → 出现过的 txn 集合（仅解析成功的记录）
  $idTxn = @{}
  foreach ($r in @($ev + $lg + $rs + $jn)) {
    if (-not $r.Parsed -or -not $r.Id) { continue }
    if (-not $idTxn.ContainsKey($r.Id)) { $idTxn[$r.Id] = @{} }
    if ($r.Txn) { $idTxn[$r.Id][$r.Txn] = $true }
  }
  # 记录 → 单元键
  $units = [ordered]@{}
  $unparsableUnits = @()
  foreach ($src in @(@{N = 'EVENT'; L = $ev }, @{N = 'LEDGER'; L = $lg }, @{N = 'RESERVATION'; L = $rs }, @{N = 'JOURNAL'; L = $jn })) {
    foreach ($r in @($src.L)) {
      $key = ''
      if (-not $r.Parsed) { $key = "U:$($src.N):$($r.Line)" }
      elseif ($r.Txn) { $key = "T:$($r.Txn)" }
      elseif ($r.Id -and $idTxn.ContainsKey($r.Id) -and @($idTxn[$r.Id].Keys).Count -eq 1) { $key = 'T:' + @($idTxn[$r.Id].Keys)[0] }
      elseif ($r.Id) { $key = "I:$($r.Id)" }
      else { $key = "U:$($src.N):$($r.Line)" }
      if (-not $units.Contains($key)) {
        $units[$key] = [pscustomobject]@{ Key = $key; Ev = @(); Lg = @(); Rs = @(); Jn = @() }
      }
      switch ($src.N) {
        'EVENT' { $units[$key].Ev += $r }
        'LEDGER' { $units[$key].Lg += $r }
        'RESERVATION' { $units[$key].Rs += $r }
        'JOURNAL' { $units[$key].Jn += $r }
      }
    }
  }
  $rows = @(); $attEv = 0; $attLg = 0; $attRs = 0; $attJn = 0
  foreach ($k in @($units.Keys)) {
    $u = $units[$k]
    $evs = @($u.Ev); $lgs = @($u.Lg); $rss = @($u.Rs); $jns = @($u.Jn)
    $attEv += $evs.Count; $attLg += $lgs.Count; $attRs += $rss.Count; $attJn += $jns.Count
    $id = ''; foreach ($r in @($evs + $lgs + $rss + $jns)) { if ($r.Id) { $id = $r.Id; break } }
    $txn = $(if ($k.StartsWith('T:')) { $k.Substring(2) } else { '' })
    if (-not $txn) { foreach ($r in @($evs + $lgs + $rss + $jns)) { if ($r.Txn) { $txn = $r.Txn; break } } }
    $p = @()
    $evBad = @($evs | Where-Object { -not $_.Parsed }).Count
    $lgBad = 0; $rsBad = @($rss | Where-Object { -not $_.Parsed }).Count
    $jnBad = @($jns | Where-Object { -not $_.Parsed }).Count
    $rsRes = @($rss | Where-Object { $_.Parsed -and $_.State -eq 'RESERVED' })
    $rsDone = @($rss | Where-Object { $_.Parsed -and $_.State -eq 'DONE' })
    $states = @($jns | Where-Object { $_.Parsed } | ForEach-Object { $_.State })
    $last = $(if ($states.Count -gt 0) { $states[-1] } else { '' })
    if ($evBad -gt 0) { $p += 'EVENT-UNPARSABLE' }
    if ($rsBad -gt 0) { $p += 'RESERVATION-UNPARSABLE' }
    if ($jnBad -gt 0) { $p += 'JOURNAL-UNPARSABLE' }
    if ($k.StartsWith('U:') -or $k.StartsWith('I:')) {
      if ($evs.Count -gt 0 -or $lgs.Count -gt 0 -or $rss.Count -gt 0) { $p += 'NO-JOURNAL-FOR-RECORD' }
    }
    if ($jns.Count -eq 0) {
      if ($evs.Count -gt 0) { $p += 'EVENT-NO-JOURNAL' }
      if ($lgs.Count -gt 0) { $p += 'LEDGER-NO-JOURNAL' }
      if ($rss.Count -gt 0) { $p += 'RESERVATION-NO-JOURNAL' }
    } else {
      if ($evs.Count -eq 0) { $p += 'JOURNAL-NO-EVENT' }
      if ($lgs.Count -eq 0) { $p += 'JOURNAL-NO-LEDGER' }
      if ($rss.Count -eq 0) { $p += 'JOURNAL-NO-RESERVATION' }
      if ($evs.Count -gt 1) { $p += 'EVENT-DUPLICATE' }
      if ($lgs.Count -gt 1) { $p += 'LEDGER-DUPLICATE' }
      if ($states.Count -gt 1) { for ($x = 1; $x -lt $states.Count; $x++) { if ($states[$x] -eq $states[$x - 1] -and $states[$x] -notin @('REPAIRED')) { $p += "JOURNAL-REPEAT-STATE($($states[$x]))"; break } } }
      if ($last -ne 'DONE') { $p += "JOURNAL-NOT-DONE($last)" }
    }
    # 记录缺 txn 字段但被归入某事务：单列
    foreach ($r in @($evs + $lgs + $rss)) { if ($r.Parsed -and -not $r.Txn -and $txn) { $p += "TXN-MISSING($($r.Source))"; break } }
    if ($txn -and $id -and $idTxn.ContainsKey($id) -and @($idTxn[$id].Keys).Count -gt 1) { $p += 'ID-COLLISION-DIFFERENT-TXN' }
    if ($rsRes.Count -gt 1) { $p += 'RESERVATION-RESERVED-DUPLICATE' }
    if ($rsDone.Count -gt 1) { $p += 'RESERVATION-DONE-DUPLICATE' }
    if ($rsRes.Count -ge 1 -and $rsDone.Count -ge 1) {
      $resLine = ($rsRes | Measure-Object Line -Minimum).Minimum
      $doneLine = ($rsDone | Measure-Object Line -Maximum).Maximum
      if ($doneLine -lt $resLine) { $p += 'RESERVATION-REGRESSION' }
    }
    if ($rsRes.Count -ge 1 -and $rsDone.Count -eq 0) { $p += 'RESERVATION-STALE-RESERVED' }
    if ($rsDone.Count -ge 1 -and $rsRes.Count -eq 0) { $p += 'RESERVATION-DONE-WITHOUT-RESERVED' }
    $hard = @($p | Where-Object { $_ -match 'UNPARSABLE|ID-COLLISION|DUPLICATE|REGRESSION|DONE-WITHOUT-RESERVED|NO-JOURNAL-FOR-RECORD|REPEAT-STATE' })
    $onlyAdvisory = ($p.Count -gt 0) -and (@($p | Where-Object { $_ -notmatch '^TXN-MISSING\(' }).Count -eq 0)
    $verdict = $(if ($p.Count -eq 0) { 'OK' } elseif ($onlyAdvisory) { 'ADVISORY' } elseif ($hard.Count -gt 0) { 'BLOCKED' } else { 'DEFECT' })
    $rows += [pscustomobject]@{
      Key = $k; Id = $id; Txn = $txn; Event = $evs.Count; Ledger = $lgs.Count
      RsReserved = $rsRes.Count; RsDone = $rsDone.Count; Journal = $jns.Count
      States = ($states -join '>'); JournalLast = $last
      Problems = ($p -join ','); Verdict = $verdict
    }
  }
  $acct = [pscustomobject]@{
    EventSource = $ev.Count; EventAttributed = $attEv
    LedgerSource = $lg.Count; LedgerAttributed = $attLg
    ReservationSource = $rs.Count; ReservationAttributed = $attRs
    JournalSource = $jn.Count; JournalAttributed = $attJn
  }
  $reconciled = ($acct.EventSource -eq $acct.EventAttributed) -and ($acct.LedgerSource -eq $acct.LedgerAttributed) -and
                ($acct.ReservationSource -eq $acct.ReservationAttributed) -and ($acct.JournalSource -eq $acct.JournalAttributed)
  return [pscustomobject]@{
    Rows = $rows; Total = $rows.Count
    Ok = @($rows | Where-Object { $_.Verdict -eq 'OK' }).Count
    Defect = @($rows | Where-Object { $_.Verdict -eq 'DEFECT' }).Count
    Advisory = @($rows | Where-Object { $_.Verdict -eq 'ADVISORY' }).Count
    Blocked = @($rows | Where-Object { $_.Verdict -eq 'BLOCKED' })
    Accounting = $acct; Reconciled = $reconciled
  }
}

# ================= 修复：只补缺失、不覆盖、不倒退 =================
function Repair-TxnJournal3 {
  param([Parameter(Mandatory)][string]$Root, [switch]$AssumeLocked)
  $p = Get-MemPaths3 $Root
  $mtx = $null; $got = $AssumeLocked.IsPresent; $takenOver = $false; $releaseFail = $false
  $rows = @(); $blocked = @(); $residual = @(); $code = 'REPAIR-NONE'
  if (-not $AssumeLocked) { $mtx = New-Object Threading.Mutex($false, (Get-TxnMutexName3 $Root)) }
  try {
    try {
      if (-not $AssumeLocked) {
        try { $got = $mtx.WaitOne(30000) } catch { if (Test-AbandonedErr $_) { $got = $true; $takenOver = $true } else { $got = $false } }
        if (-not $got) { $code = 'LOCK-TIMEOUT' }
      }
      if ($got) {
        $full = Test-TxnFullConsistency3 -Root $Root
        foreach ($row in @($full.Rows | Where-Object { $_.Verdict -eq 'BLOCKED' })) {
          # 只报告不写入：BLOCKED 一律不猜测修复，也不在 journal 里留非事务行
          $blocked += [pscustomobject]@{ Key = $row.Key; Id = $row.Id; Txn = $row.Txn; Reason = $row.Problems }
        }
        foreach ($row in @($full.Rows | Where-Object { $_.Verdict -eq 'DEFECT' })) {
          $actions = @()
          # 事件：缺则补（payload 取自该单元 journal 的 event_line）
          if ($row.Event -eq 0) {
            $payload = $null
            foreach ($j in @(Get-JournalRecs3 $Root | Where-Object { $_.Parsed -and $_.Txn -eq $row.Txn })) { if ($j.Obj.event_line) { $payload = [string]$j.Obj.event_line; break } }
            if ($payload) { [void](Add-TextAppend3 $p.Events ($payload + "`n")); $actions += 'appended-event' }
            else { $blocked += [pscustomobject]@{ Key = $row.Key; Id = $row.Id; Txn = $row.Txn; Reason = 'NO-EVENT-PAYLOAD' }; continue }
          }
          if ($row.Ledger -eq 0) {
            $payload = $null
            foreach ($j in @(Get-JournalRecs3 $Root | Where-Object { $_.Parsed -and $_.Txn -eq $row.Txn })) { if ($j.Obj.ledger_text) { $payload = [string]$j.Obj.ledger_text; break } }
            if ($payload) { [void](Add-TextAppend3 $p.Ledger $payload); $actions += 'appended-ledger' }
            else { $blocked += [pscustomobject]@{ Key = $row.Key; Id = $row.Id; Txn = $row.Txn; Reason = 'NO-LEDGER-PAYLOAD' }; continue }
          }
          # 预留：先 RESERVED 后 DONE；已有 DONE 时绝不再追加 RESERVED
          if ($row.RsReserved -eq 0 -and $row.RsDone -eq 0) {
            Add-Reservation3 $Root ([ordered]@{ id = $row.Id; type = 'CHG'; txn = $row.Txn; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); state = 'RESERVED'; repaired = $true })
            $actions += 'appended-reserved'
          }
          if ($row.RsDone -eq 0) {
            Add-Reservation3 $Root ([ordered]@{ id = $row.Id; type = 'CHG'; txn = $row.Txn; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); state = 'DONE'; repaired = $true })
            $actions += 'appended-reserved-done'
          }
          if ($row.JournalLast -ne 'DONE') {
            Add-Journal3 $Root ([ordered]@{ txn = $row.Txn; id = $row.Id; state = 'REPAIRED'; detail = ($actions -join ','); ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
            Add-Journal3 $Root ([ordered]@{ txn = $row.Txn; id = $row.Id; state = 'DONE'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); repaired = $true })
            $actions += 'journal-done'
          }
          if ($actions.Count -gt 0) {
            $rows += [pscustomobject]@{ Key = $row.Key; Id = $row.Id; Txn = $row.Txn; Prev = $row.Problems; Actions = ($actions -join '|') }
          } else {
            $residual += [pscustomobject]@{ Key = $row.Key; Id = $row.Id; Txn = $row.Txn; Reason = "NO-ACTION-AVAILABLE:$($row.Problems)" }
          }
        }
        $code = $(if ($rows.Count -eq 0 -and $blocked.Count -eq 0) { 'REPAIR-NONE' } elseif ($blocked.Count -eq 0 -and $residual.Count -eq 0) { 'REPAIRED' } elseif ($rows.Count -eq 0) { 'REPAIR-BLOCKED' } else { 'REPAIR-PARTIAL' })
      }
    } catch {
      $code = 'REPAIR-ERROR'
      $blocked += [pscustomobject]@{ Key = ''; Id = ''; Txn = ''; Reason = "EXCEPTION:$($_.Exception.Message)" }
    }
  } finally {
    if ($mtx -and $got) { try { [void]$mtx.ReleaseMutex() } catch { $releaseFail = $true } }
    if ($mtx) { $mtx.Dispose() }
  }
  if ($mtx -and $script:SimReleaseFail) { $releaseFail = $true }   # 未真实持锁（-AssumeLocked）不产生释放失败
  $out = [pscustomobject]@{
    Ok = ($code -in @('REPAIRED', 'REPAIR-NONE')); Code = $code; TakenOver = $takenOver
    Count = $rows.Count; Rows = $rows; Blocked = $blocked; Residual = $residual; ReleaseOk = (-not $releaseFail)
  }
  if ($releaseFail) { $out.Code = "$($out.Code)+RELEASE-FAILED"; $out.Ok = $false }
  return $out
}

# ================= 事务：单一出口，释放失败必达结果码 =================
function Invoke-TxnLog3 {
  param(
    [Parameter(Mandatory)][string]$Root,
    [string]$Prefix = 'CHG',
    [string]$Title = '',
    [int]$LockTimeoutMs = 30000,
    [string]$FaultPoint = 'none'
  )
  $p = Get-MemPaths3 $Root
  $mtx = $null; $got = $false; $takenOver = $false; $releaseFail = $false
  $txn = [guid]::NewGuid().ToString('N').Substring(0, 12)
  $id = ''
  $result = [pscustomobject]@{ Ok = $false; Code = 'UNSET'; Id = ''; Txn = $txn; TakenOver = $false; ReleaseOk = $true; Stage = 'LOCK' }
  try {
    $mtx = New-Object Threading.Mutex($false, (Get-TxnMutexName3 $Root))
    try { $got = $mtx.WaitOne($LockTimeoutMs) } catch { if (Test-AbandonedErr $_) { $got = $true; $takenOver = $true } else { $got = $false } }
    $result.TakenOver = $takenOver
    if (-not $got) { $result.Code = 'LOCK-TIMEOUT'; $result.Stage = 'LOCK' }
    else {
      $result.Stage = 'LOCKED'
      $proceed = $true
      if ($takenOver -and $FaultPoint -ne 'skip-takeover-repair') {
        $result.Stage = 'TAKEOVER-REPAIR'
        $rep = Repair-TxnJournal3 -Root $Root -AssumeLocked
        if (-not $rep.Ok) {
          $result.Code = 'TAKEOVER-REPAIR-BLOCKED'; $result.Ok = $false
          $result | Add-Member -NotePropertyName Blocked -NotePropertyValue $rep.Blocked -Force
          $proceed = $false
        }
      }
      if ($proceed) {
        $result.Stage = 'ID'
        $id = New-Id5 $Root $Prefix
        $result.Id = $id
        if ($FaultPoint -eq 'reserve-fail') { $result.Code = 'RESERVE-FAILED' }
        else {
          $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'
          $eventLine = (([ordered]@{ ts = $ts; type = $Prefix; id = $id; title = $Title; pid = $PID; txn = $txn; root = $Root }) | ConvertTo-Json -Compress)
          $ledgerText = "`r`n### $id $Title`r`n- 时间：$ts`r`n- 事务：$txn`r`n"
          Add-Journal3 $Root ([ordered]@{ txn = $txn; id = $id; type = $Prefix; title = $Title; state = 'RESERVED'; ts = $ts; pid = $PID; event_line = $eventLine; ledger_text = $ledgerText })
          Add-Reservation3 $Root ([ordered]@{ id = $id; type = $Prefix; txn = $txn; ts = $ts; pid = $PID; state = 'RESERVED' })
          if ($FaultPoint -eq 'kill-after-reserve') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
          $result.Stage = 'EVENT'
          $evOk = $true
          try {
            if ($FaultPoint -eq 'event-fail') { throw 'INJECTED-EVENT-FAIL' }
            [void](Add-TextAppend3 $p.Events ($eventLine + "`n"))
            Add-Journal3 $Root ([ordered]@{ txn = $txn; id = $id; state = 'EVENT-WRITTEN'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
          } catch {
            $evOk = $false
            Add-Journal3 $Root ([ordered]@{ txn = $txn; id = $id; state = 'EVENT-FAILED'; detail = "$($_.Exception.Message)" })
            $result.Code = 'EVENT-FAILED'
          }
          if ($evOk) {
            if ($FaultPoint -eq 'kill-after-event') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
            $result.Stage = 'LEDGER'
            $lgOk = $true
            try {
              if ($FaultPoint -eq 'ledger-fail') { throw 'INJECTED-LEDGER-FAIL' }
              [void](Add-TextAppend3 $p.Ledger $ledgerText)
              Add-Journal3 $Root ([ordered]@{ txn = $txn; id = $id; state = 'LEDGER-WRITTEN'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
            } catch {
              $lgOk = $false
              Add-Journal3 $Root ([ordered]@{ txn = $txn; id = $id; state = 'LEDGER-FAILED'; detail = "$($_.Exception.Message)" })
              $result.Code = 'LEDGER-FAILED'
            }
            if ($lgOk) {
              if ($FaultPoint -eq 'kill-after-ledger') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
              if ($FaultPoint -eq 'verify-fail') { [void](Add-TextAppend3 $p.Events ($eventLine + "`n")) }
              $result.Stage = 'VERIFY'
              $e1 = @(Get-EventRecs3 $Root | Where-Object { $_.Parsed -and $_.Txn -eq $txn -and $_.Id -eq $id }).Count -eq 1
              $l1 = @(Get-LedgerRecs3 $Root | Where-Object { $_.Parsed -and $_.Txn -eq $txn -and $_.Id -eq $id }).Count -eq 1
              if (-not ($e1 -and $l1)) {
                Add-Journal3 $Root ([ordered]@{ txn = $txn; id = $id; state = 'VERIFY-FAILED'; detail = "event=$e1 ledger=$l1" })
                $result.Code = 'VERIFY-FAILED'
              } else {
                Add-Journal3 $Root ([ordered]@{ txn = $txn; id = $id; state = 'VERIFIED'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
                if ($FaultPoint -eq 'kill-before-done') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
                $result.Stage = 'RESDONE'
                $rdOk = $true
                try {
                  if ($FaultPoint -eq 'resdone-fail') { throw 'INJECTED-RESERVATION-DONE-FAIL' }
                  Add-Reservation3 $Root ([ordered]@{ id = $id; type = $Prefix; txn = $txn; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID; state = 'DONE' })
                } catch {
                  $rdOk = $false
                  Add-Journal3 $Root ([ordered]@{ txn = $txn; id = $id; state = 'RESERVATION-DONE-FAILED'; detail = "$($_.Exception.Message)" })
                  $result.Code = 'RESERVATION-DONE-FAILED'
                }
                if ($rdOk) {
                  $result.Stage = 'JDONE'
                  try {
                    if ($FaultPoint -eq 'jdone-fail') { throw 'INJECTED-JOURNAL-DONE-FAIL' }
                    Add-Journal3 $Root ([ordered]@{ txn = $txn; id = $id; state = 'DONE'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID })
                    $result.Code = $(if ($takenOver) { 'DONE-AFTER-TAKEOVER' } else { 'DONE' })
                    $result.Ok = $true
                  } catch {
                    Add-Journal3 $Root ([ordered]@{ txn = $txn; id = $id; state = 'JOURNAL-DONE-FAILED'; detail = "$($_.Exception.Message)" })
                    $result.Code = 'JOURNAL-DONE-FAILED'
                  }
                }
              }
            }
          }
        }
      }
    }
  } catch {
    $result.Code = 'UNEXPECTED-ERROR'
    $result | Add-Member -NotePropertyName Detail -NotePropertyValue $_.Exception.Message -Force
  } finally {
    if ($mtx) { if ($got) { try { [void]$mtx.ReleaseMutex() } catch { $releaseFail = $true } }; $mtx.Dispose() }
  }
  if ($script:SimReleaseFail) { $releaseFail = $true }
  if ($releaseFail) {
    $result.ReleaseOk = $false
    $result.Ok = $false
    $result.Code = "$($result.Code)+RELEASE-FAILED"
  }
  return $result
}
