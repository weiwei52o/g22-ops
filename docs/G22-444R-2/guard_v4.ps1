#Requires -Version 7.0
<#
  G22-444R-2 · 代际发布恢复机制补正候选库 guard_v4.ps1（v4.0.0-candidate）
  相对 G22-444 guard_v2.ps1 的补正点：
   1) 发布前先落 .wip 认领记录（pid/ts/bytes/sha256），使"写入中"与"孤儿"可区分；
   2) 恢复扫描 Get-GuardInventory 同时枚举 .wip/.new/.ok（不再只认 .ok），并给出6类状态；
   3) 提交标记完整性校验：schema/seq/sha256/bytes 与 .new 逐项比对，附 .ok 自身可解析性；
   4) 代际文件误删防护：提交后给 .new/.ok 置 ReadOnly（删除/截断均需先解除），清理时显式解除；
   5) 孤儿隔离：Move-GuardOrphanToQuarantine（只移动+留 CSV 审计，绝不删除，需 token QUARANTINE）；
   6) 清理顺序门禁：Remove-GuardGeneration3 必须先有一次新鲜恢复扫描，否则抛错；
   7) 读者 Read-GuardText3 只认 COMMITTED，且返回前重新核验内容哈希。
  仅在临时目录使用，不部署、不改正式件。
#>
$script:GuardV3Version = '4.0.0-candidate'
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
    # 返回前重新核验：内容字节的哈希必须等于提交标记里的哈希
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
  # 路线 A：原子替换（无 DENY 环境）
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
  # 路线 B：代际发布（DENY 环境）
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
    # 提交后自检：本代必须被判为 COMMITTED
    $st = @(Get-GuardInventory -Path $Path -Silent | Where-Object { $_.Seq -eq $seq })
    if ($st.Count -ne 1 -or $st[0].State -notlike 'COMMITTED*') { throw "提交标记自检失败：seq=$seq state=$(if($st.Count -eq 1){$st[0].State}else{'missing'})" }
    # 误删防护：置 ReadOnly（先对 .ok 再对 .new，避免读者中途看到半保护状态）
    [void](Set-GenReadOnly $okP); [void](Set-GenReadOnly $newP)
    if (Test-Path -LiteralPath $wipP) { try { [IO.File]::Delete($wipP) } catch { $warnings += "wip 清理失败：$($_.Exception.Message)" } }
    return [pscustomobject]@{ Path = $Path; Method = 'gen-publish'; Seq = $seq; Bytes = $bytes; Sha256 = $sha; Backup = $backup; Warnings = $warnings }
  } finally { try { [void]$mtx.ReleaseMutex() } catch { }; $mtx.Dispose() }
}

function Get-FileHashOfText([string]$Text, $Enc) {
  $b = $Enc.GetBytes($Text)
  return ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($b)) -replace '-', '')
}

# ---------- 孤儿隔离：只移动，不删除 ----------
function Move-GuardOrphanToQuarantine {
  param(
    [Parameter(Mandatory)][string]$Path,
    [int[]]$Seq = @(),
    [string]$ConfirmToken = '',
    [string]$QuarantineRoot = ''
  )
  if ($ConfirmToken -ne 'QUARANTINE') { throw 'GUARD4: 隔离需要 -ConfirmToken QUARANTINE' }
  if (-not $QuarantineRoot) { $QuarantineRoot = Join-Path (Get-GenDir $Path) '_quarantine' }
  $inv = @(Get-GuardInventory -Path $Path)
  $cand = @($inv | Where-Object {
    ($Seq.Count -eq 0 -or $Seq -contains $_.Seq) -and
    ($_.State -in @('ORPHAN-NEW', 'INTERRUPTED-WRITING', 'MARKER-CORRUPT', 'MARKER-MISMATCH', 'MARKER-SEQ-MISMATCH', 'DATA-MISSING', 'CLAIM-ONLY'))
  })
  if ($cand.Count -eq 0) { return @() }
  $stem = Get-GenStem $Path
  $moved = @()
  foreach ($c in $cand) {
    $dst = Join-Path (Join-Path $QuarantineRoot $stem) ('g{0:D6}' -f $c.Seq)
    if (-not (Test-Path -LiteralPath $dst)) { New-Item -ItemType Directory -Path $dst -Force | Out-Null }
    $rows = @()
    foreach ($kind in @('wip', 'new', 'ok')) {
      $srcP = Get-GenPath $Path $c.Seq $kind
      if (-not (Test-Path -LiteralPath $srcP)) { continue }
      $h = Get-FileHashOf $srcP; $len = (Get-Item -LiteralPath $srcP -Force).Length
      [void](Clear-GenReadOnly $srcP)
      Move-Item -LiteralPath $srcP -Destination (Join-Path $dst (Split-Path -Leaf $srcP)) -Force
      $rows += [pscustomobject]@{ Seq = $c.Seq; Kind = $kind; State = $c.State; Bytes = $len; Sha256 = $h; QuarantinedAt = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') }
    }
    $mf = Join-Path $dst 'manifest.csv'
    [IO.File]::WriteAllText($mf, (($rows | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
    $audit = Join-Path $QuarantineRoot 'quarantine_audit.csv'
    $newFile = -not (Test-Path -LiteralPath $audit)
    $line = ($rows | ForEach-Object { "{0},{1},{2},{3},{4},{5},{6}" -f $_.Seq, $_.Kind, $_.State, $_.Bytes, $_.Sha256, $_.QuarantinedAt, $stem }) -join "`r`n"
    if ($newFile) { [IO.File]::WriteAllText($audit, "seq,kind,state,bytes,sha256,quarantined_at,target`r`n$line`r`n", (New-Object Text.UTF8Encoding($false))) }
    else { [IO.File]::AppendAllText($audit, "$line`r`n", (New-Object Text.UTF8Encoding($false))) }
    $moved += [pscustomobject]@{ Seq = $c.Seq; State = $c.State; QuarantineDir = $dst; Files = $rows.Count }
  }
  return $moved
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

# ================= G22-444R-2：事务化隔离（运行级事务记录，先落盘后移动） =================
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
  foreach ($ln in ((Get-TextSharedQ $TxnFile) -split "`n")) {
    if (-not $ln.Trim()) { continue }
    try { $out += ($ln | ConvertFrom-Json) } catch { $out += [pscustomobject]@{ state = 'UNPARSABLE'; raw = $ln } }
  }
  return $out
}
function Get-QCandidateStates {
  return @('ORPHAN-NEW', 'INTERRUPTED-WRITING', 'MARKER-CORRUPT', 'MARKER-MISMATCH', 'MARKER-SEQ-MISMATCH', 'DATA-MISSING', 'CLAIM-ONLY')
}
function Get-QRunFile([string]$QuarantineRoot) { return (Join-Path $QuarantineRoot '_qrun.jsonl') }

function Move-GuardOrphanToQuarantine2 {
  param(
    [Parameter(Mandatory)][string]$Path,
    [int[]]$Seq = @(),
    [string]$ConfirmToken = '',
    [string]$QuarantineRoot = '',
    [string]$FaultPoint = 'none'
  )
  if ($ConfirmToken -ne 'QUARANTINE') { throw 'GUARD4: 隔离需要 -ConfirmToken QUARANTINE' }
  if (-not $QuarantineRoot) { $QuarantineRoot = Join-Path (Get-GenDir $Path) '_quarantine' }
  New-Item -ItemType Directory -Path $QuarantineRoot -Force | Out-Null
  $run = Get-QRunFile $QuarantineRoot
  $inv = @(Get-GuardInventory -Path $Path)
  $states = Get-QCandidateStates
  $cand = @($inv | Where-Object { ($Seq.Count -eq 0 -or $Seq -contains $_.Seq) -and ($states -contains $_.State) })
  if ($cand.Count -eq 0) { return [pscustomobject]@{ Moved = @(); Conflicts = @(); Code = 'NOTHING-TO-DO'; Txn = $run; RunId = '' } }
  $stem = Get-GenStem $Path
  $runId = (Get-Date -Format 'yyyyMMddHHmmssfff') + '-' + $PID
  # 1) 先把整批计划落盘（含每件 src/dst/bytes/sha256），再动文件
  $items = @()
  Add-QRec $run ([ordered]@{ state = 'RUN-BEGIN'; run = $runId; target = $stem; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID; candidates = $cand.Count })
  foreach ($c in $cand) {
    $qdir = Join-Path (Join-Path $QuarantineRoot $stem) ('g{0:D6}' -f $c.Seq)
    New-Item -ItemType Directory -Path $qdir -Force | Out-Null
    foreach ($kind in @('wip', 'new', 'ok')) {
      $srcP = Get-GenPath $Path $c.Seq $kind
      if (-not (Test-Path -LiteralPath $srcP)) { continue }
      $dstP = Join-Path $qdir (Split-Path -Leaf $srcP)
      $sha = Get-FileHashOf $srcP; $len = (Get-Item -LiteralPath $srcP -Force).Length
      $it = [pscustomobject]@{ Run = $runId; Seq = $c.Seq; Kind = $kind; Src = $srcP; Dst = $dstP; Bytes = $len; Sha256 = $sha; GenState = $c.State }
      if ((Test-Path -LiteralPath $dstP) -and (Get-FileHashOf $dstP) -ne $sha) {
        Add-QRec $run ([ordered]@{ state = 'ITEM-CONFLICT'; run = $runId; seq = $c.Seq; kind = $kind; src = $srcP; dst = $dstP; src_sha256 = $sha; dst_sha256 = (Get-FileHashOf $dstP); reason = 'DST-EXISTS-DIFFERENT' })
        continue
      }
      Add-QRec $run ([ordered]@{ state = 'ITEM-PLANNED'; run = $runId; seq = $c.Seq; kind = $kind; gen_state = $c.State; src = $srcP; dst = $dstP; bytes = $len; sha256 = $sha; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
      $items += $it
    }
  }
  Add-QRec $run ([ordered]@{ state = 'PLAN-DONE'; run = $runId; items = $items.Count; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
  if ($FaultPoint -eq 'plan-cut') { [IO.File]::AppendAllText($run, '{"state":"ITEM-PLA', (New-Object Text.UTF8Encoding($false))); [Diagnostics.Process]::GetCurrentProcess().Kill() }
  # 2) 逐件移动，移动前后各留证
  $moved = @(); $n = 0
  foreach ($it in $items) {
    [void](Clear-GenReadOnly $it.Src)
    Move-Item -LiteralPath $it.Src -Destination $it.Dst -Force
    $after = Get-FileHashOf $it.Dst
    Add-QRec $run ([ordered]@{ state = 'ITEM-MOVED'; run = $runId; seq = $it.Seq; kind = $it.Kind; src = $it.Src; dst = $it.Dst; bytes = $it.Bytes; sha256 = $it.Sha256; dst_sha256 = $after; ok = ($after -eq $it.Sha256); ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
    $moved += $it; $n++
    if ($FaultPoint -eq 'after-move-first' -and $n -eq 1) { [Diagnostics.Process]::GetCurrentProcess().Kill() }
    if ($FaultPoint -eq 'after-move-second' -and $n -eq 2) { [Diagnostics.Process]::GetCurrentProcess().Kill() }
  }
  if ($FaultPoint -eq 'manifest-cut') { [IO.File]::AppendAllText($run, '{"state":"RUN-MANIFEST-DO', (New-Object Text.UTF8Encoding($false))); [Diagnostics.Process]::GetCurrentProcess().Kill() }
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

# ---------- 恢复：按运行事务识别 5 类中断态，幂等补齐，不覆盖不删除 ----------
function Repair-GuardQuarantine2 {
  param([Parameter(Mandatory)][string]$Path, [string]$QuarantineRoot = '')
  if (-not $QuarantineRoot) { $QuarantineRoot = Join-Path (Get-GenDir $Path) '_quarantine' }
  $stem = Get-GenStem $Path
  $run = Get-QRunFile $QuarantineRoot
  if (-not (Test-Path -LiteralPath $run)) { return [pscustomobject]@{ Rows = @(); Conflicts = @(); Actions = 0; Verified = 0; Code = 'NO-QUARANTINE' } }
  $recs = @(Get-QTxn $run)
  $runIds = @($recs | Where-Object { $_.state -eq 'RUN-BEGIN' } | ForEach-Object { $_.run } | Sort-Object -Unique)
  $out = @(); $conflicts = @(); $actions = 0; $verified = 0
  foreach ($rid in $runIds) {
    $mine = @($recs | Where-Object { $_.run -eq $rid })
    $unparsableAll = @($recs | Where-Object { $_.state -eq 'UNPARSABLE' }).Count
    $planned = @($mine | Where-Object { $_.state -eq 'ITEM-PLANNED' })
    $movedR = @($mine | Where-Object { $_.state -eq 'ITEM-MOVED' })
    $confR = @($mine | Where-Object { $_.state -eq 'ITEM-CONFLICT' })
    $hasManifest = @($mine | Where-Object { $_.state -eq 'RUN-MANIFEST-DONE' }).Count -gt 0
    $hasAudit = @($mine | Where-Object { $_.state -eq 'RUN-AUDIT-DONE' }).Count -gt 0
    $rowActions = @()
    $stateNow = 'UNKNOWN'
    if ($confR.Count -gt 0) { $stateNow = 'CONFLICT-BLOCKED' }
    elseif ($unparsableAll -gt 0) { $stateNow = 'MANIFEST-TRUNCATED' }
    elseif (-not $hasManifest) { $stateNow = $(if ($movedR.Count -gt 0) { 'MOVED-MANIFEST-INCOMPLETE' } else { 'NOT-MOVED' }) }
    elseif (-not $hasAudit) { $stateNow = 'MANIFEST-DONE-AUDIT-PENDING' }
    else { $stateNow = 'COMPLETE' }
    $stateDetected = $stateNow
    # 1) 未移动项续做
    foreach ($pl in $planned) {
      if (@($movedR | Where-Object { $_.src -eq $pl.src }).Count -gt 0) { continue }
      $srcOk = Test-Path -LiteralPath $pl.src; $dstOk = Test-Path -LiteralPath $pl.dst
      if ($srcOk -and -not $dstOk) {
        [void](Clear-GenReadOnly $pl.src)
        Move-Item -LiteralPath $pl.src -Destination $pl.dst -Force
        $h = Get-FileHashOf $pl.dst
        Add-QRec $run ([ordered]@{ state = 'ITEM-MOVED'; run = $rid; seq = $pl.seq; kind = $pl.kind; src = $pl.src; dst = $pl.dst; bytes = $pl.bytes; sha256 = $pl.sha256; dst_sha256 = $h; ok = ($h -eq $pl.sha256); recovered = $true; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
        $actions++; $rowActions += "resume-move:$($pl.kind)"
        if ($h -ne $pl.sha256) { $conflicts += [pscustomobject]@{ Run = $rid; Kind = $pl.kind; Reason = 'RESUME-HASH-MISMATCH' } }
      }
      elseif ($srcOk -and $dstOk) {
        $h1 = Get-FileHashOf $pl.src; $h2 = Get-FileHashOf $pl.dst
        $reason = $(if ($h1 -ne $h2) { 'SRC-DST-DIFFERENT' } else { 'SRC-DST-DUPLICATE' })
        $conflicts += [pscustomobject]@{ Run = $rid; Kind = $pl.kind; Reason = $reason }
        $rowActions += "conflict:$($pl.kind)"
      }
      elseif (-not $srcOk -and -not $dstOk) {
        $conflicts += [pscustomobject]@{ Run = $rid; Kind = $pl.kind; Reason = 'BOTH-MISSING' }
        $rowActions += "conflict-missing:$($pl.kind)"
      }
    }
    foreach ($mv in $movedR) {
      if (Test-Path -LiteralPath $mv.src) {
        $h1 = Get-FileHashOf $mv.src; $h2 = Get-FileHashOf $mv.dst
        $reason = $(if ($h1 -ne $h2) { 'SRC-DST-DIFFERENT' } else { 'SRC-DST-DUPLICATE' })
        $conflicts += [pscustomobject]@{ Run = $rid; Kind = $mv.kind; Reason = $reason }
        $rowActions += "conflict-resurfaced:$($mv.kind)"
      }
    }
    if ($conflicts.Count -gt 0) { $stateNow = 'CONFLICT-BLOCKED' }
    # 2) 补齐 manifest 标记
    if (-not $hasManifest -and $stateNow -notin @('CONFLICT-BLOCKED', 'MANIFEST-TRUNCATED')) {
      Add-QRec $run ([ordered]@{ state = 'RUN-MANIFEST-DONE'; run = $rid; files = (@($movedR).Count); recovered = $true; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
      $actions++; $rowActions += 'append-manifest-done'
      $hasManifest = $true
      if ($stateNow -in @('MOVED-MANIFEST-INCOMPLETE', 'NOT-MOVED')) { $stateNow = 'MANIFEST-DONE-AUDIT-PENDING' }
    }
    # 3) 补齐全局审计
    if ($hasManifest -and -not $hasAudit -and $stateNow -notin @('CONFLICT-BLOCKED', 'MANIFEST-TRUNCATED')) {
      $audit = Join-Path $QuarantineRoot 'quarantine_audit.csv'
      $newFile = -not (Test-Path -LiteralPath $audit)
      $mvAll = @($movedR) + @(Get-QTxn $run | Where-Object { $_.state -eq 'ITEM-MOVED' -and $_.run -eq $rid -and $_.recovered })
      $body = (@($mvAll | ForEach-Object { "{0},{1},{2},{3},{4},{5},{6}" -f $_.seq, $_.kind, 'RECOVERED', $_.bytes, $_.sha256, (Split-Path -Leaf $_.dst), $stem }) -join "`r`n")
      if ($newFile) { [IO.File]::WriteAllText($audit, "seq,kind,state,bytes,sha256,file,target`r`n$body`r`n", (New-Object Text.UTF8Encoding($false))) }
      elseif ($body) { [IO.File]::AppendAllText($audit, "$body`r`n", (New-Object Text.UTF8Encoding($false))) }
      Add-QRec $run ([ordered]@{ state = 'RUN-AUDIT-DONE'; run = $rid; recovered = $true; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') })
      $actions++; $rowActions += 'append-audit-done'
      $stateNow = 'COMPLETE'
    }
    # 4) 逐件核验
    $allMoved = @(Get-QTxn $run | Where-Object { $_.state -eq 'ITEM-MOVED' -and $_.run -eq $rid })
    $okCount = 0
    foreach ($m in $allMoved) { if ((Test-Path -LiteralPath $m.dst) -and (Get-FileHashOf $m.dst) -eq $m.sha256) { $okCount++ } }
    $verified += $okCount
    $out += [pscustomobject]@{ Run = $rid; Detected = $stateDetected; State = $stateNow; Files = $allMoved.Count; Verified = $okCount; Actions = ($rowActions -join ','); Txn = $run }
  }
  $code = 'RECOVERED'
  if (@($out | Where-Object { $_.State -eq 'CONFLICT-BLOCKED' }).Count -gt 0) { $code = 'RECOVERY-CONFLICT' }
  elseif ($conflicts.Count -gt 0) { $code = 'RECOVERY-CONFLICT' }
  elseif (@($out | Where-Object { $_.State -eq 'MANIFEST-TRUNCATED' }).Count -gt 0) { $code = 'RECOVERY-BLOCKED' }
  return [pscustomobject]@{ Rows = $out; Conflicts = $conflicts; Actions = $actions; Verified = $verified; Code = $code }
}
