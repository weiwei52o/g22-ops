#Requires -Version 7.0
<#
  G22-444 P0 候选修复库：Write-GuardText 的「不退回非原子截断写」版本（GEN-PUBLISH）
  设计要点：
   1) 首选原子替换（同目录 create-new tmp → Flush(true) → 校验 → Move-Item -Force）。
   2) 原子替换不可用（ACL DENY(D) 场景，实测必然失败）时，**不退回就地截断写**，
      改走「代际发布」：新建 <leaf>.gNNNNNN.new（只新建，绝不覆盖/改写在世文件）+ 提交标记 <leaf>.gNNNNNN.ok。
      提交标记内容是 JSON（sha256/bytes/ts），读者只有在标记能完整解析且 .new 哈希吻合时才认这一代。
      任何中断（写一半被杀、标记半截、磁盘失败）都不会改动在世文件，最坏结果是多一个未提交代际文件。
   3) 清理只做「尽力而为 + 显式告警」，绝不吞异常；清理失败不算写入失败，但必须回报 Warnings。
   4) 写入前备份带 SHA256 校验；写入后（无论哪种方式）都核验最终内容 SHA256。
#>
$script:G22G2_Version = '2.0.0-candidate'
$script:G22G2_Log = $null

function Set-GuardLog2([string]$path) { $script:G22G2_Log = $path }

function Write-GuardLog2([string]$Action, [string]$Target, [string]$Result, [string]$Note = '') {
  if (-not $script:G22G2_Log) { return }
  try {
    $dir = Split-Path -Parent $script:G22G2_Log
    if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $line = (@((Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'), $Action, $Result, $Target, $Note) -join "`t")
    [IO.File]::AppendAllText($script:G22G2_Log, $line + "`n", (New-Object Text.UTF8Encoding($false)))
  } catch { Write-Warning "GUARD2: 守卫日志写入失败：$($_.Exception.Message)" }
}

function Get-Sha2([string]$p) { return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }

function Get-GenFileBase([string]$Path) {
  $dir = Split-Path -Parent $Path
  $leaf = Split-Path -Leaf $Path
  return (Join-Path $dir $leaf)
}

function Get-GuardGenerations([string]$Path) {
  $base = Get-GenFileBase $Path
  $dir = Split-Path -Parent $Path
  $leaf = Split-Path -Leaf $Path
  $out = @()
  foreach ($f in @(Get-ChildItem -LiteralPath $dir -File -Filter "$leaf.g*.ok" -ErrorAction SilentlyContinue)) {
    if ($f.Name -match '\.(g\d{6})\.ok$') {
      $seq = $Matches[1]
      $newPath = Join-Path $dir ($leaf + '.' + $seq + '.new')
      $state = 'ORPHAN-NO-DATA'; $hash = ''; $bytes = -1
      if (Test-Path -LiteralPath $newPath) {
        try {
          $txt = [IO.File]::ReadAllText($f.FullName)
          $o = $txt | ConvertFrom-Json
          $bytes = [int]$o.bytes
          $hash = [string]$o.sha256
          $actual = Get-Sha2 $newPath
          if ($actual -eq $hash -and (Get-Item -LiteralPath $newPath).Length -eq $bytes) { $state = 'COMMITTED' } else { $state = 'MARKER-MISMATCH' }
        } catch { $state = 'MARKER-UNPARSABLE' }
      }
      $out += [pscustomobject]@{ Seq = $seq; Marker = $f.FullName; Data = $newPath; State = $state; SHA256 = $hash; Bytes = $bytes; MarkerTime = $f.LastWriteTime }
    }
  }
  return @($out | Sort-Object Seq)
}

function Get-GuardLatestGen([string]$Path) {
  $gens = @(Get-GuardGenerations $Path | Where-Object { $_.State -eq 'COMMITTED' })
  if ($gens.Count -eq 0) { return $null }
  return $gens[-1]
}

function Read-GuardText2([string]$Path) {
  $latest = Get-GuardLatestGen $Path
  if ($latest) { return [IO.File]::ReadAllText($latest.Data, [Text.Encoding]::UTF8) }
  return [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
}

function New-GuardSeq([string]$Path) {
  $dir = Split-Path -Parent $Path; $leaf = Split-Path -Leaf $Path
  $max = 0
  foreach ($f in @(Get-ChildItem -LiteralPath $dir -File -Filter "$leaf.g*.ok" -ErrorAction SilentlyContinue)) {
    if ($f.Name -match '\.g(\d{6})\.ok$') { $n = [int]$Matches[1]; if ($n -gt $max) { $max = $n } }
  }
  foreach ($f in @(Get-ChildItem -LiteralPath $dir -File -Filter "$leaf.g*.new" -ErrorAction SilentlyContinue)) {
    if ($f.Name -match '\.g(\d{6})\.new$') { $n = [int]$Matches[1]; if ($n -gt $max) { $max = $n } }
  }
  return ('g{0:D6}' -f ($max + 1))
}

function Backup-GuardTarget2([string]$Path, [string]$BackupDir) {
  if (-not (Test-Path -LiteralPath $Path)) { return $null }
  if (-not $BackupDir) { $BackupDir = Join-Path (Split-Path -Parent $Path) '_prewrite' }
  $stamp = Get-Date -Format 'yyyyMMdd_HHmmss_fff'
  $dir = Join-Path $BackupDir $stamp
  if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $dest = Join-Path $dir (Split-Path -Leaf $Path)
  [IO.File]::Copy($Path, $dest, $true)
  $h0 = Get-Sha2 $Path; $h1 = Get-Sha2 $dest
  if ($h0 -ne $h1) { throw "GUARD2: 备份校验失败（源 $h0 ≠ 备份 $h1）：$dest" }
  Write-GuardLog2 'backup' $Path 'OK' ("sha256=$h0 -> $dest")
  return $dest
}

function Write-GuardText2 {
  param(
    [Parameter(Mandatory)][string]$Path,
    [Parameter(Mandatory)][string]$Content,
    [switch]$WithBom,
    [string]$BackupDir = '',
    [switch]$SkipBackup,
    [switch]$ForceGenPublish
  )
  $parent = Split-Path -Parent $Path
  if (-not (Test-Path -LiteralPath $parent)) { throw "GUARD2: 父目录不存在：$Path" }
  $enc = if ($WithBom) { New-Object Text.UTF8Encoding($true) } else { New-Object Text.UTF8Encoding($false) }
  $warnings = @()
  $backup = $null
  if (-not $SkipBackup) { $backup = Backup-GuardTarget2 -Path $Path -BackupDir $BackupDir }

  $payload = [Text.Encoding]::UTF8.GetBytes($Content)
  $payloadSha = [Security.Cryptography.SHA256]::Create().ComputeHash($payload)
  $payloadShaHex = ([BitConverter]::ToString($payloadSha) -replace '-', '')

  # --- 路线 A：原子替换（tmp create-new → flush → 校验 → Move -Force）---
  if (-not $ForceGenPublish) {
    $tmp = "$Path.guardtmp2"
    $atomicOk = $false
    try {
      $fs = [IO.File]::Create($tmp)
      try { $fs.Write($payload, 0, $payload.Length); $fs.Flush($true) } finally { $fs.Dispose() }
      if ((Get-Item -LiteralPath $tmp).Length -ne $payload.Length) { throw '临时文件长度不符' }
      if ((Get-Sha2 $tmp) -ne $payloadShaHex) { throw '临时文件哈希不符' }
      Move-Item -LiteralPath $tmp -Destination $Path -Force -ErrorAction Stop
      $atomicOk = $true
    } catch {
      $warnings += "atomic-replace 失败：$($_.Exception.Message)"
      Write-GuardLog2 'atomic' $Path 'FAIL' $_.Exception.Message
      if (Test-Path -LiteralPath $tmp) {
        try { [IO.File]::Delete($tmp) } catch { $warnings += "tmp 清理失败（将保留残留）：$($_.Exception.Message)"; Write-GuardLog2 'cleanup' $tmp 'FAIL' $_.Exception.Message }
      }
    }
    if ($atomicOk) {
      $h = Get-Sha2 $Path
      if ($h -ne $payloadShaHex) { throw "GUARD2: 写后哈希不符（期望 $payloadShaHex 实得 $h）" }
      Write-GuardLog2 'write' $Path 'OK' ("method=atomic-replace bytes=$($payload.Length) sha256=$h")
      return [pscustomobject]@{ Path=$Path; Method='atomic-replace'; Bytes=$payload.Length; SHA256=$h; Backup=$backup; Warnings=$warnings; Gen=$null; Marker=$null }
    }
    $warnings += '已转入代际发布（不退回就地截断写）'
  }

  # --- 路线 B：代际发布（只新建，不覆盖/不改写在世文件）---
  $mutexName = 'Global\G22_GuardGen_' + ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($Path.ToLowerInvariant()))) -replace '-', '').Substring(0, 16)
  $mtx = New-Object Threading.Mutex($false, $mutexName)
  $got = $false
  try { $got = $mtx.WaitOne(15000) } catch { $got = $false }
  if (-not $got) { throw "GUARD2: 代际发布取号锁超时（15s）：$Path" }
  try {
    $seq = New-GuardSeq $Path
    $dir = Split-Path -Parent $Path; $leaf = Split-Path -Leaf $Path
    $newPath = Join-Path $dir ($leaf + '.' + $seq + '.new')
    $okPath  = Join-Path $dir ($leaf + '.' + $seq + '.ok')
    $fs = [IO.File]::Create($newPath)
    try { $fs.Write($payload, 0, $payload.Length); $fs.Flush($true) } finally { $fs.Dispose() }
    $hData = Get-Sha2 $newPath
    if ($hData -ne $payloadShaHex) { throw "GUARD2: 代际文件哈希不符（期望 $payloadShaHex 实得 $hData）" }
    $meta = [ordered]@{ sha256 = $hData; bytes = $payload.Length; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); seq = $seq; note = 'G22-444 candidate' } | ConvertTo-Json -Compress
    $mfs = [IO.File]::Create($okPath)
    try { $mb = [Text.Encoding]::UTF8.GetBytes($meta); $mfs.Write($mb, 0, $mb.Length); $mfs.Flush($true) } finally { $mfs.Dispose() }
  } finally {
    if ($got) { [void]$mtx.ReleaseMutex() }
    $mtx.Dispose()
  }
  # 提交后自检：标记必须可解析并吻合
  $latest = Get-GuardLatestGen $Path
  if (-not $latest -or $latest.Seq -ne $seq) { throw "GUARD2: 提交标记未能生效（seq=$seq）" }
  Write-GuardLog2 'publish' $Path 'OK' ("method=gen-publish seq=$seq bytes=$($payload.Length) sha256=$payloadShaHex live_untouched=$((Get-Sha2 $Path))")
  return [pscustomobject]@{ Path=$Path; Method='gen-publish'; Bytes=$payload.Length; SHA256=$payloadShaHex; Backup=$backup; Warnings=$warnings; Gen=$seq; Marker=$okPath }
}

function Remove-GuardGeneration {
  param([Parameter(Mandatory)][string]$Path, [int]$Keep = 1, [Parameter(Mandatory)][string]$ConfirmToken)
  if ($ConfirmToken -cne 'DELETE') { throw 'GUARD2: 清理代际需 -ConfirmToken DELETE' }
  $gens = @(Get-GuardGenerations $Path)
  $committed = @($gens | Where-Object { $_.State -eq 'COMMITTED' })
  $warnings = @(); $deleted = @()
  $keepSet = @($committed | Select-Object -Last $Keep | ForEach-Object { $_.Seq })
  foreach ($g in $gens) {
    if ($keepSet -contains $g.Seq) { continue }
    foreach ($f in @($g.Data, $g.Marker)) {
      if (-not (Test-Path -LiteralPath $f)) { continue }
      try { [IO.File]::Delete($f); $deleted += $f } catch { $warnings += "删除失败：$f → $($_.Exception.Message)"; Write-GuardLog2 'cleanup' $f 'FAIL' $_.Exception.Message }
    }
  }
  return [pscustomobject]@{ Deleted = $deleted; Warnings = $warnings; Kept = $keepSet }
}