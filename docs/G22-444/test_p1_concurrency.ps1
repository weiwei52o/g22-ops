#Requires -Version 7.0
# G22-444 P1-2：编号并发修复验证（全部在临时 mem 副本，不碰生产）
param(
  [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-444',
  [string]$PwshExe = 'C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\pwsh\pwsh.exe',
  [string]$ProdMem = 'D:\G22_CENTER\03_Project_Memory'
)
$ErrorActionPreference = 'Continue'
$utf8 = New-Object Text.UTF8Encoding($false)
$OutDir = Join-Path $Root 'evidence'
$Sand = Join-Path $Root 'sandbox\p1'
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
if (Test-Path -LiteralPath $Sand) { Remove-Item -LiteralPath $Sand -Recurse -Force }
New-Item -ItemType Directory -Path $Sand -Force | Out-Null
$Alloc = Join-Path $Root 'id_alloc.ps1'
$Child = Join-Path $Root 'child_log.ps1'
. $Alloc

function NewMemCopy([string]$name) {
  $d = Join-Path $Sand $name
  New-Item -ItemType Directory -Path (Join-Path $d '_registry') -Force | Out-Null
  Copy-Item -LiteralPath (Join-Path $ProdMem '_registry\events.jsonl') -Destination (Join-Path $d '_registry\events.jsonl') -Force
  foreach ($f in @('02_历史工作总账.md', '03_修改变更记录.md')) {
    $src = Join-Path $ProdMem $f
    if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $d $f) -Force }
  }
  return $d
}
function Start-Worker($mem, $mode, $extra = @{}) {
  $psi = New-Object Diagnostics.ProcessStartInfo
  $psi.FileName = $PwshExe; $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
  foreach ($a in @('-NoProfile', '-File', $Child, '-AllocPath', $Alloc, '-MemRoot', $mem, '-Mode', $mode)) { $psi.ArgumentList.Add($a) }
  foreach ($k in $extra.Keys) { $psi.ArgumentList.Add("-$k"); $psi.ArgumentList.Add([string]$extra[$k]) }
  return [Diagnostics.Process]::Start($psi)
}
function IdsInEvents($mem) {
  $ev = Join-Path $mem '_registry\events.jsonl'
  $list = @()
  foreach ($line in [IO.File]::ReadLines($ev)) {
    if (-not $line.Trim()) { continue }
    try { $o = $line | ConvertFrom-Json; $list += [string]$o.id } catch { }
  }
  return $list
}
function DupCount($arr) { return @($arr | Group-Object | Where-Object { $_.Count -gt 1 }).Count }

$rows = @()
function AddRow($id, $scenario, $expect, $observed, $pass, $note = '') {
  $script:rows += [pscustomobject]@{ Id = $id; Scenario = $scenario; Expect = $expect; Observed = $observed; Pass = $pass; Note = $note }
}

# ---------- P1-T1 原算法 3 进程（对照：应撞号） ----------
$mem = NewMemCopy 'T1'
$before = @(IdsInEvents $mem).Count
$ps = @(); foreach ($i in 1..3) { $ps += Start-Worker $mem 'orig' }
$out = @(); foreach ($p in $ps) { $out += $p.StandardOutput.ReadToEnd().Trim(); $p.WaitForExit(); if ($p.ExitCode -ne 0) { $out[-1] = "ERR($($p.ExitCode)):" + ($p.StandardError.ReadToEnd().Trim() -split "`n" | Select-Object -First 1) } }
$after = IdsInEvents $mem
AddRow 'P1-T1' '原算法（只扫 events、无锁）3 进程并发' '对照组：出现重复编号（证明缺陷真实存在）' `
  ("ids=" + (($out -replace 'ID ','') -join ',') + " dup=" + (DupCount $after) + " eventsDelta=" + ($after.Count - $before)) `
  ([bool]((DupCount $after) -ge 1)) '对照组，非修复目标'

# ---------- P1-T2 修复算法 3 进程 ----------
$mem = NewMemCopy 'T2'
$before = @(IdsInEvents $mem).Count
$ps = @(); foreach ($i in 1..3) { $ps += Start-Worker $mem 'alloc-log' }
$out = @(); foreach ($p in $ps) { $out += $p.StandardOutput.ReadToEnd().Trim(); $p.WaitForExit(); if ($p.ExitCode -ne 0) { $out[-1] = "ERR($($p.ExitCode)):" + ($p.StandardError.ReadToEnd().Trim() -split "`n" | Select-Object -First 1) } }
$after = IdsInEvents $mem
$health = @(Test-ReservationHealth -MemRoot $mem)
AddRow 'P1-T2' '修复算法 3 进程并发取号写事件' '编号互不相同、事件净增 3、无 RESERVED 滞留' `
  ("ids=" + (($out -replace 'ID ','') -join ',') + " dup=" + (DupCount $after) + " eventsDelta=" + ($after.Count - $before) + " orphan=" + $health.Count) `
  ([bool]((DupCount $after) -eq 0 -and ($after.Count - $before) -eq 3 -and $health.Count -eq 0))

# ---------- P1-T3 修复算法 10 进程 ----------
$mem = NewMemCopy 'T3'
$before = @(IdsInEvents $mem).Count
$ps = @(); foreach ($i in 1..10) { $ps += Start-Worker $mem 'alloc-log' }
$out = @(); foreach ($p in $ps) { $out += $p.StandardOutput.ReadToEnd().Trim(); $p.WaitForExit(); if ($p.ExitCode -ne 0) { $out[-1] = "ERR($($p.ExitCode)):" + ($p.StandardError.ReadToEnd().Trim() -split "`n" | Select-Object -First 1) } }
$after = IdsInEvents $mem
$health = @(Test-ReservationHealth -MemRoot $mem)
AddRow 'P1-T3' '修复算法 10 进程并发' '编号互不相同、事件净增 10、无 RESERVED 滞留' `
  ("dup=" + (DupCount $after) + " eventsDelta=" + ($after.Count - $before) + " orphan=" + $health.Count + " sample=" + (($out | Select-Object -First 3) -join ' ')) `
  ([bool]((DupCount $after) -eq 0 -and ($after.Count - $before) -eq 10 -and $health.Count -eq 0))

# ---------- P1-T4 3 轮 × 10 进程压力 ----------
$mem = NewMemCopy 'T4'
$before = @(IdsInEvents $mem).Count
$rounds = @()
foreach ($r in 1..3) {
  $ps = @(); foreach ($i in 1..10) { $ps += Start-Worker $mem 'alloc-log' }
  $outs = @(); foreach ($p in $ps) { $outs += $p.StandardOutput.ReadToEnd().Trim(); $p.WaitForExit() }
  $rounds += ("R${r}:" + ($outs.Count - ($outs | Where-Object { $_ -like 'ID *' }).Count) + "bad")
}
$after = IdsInEvents $mem
$health = @(Test-ReservationHealth -MemRoot $mem)
AddRow 'P1-T4' '修复算法 3 轮 × 10 进程压力（共 30 次）' '编号互不相同、事件净增 30、无 RESERVED 滞留' `
  ("dup=" + (DupCount $after) + " eventsDelta=" + ($after.Count - $before) + " orphan=" + $health.Count) `
  ([bool]((DupCount $after) -eq 0 -and ($after.Count - $before) -eq 30 -and $health.Count -eq 0))

# ---------- P1-T5 占号后崩溃（占号成功但事件丢失） ----------
$mem = NewMemCopy 'T5'
$ps = @(); foreach ($i in 1..2) { $ps += Start-Worker $mem 'reserve-only' }
$reserved = @(); foreach ($p in $ps) { $reserved += $p.StandardOutput.ReadToEnd().Trim(); $p.WaitForExit() }
$health1 = @(Test-ReservationHealth -MemRoot $mem)
$p = Start-Worker $mem 'alloc-log'; $o = $p.StandardOutput.ReadToEnd().Trim(); $p.WaitForExit()
$newId = ($o -replace 'ID ', '').Trim()
$orphanIds = @($health1 | ForEach-Object { $_.Id })
AddRow 'P1-T5' '两个进程"占号成功但事件丢失"后再取一号' '两条 RESERVED 被判 LOST-RESERVATION、新号不与孤儿号冲突、新号可用' `
  ("orphans=" + ($orphanIds -join ',') + " verdicts=" + (($health1 | ForEach-Object { $_.Verdict }) -join ',') + " newId=$newId") `
  ([bool]($health1.Count -eq 2 -and ($health1 | Where-Object { $_.Verdict -eq 'LOST-RESERVATION' }).Count -eq 2 -and ($orphanIds -notcontains $newId) -and $newId -match '^CHG-\d{8}-\d{3}$'))

# ---------- P1-T6 写事件失败一次后重试 ----------
$mem = NewMemCopy 'T6'
$flag = Join-Path $mem '_fail_once.flag'
[IO.File]::WriteAllText($flag, 'x', $utf8)
$before = @(IdsInEvents $mem).Count
$p = Start-Worker $mem 'fail-once' @{ FailFlag = $flag }
$o = $p.StandardOutput.ReadToEnd().Trim(); $p.WaitForExit()
$after = IdsInEvents $mem
$health = @(Test-ReservationHealth -MemRoot $mem)
AddRow 'P1-T6' '取号后首次写事件失败、重试一次成功' '同一编号重试成功、事件只落 1 条、无 RESERVED 滞留' `
  ("childSaid=$o eventsDelta=" + ($after.Count - $before) + " orphan=" + $health.Count) `
  ([bool]($o -match 'attempts=2' -and ($after.Count - $before) -eq 1 -and $health.Count -eq 0))

# ---------- P1-T7 锁超时必须显式失败 ----------
$mem = NewMemCopy 'T7'
$mtx = New-Object Threading.Mutex($false, (Get-IdMutexName $mem))
[void]$mtx.WaitOne(5000)
$sw = [Diagnostics.Stopwatch]::StartNew()
$p = Start-Worker $mem 'timeout'
$o = $p.StandardOutput.ReadToEnd().Trim(); $p.WaitForExit(); $sw.Stop()
$code = $p.ExitCode
[void]$mtx.ReleaseMutex(); $mtx.Dispose()
$after = IdsInEvents $mem
AddRow 'P1-T7' '另一进程持有取号锁 20s，子进程用 3s 超时取号' '明确抛超时（exit=3）、不产生新编号、不降级无锁' `
  ("childSaid=$o exit=$code elapsedMs=" + $sw.ElapsedMilliseconds + " newIds=" + ($after.Count - (@(IdsInEvents (Join-Path $Sand 'T3')).Count)) ) `
  ([bool]($code -eq 3 -and $o -like 'TIMEOUT*')) `
  'stronger claim: 只验证"未取到号"，未验证无锁降级写'

$csv = Join-Path $OutDir 'p1_concurrency.csv'
[IO.File]::WriteAllText($csv, (($rows | ConvertTo-Csv -NoTypeInformation) -join "`n"), $utf8)
$rows | Format-List Id,Pass,Scenario,Observed,Note | Out-String -Width 400
$fail = @($rows | Where-Object { -not $_.Pass }).Count
"---- P1 并发：PASS $($rows.Count - $fail) / $($rows.Count)，FAIL $fail ----"
"CSV: $csv"
if ($fail -gt 0) { exit 1 } else { exit 0 }