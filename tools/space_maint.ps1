<#
  space_maint.ps1 — G22_CENTER 空间维护脚本（G22-280 建立）
  规则来源：D:\G22_CENTER\06_Documentation\G22-280\空间维护规则.md

  设计原则
  1. 默认只读（DryRun）；只有显式 -Apply 才真正删除。
  2. 只删白名单内容，禁止通配批量删除大文件；大文件只报告不删。
  3. 任一删除失败 → 立即停止后续删除，退出码 1。
  4. 不触碰 01_Server\Production、02_Client（运行环境）、SQL 的 _db/_attach、任何 junction 目标。
  5. 不启停任何服务。

  用法
    pwsh -NoProfile -File space_maint.ps1              # DryRun，只出报告
    pwsh -NoProfile -File space_maint.ps1 -Apply        # 执行白名单清理
    pwsh -NoProfile -File space_maint.ps1 -Apply -Weekly
#>
[CmdletBinding()]
param(
  [switch]$Apply,
  [switch]$Weekly,
  [string]$Root = 'D:\G22_CENTER',
  [string]$OutDir = 'D:\G22_CENTER\03_Project_Memory\_logs\space_maint',
  [int]$TmpKeepDays = 7,
  [long]$FreeAlertGB = 20
)

$ErrorActionPreference = 'Stop'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$today = Get-Date -Format 'yyyy-MM-dd'
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }

$log = New-Object System.Collections.Generic.List[string]
function Say([string]$m) {
  $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m
  $log.Add($line); Write-Output $line
}

# ---------- 保护规则 ----------
# 空目录清理只在这些归档区进行；运行区（01/02/04/05/03）一律不碰
$EmptyScanTops = @('07_Archives', '08_Original_Backups')
$NeverTouch = @('_db', '_attach', '_tmp_db', '_quarantine', '_secrets', '_dist', '_dump',
                'plugins', 'Extensions', 'Log', 'logs', 'Tasks', 'Temp', 'State', 'cache',
                'script_cache', 'script_listing', 'bin', 'obj', 'ref', 'refint', 'memdumps')
$TmpWhiteDirs = @('_migration\_tmp', '05_Tools\G22_DIAG\_tmp', '03_Project_Memory\_logs\maint_tmp')
$SkipPaths = @($OutDir, (Join-Path $Root '08_Original_Backups\_restore_wwwroot'), (Join-Path $Root '08_Original_Backups\_secrets'))

$isReparse = {
  param($p)
  try { ((Get-Item -LiteralPath $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 } catch { $true }
}

$result = [ordered]@{ Stamp=$stamp; Mode=$(if($Apply){'APPLY'}else{'DRYRUN'}); FreeGB=0; Deleted=@(); Errors=@(); L1=@() }

try {
  $free = (Get-PSDrive -Name ($Root.Substring(0,1))).Free / 1GB
  $result.FreeGB = [math]::Round($free, 2)
  Say ("磁盘 {0}: 剩余 {1:N2} GB" -f $Root.Substring(0,1), $free)
  if ($free -lt $FreeAlertGB) { Say ("ALERT 剩余空间低于 {0} GB 阈值" -f $FreeAlertGB) }

  # ---------- 1. 白名单临时文件 ----------
  $cut = (Get-Date).AddDays(-$TmpKeepDays)
  foreach ($rel in $TmpWhiteDirs) {
    $dir = Join-Path $Root $rel
    if (-not (Test-Path -LiteralPath $dir)) { continue }
    if (& $isReparse $dir) { Say "SKIP reparse: $rel"; continue }
    $old = Get-ChildItem -LiteralPath $dir -Recurse -File -Force -ErrorAction SilentlyContinue |
           Where-Object { $_.LastWriteTime -lt $cut -and $_.Name -notmatch '\.(md|csv|json)$' }
    foreach ($f in $old) {
      try {
        if ($Apply) { Remove-Item -LiteralPath $f.FullName -Force }
        $result.Deleted += [pscustomobject]@{ Kind='tmp'; Path=$f.FullName; MB=[math]::Round($f.Length/1MB,2) }
        Say ("{0} 临时文件 {1} ({2:N2} MB)" -f $(if($Apply){'DEL'}else{'WOULD-DEL'}), $f.FullName, ($f.Length/1MB))
      } catch {
        Say ("ERROR 删除失败，停止后续删除: {0} :: {1}" -f $f.FullName, $_.Exception.Message)
        $result.Errors += $f.FullName
        throw
      }
    }
  }

  # ---------- 2. 空目录清理（仅归档区，保护树不碰） ----------
  $emptyDirs = @()
  foreach ($topName in $EmptyScanTops) {
    $top = Join-Path $Root $topName
    if (-not (Test-Path -LiteralPath $top)) { continue }
    if (& $isReparse $top) { continue }
    $stack = New-Object System.Collections.Stack
    $stack.Push($top)
    while ($stack.Count -gt 0) {
      $cur = $stack.Pop()
      if ($SkipPaths -contains $cur) { continue }
      $kids = Get-ChildItem -LiteralPath $cur -Force -ErrorAction SilentlyContinue
      if (-not $kids) { if ($cur -ne $top) { $emptyDirs += $cur }; continue }
      foreach ($k in $kids) {
        if ($k.PSIsContainer -and -not (& $isReparse $k.FullName) -and ($k.Name -notin $NeverTouch)) { $stack.Push($k.FullName) }
      }
    }
  }
  foreach ($d in ($emptyDirs | Sort-Object Length -Descending)) {
    try {
      if ($Apply -and (Test-Path -LiteralPath $d)) {
        if (-not (Get-ChildItem -LiteralPath $d -Force -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $d -Force -Recurse }
      }
      $result.Deleted += [pscustomobject]@{ Kind='emptydir'; Path=$d; MB=0 }
      Say ("{0} 空目录 {1}" -f $(if($Apply){'DEL'}else{'WOULD-DEL'}), $d)
    } catch {
      Say ("ERROR 删除空目录失败，停止: {0} :: {1}" -f $d, $_.Exception.Message)
      $result.Errors += $d
      throw
    }
  }

  # ---------- 3. 一级目录容量快照（自写栈遍历，跳过 junction；兼容 PowerShell 5.1） ----------
  $agg = @{}
  foreach ($d in (Get-ChildItem -LiteralPath $Root -Directory -Force | Where-Object { $_.Name -ne '.git' })) {
    $cnt = 0; $sum = [long]0
    $st = New-Object System.Collections.Stack
    $st.Push($d.FullName)
    while ($st.Count -gt 0) {
      $cur = $st.Pop()
      foreach ($k in (Get-ChildItem -LiteralPath $cur -Force -ErrorAction SilentlyContinue)) {
        if ($k.PSIsContainer) {
          if (-not (& $isReparse $k.FullName)) { $st.Push($k.FullName) }
        } else {
          $cnt++; $sum += $k.Length
        }
      }
    }
    $agg[$d.Name] = [pscustomobject]@{ Dir=$d.Name; Files=$cnt; GB=[math]::Round($sum/1GB,3) }
  }
  $result.L1 = @($agg.Values | Sort-Object GB -Descending)
  $totalGB = [math]::Round((($agg.Values | Measure-Object -Property GB -Sum).Sum),3)
  Say ("G22_CENTER 合计 {0} GB" -f $totalGB)

  # ---------- 4. 每周：大文件与重复候选（只报告） ----------
  if ($Weekly -or (Get-Date).DayOfWeek -eq 'Sunday') {
    $big = Get-ChildItem -LiteralPath $Root -Recurse -File -Force -ErrorAction SilentlyContinue |
           Where-Object { $_.Length -ge 200MB }
    $big | Select-Object @{n='MB';e={[math]::Round($_.Length/1MB,1)}}, LastWriteTime, FullName |
      Sort-Object MB -Descending |
      Export-Csv -LiteralPath (Join-Path $OutDir "bigfiles_$stamp.csv") -NoTypeInformation -Encoding utf8
    Say ("每周扫描：>=200MB 文件 {0} 个，已写 bigfiles_$stamp.csv（只报告，不删除）" -f @($big).Count)

    $cand = Get-ChildItem -LiteralPath $Root -Recurse -File -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Length -ge 20MB } | Group-Object Length | Where-Object Count -gt 1
    Say ("每周扫描：同尺寸重复候选组 {0} 组（人工裁定，脚本不删）" -f @($cand).Count)
  }

  # ---------- 5. 每月：容量变化对比 ----------
  if ((Get-Date).Day -eq 1) {
    $prev = Get-ChildItem -LiteralPath $OutDir -Filter 'l1_*.json' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($prev) {
      $old = Get-Content -LiteralPath $prev.FullName -Raw -Encoding utf8 | ConvertFrom-Json
      foreach ($cur in $result.L1) {
        $o = $old.L1 | Where-Object Dir -eq $cur.Dir
        if ($o -and ($cur.GB - $o.GB) -gt 5) { Say ("MONTHLY 增长 {0}: {1} -> {2} GB" -f $cur.Dir, $o.GB, $cur.GB) }
      }
    }
  }

  # ---------- 6. 落盘 ----------
  $result | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $OutDir "l1_$stamp.json") -Encoding utf8
  $log | Set-Content -LiteralPath (Join-Path $OutDir "run_$stamp.txt") -Encoding utf8
  # 每日保留最近：txt 30 份、json 90 份
  Get-ChildItem -LiteralPath $OutDir -Filter 'run_*.txt' | Sort-Object LastWriteTime -Descending | Select-Object -Skip 30 | Remove-Item -Force -ErrorAction SilentlyContinue
  Get-ChildItem -LiteralPath $OutDir -Filter 'l1_*.json' | Sort-Object LastWriteTime -Descending | Select-Object -Skip 90 | Remove-Item -Force -ErrorAction SilentlyContinue

  if ($result.Errors.Count -gt 0) { exit 1 }
  Say ("完成：模式={0}，删除条目 {1}，错误 {2}" -f $result.Mode, @($result.Deleted).Count, @($result.Errors).Count)
  exit 0
}
catch {
  Say ("FATAL {0}" -f $_.Exception.Message)
  try { $log | Set-Content -LiteralPath (Join-Path $OutDir "run_$stamp.txt") -Encoding utf8 } catch {}
  exit 1
}
