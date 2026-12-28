#Requires -Version 7.0
<#
  G22-444R-4 · 代际发布与隔离崩溃窗口候选库 guard_v6.ps1（v6.0.0-candidate）
  相对 guard_v5.ps1（v5.0.0, e33d657）的唯一补正：隔离恢复对"已记账移动项"重新核验目标，并让冲突/阻断记录幂等。
   1) P0-1 已记账移动项重新核验：每条 ITEM-MOVED 都按 dst 存在、长度、SHA256 与 src 是否复活四项判定；
      dst 缺失 → MOVED-DST-MISSING、长度不符 → MOVED-DST-LEN-MISMATCH、SHA 不符 → MOVED-DST-SHA-MISMATCH
      一律 RECOVERY-BLOCKED 且计入 Unverified；src 复活 → MOVED-SRC-RESURFACED 记 RECOVERY-CONFLICT；
      结论码新增反向检查：Verified 少于 Files 时绝不再报 RECOVERED。
   2) P0-2 冲突/阻断幂等：稳定键 run|seq|kind|problem|src|dst；同键第二次及以后只计 Known、不追加、不增 Actions；
      事实恢复（目标还原/源消失）时追加一次 RECOVERY-CLEARED 状态转换，保留历史审计，不清除旧记录。
   3) 旧入口 Move-GuardOrphanToQuarantine3 / Repair-GuardQuarantine3 的实现整段删除，只留 GUARD6-DEPRECATED 抛错桩。
   4) v5 既有能力（崩溃窗口补记、双缺阻断、不覆盖不删除、manifest/audit 只补不覆盖）保持不变。
  仅在临时目录使用，不部署、不改正式件、不动正式 ACL。
#>
$script:GuardV5Version = '5.0.0-candidate'
$script:LastRecoveryScan = $null
$script:ScanMaxAgeSeconds = 10

function Get-GenSeqFromName([string]$name) {
  if ($name -match '\.g(\d{6})\.(wip|new|ok)$') { return [int]$Matches[1] }
  return -1
}
function Get-GenStem([string]$Path) { return (Split-Path -Leaf $Path) }
function Get-GenDir([string]$Path) { return (Split-Path -Parent $Path) }
function Get-GenPath([string]$Path, [int]$seq, [string]$kind) {
  return (Join-Path (Get-GenDir $Path) ('{0}.g{1:D6}.{2}' -f (Get-GenStem $Path), $seq, $kind))
}
function Get-FileHashOf([string]$Path) {
  $fs = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
  try { return ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($fs)) -replace '-', '') } finally { $fs.Dispose() }
}
function Set-GenReadOnly([string]$Path) {
  $fi = Get-Item -LiteralPath $Path -Force
  if (-not ($fi.Attributes -band [IO.FileAttributes]::ReadOnly)) { $fi.Attributes = $fi.Attributes -bor [IO.FileAttributes]::ReadOnly }
  return $true
}
function Clear-GenReadOnly([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return $false }
  $fi = Get-Item -LiteralPath $Path -Force
  if ($fi.Attributes -band [IO.FileAttributes]::ReadOnly) { $fi.Attributes = $fi.Attributes -band (-bnot [IO.FileAttributes]::ReadOnly) }
  return $true
}
function Get-GuardMutexName3([string]$Path) {
  $h = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($Path.ToLowerInvariant()))
  return 'Global\G22_GuardGen3_' + ([BitConverter]::ToString($h) -replace '-', '').Substring(0, 16)
}

# ---------- 恢复扫描：同时枚举 wip/new/ok，分 6 类状态 ----------
function Get-GuardInventory {
  param([Parameter(Mandatory)][string]$Path, [switch]$Silent)
  $dir = Get-GenDir $Path; $stem = Get-GenStem $Path
  $files = @(Get-ChildItem -LiteralPath $dir -File -Force -ErrorAction SilentlyContinue |
             Where-Object { $_.Name -match ('^' + [regex]::Escape($stem) + '\.g(\d{6})\.(wip|new|ok)$') })
  $seqs = @($files | ForEach-Object { Get-GenSeqFromName $_.Name } | Sort-Object -Unique)
  $rows = @()
  foreach ($seq in $seqs) {
    $wip = Get-GenPath $Path $seq 'wip'; $new = Get-GenPath $Path $seq 'new'; $ok = Get-GenPath $Path $seq 'ok'
    $hasWip = Test-Path -LiteralPath $wip; $hasNew = Test-Path -LiteralPath $new; $hasOk = Test-Path -LiteralPath $ok
    $state = 'UNKNOWN'; $detail = ''; $sha = ''; $bytes = -1; $markerSha = ''; $markerBytes = -1; $wipPid = -1
    if ($hasWip) { try { $w = [IO.File]::ReadAllText($wip) | ConvertFrom-Json; $wipPid = [int]$w.pid } catch { $wipPid = -1 } }
    if ($hasNew) { try { $sha = Get-FileHashOf $new; $bytes = (Get-Item -LiteralPath $new -Force).Length } catch { $detail += 'new-unreadable;' } }
    if ($hasOk) {
      try {
        $m = [IO.File]::ReadAllText($ok) | ConvertFrom-Json
        $markerSha = [string]$m.sha256; $markerBytes = [int]$m.bytes
        $schema = [int]$m.schema_version
        $seqOk = ([int]$m.seq -eq $seq)
        if ($schema -lt 1) { $state = 'MARKER-CORRUPT'; $detail += 'schema-invalid;' }
        elseif (-not $seqOk) { $state = 'MARKER-SEQ-MISMATCH'; $detail += 'seq-mismatch;' }
      } catch { $state = 'MARKER-CORRUPT'; $detail += 'marker-unparsable;' }
    }
    if ($hasNew -and $hasOk -and $state -eq 'UNKNOWN') {
      if ($markerBytes -ne $bytes) { $state = 'MARKER-MISMATCH'; $detail += "bytes $markerBytes≠$bytes;" }
      elseif ($markerSha -ne $sha) { $state = 'MARKER-MISMATCH'; $detail += 'sha-mismatch;' }
      elseif ($hasWip) { $state = 'COMMITTED-WITH-STALE-WIP'; $detail += 'wip-left;' }
      else { $state = 'COMMITTED' }
    } elseif ($hasNew -and -not $hasOk -and $state -eq 'UNKNOWN') {
      if ($hasWip) {
        $alive = $false
        if ($wipPid -gt 0) { $alive = [bool](Get-Process -Id $wipPid -ErrorAction SilentlyContinue) }
        if ($alive) { $state = 'WRITING-INFLIGHT'; $detail += "pid=$wipPid;alive;" }
        else { $state = 'INTERRUPTED-WRITING'; $detail += "pid=$wipPid;dead;" }
      } else { $state = 'ORPHAN-NEW'; $detail += 'no-wip-no-ok;' }
    } elseif (-not $hasNew -and $hasOk -and $state -eq 'UNKNOWN') {
      $state = 'DATA-MISSING'
    } elseif (-not $hasNew -and -not $hasOk -and $hasWip) {
      $state = 'CLAIM-ONLY'
    }
    $rows += [pscustomobject]@{
      Target = $Path; Seq = $seq; HasWip = $hasWip; HasNew = $hasNew; HasOk = $hasOk
      State = $state; Bytes = $bytes; Sha256 = $sha; MarkerBytes = $markerBytes; MarkerSha256 = $markerSha
      WipPid = $wipPid; Detail = $detail
    }
  }
  if (-not $Silent) { $script:LastRecoveryScan = Get-Date }
  return $rows
}

function Get-GuardCommittedGenerations {
  param([Parameter(Mandatory)][string]$Path)
  return @(Get-GuardInventory -Path $Path -Silent | Where-Object { $_.State -like 'COMMITTED*' } | Sort-Object Seq)
}

function Read-GuardText3 {
  param([Parameter(Mandatory)][string]$Path)
  $committed = Get-GuardCommittedGenerations -Path $Path
  if ($committed.Count -gt 0) {
    $top = $committed[-1]
    $new = Get-GenPath $Path $top.Seq 'new'
    $txt = [IO.File]::ReadAllText($new, [Text.Encoding]::UTF8)
    $shaNow = Get-FileHashOf $new
    if ($shaNow -ne $top.Sha256) { throw "GUARD3: 读取时内容已被改变：$new" }
    return [pscustomobject]@{ Text = $txt; Seq = $top.Seq; Source = 'generation'; Sha256 = $shaNow }
  }
  if (-not (Test-Path -LiteralPath $Path)) { throw "GUARD3: 目标不存在且无已提交代：$Path" }
  $txt = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
  return [pscustomobject]@{ Text = $txt; Seq = 0; Source = 'live'; Sha256 = (Get-FileHashOf $Path) }
}

function Write-GuardText3 {
  param(
    [Parameter(Mandatory)][string]$Path,
    [Parameter(Mandatory)][string]$Content,
    [switch]$WithBom,
    [string]$BackupDir = '',
    [switch]$SkipBackup
  )
  $enc = if ($WithBom) { New-Object Text.UTF8Encoding($true) } else { New-Object Text.UTF8Encoding($false) }
  $warnings = @(); $backup = $null
  if ((Test-Path -LiteralPath $Path) -and -not $SkipBackup) {
    $bd = if ($BackupDir) { $BackupDir } else { Join-Path (Get-GenDir $Path) '_backup3' }
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss_fff'
    $dir = Join-Path $bd $stamp
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $dest = Join-Path $dir (Get-GenStem $Path)
    [IO.File]::Copy($Path, $dest, $true)
    $h0 = Get-FileHashOf $Path; $h1 = Get-FileHashOf $dest
    if ($h0 -ne $h1) { throw "GUARD3: 备份校验失败（源与备份哈希不一致）：$dest" }
    $backup = $dest
  }
  $tmp = "$Path.guardtmp3"
  try {
    $fs = [IO.File]::Create($tmp); try { $b = $enc.GetBytes($Content); $fs.Write($b, 0, $b.Length); $fs.Flush($true) } finally { $fs.Dispose() }
    if ((Get-Item -LiteralPath $tmp).Length -ne $enc.GetByteCount($Content)) { throw '临时文件字节数不符' }
    if ((Get-FileHashOf $tmp) -ne (Get-FileHashOfText $Content $enc)) { throw '临时文件哈希不符' }
    Move-Item -LiteralPath $tmp -Destination $Path -Force
    $h = Get-FileHashOf $Path
    if ($h -ne (Get-FileHashOfText $Content $enc)) { throw '替换后目标哈希不符' }
    return [pscustomobject]@{ Path = $Path; Method = 'atomic-replace'; Seq = 0; Bytes = (Get-Item -LiteralPath $Path).Length; Sha256 = $h; Backup = $backup; Warnings = $warnings }
  } catch {
    $warnings += "atomic-replace 失败：$($_.Exception.Message)"
    if (Test-Path -LiteralPath $tmp) { try { [IO.File]::Delete($tmp) } catch { $warnings += "tmp 清理失败：$($_.Exception.Message)" } }
  }
  $mtx = New-Object Threading.Mutex($false, (Get-GuardMutexName3 $Path))
  $got = $false
  try { $got = $mtx.WaitOne(15000) } catch { $got = $false }
  if (-not $got) { $mtx.Dispose(); throw "GUARD3: 代际发布互斥体等待超时：$Path" }
  try {
    $inv = @(Get-GuardInventory -Path $Path -Silent)
    $maxSeq = 0; if ($inv.Count -gt 0) { $maxSeq = ($inv | Measure-Object -Property Seq -Maximum).Maximum }
    $seq = [int]$maxSeq + 1
    $wipP = Get-GenPath $Path $seq 'wip'; $newP = Get-GenPath $Path $seq 'new'; $okP = Get-GenPath $Path $seq 'ok'
    $bytes = $enc.GetByteCount($Content); $sha = Get-FileHashOfText $Content $enc
    $wip = [ordered]@{ schema_version = 1; seq = $seq; pid = $PID; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); bytes = $bytes; sha256 = $sha } | ConvertTo-Json -Compress
    $fs = [IO.File]::Create($wipP); try { $b = [Text.Encoding]::UTF8.GetBytes($wip); $fs.Write($b, 0, $b.Length); $fs.Flush($true) } finally { $fs.Dispose() }
    $fs = [IO.File]::Create($newP); try { $b = $enc.GetBytes($Content); $fs.Write($b, 0, $b.Length); $fs.Flush($true) } finally { $fs.Dispose() }
    if ((Get-Item -LiteralPath $newP).Length -ne $bytes) { throw "代际字节数不符：$newP" }
    if ((Get-FileHashOf $newP) -ne $sha) { throw "代际哈希不符：$newP" }
    $liveBefore = if (Test-Path -LiteralPath $Path) { Get-FileHashOf $Path } else { '' }
    $marker = [ordered]@{ schema_version = 1; seq = $seq; sha256 = $sha; bytes = $bytes; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID; live_before_sha256 = $liveBefore; host = $env:COMPUTERNAME } | ConvertTo-Json -Compress
    $fs = [IO.File]::Create($okP); try { $b = [Text.Encoding]::UTF8.GetBytes($marker); $fs.Write($b, 0, $b.Length); $fs.Flush($true) } finally { $fs.Dispose() }
    $st = @(Get-GuardInventory -Path $Path -Silent | Where-Object { $_.Seq -eq $seq })
    if ($st.Count -ne 1 -or $st[0].State -notlike 'COMMITTED*') { throw "提交标记自检失败：seq=$seq state=$(if($st.Count -eq 1){$st[0].State}else{'missing'})" }
    [void](Set-GenReadOnly $okP); [void](Set-GenReadOnly $newP)
    if (Test-Path -LiteralPath $wipP) { try { [IO.File]::Delete($wipP) } catch { $warnings += "wip 清理失败：$($_.Exception.Message)" } }
    return [pscustomobject]@{ Path = $Path; Method = 'gen-publish'; Seq = $seq; Bytes = $bytes; Sha256 = $sha; Backup = $backup; Warnings = $warnings }
  } finally { try { [void]$mtx.ReleaseMutex() } catch { }; $mtx.Dispose() }
}

function Get-FileHashOfText([string]$Text, $Enc) {
  $b = $Enc.GetBytes($Text)
  return ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($b)) -replace '-', '')
}

# ---------- 旧入口：显式阻断（不再静默可用） ----------
function Move-GuardOrphanToQuarantine {
  <#
    GUARD5-DEPRECATED：v4 及以前的隔离入口，无事务记录、移动用 -Force 可覆盖目标、
    无逐件 SHA 与恢复协议。本候选层保留同名签名，但一律抛错阻断，调用方会立刻暴露。
  #>
  param(
    [Parameter(Mandatory)][string]$Path,
    [int[]]$Seq = @(),
    [string]$ConfirmToken = '',
    [string]$QuarantineRoot = ''
  )
  throw 'GUARD5-DEPRECATED: Move-GuardOrphanToQuarantine 已废弃并被阻断（无事务记录/可覆盖目标/无恢复协议）。请改用 Move-GuardOrphanToQuarantine3；本次调用未移动任何文件。'
}

function Restore-GuardQuarantine {
  param([Parameter(Mandatory)][string]$Path, [int]$Seq, [string]$QuarantineRoot = '')
  if (-not $QuarantineRoot) { $QuarantineRoot = Join-Path (Get-GenDir $Path) '_quarantine' }
  $stem = Get-GenStem $Path
  $src = Join-Path (Join-Path $QuarantineRoot $stem) ('g{0:D6}' -f $Seq)
  if (-not (Test-Path -LiteralPath $src)) { throw "GUARD3: 隔离目录不存在：$src" }
  $restored = @()
  foreach ($f in @(Get-ChildItem -LiteralPath $src -File | Where-Object { $_.Name -match '\.(wip|new|ok)$' })) {
    Move-Item -LiteralPath $f.FullName -Destination (Join-Path (Get-GenDir $Path) $f.Name) -Force
    $restored += $f.Name
  }
  return $restored
}

# ---------- 清理：必须先恢复扫描，只删已提交旧代 ----------
function Remove-GuardGeneration3 {
  param(
    [Parameter(Mandatory)][string]$Path,
    [int]$Keep = 2,
    [string]$ConfirmToken = '',
    [switch]$IncludeOrphans
  )
  if ($ConfirmToken -ne 'DELETE') { throw 'GUARD4: 清理需要 -ConfirmToken DELETE' }
  if (-not $script:LastRecoveryScan -or ((Get-Date) - $script:LastRecoveryScan).TotalSeconds -gt $script:ScanMaxAgeSeconds) {
    throw 'GUARD4: 清理前必须先执行恢复扫描（Get-GuardInventory），且不超过 10 秒'
  }
  $inv = @(Get-GuardInventory -Path $Path -Silent)
  $committed = @($inv | Where-Object { $_.State -like 'COMMITTED*' } | Sort-Object Seq)
  $warnings = @(); $removed = @()
  $toRemove = @()
  if ($committed.Count -gt $Keep) { $toRemove += $committed[0..($committed.Count - $Keep - 1)] }
  if ($IncludeOrphans) {
    $toRemove += @($inv | Where-Object { $_.State -in @('ORPHAN-NEW', 'INTERRUPTED-WRITING', 'CLAIM-ONLY') })
  }
  foreach ($g in $toRemove) {
    foreach ($kind in @('wip', 'new', 'ok')) {
      $p = Get-GenPath $Path $g.Seq $kind
      if (-not (Test-Path -LiteralPath $p)) { continue }
      try { [void](Clear-GenReadOnly $p); [IO.File]::Delete($p); $removed += "$($g.Seq):$kind" }
      catch { $warnings += "删除失败：$p → $($_.Exception.Message)" }
    }
  }
  return [pscustomobject]@{ Removed = $removed; Warnings = $warnings; Kept = (@($inv | Where-Object { $_.State -like 'COMMITTED*' }).Count) }
}

# ================= 事务化隔离 v5（运行级事务记录 + 崩溃窗口可补记） =================
function Get-TextSharedQ([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return '' }
  $fs = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
  try { $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8); return $sr.ReadToEnd() } finally { $fs.Dispose() }
}
function Add-QRec([string]$TxnFile, $Obj) {
  [IO.File]::AppendAllText($TxnFile, (($Obj | ConvertTo-Json -Compress -Depth 5) + "`n"), (New-Object Text.UTF8Encoding($false)))
}
function Get-QTxn([string]$TxnFile) {
  $out = @()
  if (-not (Test-Path -LiteralPath $TxnFile)) { return $out }
  $n = 0
  foreach ($ln in ((Get-TextSharedQ $TxnFile) -split "`n")) {
    $n++; if (-not $ln.Trim()) { continue }
    try { $o = $ln | ConvertFrom-Json; $o | Add-Member -NotePropertyName _line -NotePropertyValue $n -Force; $out += $o }
    catch { $out += [pscustomobject]@{ state = 'UNPARSABLE'; raw = $ln; _line = $n } }
  }
  return $out
}
function Get-QCandidateStates {
  return @('ORPHAN-NEW', 'INTERRUPTED-WRITING', 'MARKER-CORRUPT', 'MARKER-MISMATCH', 'MARKER-SEQ-MISMATCH', 'DATA-MISSING', 'CLAIM-ONLY')
}
function Get-QRunFile([string]$QuarantineRoot) { return (Join-Path $QuarantineRoot '_qrun.jsonl') }

# ---------- v3 入口已退役：原 Move-GuardOrphanToQuarantine3 / Repair-GuardQuarantine3 实现整段删除，
#            仅保留文件末尾的 GUARD6-DEPRECATED 抛错桩（同名签名，调用方立刻暴露）。
# ================= v6：已记账移动项目标核验 + 冲突/阻断幂等 =================
$script:GuardV6Version = '6.0.0-candidate'

function Get-QProblemKey([string]$Run, $Seq, [string]$Kind, [string]$Problem, [string]$Src, [string]$Dst) {
  return ('{0}|{1}|{2}|{3}|{4}|{5}' -f $Run, $Seq, $Kind, $Problem, $Src, $Dst)
}
function Get-QProblemMap($Recs) {
  # 既有 RECOVERY-CONFLICT / RECOVERY-BLOCKED / RECOVERY-CLEARED 记录 → 稳定键表
  $map = @{}
  foreach ($r in @($Recs)) {
    $st = [string]$r.state
    if (@('RECOVERY-CONFLICT', 'RECOVERY-BLOCKED', 'RECOVERY-CLEARED') -notcontains $st) { continue }
    $prob = [string]$r.problem
    if (-not $prob -and $r.reason) {
      $prob = [string]$r.reason
      if ($prob -match '^([A-Z0-9\-]+)') { $prob = $Matches[1] }
    }
    $k = Get-QProblemKey ([string]$r.run) $r.seq ([string]$r.kind) $prob ([string]$r.src) ([string]$r.dst)
    $map[$k] = $st
  }
  return $map
}
function Add-QProblemOnce {
  # 同键只写一次：已存在则只计 KNOWN，不追加、不增 Actions
  param($Seen, [string]$TxnFile, [string]$RunId, $Seq, [string]$Kind, [string]$Problem, [string]$State, [string]$Src, [string]$Dst, $Extra)
  $key = Get-QProblemKey $RunId $Seq $Kind $Problem $Src $Dst
  if ($Seen.ContainsKey($key)) { return 'KNOWN' }
  $o = [ordered]@{ state = $State; run = $RunId; seq = $Seq; kind = $Kind; problem = $Problem; src = $Src; dst = $Dst; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') }
  if ($Extra) { foreach ($k in $Extra.Keys) { $o[$k] = $Extra[$k] } }
  Add-QRec $TxnFile $o
  $Seen[$key] = $State
  return 'NEW'
}
function Clear-QProblemOnce {
  # 事实恢复后追加状态转换记录（保留历史），同键只写一次
  param($Seen, [string]$TxnFile, [string]$RunId, $Seq, [string]$Kind, [string]$Problem, [string]$Src, [string]$Dst)
  $key = Get-QProblemKey $RunId $Seq $Kind $Problem $Src $Dst
  if (-not $Seen.ContainsKey($key)) { return 'NONE' }
  if ($Seen[$key] -eq 'RECOVERY-CLEARED') { return 'ALREADY-CLEARED' }
  Add-QRec $TxnFile ([ordered]@{ state = 'RECOVERY-CLEARED'; run = $RunId; seq = $Seq; kind = $Kind; problem = $Problem; src = $Src; dst = $Dst; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
  $Seen[$key] = 'RECOVERY-CLEARED'
  return 'CLEARED'
}
function Get-QItemKnownProblems($Seen, [string]$RunId, $Seq, [string]$Kind, [string]$Src, [string]$Dst) {
  $prefix = ('{0}|{1}|{2}|' -f $RunId, $Seq, $Kind)
  $suffix = ('|{0}|{1}' -f $Src, $Dst)
  $out = @()
  foreach ($k in @($Seen.Keys)) {
    if ($k.StartsWith($prefix) -and $k.EndsWith($suffix) -and $Seen[$k] -ne 'RECOVERY-CLEARED') { $out += $k }
  }
  return $out
}

function Move-GuardOrphanToQuarantine4 {
  param(
    [Parameter(Mandatory)][string]$Path,
    [int[]]$Seq = @(),
    [string]$ConfirmToken = '',
    [string]$QuarantineRoot = '',
    [string]$FaultPoint = 'none'
  )
  if ($ConfirmToken -ne 'QUARANTINE') { throw 'GUARD6: 隔离需要 -ConfirmToken QUARANTINE' }
  if (-not $QuarantineRoot) { $QuarantineRoot = Join-Path (Get-GenDir $Path) '_quarantine' }
  New-Item -ItemType Directory -Path $QuarantineRoot -Force | Out-Null
  $run = Get-QRunFile $QuarantineRoot
  $inv = @(Get-GuardInventory -Path $Path)
  $states = Get-QCandidateStates
  $cand = @($inv | Where-Object { ($Seq.Count -eq 0 -or $Seq -contains $_.Seq) -and ($states -contains $_.State) })
  if ($cand.Count -eq 0) { return [pscustomobject]@{ Moved = @(); Conflicts = @(); Code = 'NOTHING-TO-DO'; Txn = $run; RunId = '' } }
  $stem = Get-GenStem $Path
  $runId = (Get-Date -Format 'yyyyMMddHHmmssfff') + '-' + $PID
  $items = @()
  Add-QRec $run ([ordered]@{ state = 'RUN-BEGIN'; run = $runId; target = $stem; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID; candidates = $cand.Count; lib = 'guard_v6' })
  foreach ($c in $cand) {
    $qdir = Join-Path (Join-Path $QuarantineRoot $stem) ('g{0:D6}' -f $c.Seq)
    New-Item -ItemType Directory -Path $qdir -Force | Out-Null
    foreach ($kind in @('wip', 'new', 'ok')) {
      $srcP = Get-GenPath $Path $c.Seq $kind
      if (-not (Test-Path -LiteralPath $srcP)) { continue }
      $dstP = Join-Path $qdir (Split-Path -Leaf $srcP)
      $sha = Get-FileHashOf $srcP; $len = (Get-Item -LiteralPath $srcP -Force).Length
      if ((Test-Path -LiteralPath $dstP) -and (Get-FileHashOf $dstP) -ne $sha) {
        Add-QRec $run ([ordered]@{ state = 'ITEM-CONFLICT'; run = $runId; seq = $c.Seq; kind = $kind; src = $srcP; dst = $dstP; problem = 'DST-EXISTS-DIFFERENT'; src_sha256 = $sha; dst_sha256 = (Get-FileHashOf $dstP); reason = 'DST-EXISTS-DIFFERENT'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
        continue
      }
      Add-QRec $run ([ordered]@{ state = 'ITEM-PLANNED'; run = $runId; seq = $c.Seq; kind = $kind; gen_state = $c.State; src = $srcP; dst = $dstP; bytes = $len; sha256 = $sha; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
      $items += [pscustomobject]@{ Run = $runId; Seq = $c.Seq; Kind = $kind; Src = $srcP; Dst = $dstP; Bytes = $len; Sha256 = $sha; GenState = $c.State }
    }
  }
  Add-QRec $run ([ordered]@{ state = 'PLAN-DONE'; run = $runId; items = $items.Count; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
  if ($FaultPoint -eq 'plan-cut') { [IO.File]::AppendAllText($run, '{"state":"ITEM-PLA', (New-Object Text.UTF8Encoding($false))); [Diagnostics.Process]::GetCurrentProcess().Kill() }
  $moved = @(); $n = 0
  foreach ($it in $items) {
    [void](Clear-GenReadOnly $it.Src)
    Move-Item -LiteralPath $it.Src -Destination $it.Dst -Force
    if ($FaultPoint -eq 'move-nowrite-first' -and $n -eq 0) { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    if ($FaultPoint -eq 'move-nowrite-second' -and $n -eq 1) { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    $after = Get-FileHashOf $it.Dst
    Add-QRec $run ([ordered]@{ state = 'ITEM-MOVED'; run = $it.Run; seq = $it.Seq; kind = $it.Kind; src = $it.Src; dst = $it.Dst; bytes = $it.Bytes; sha256 = $it.Sha256; dst_sha256 = $after; ok = ($after -eq $it.Sha256); ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
    $moved += $it; $n++
    if ($FaultPoint -eq 'after-move-first' -and $n -eq 1) { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    if ($FaultPoint -eq 'after-move-second' -and $n -eq 2) { [Diagnostics.Process]::GetCurrentProcess().Kill() }
  }
  if ($FaultPoint -eq 'manifest-cut') { [IO.File]::AppendAllText($run, '{"state":"RUN-MANIFEST-DO', (New-Object Text.UTF8Encoding($false))); [Diagnostics.Process]::GetCurrentProcess().Kill() }
  $bySeq = @($moved | Group-Object Seq)
  foreach ($g in $bySeq) {
    $seqN = [int]$g.Name
    $qdir = Join-Path (Join-Path $QuarantineRoot $stem) ('g{0:D6}' -f $seqN)
    $rowsM = @($g.Group | ForEach-Object { [pscustomobject]@{ seq = $_.Seq; kind = $_.Kind; state = $_.GenState; bytes = $_.Bytes; sha256 = $_.Sha256; quarantined_at = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') } })
    if ($rowsM.Count -gt 0) {
      $mf = Join-Path $qdir 'manifest.csv'
      [IO.File]::WriteAllText($mf, (($rowsM | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
    }
  }
  Add-QRec $run ([ordered]@{ state = 'RUN-MANIFEST-DONE'; run = $runId; files = $moved.Count; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
  if ($FaultPoint -eq 'audit-cut') { [Diagnostics.Process]::GetCurrentProcess().Kill() }
  $audit = Join-Path $QuarantineRoot 'quarantine_audit.csv'
  $newFile = -not (Test-Path -LiteralPath $audit)
  $body = (@($moved | ForEach-Object { "{0},{1},{2},{3},{4},{5},{6}" -f $_.Seq, $_.Kind, $_.GenState, $_.Bytes, $_.Sha256, (Split-Path -Leaf $_.Dst), $stem }) -join "`r`n")
  if ($newFile) { [IO.File]::WriteAllText($audit, "seq,kind,state,bytes,sha256,file,target`r`n$body`r`n", (New-Object Text.UTF8Encoding($false))) }
  elseif ($body) { [IO.File]::AppendAllText($audit, "$body`r`n", (New-Object Text.UTF8Encoding($false))) }
  Add-QRec $run ([ordered]@{ state = 'RUN-AUDIT-DONE'; run = $runId; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
  $confl = @(Get-QTxn $run | Where-Object { $_.state -eq 'ITEM-CONFLICT' -and $_.run -eq $runId })
  return [pscustomobject]@{ Moved = $moved; Conflicts = $confl; Code = $(if ($confl.Count -gt 0) { 'PARTIAL-CONFLICT' } else { 'MOVED' }); Txn = $run; RunId = $runId }
}

function Repair-GuardQuarantine4 {
  param([Parameter(Mandatory)][string]$Path, [string]$QuarantineRoot = '', [string]$FaultPoint = 'none')
  if (-not $QuarantineRoot) { $QuarantineRoot = Join-Path (Get-GenDir $Path) '_quarantine' }
  $stem = Get-GenStem $Path
  $run = Get-QRunFile $QuarantineRoot
  if (-not (Test-Path -LiteralPath $run)) { return [pscustomobject]@{ Rows = @(); Conflicts = @(); Blocked = @(); Actions = 0; Verified = 0; Unverified = 0; Known = 0; Cleared = 0; Code = 'NO-QUARANTINE' } }
  $recs = @(Get-QTxn $run)
  $seen = Get-QProblemMap $recs
  $runIds = @($recs | Where-Object { $_.state -eq 'RUN-BEGIN' } | ForEach-Object { $_.run } | Sort-Object -Unique)
  $out = @(); $conflicts = @(); $blocked = @(); $actions = 0; $verified = 0; $unverified = 0; $known = 0; $cleared = 0
  $unparsableAll = @($recs | Where-Object { $_.state -eq 'UNPARSABLE' })
  foreach ($rid in $runIds) {
    $mine = @($recs | Where-Object { $_.run -eq $rid })
    $planned = @($mine | Where-Object { $_.state -eq 'ITEM-PLANNED' })
    $movedR = @($mine | Where-Object { $_.state -eq 'ITEM-MOVED' })
    $confR = @($mine | Where-Object { $_.state -eq 'ITEM-CONFLICT' })
    $hasManifest = @($mine | Where-Object { $_.state -eq 'RUN-MANIFEST-DONE' }).Count -gt 0
    $hasAudit = @($mine | Where-Object { $_.state -eq 'RUN-AUDIT-DONE' }).Count -gt 0
    $rowActions = @(); $rowConf = @(); $rowBlock = @(); $rowUnver = 0
    foreach ($c in $confR) { $rowConf += [pscustomobject]@{ Run = $rid; Kind = $c.kind; Reason = $(if ($c.problem) { $c.problem } else { $c.reason }) } }
    # ---- 1) 计划项对账（崩溃窗口可补记） ----
    foreach ($pl in $planned) {
      $mv = @($movedR | Where-Object { $_.src -eq $pl.src })
      if ($mv.Count -gt 0) { continue }
      $srcOk = Test-Path -LiteralPath $pl.src; $dstOk = Test-Path -LiteralPath $pl.dst
      if ($srcOk -and -not $dstOk) {
        [void](Clear-GenReadOnly $pl.src)
        Move-Item -LiteralPath $pl.src -Destination $pl.dst -Force
        $h = Get-FileHashOf $pl.dst
        Add-QRec $run ([ordered]@{ state = 'ITEM-MOVED'; run = $rid; seq = $pl.seq; kind = $pl.kind; src = $pl.src; dst = $pl.dst; bytes = $pl.bytes; sha256 = $pl.sha256; dst_sha256 = $h; ok = ($h -eq $pl.sha256); recovered = $true; recovery_action = 'RESUME-MOVE'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
        $actions++; $rowActions += "resume-move:$($pl.kind)"
        if ($h -ne $pl.sha256) { $rowConf += [pscustomobject]@{ Run = $rid; Kind = $pl.kind; Reason = 'RESUME-HASH-MISMATCH' } }
      }
      elseif (-not $srcOk -and $dstOk) {
        $h = Get-FileHashOf $pl.dst; $len = (Get-Item -LiteralPath $pl.dst -Force).Length
        if (($h -eq $pl.sha256) -and ($len -eq [int]$pl.bytes)) {
          Add-QRec $run ([ordered]@{ state = 'ITEM-MOVED'; run = $rid; seq = $pl.seq; kind = $pl.kind; src = $pl.src; dst = $pl.dst; bytes = $pl.bytes; sha256 = $pl.sha256; dst_sha256 = $h; ok = $true; recovered = $true; recovered_record = $true; recovery_action = 'RECORD-RECOVERED'; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
          $actions++; $rowActions += "record-recovered:$($pl.kind)"
          $movedR += [pscustomobject]@{ src = $pl.src; dst = $pl.dst; seq = $pl.seq; kind = $pl.kind; sha256 = $pl.sha256; bytes = $pl.bytes }
        } else {
          $prob = $(if ($len -ne [int]$pl.bytes) { 'DST-CONTENT-MISMATCH' } else { 'DST-HASH-MISMATCH' })
          $rowConf += [pscustomobject]@{ Run = $rid; Kind = $pl.kind; Reason = $prob }
          $r = Add-QProblemOnce $seen $run $rid $pl.seq $pl.kind $prob 'RECOVERY-CONFLICT' $pl.src $pl.dst ([ordered]@{ expect_sha256 = $pl.sha256; expect_bytes = $pl.bytes; dst_sha256 = $h; dst_bytes = $len })
          if ($r -eq 'NEW') { $actions++; $rowActions += "conflict-record:$($pl.kind)" } else { $known++; $rowActions += "conflict-known:$($pl.kind)" }
        }
      }
      elseif ($srcOk -and $dstOk) {
        $h1 = Get-FileHashOf $pl.src; $h2 = Get-FileHashOf $pl.dst
        $prob = $(if ($h1 -ne $h2) { 'SRC-DST-DIFFERENT' } else { 'SRC-DST-DUPLICATE' })
        $rowConf += [pscustomobject]@{ Run = $rid; Kind = $pl.kind; Reason = $prob }
        $r = Add-QProblemOnce $seen $run $rid $pl.seq $pl.kind $prob 'RECOVERY-CONFLICT' $pl.src $pl.dst $null
        if ($r -eq 'NEW') { $actions++; $rowActions += "conflict-record:$($pl.kind)" } else { $known++; $rowActions += "conflict-known:$($pl.kind)" }
      }
      else {
        $rowBlock += [pscustomobject]@{ Run = $rid; Kind = $pl.kind; Reason = 'BOTH-MISSING' }
        $r = Add-QProblemOnce $seen $run $rid $pl.seq $pl.kind 'BOTH-MISSING' 'RECOVERY-BLOCKED' $pl.src $pl.dst $null
        if ($r -eq 'NEW') { $actions++; $rowActions += "blocked-record:$($pl.kind)" } else { $known++; $rowActions += "blocked-known:$($pl.kind)" }
      }
    }
    if ($FaultPoint -eq 'repair-cut-after-first-record' -and $actions -gt 0) { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    # ---- 2) 已记账移动项：重新核验目标（存在/长度/SHA）与源是否复活 ----
    $allMovedNow = @(Get-QTxn $run | Where-Object { $_.state -eq 'ITEM-MOVED' -and $_.run -eq $rid })
    foreach ($mv in $allMovedNow) {
      $probs = @()
      if (-not (Test-Path -LiteralPath $mv.dst)) { $probs += 'MOVED-DST-MISSING' }
      else {
        $len = (Get-Item -LiteralPath $mv.dst -Force).Length; $h = Get-FileHashOf $mv.dst
        if ($len -ne [int]$mv.bytes) { $probs += 'MOVED-DST-LEN-MISMATCH' }
        elseif ($h -ne [string]$mv.sha256) { $probs += 'MOVED-DST-SHA-MISMATCH' }
      }
      if (Test-Path -LiteralPath $mv.src) { $probs += 'MOVED-SRC-RESURFACED' }
      foreach ($prob in $probs) {
        $st = $(if ($prob -in @('MOVED-DST-MISSING', 'MOVED-DST-LEN-MISMATCH', 'MOVED-DST-SHA-MISMATCH')) { 'RECOVERY-BLOCKED' } else { 'RECOVERY-CONFLICT' })
        if ($st -eq 'RECOVERY-BLOCKED') { $rowBlock += [pscustomobject]@{ Run = $rid; Kind = $mv.kind; Reason = $prob }; $rowUnver++ }
        else { $rowConf += [pscustomobject]@{ Run = $rid; Kind = $mv.kind; Reason = $prob } }
        $r = Add-QProblemOnce $seen $run $rid $mv.seq $mv.kind $prob $st $mv.src $mv.dst $null
        if ($r -eq 'NEW') { $actions++; $rowActions += "verify-record:$($prob):$($mv.kind)" } else { $known++; $rowActions += "verify-known:$($prob):$($mv.kind)" }
      }
      # 事实已恢复：把该件历史问题转换为 CLEARED（只追加一次）
      $knownProbs = Get-QItemKnownProblems $seen $rid $mv.seq $mv.kind $mv.src $mv.dst
      foreach ($k in $knownProbs) {
        $probK = ($k -split '\|')[3]
        if ($probs -contains $probK) { continue }
        if ($probK -in @('DST-CONTENT-MISMATCH', 'DST-HASH-MISMATCH', 'SRC-DST-DIFFERENT', 'SRC-DST-DUPLICATE', 'BOTH-MISSING', 'MOVED-DST-MISSING', 'MOVED-DST-LEN-MISMATCH', 'MOVED-DST-SHA-MISMATCH', 'MOVED-SRC-RESURFACED')) {
          $cr = Clear-QProblemOnce $seen $run $rid $mv.seq $mv.kind $probK $mv.src $mv.dst
          if ($cr -eq 'CLEARED') { $actions++; $cleared++; $rowActions += "cleared:$($probK):$($mv.kind)" }
        }
      }
    }
    # ---- 3) 状态判定（有问题绝不写完成） ----
    $stateNow = 'UNKNOWN'
    if ($rowConf.Count -gt 0) { $stateNow = 'CONFLICT-BLOCKED' }
    elseif ($rowBlock.Count -gt 0) { $stateNow = 'RECOVERY-BLOCKED' }
    elseif ($unparsableAll.Count -gt 0) { $stateNow = 'MANIFEST-TRUNCATED' }
    elseif (-not $hasManifest) { $stateNow = $(if (@(Get-QTxn $run | Where-Object { $_.state -eq 'ITEM-MOVED' -and $_.run -eq $rid }).Count -gt 0) { 'MOVED-MANIFEST-INCOMPLETE' } else { 'NOT-MOVED' }) }
    elseif (-not $hasAudit) { $stateNow = 'MANIFEST-DONE-AUDIT-PENDING' }
    else { $stateNow = 'COMPLETE' }
    $stateDetected = $stateNow
    if (-not $hasManifest -and $stateNow -in @('NOT-MOVED', 'MOVED-MANIFEST-INCOMPLETE')) {
      Add-QRec $run ([ordered]@{ state = 'RUN-MANIFEST-DONE'; run = $rid; files = (@(Get-QTxn $run | Where-Object { $_.state -eq 'ITEM-MOVED' -and $_.run -eq $rid }).Count); recovered = $true; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
      $actions++; $rowActions += 'append-manifest-done'; $hasManifest = $true
      $stateNow = 'MANIFEST-DONE-AUDIT-PENDING'
      $mvForMf = @(Get-QTxn $run | Where-Object { $_.state -eq 'ITEM-MOVED' -and $_.run -eq $rid })
      foreach ($g in @($mvForMf | Group-Object seq)) {
        $qdir = Join-Path (Join-Path $QuarantineRoot $stem) ('g{0:D6}' -f [int]$g.Name)
        $mf = Join-Path $qdir 'manifest.csv'
        if (-not (Test-Path -LiteralPath $mf) -and $g.Group.Count -gt 0) {
          $rowsM = @($g.Group | ForEach-Object { [pscustomobject]@{ seq = $_.seq; kind = $_.kind; state = 'RECOVERED'; bytes = $_.bytes; sha256 = $_.sha256; quarantined_at = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') } })
          [IO.File]::WriteAllText($mf, (($rowsM | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
          $rowActions += "write-manifest-csv:$($g.Name)"
        }
      }
    }
    if ($hasManifest -and -not $hasAudit -and $stateNow -eq 'MANIFEST-DONE-AUDIT-PENDING') {
      $audit = Join-Path $QuarantineRoot 'quarantine_audit.csv'
      $newFile = -not (Test-Path -LiteralPath $audit)
      $mvAll = @(Get-QTxn $run | Where-Object { $_.state -eq 'ITEM-MOVED' -and $_.run -eq $rid })
      $body = (@($mvAll | ForEach-Object { "{0},{1},{2},{3},{4},{5},{6}" -f $_.seq, $_.kind, 'RECOVERED', $_.bytes, $_.sha256, (Split-Path -Leaf $_.dst), $stem }) -join "`r`n")
      if ($newFile) { [IO.File]::WriteAllText($audit, "seq,kind,state,bytes,sha256,file,target`r`n$body`r`n", (New-Object Text.UTF8Encoding($false))) }
      elseif ($body) { [IO.File]::AppendAllText($audit, "$body`r`n", (New-Object Text.UTF8Encoding($false))) }
      Add-QRec $run ([ordered]@{ state = 'RUN-AUDIT-DONE'; run = $rid; recovered = $true; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
      $actions++; $rowActions += 'append-audit-done'; $stateNow = 'COMPLETE'
    }
    # ---- 4) 逐件 SHA 核验（落盘记录为准） ----
    $okCount = 0; $unverCount = 0
    foreach ($m in $allMovedNow) {
      if ((Test-Path -LiteralPath $m.dst) -and (Get-FileHashOf $m.dst) -eq [string]$m.sha256) { $okCount++ } else { $unverCount++ }
    }
    $verified += $okCount; $unverified += $unverCount
    $conflicts += $rowConf; $blocked += $rowBlock
    $out += [pscustomobject]@{ Run = $rid; Detected = $stateDetected; State = $stateNow; Files = $allMovedNow.Count; Verified = $okCount; Unverified = $unverCount; Actions = ($rowActions -join ','); Conflicts = $rowConf.Count; Blocked = $rowBlock.Count; Txn = $run }
  }
  # ---- 5) 结论（反向检查：RECOVERED 只在零冲突/零阻断/零不可解析/零未核验时成立） ----
  $code = 'RECOVERED'
  if ($conflicts.Count -gt 0) { $code = 'RECOVERY-CONFLICT' }
  elseif ($blocked.Count -gt 0) { $code = 'RECOVERY-BLOCKED' }
  elseif ($unparsableAll.Count -gt 0) { $code = 'RECOVERY-BLOCKED' }
  elseif ($unverified -gt 0) { $code = 'RECOVERY-BLOCKED' }
  return [pscustomobject]@{ Rows = $out; Conflicts = $conflicts; Blocked = $blocked; Actions = $actions; Verified = $verified; Unverified = $unverified; Known = $known; Cleared = $cleared; Code = $code }
}

# ---------- v3/v5 旧入口：显式阻断（保留同名签名，调用方立刻暴露） ----------
function Move-GuardOrphanToQuarantine3 {
  param([Parameter(Mandatory)][string]$Path, [int[]]$Seq = @(), [string]$ConfirmToken = '', [string]$QuarantineRoot = '', [string]$FaultPoint = 'none')
  throw 'GUARD6-DEPRECATED: Move-GuardOrphanToQuarantine3 已被 Move-GuardOrphanToQuarantine4 取代（已记账移动项不核验目标、冲突不幂等）。本次调用未移动任何文件。'
}
function Repair-GuardQuarantine3 {
  param([Parameter(Mandatory)][string]$Path, [string]$QuarantineRoot = '', [string]$FaultPoint = 'none')
  throw 'GUARD6-DEPRECATED: Repair-GuardQuarantine3 已被 Repair-GuardQuarantine4 取代。本次调用未改动任何文件。'
}
