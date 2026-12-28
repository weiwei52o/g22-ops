#Requires -Version 7.0
<#
  G22-444 P1 候选修复库：跨进程编号分配（mem.ps1 Get-NextId 的最小改造版）
  缺陷（G22-443R P3 已实测）：Get-NextId 只扫 _registry\events.jsonl、无任何互斥，并发必然撞号。
  修复：
   1) Global 互斥体包住完整事务：扫描全部编号来源 → 取 max+1 → 持久化占号 → （调用者写事件/台账）→ 标记 DONE。
   2) 占号文件 _registry\id_reservations.jsonl 逐行 JSON，状态 RESERVED/DONE；崩溃留下的 RESERVED 不静默。
   3) 编号唯一性判定按「所有来源取最大」，不看单一文件，避免人工写台账后脱账重号。
   4) 锁等待超时明确抛错，绝不降级成无锁。
#>
$script:IdAllocTimeoutMs = 30000

function Get-IdMutexName([string]$MemRoot) {
  $h = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($MemRoot.ToLowerInvariant()))
  return 'Global\G22_MemId_' + ([BitConverter]::ToString($h) -replace '-', '').Substring(0, 16)
}

function Get-ReservationFile([string]$MemRoot) { return (Join-Path $MemRoot '_registry\id_reservations.jsonl') }

function Get-AllIds([string]$MemRoot) {
  # 扫描全部编号来源：events.jsonl、02 总账表行、各专项台账 ###/## 标题、每日日志、占号文件
  $ids = New-Object Collections.Generic.HashSet[string]
  $reg = Join-Path $MemRoot '_registry\events.jsonl'
  if (Test-Path -LiteralPath $reg) {
    foreach ($line in (Get-LinesShared -Path $reg)) {
      if (-not $line.Trim()) { continue }
      try { $o = $line | ConvertFrom-Json; if ($o.id) { [void]$ids.Add([string]$o.id) } } catch { }
    }
  }
  $files = @('02_历史工作总账.md', '03_修改变更记录.md', '04_Bug及修复记录.md', '05_失败尝试与纠正记录.md', '06_技术决策记录.md', '08_测试验收记录.md', '09_待办与后续计划.md', '14_成功修复条目索引.md', '16_隐式不变量登记.md', '19_结论与裁定.md')
  foreach ($f in $files) {
    $p = Join-Path $MemRoot $f
    if (-not (Test-Path -LiteralPath $p)) { continue }
    $txt = Get-TextShared -Path $p
    foreach ($m in [regex]::Matches($txt, '(?<![\w-])(CHG|BUG|FAIL|D|TEST|TODO|FIX|REV|INV|SKILL)-(\d{8})-(\d{3})(?![\w-])')) {
      [void]$ids.Add($m.Value)
    }
  }
  $dailyDir = Join-Path $MemRoot '每日工作日志'
  if (Test-Path -LiteralPath $dailyDir) {
    foreach ($f in @(Get-ChildItem -LiteralPath $dailyDir -File -Filter '*.md' -ErrorAction SilentlyContinue)) {
      $txt = Get-TextShared -Path $f.FullName
      foreach ($m in [regex]::Matches($txt, '(?<![\w-])(CHG|BUG|FAIL|D|TEST|TODO|FIX|REV|INV|SKILL)-(\d{8})-(\d{3})(?![\w-])')) {
        [void]$ids.Add($m.Value)
      }
    }
  }
  $res = Get-ReservationFile $MemRoot
  if (Test-Path -LiteralPath $res) {
    foreach ($line in (Get-LinesShared -Path $res)) {
      if (-not $line.Trim()) { continue }
      try { $o = $line | ConvertFrom-Json; if ($o.id) { [void]$ids.Add([string]$o.id) } } catch { }
    }
  }
  return $ids
}

function Get-NextId2 {
  param([Parameter(Mandatory)][string]$MemRoot, [Parameter(Mandatory)][string]$Prefix, [int]$TimeoutMs = 0)
  if ($TimeoutMs -le 0) { $TimeoutMs = $script:IdAllocTimeoutMs }
  $mtx = New-Object Threading.Mutex($false, (Get-IdMutexName $MemRoot))
  $got = $false
  try { $got = $mtx.WaitOne($TimeoutMs) } catch { $got = $false }
  if (-not $got) { $mtx.Dispose(); throw "IDALLOC: 取号锁等待超时（${TimeoutMs}ms）：$MemRoot" }
  try {
    $d = Get-Date -Format 'yyyyMMdd'
    $ids = Get-AllIds $MemRoot
    $max = 0
    foreach ($id in $ids) {
      if ($id -like "$Prefix-$d-*") {
        $tail = $id.Substring($id.LastIndexOf('-') + 1)
        $n = 0
        if ([int]::TryParse($tail, [ref]$n)) { if ($n -gt $max) { $max = $n } }
      }
    }
    $next = '{0}-{1}-{2:D3}' -f $Prefix, $d, ($max + 1)
    $token = [guid]::NewGuid().ToString('N').Substring(0, 12)
    $res = Get-ReservationFile $MemRoot
    $rd = Split-Path -Parent $res
    if (-not (Test-Path -LiteralPath $rd)) { New-Item -ItemType Directory -Path $rd -Force | Out-Null }
    $rec = [ordered]@{ id = $next; prefix = $Prefix; date = $d; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID; token = $token; status = 'RESERVED' } | ConvertTo-Json -Compress
    Add-TextAppend -Path $res -Text ($rec + "`n")
    return [pscustomobject]@{ Id = $next; Token = $token; ReservationFile = $res }
  } finally { [void]$mtx.ReleaseMutex(); $mtx.Dispose() }
}

function Complete-Reservation {
  param([Parameter(Mandatory)][string]$ReservationFile, [Parameter(Mandatory)][string]$Id, [Parameter(Mandatory)][string]$Token)
  $rec = [ordered]@{ id = $Id; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); pid = $PID; token = $Token; status = 'DONE' } | ConvertTo-Json -Compress
  [IO.File]::AppendAllText($ReservationFile, $rec + "`n", (New-Object Text.UTF8Encoding($false)))
}

function Test-ReservationHealth {
  param([Parameter(Mandatory)][string]$MemRoot)
  $res = Get-ReservationFile $MemRoot
  if (-not (Test-Path -LiteralPath $res)) { return @() }
  $state = @{}
  foreach ($line in (Get-LinesShared -Path $res)) {
    if (-not $line.Trim()) { continue }
    try { $o = $line | ConvertFrom-Json } catch { continue }
    if ($o.status -eq 'RESERVED') { if (-not $state.ContainsKey($o.id)) { $state[$o.id] = 'RESERVED' } }
    elseif ($o.status -eq 'DONE') { $state[$o.id] = 'DONE' }
  }
  $ids = Get-AllIds $MemRoot
  $out = @()
  foreach ($id in $state.Keys) {
    if ($state[$id] -ne 'RESERVED') { continue }
    # 事件流里没有该 id 即视为"占号成功但事件未落地"
    $hasEvent = $false
    $reg = Join-Path $MemRoot '_registry\events.jsonl'
    if (Test-Path -LiteralPath $reg) {
      foreach ($line in (Get-LinesShared -Path $reg)) {
        if ($line -like "*`"$id`"*") { try { $o = $line | ConvertFrom-Json; if ($o.id -eq $id) { $hasEvent = $true; break } } catch { } }
      }
    }
    $out += [pscustomobject]@{ Id = $id; State = $state[$id]; HasEvent = $hasEvent; Verdict = $(if ($hasEvent) { 'EVENT-WITHOUT-DONE' } else { 'LOST-RESERVATION' }) }
  }
  return $out
}
function Add-TextAppend {
  # 追加写（share ReadWrite + 重试）：mem.ps1 的 AppendAllText 默认只允许 Share.Read，
  # 多进程同时追加会 IOException（实测 P1-T2/T3/T4 子进程非 0 退出即由此引起）。
  param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Text, [int]$Retry = 6)
  $bytes = [Text.Encoding]::UTF8.GetBytes($Text)
  for ($i = 1; $i -le $Retry; $i++) {
    try {
      $fs = [IO.File]::Open($Path, [IO.FileMode]::Append, [IO.FileAccess]::Write, [IO.FileShare]::ReadWrite)
      try { $fs.Write($bytes, 0, $bytes.Length); $fs.Flush($true) } finally { $fs.Dispose() }
      return
    } catch {
      if ($i -eq $Retry) { throw }
      Start-Sleep -Milliseconds (Get-Random -Minimum 30 -Maximum 120)
    }
  }
}
function Get-TextShared {
  # 允许并发读（Share ReadWrite|Delete）：多进程同写台账时，默认 Share.Read 读会 IOException
  param([Parameter(Mandatory)][string]$Path)
  $fs = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
  try { $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8, $true); try { return $sr.ReadToEnd() } finally { $sr.Dispose() } } finally { $fs.Dispose() }
}
function Get-LinesShared {
  param([Parameter(Mandatory)][string]$Path)
  $txt = Get-TextShared -Path $Path
  return ($txt -split "`r?`n")
}