#Requires -Version 7.0
<#
G22-Permanent-Memory 记忆管理脚本
用法示例：
  mem.ps1 init
  mem.ps1 brief
  mem.ps1 backup -Path 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\MabiOpTool.exe'
  mem.ps1 hash   -Path 'D:\G22_CENTER\06_Documentation\AGENTS.md'
  mem.ps1 log    -Type change -Title '标题' -Reason '原因' -Files 'D:\x.ini' -Before 'SHA' -After 'SHA' -Method '方法' -BackupPath '备份路径' -Rollback '回滚方法' -Test '测试方法' -Result '结果' -TaskId 'T-001'
  mem.ps1 check
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)]
  [ValidateSet('init', 'brief', 'baseline', 'log', 'hash', 'check', 'backup', 'restore', 'daily', 'weekly', 'snapshot', 'skillbackup', 'skillseal', 'selfcheck', 'search', 'unhash', 'handoff', 'fullpack')]
  [string]$Action,

  [ValidateSet('change', 'bug', 'failure', 'decision', 'test', 'todo', 'fix', 'rev', 'inv', 'skill')]
  [string]$Type = 'change',

  [string]$Title = '',
  [string]$Reason = '',
  [string[]]$Files = @(),
  [string]$Before = '',
  [string]$After = '',
  [string]$Method = '',
  [string]$BackupPath = '',
  [string]$Rollback = '',
  [string]$Test = '',
  [string]$Result = '',
  [string]$TaskId = '',
  [string]$RootCause = '',
  [string]$Status = '',
  [string]$Evidence = '',
  [string]$Note = '',
  [string]$Version = '',
  [string]$Query = '',
  [string[]]$Path
)

$ErrorActionPreference = 'Stop'
$CfgPath = Join-Path $PSScriptRoot '..\config.json'
if (-not (Test-Path -LiteralPath $CfgPath)) { throw "找不到配置文件: $CfgPath" }
$Cfg = Get-Content -LiteralPath $CfgPath -Raw -Encoding utf8 | ConvertFrom-Json

$Mem = $Cfg.memory_root
$RegDir = Join-Path $Mem '_registry'
$Registry = Join-Path $RegDir 'events.jsonl'
$HashesFile = Join-Path $RegDir 'hashes.json'
$DailyDir = Join-Path $Mem '每日工作日志'
$BackupDir = Join-Path $Mem '_backups'

$Utf8 = New-Object System.Text.UTF8Encoding($false)

function Write-Text([string]$p, [string]$t, [switch]$Append) {
  $dir = Split-Path -Parent $p
  if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  if ($Append) { [System.IO.File]::AppendAllText($p, $t, $Utf8) }
  else { [System.IO.File]::WriteAllText($p, $t, $Utf8) }
}

function Read-Text([string]$p) {
  if (Test-Path -LiteralPath $p) { return [System.IO.File]::ReadAllText($p, $Utf8) }
  return ''
}

# V2.2：在台账索引表的最后一行（匹配 $Pattern）之后插入一行，保持表头与历史行不动
function Add-RowAfterLastMatch([string]$p, [string]$pattern, [string]$row) {
  if (-not (Test-Path -LiteralPath $p)) { return }
  $lines = [System.IO.File]::ReadAllLines($p, $Utf8)
  $last = -1
  for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match $pattern) { $last = $i } }
  if ($last -lt 0) { return }
  $out = New-Object System.Collections.Generic.List[string]
  for ($i = 0; $i -lt $lines.Count; $i++) {
    $out.Add($lines[$i])
    if ($i -eq $last) { $out.Add($row) }
  }
  [System.IO.File]::WriteAllLines($p, $out, $Utf8)
}

function Get-Sha([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower() }

# V2.3.3：脚本自己会写的文件（00–21 台账、事件流、每日工作日志）一律不进指纹。
# 否则每写一次日志就制造一条“文件已被改动”，与 47.2 的自动重整互相打转。
function Test-NoFingerprint([string]$p) {
  if (-not $p) { return $false }
  if ($p -eq $Registry) { return $true }
  $dir = Split-Path -Parent $p
  $leaf = Split-Path $p -Leaf
  if ($dir -eq $Mem -and $leaf -match '^\d{2}_.*\.md$') { return $true }
  if ($dir -eq $DailyDir) { return $true }
  if ($dir -eq $RegDir) { return $true }
  return $false
}

function Get-NextId([string]$prefix) {
  $d = Get-Date -Format 'yyyyMMdd'
  $max = 0
  if (Test-Path -LiteralPath $Registry) {
    foreach ($line in (Get-Content -LiteralPath $Registry -Encoding utf8)) {
      if (-not $line.Trim()) { continue }
      try {
        $o = $line | ConvertFrom-Json
        if ($o.id -like "$prefix-$d-*") {
          $n = [int]($o.id.Substring($o.id.LastIndexOf('-') + 1))
          if ($n -gt $max) { $max = $n }
        }
      } catch { }
    }
  }
  return ('{0}-{1}-{2:D3}' -f $prefix, $d, ($max + 1))
}

function Get-DailyLog {
  $p = Join-Path $DailyDir ((Get-Date -Format 'yyyy-MM-dd') + '.md')
  if (-not (Test-Path -LiteralPath $p)) {
    Write-Text $p "# $($Cfg.project_name) 每日工作日志 · $(Get-Date -Format 'yyyy-MM-dd')`n`n> 当日流水，只追加。任务细节见专项台账。`n`n"
  }
  return $p
}

function Invoke-Init {
  foreach ($d in @($Mem, $DailyDir, $BackupDir, $RegDir)) {
    if (Test-Path -LiteralPath $d) { Write-Host "已存在，保护不动: $d" -ForegroundColor DarkGray }
    else { New-Item -ItemType Directory -Path $d -Force | Out-Null; Write-Host "已创建目录: $d" }
  }
  $files = @(
    '00_项目总索引.md', '01_当前项目状态.md', '02_历史工作总账.md', '03_修改变更记录.md',
    '04_Bug及修复记录.md', '05_失败尝试与纠正记录.md', '06_技术决策记录.md',
    '07_文件版本与SHA256.md', '08_测试验收记录.md', '09_待办与后续计划.md'
  )
  foreach ($f in $files) {
    $p = Join-Path $Mem $f
    if (Test-Path -LiteralPath $p) { Write-Host "已存在，保护不动: $f" -ForegroundColor DarkGray }
    else { Write-Text $p "# $($Cfg.project_name) · $($f -replace '_','·')`n`n（初始化占位，待补充内容。）`n"; Write-Host "已创建台账: $f" }
  }
  Write-Host "当日日志: $(Get-DailyLog)"
  Write-Host 'init 完成（已存在的文件一律未覆盖）。'
}

function Invoke-Brief {
  Write-Host "======== $($Cfg.project_name) 项目状态简报 ========" -ForegroundColor Cyan
  Write-Host "项目根目录 : $($Cfg.project_root)"
  Write-Host "记忆目录   : $Mem"
  Write-Host "技能目录   : $($Cfg.skill_root)"
  Write-Host "技能版本   : $($Cfg.skill_version)"
  Write-Host "生成时间   : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
  Write-Host ''
  foreach ($f in @('01_当前项目状态.md', '09_待办与后续计划.md')) {
    $p = Join-Path $Mem $f
    Write-Host "---- $f ----" -ForegroundColor Yellow
    if (Test-Path -LiteralPath $p) { Write-Host ((Get-Content -LiteralPath $p -Encoding utf8 -TotalCount 60) -join "`n") }
    else { Write-Host '缺失（需先执行 init）' -ForegroundColor Red }
    Write-Host ''
  }
  Write-Host '---- 最近 5 条变更 ----' -ForegroundColor Yellow
  $md = Read-Text (Join-Path $Mem '03_修改变更记录.md')
  $heads = [regex]::Matches($md, '###\s+(CHG-\d{8}-\d{3}[^\r\n]*)') | Select-Object -Last 5
  if ($heads) { $heads | ForEach-Object { Write-Host ('  ' + $_.Groups[1].Value) } } else { Write-Host '  （无）' }
  Write-Host ''
  Write-Host '---- 最近 3 条失败/教训 ----' -ForegroundColor Yellow
  $md5 = Read-Text (Join-Path $Mem '05_失败尝试与纠正记录.md')
  $heads5 = [regex]::Matches($md5, '###\s+((FAIL|FIX)-\d{8}-\d{3}[^\r\n]*)') | Select-Object -Last 3
  if ($heads5) { $heads5 | ForEach-Object { Write-Host ('  ' + $_.Groups[1].Value) } } else { Write-Host '  （无）' }
  Write-Host ''
  Write-Host '---- 最近 3 天日志 ----' -ForegroundColor Yellow
  $logs = Get-ChildItem -LiteralPath $DailyDir -Filter '*.md' -File -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 3
  if ($logs) {
    foreach ($l in $logs) {
      Write-Host "  [$($l.BaseName)]"
      (Get-Content -LiteralPath $l.FullName -Encoding utf8 | Select-Object -Skip 3 | Select-Object -First 8) | ForEach-Object { Write-Host "    $_" }
    }
  } else { Write-Host '  （无）' }
  Write-Host ''
  Write-Host '---- 快速完整性检查 ----' -ForegroundColor Yellow
  Invoke-Check -Quiet
}

function Invoke-Backup {
  if (-not $Path) { throw 'backup 需要 -Path 指定文件或目录' }
  $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
  $dest = Join-Path $BackupDir $stamp
  New-Item -ItemType Directory -Path $dest -Force | Out-Null
  $manifest = @("# 备份清单 $stamp", "# 项目: $($Cfg.project_name)", '')
  foreach ($p in @($Path)) {
    if (-not (Test-Path -LiteralPath $p)) { throw "待备份项不存在: $p" }
    $item = Get-Item -LiteralPath $p
    if ($item.PSIsContainer) {
      $leaf = Join-Path $dest $item.Name
      Copy-Item -LiteralPath $item.FullName -Destination $leaf -Recurse -Force
      foreach ($f in (Get-ChildItem -LiteralPath $leaf -Recurse -File)) {
        $manifest += ('{0}  {1}' -f (Get-Sha $f.FullName), $f.FullName.Substring($leaf.Length).TrimStart('\'))
      }
    } else {
      $leaf = Join-Path $dest $item.Name
      Copy-Item -LiteralPath $item.FullName -Destination $leaf -Force
      $manifest += ('{0}  {1}' -f (Get-Sha $leaf), $item.FullName)
    }
  }
  Write-Text (Join-Path $dest 'manifest.txt') (($manifest -join "`n") + "`n")
  Write-Host "备份完成: $dest"
  return $dest
}

function Invoke-Hash {
  if (-not $Path) { throw 'hash 需要 -Path 指定文件（可多个，逗号分隔）' }
  if (-not (Test-Path -LiteralPath $RegDir)) { New-Item -ItemType Directory -Path $RegDir -Force | Out-Null }
  $data = [ordered]@{}
  if (Test-Path -LiteralPath $HashesFile) {
    $raw = Get-Content -LiteralPath $HashesFile -Raw -Encoding utf8
    if ($raw.Trim()) {
      $old = ConvertFrom-Json $raw
      foreach ($p in $old.PSObject.Properties) {
        $data[$p.Name] = [ordered]@{ sha256 = $p.Value.sha256; size = $p.Value.size; updated = $p.Value.updated; note = $p.Value.note }
      }
    }
  }
  foreach ($p in @($Path)) {
    if (-not (Test-Path -LiteralPath $p)) { Write-Host "跳过（不存在）: $p" -ForegroundColor DarkYellow; continue }
    $item = Get-Item -LiteralPath $p
    if ($item.PSIsContainer) { Write-Host "跳过（目录，请指定具体文件）: $p" -ForegroundColor DarkYellow; continue }
    if (Test-NoFingerprint $p) { Write-Host "跳过（台账/事件流/每日日志，脚本自写，不做指纹）: $p" -ForegroundColor DarkYellow; continue }
    $h = Get-Sha $p
    $data[$p] = [ordered]@{ sha256 = $h; size = $item.Length; updated = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); note = $Note }
    Write-Host ("{0}  {1}" -f $h, $p)
  }
  Write-Text $HashesFile ($data | ConvertTo-Json -Depth 5)
  Invoke-RenderHashTable
}

function Invoke-Unhash {
  if (-not $Path) { throw 'unhash 需要 -Path 指定要归档并移除的文件（可多个）' }
  if (-not (Test-Path -LiteralPath $HashesFile)) { throw "指纹库不存在: $HashesFile" }
  $raw = Get-Content -LiteralPath $HashesFile -Raw -Encoding utf8
  $obj = ConvertFrom-Json $raw
  $map = [ordered]@{}
  foreach ($p in $obj.PSObject.Properties) {
    $map[$p.Name] = [ordered]@{ sha256 = $p.Value.sha256; size = $p.Value.size; updated = $p.Value.updated; note = $p.Value.note }
  }
  $arch = Join-Path $RegDir 'hashes_archive.jsonl'
  foreach ($f in @($Path)) {
    if (-not $map.Contains($f)) { Write-Host "指纹库未登记，跳过: $f" -ForegroundColor DarkYellow; continue }
    $v = $map[$f]
    $rec = [ordered]@{ path = $f; sha256 = $v.sha256; size = $v.size; updated = $v.updated; note = $v.note; archived = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); reason = $Note }
    [System.IO.File]::AppendAllText($arch, (($rec | ConvertTo-Json -Depth 4 -Compress) + "`n"), $Utf8)
    $map.Remove($f)
    Write-Host "已归档并移除指纹: $f" -ForegroundColor Green
  }
  Write-Text $HashesFile ($map | ConvertTo-Json -Depth 5)
  Invoke-RenderHashTable
}

# V2.3.2：改动登记后自动重整指纹。只处理“已在指纹库登记且哈希已变”的文件；
# 未登记的文件不擅自登记（避免把无关文件拖进自查范围），台账自身与事件流天然跳过。
function Update-Stamp([string[]]$paths) {
  $done = @()
  if (-not $paths -or @($paths).Count -eq 0) { return $done }
  if (-not (Test-Path -LiteralPath $HashesFile)) { return $done }
  $raw = Get-Content -LiteralPath $HashesFile -Raw -Encoding utf8
  if (-not $raw.Trim()) { return $done }
  $obj = ConvertFrom-Json $raw
  $map = [ordered]@{}
  foreach ($p in $obj.PSObject.Properties) {
    $map[$p.Name] = [ordered]@{ sha256 = $p.Value.sha256; size = $p.Value.size; updated = $p.Value.updated; note = $p.Value.note }
  }
  $arch = Join-Path $RegDir 'hashes_archive.jsonl'
  foreach ($f in @($paths)) {
    if (-not $f) { continue }
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { continue }
    if (Test-NoFingerprint $f) { continue }
    if (-not $map.Contains($f)) { continue }
    $now = Get-Sha $f
    if ($now -eq $map[$f].sha256) { continue }
    $v = $map[$f]
    $rec = [ordered]@{ path = $f; sha256 = $v.sha256; size = $v.size; updated = $v.updated; note = $v.note; archived = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); reason = 'auto-stamp by log' }
    [System.IO.File]::AppendAllText($arch, (($rec | ConvertTo-Json -Depth 4 -Compress) + "`n"), $Utf8)
    $item = Get-Item -LiteralPath $f
    $map[$f] = [ordered]@{ sha256 = $now; size = $item.Length; updated = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); note = 'auto-stamp' }
    $done += $f
  }
  if ($done.Count -gt 0) {
    Write-Text $HashesFile ($map | ConvertTo-Json -Depth 5)
    Invoke-RenderHashTable
  }
  return $done
}

function Invoke-Search {
  if (-not $Query) { throw 'search 需要 -Query 指定症状关键词（空格分隔多个词）' }
  $terms = @($Query -split '\s+' | Where-Object { $_.Trim() } | ForEach-Object { $_.Trim() })
  $roots = @(
    (Join-Path $Mem '04_Bug及修复记录.md'),
    (Join-Path $Mem '05_失败尝试与纠正记录.md'),
    (Join-Path $Mem '10_通用技术经验.md'),
    (Join-Path $Mem '14_成功修复条目索引.md'),
    (Join-Path $Mem '15_回归测试登记.md'),
    (Join-Path $Mem '16_隐式不变量登记.md'),
    (Join-Path $Mem '17_技术知识地图.md'),
    (Join-Path $Mem '18_研究方向库.md'),
    (Join-Path $Mem '19_交接摘要.md'),
    (Join-Path $Mem '20_反汇编与二进制资产登记.md'),
    (Join-Path $Mem '21_知识状态与纠错登记.md')
  )
  $more = @()
  foreach ($d in @('技术知识库', '跨项目经验库')) {
    $dp = Join-Path $Mem $d
    if (Test-Path -LiteralPath $dp) { $more += (Get-ChildItem -LiteralPath $dp -Filter '*.md' -Recurse -File | Select-Object -ExpandProperty FullName) }
  }
  $targets = @(@($roots | Where-Object { Test-Path -LiteralPath $_ }) + $more) | Where-Object { (Split-Path -Leaf $_) -notmatch '^G22-SKILL-0|^_s3_|S3接手验收卡|S3接手验收材料' }
  $hits = 0
  foreach ($file in $targets) {
    if ($hits -ge 30) { Write-Host '（已达到 30 段上限，缩小关键词可查更准）' -ForegroundColor DarkYellow; break }
    $lines = @(Get-Content -LiteralPath $file -Encoding utf8)
    $head = '(文件开头)'
    $buf = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -le $lines.Count; $i++) {
      $line = if ($i -lt $lines.Count) { $lines[$i] } else { '' }
      $isHead = ($line -match '^#{2,4}\s+')
      if ($isHead -or $i -eq $lines.Count) {
        if ($buf.Count -gt 0) {
          $text = ($head + "`n" + ($buf -join "`n"))
          $all = $true
          foreach ($t in $terms) { if ($text -notmatch [regex]::Escape($t)) { $all = $false; break } }
          if ($all) {
            $hits++
            Write-Host ("[{0}] {1}" -f (Split-Path $file -Leaf), $head) -ForegroundColor Cyan
            $shown = 0
            foreach ($b in $buf) {
              if ($shown -ge 3) { break }
              if (-not $b.Trim()) { continue }
              foreach ($t in $terms) { if ($b -match [regex]::Escape($t)) { Write-Host ('   ' + $b.Trim()); $shown++; break } }
            }
            Write-Host ''
          }
        }
        if ($isHead) { $head = $line.Trim(); $buf.Clear() } else { break }
      } else { $buf.Add($line) }
    }
  }
  Write-Host "检索完成：$Query → 命中 $hits 个段落（扫描 $($targets.Count) 个文件）" -ForegroundColor Yellow
  if ($hits -eq 0) { Write-Host '未命中。可换症状关键词、错误码或文件名；不要据此断言"历史上没修过"。' -ForegroundColor DarkYellow }
}

function Invoke-RenderHashTable {
  $md = Join-Path $Mem '07_文件版本与SHA256.md'
  $head = @(
    "# $($Cfg.project_name) 文件版本与 SHA256",
    '',
    '> 本表由 `mem.ps1 hash` 渲染，**不要手工改表体**；权威数据在 `_registry\hashes.json`。',
    '> `mem.ps1 check` 会把表内指纹与磁盘实际值逐个比对，不一致即报警。',
    '',
    '## 指纹表',
    '',
    '| 文件 | SHA256 | 大小(字节) | 记录时间 | 备注 |',
    '| --- | --- | --- | --- | --- |'
  )
  $rows = @()
  if (Test-Path -LiteralPath $HashesFile) {
    $raw = Get-Content -LiteralPath $HashesFile -Raw -Encoding utf8
    if ($raw.Trim()) {
      $obj = ConvertFrom-Json $raw
      foreach ($p in $obj.PSObject.Properties) {
        $v = $p.Value
        $rows += ('| `{0}` | `{1}` | {2} | {3} | {4} |' -f $p.Name, $v.sha256, $v.size, $v.updated, $v.note)
      }
    }
  }
  if (-not $rows) { $rows = @('| （暂无） | | | | |') }
  # V2.1：重渲染前把旧表整段归档，保证历史指纹可追溯（不是覆盖，而是另存）
  if (Test-Path -LiteralPath $md) {
    $old = Read-Text $md
    if ($old -match '## 指纹表') {
      $arch = Join-Path $Mem '07_文件版本与SHA256_历史存档.md'
      $block = "`n## 归档 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')（重渲染前旧表）`n`n" + $old + "`n"
      Write-Text $arch $block -Append
    }
  }
  Write-Text $md (($head + $rows + '') -join "`n")
}

function Invoke-Log {
  if (-not $Title) { throw 'log 需要 -Title' }
  $prefix = switch ($Type) { 'change' { 'CHG' } 'bug' { 'BUG' } 'failure' { 'FAIL' } 'decision' { 'D' } 'test' { 'TEST' } 'todo' { 'TODO' } 'fix' { 'FIX' } 'rev' { 'REV' } 'inv' { 'INV' } 'skill' { 'SKILL' } }
  $id = Get-NextId $prefix
  $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
  $shaNow = @()
  foreach ($f in $Files) { if (Test-Path -LiteralPath $f -PathType Leaf) { $shaNow += ('{0}  {1}' -f (Get-Sha $f), $f) } }
  $entry = [ordered]@{
    id = $id; type = $Type; time = $ts; project = $Cfg.project_name; task = $TaskId; title = $Title
    reason = $Reason; files = $Files; sha_before = $Before; sha_actual_now = $shaNow; sha_after = $After
    method = $Method; backup = $BackupPath; rollback = $Rollback; root_cause = $RootCause; test = $Test
    result = $Result; status = $Status; evidence = $Evidence; note = $Note
  }
  if (-not (Test-Path -LiteralPath $RegDir)) { New-Item -ItemType Directory -Path $RegDir -Force | Out-Null }
  [System.IO.File]::AppendAllText($Registry, (($entry | ConvertTo-Json -Depth 5 -Compress) + "`n"), $Utf8)

  $target = switch ($Type) {
    'change' { '03_修改变更记录.md' }
    'bug' { '04_Bug及修复记录.md' }
    'failure' { '05_失败尝试与纠正记录.md' }
    'decision' { '06_技术决策记录.md' }
    'test' { '08_测试验收记录.md' }
    'todo' { '09_待办与后续计划.md' }
    'fix' { '14_成功修复条目索引.md' }
    'inv' { '16_隐式不变量登记.md' }
    'rev' { '20_反汇编与二进制资产登记.md' }
    'skill' { '11_Skill版本与升级记录.md' }
  }
  $h = if ($Type -eq 'fix') { '##' } else { '###' }
  if ($Type -eq 'test') {
    $body = @('', "### $id ｜ $Title", '',
      "- 时间：$ts",
      "- 任务编号：$TaskId",
      "- 测试目的：$Reason",
      "- 测试对象 / 文件：$($Files -join '；')",
      "- 测试方法：$Method",
      "- 测试结果：$Result",
      "- 证据：$Evidence",
      "- 状态：$Status",
      "- 备注：$Note", '') -join "`n"
  } else {
    $body = @('', "$h $id ｜ $Title", '',
      "- 时间：$ts",
      "- 任务编号：$TaskId",
      "- 修改原因 / 背景：$Reason",
      "- 修改文件及位置：$($Files -join '；')",
      "- 修改前状态（SHA256）：$Before",
      "- 修改后状态（SHA256）：$After",
      "- 当前实测 SHA256：$($shaNow -join '；')",
      "- 修改方法：$Method",
      "- 备份位置：$BackupPath",
      "- 回滚方法：$Rollback",
      "- 根因：$RootCause",
      "- 测试方法与结果：$Test / $Result",
      "- 状态：$Status",
      "- 证据：$Evidence",
      "- 备注：$Note", '') -join "`n"
  }
  Write-Text (Join-Path $Mem $target) $body -Append

  # V2.2：fix/inv 额外维护索引表（只插行，不改历史行）
  if ($Type -eq 'fix') {
    Add-RowAfterLastMatch (Join-Path $Mem $target) '^\| FIX-' ('| {0} | {1} | {2} | {3} | | |' -f $id, ($Title -replace '\|', '/'), ($Note -replace '\|', '/'), $Evidence)
  } elseif ($Type -eq 'inv') {
    Add-RowAfterLastMatch (Join-Path $Mem $target) '^\| INV-' ('| {0} | {1} | {2} | |' -f $id, ($Title -replace '\|', '/'), $Evidence)
  }

  $line = ('| {0} | {1} | {2} | {3} | {4} | {5} | `{6}` |' -f $id, (Get-Date -Format 'yyyyMMdd'), $Type, $Title, ($Files -join '<br>'), $Result, $target) + "`n"
  Write-Text (Join-Path $Mem '02_历史工作总账.md') $line -Append
  Write-Text (Get-DailyLog) ("- [$ts] $id ｜ $Title ｜ 结果：$Result ｜ 证据：$Evidence`n") -Append
  # V2.3.2：登记即重整指纹，杜绝“改完必失信”的自检噪音
  $stamped = Update-Stamp $Files
  if (@($stamped).Count -gt 0) {
    Write-Host ("已自动重整指纹 {0} 个：{1}" -f @($stamped).Count, (@($stamped) -join '；')) -ForegroundColor Green
  }
  Write-Host "已记录 $id -> $target / 02 总账 / 每日日志 / _registry\events.jsonl"
}

function Invoke-Check([switch]$Quiet) {
  $fail = 0
  $need = @('00_项目总索引.md', '01_当前项目状态.md', '02_历史工作总账.md', '03_修改变更记录.md',
    '04_Bug及修复记录.md', '05_失败尝试与纠正记录.md', '06_技术决策记录.md',
    '07_文件版本与SHA256.md', '08_测试验收记录.md', '09_待办与后续计划.md')
  foreach ($f in $need) {
    if (-not (Test-Path -LiteralPath (Join-Path $Mem $f))) { Write-Host "缺失台账: $f" -ForegroundColor Red; $fail++ }
  }
  if (-not (Test-Path -LiteralPath $Registry)) { Write-Host '缺失事件流 events.jsonl' -ForegroundColor Red; $fail++ }
  else {
    $n = 0
    foreach ($line in (Get-Content -LiteralPath $Registry -Encoding utf8)) {
      if (-not $line.Trim()) { continue }
      try { $null = $line | ConvertFrom-Json; $n++ } catch { Write-Host "事件流行损坏: $line" -ForegroundColor Red; $fail++ }
    }
    if (-not $Quiet) { Write-Host "事件流可解析条目: $n" }
  }
  if (-not (Test-Path -LiteralPath $DailyDir)) { Write-Host '缺失 每日工作日志 目录' -ForegroundColor Red; $fail++ }
  if (-not (Test-Path -LiteralPath (Join-Path $DailyDir ((Get-Date -Format 'yyyy-MM-dd') + '.md')))) {
    if (-not $Quiet) { Write-Host '提示：今日日志尚未创建（首次写入自动创建）' -ForegroundColor DarkYellow }
  }
  if (Test-Path -LiteralPath $HashesFile) {
    $raw = Get-Content -LiteralPath $HashesFile -Raw -Encoding utf8
    if ($raw.Trim()) {
      $obj = ConvertFrom-Json $raw
      foreach ($p in $obj.PSObject.Properties) {
        $f = $p.Name; $exp = $p.Value.sha256
        if (Test-NoFingerprint $f) { continue }
        if (-not (Test-Path -LiteralPath $f)) { Write-Host "指纹表中文件已消失: $f" -ForegroundColor Red; $fail++; continue }
        $act = Get-Sha $f
        if ($act -ne $exp) { Write-Host "指纹不一致（文件已被改动）: $f`n  台账: $exp`n  实际: $act" -ForegroundColor Red; $fail++ }
        elseif (-not $Quiet) { Write-Host "指纹一致: $f" -ForegroundColor Green }
      }
    }
  }
  if ($fail -eq 0) { Write-Host '完整性检查：PASS' -ForegroundColor Green; return 0 }
  Write-Host "完整性检查：FAIL（$fail 项）" -ForegroundColor Red
  return 1
}

function Invoke-Restore {
  if (-not $Path) { throw 'restore 需要 -Path 指定备份目录（_backups 下的时间戳目录）' }
  $dir = if (Test-Path -LiteralPath $Path[0] -PathType Container) { $Path[0] } else { Join-Path $BackupDir $Path[0] }
  if (-not (Test-Path -LiteralPath $dir)) { throw "备份目录不存在: $dir" }
  $manifest = Join-Path $dir 'manifest.txt'
  if (-not (Test-Path -LiteralPath $manifest)) { throw "缺少清单: $manifest" }
  Write-Host "按清单展示可还原项（不自动覆盖，需人工确认后执行）：$dir" -ForegroundColor Yellow
  Get-Content -LiteralPath $manifest -Encoding utf8 | Where-Object { $_ -and -not $_.StartsWith('#') } | ForEach-Object { Write-Host "  $_" }
  Write-Host '提示：还原本身也是一次变更，必须再登记一条记录并附验证结果。'
}

function Get-Events([datetime]$from, [datetime]$to) {
  $list = @()
  if (Test-Path -LiteralPath $Registry) {
    foreach ($line in (Get-Content -LiteralPath $Registry -Encoding utf8)) {
      if (-not $line.Trim()) { continue }
      try { $o = $line | ConvertFrom-Json } catch { continue }
      try { $t = [datetime]::ParseExact($o.time, 'yyyy-MM-dd HH:mm:ss', $null) } catch { continue }
      if ($t -ge $from -and $t -le $to) { $list += $o }
    }
  }
  return $list
}

function Write-SchedLog([string]$action, [string]$result) {
  $logDir = Join-Path $Mem '_logs'
  if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
  $line = ('{0} | {1} | {2} | {3}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $action, $result, $env:COMPUTERNAME)
  [System.IO.File]::AppendAllText((Join-Path $logDir 'scheduler.log'), $line + "`n", $Utf8)
}

function Invoke-Daily {
  $stamp = Get-Date -Format 'yyyy-MM-dd'
  $target = Join-Path $Mem '12_每日整理记录.md'
  $md = Read-Text $target
  $sectionRx = '(?ms)^## ' + [regex]::Escape($stamp) + '[^\r\n]*\r?\n(.*?)(?=^## |\z)'
  $lastTime = $null
  if ($md -match $sectionRx) {
    $sec = $Matches[1]
    $tm = [regex]::Matches($sec, '- 整理时间：(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})')
    if ($tm.Count -gt 0) { $lastTime = [datetime]::ParseExact($tm[$tm.Count - 1].Groups[1].Value, 'yyyy-MM-dd HH:mm:ss', $null) }
  }
  if ($lastTime) {
    $newEv = @(Get-Events $lastTime (Get-Date))
    if ($newEv.Count -eq 0) {
      Write-Host "今日（$stamp）自 $($lastTime.ToString('HH:mm:ss')) 后无新事件，跳过，避免重复写入。" -ForegroundColor DarkYellow
      Write-SchedLog 'daily' "SKIP 无新事件 $stamp"
      return
    }
    $body = @('', "### $stamp $(Get-Date -Format 'HH:mm:ss') 补充整理", '',
      "- 整理时间：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')（上次：$($lastTime.ToString('yyyy-MM-dd HH:mm:ss'))）",
      "- 新增事件：$($newEv.Count)")
    $g = $newEv | Group-Object type
    $body += ('  - ' + (($g | ForEach-Object { "$($_.Name):$($_.Count)" }) -join '，'))
    $body += ''
    $body += '| 编号 | 类型 | 标题 | 结果 | 状态 |'
    $body += '| --- | --- | --- | --- | --- |'
    foreach ($e in $newEv) { $body += ('| {0} | {1} | {2} | {3} | {4} |' -f $e.id, $e.type, ($e.title -replace '\|', '/'), $e.result, $e.status) }
    $bad = @($newEv | Where-Object { $_.type -eq 'failure' -or $_.status -match '失败|FAIL' })
    $body += ''
    $body += "- 失败/异常条目：$($bad.Count)"
    if ($bad.Count -gt 0) { foreach ($b in $bad) { $body += ("  - {0} {1}（{2}）" -f $b.id, $b.title, $b.result) } }
    $dl = Join-Path $DailyDir ("$stamp.md")
    $body += ''
    $body += ('- 当日日志文件：`{0}`（存在：{1}）' -f $dl, (Test-Path -LiteralPath $dl))
    $body += ''
    Write-Text $target (($body -join "`n") + "`n") -Append
    Write-Host "已追加每日补充整理：$($newEv.Count) 条事件" -ForegroundColor Green
    Write-SchedLog 'daily' "OK 补充 $($newEv.Count)"
    return
  }
  $dayStart = (Get-Date).Date
  $ev = @(Get-Events $dayStart ((Get-Date).Date.AddDays(1).AddSeconds(-1)))
  $body = @('', "## $stamp", '', "- 整理时间：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')", "- 事件总数：$($ev.Count)")
  if ($ev.Count -gt 0) {
    $g = $ev | Group-Object type
    $body += ('  - ' + (($g | ForEach-Object { "$($_.Name):$($_.Count)" }) -join '，'))
    $body += ''
    $body += '| 编号 | 类型 | 标题 | 结果 | 状态 |'
    $body += '| --- | --- | --- | --- | --- |'
    foreach ($e in $ev) { $body += ('| {0} | {1} | {2} | {3} | {4} |' -f $e.id, $e.type, ($e.title -replace '\|', '/'), $e.result, $e.status) }
    $bad = @($ev | Where-Object { $_.type -eq 'failure' -or $_.status -match '失败|FAIL' })
    $body += ''
    $body += "- 失败/异常条目：$($bad.Count)"
    if ($bad.Count -gt 0) { foreach ($b in $bad) { $body += ("  - {0} {1}（{2}）" -f $b.id, $b.title, $b.result) } }
  } else {
    $body += ''
    $body += '- 今日无落盘事件（脚本不会编造工作内容）。'
  }
  $dl = Join-Path $DailyDir ("$stamp.md")
  $body += ''
  $body += ('- 当日日志文件：`{0}`（存在：{1}）' -f $dl, (Test-Path -LiteralPath $dl))
  $body += ''
  Write-Text $target (($body -join "`n") + "`n") -Append
  Write-Host "已写入每日整理：$target（事件 $($ev.Count) 条）" -ForegroundColor Green
  Write-SchedLog 'daily' "OK 事件 $($ev.Count)"
}

function Invoke-Weekly {
  $now = Get-Date
  $weekStart = $now.Date.AddDays(-1 * ([int]$now.DayOfWeek + 6) % 7)
  $target = Join-Path $Mem '13_每周复盘记录.md'
  $md = Read-Text $target
  $sectionRx = '(?ms)^## ' + [regex]::Escape($weekStart.ToString('yyyy-MM-dd')) + '.*?\r?\n(.*?)(?=^## |\z)'
  $lastTime = $null
  if ($md -match $sectionRx) {
    $sec = $Matches[1]
    $tm = [regex]::Matches($sec, '- 生成时间：(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})')
    if ($tm.Count -gt 0) { $lastTime = [datetime]::ParseExact($tm[$tm.Count - 1].Groups[1].Value, 'yyyy-MM-dd HH:mm:ss', $null) }
  }
  if ($lastTime) {
    $newEv = @(Get-Events $lastTime $now)
    if ($newEv.Count -eq 0) {
      Write-Host "本周（$($weekStart.ToString('yyyy-MM-dd')) 起）自 $($lastTime.ToString('MM-dd HH:mm')) 后无新事件，跳过。" -ForegroundColor DarkYellow
      Write-SchedLog 'weekly' 'SKIP 无新事件'
      return
    }
    $body = @('', "### 补充 $(Get-Date -Format 'yyyy-MM-dd HH:mm')（新增 $($newEv.Count) 条）", '',
      "- 补充生成时间：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')（原生成：$($lastTime.ToString('yyyy-MM-dd HH:mm:ss'))）",
      "- 新增事件：$($newEv.Count)")
    $g = $newEv | Group-Object type
    foreach ($x in $g) { $body += ('  - {0}：{1} 条' -f $x.Name, $x.Count) }
    $body += ''
    $body += '| 编号 | 类型 | 标题 | 结果 |'
    $body += '| --- | --- | --- | --- |'
    foreach ($e in $newEv) { $body += ('| {0} | {1} | {2} | {3} |' -f $e.id, $e.type, ($e.title -replace '\|', '/'), ($e.result -replace '\|', '/')) }
    $body += ''
    $body += '> 本节由 `mem.ps1 weekly` 在发现本周已有复盘后自动补充，不覆盖原复盘。'
    $body += ''
    Write-Text $target (($body -join "`n") + "`n") -Append
    Write-Host "已追加周复盘补充：$($newEv.Count) 条事件" -ForegroundColor Green
    Write-SchedLog 'weekly' "OK 补充 $($newEv.Count)"
    return
  }
  $ev = @(Get-Events $weekStart $now)
  $body = @('', "## $($weekStart.ToString('yyyy-MM-dd')) ~ $($now.ToString('yyyy-MM-dd')) 周复盘", '',
    "- 生成时间：$($now.ToString('yyyy-MM-dd HH:mm:ss'))",
    "- 本周事件：$($ev.Count) 条")
  $g = $ev | Group-Object type
  foreach ($x in $g) { $body += ('  - {0}：{1} 条' -f $x.Name, $x.Count) }
  $chg = @($ev | Where-Object { $_.type -eq 'change' })
  $fail = @($ev | Where-Object { $_.type -eq 'failure' })
  $todo = @($ev | Where-Object { $_.type -eq 'todo' })
  $body += ''
  $body += '### 本周改动'
  if ($chg.Count) { foreach ($c in $chg) { $body += ('- {0} {1}（结果：{2}）' -f $c.id, $c.title, $c.result) } } else { $body += '- （无）' }
  $body += ''
  $body += '### 失败与纠正'
  if ($fail.Count) { foreach ($f in $fail) { $body += ('- {0} {1}（{2}）' -f $f.id, $f.title, $f.result) } } else { $body += '- （无）' }
  $body += ''
  $body += '### 待办变化'
  if ($todo.Count) { foreach ($t in $todo) { $body += ('- {0} {1}（{2}）' -f $t.id, $t.title, $t.status) } } else { $body += '- （无新增）' }
  $body += ''
  $body += '### 需人工判断的复盘点（脚本不自动下结论）'
  $body += '- [ ] 本周结论是否有已被实际推翻的？→ 在 `05_失败尝试与纠正记录.md` 标"已纠正"'
  $body += '- [ ] 已完成的待办是否还挂在 `09_待办与后续计划.md`？'
  $body += '- [ ] 是否有补丁被新版本替代？→ `11_Skill版本与升级记录.md` / `03_修改变更记录.md` 标"已被替代"'
  $body += '- [ ] 下周最值得做的一件事是什么？（写入 `09`）'
  $body += ''
  Write-Text $target (($body -join "`n") + "`n") -Append
  Write-Host "已写入周复盘：$target" -ForegroundColor Green
  Write-SchedLog 'weekly' "OK 事件 $($ev.Count)"
}

function Invoke-Snapshot {
  $dir = Join-Path $Mem '备份'
  if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $zip = Join-Path $dir ('mem_snapshot_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.zip')
  $files = Get-ChildItem -LiteralPath $Mem -File -Filter '*.md' | Where-Object { $_.Name -match '^\d\d_' }
  if (-not $files) { throw '没有可快照的台账文件' }
  Compress-Archive -LiteralPath $files.FullName -DestinationPath $zip -CompressionLevel Optimal -Force
  Write-Host "记忆快照完成: $zip ($([math]::Round((Get-Item $zip).Length/1KB,1)) KB, $($files.Count) 个台账)" -ForegroundColor Green
  Write-SchedLog 'snapshot' "OK $zip"
}

function Invoke-SkillBackup {
  if (-not $Version) { $Version = 'unknown' }
  $root = Split-Path -Parent $PSScriptRoot
  $dir = Join-Path $Mem ('Skill历史版本\v' + $Version + '_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
  New-Item -ItemType Directory -Path $dir -Force | Out-Null
  Copy-Item -LiteralPath $root -Destination (Join-Path $dir 'g22-permanent-memory') -Recurse -Force
  $manifest = @("# Skill 备份 v$Version", "# 时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')", "# 原因: $Note", '')
  foreach ($f in (Get-ChildItem -LiteralPath (Join-Path $dir 'g22-permanent-memory') -Recurse -File)) {
    $manifest += ('{0}  {1}' -f (Get-Sha $f.FullName), $f.FullName.Substring($dir.Length).TrimStart('\'))
  }
  Write-Text (Join-Path $dir 'manifest.txt') (($manifest -join "`n") + "`n")
  Write-Host "Skill 备份完成: $dir" -ForegroundColor Green
}

function Invoke-Handoff {
  $f = Join-Path $Mem '19_交接摘要.md'
  if (-not (Test-Path -LiteralPath $f)) { throw "缺少交接摘要文件: $f（请先用 技术知识库\_模板\模板_交接摘要.md 建立）" }
  if (-not $Title) { throw 'handoff 需要 -Title（本轮一句话）' }
  $ts = Get-Date -Format 'yyyy-MM-dd HH:mm'

  $state = @()
  $p01 = Join-Path $Mem '01_当前项目状态.md'
  if (Test-Path -LiteralPath $p01) {
    $state = @(Get-Content -LiteralPath $p01 -Encoding utf8 -TotalCount 40 | Where-Object { $_.Trim() -and $_.Trim() -ne '---' -and $_ -notmatch '^#{1,3}\s' -and $_ -notmatch '^\s*>' -and $_ -notmatch '^\s*\*\*' } | Select-Object -First 5)
  }

  $recent = @()
  if (Test-Path -LiteralPath $Registry) {
    $all = @(Get-Content -LiteralPath $Registry -Encoding utf8 | Where-Object { $_.Trim() } | ForEach-Object { try { $_ | ConvertFrom-Json } catch { } })
    $recent = @($all | Select-Object -Last 5)
    $todoEv = @($all | Where-Object { $_.type -eq 'todo' } | Select-Object -Last 3)
  } else { $todoEv = @() }

  $sec = New-Object System.Collections.Generic.List[string]
  $sec.Add('')
  $sec.Add("## $ts ｜ $Title")
  $sec.Add('')
  $sec.Add('### 1. 当前项目状态与实际环境')
  $sec.Add("- 项目：$($Cfg.project_name)；根：$($Cfg.project_root)；服务端：$($Cfg.server_root)")
  $sec.Add("- 记忆目录：$Mem；Skill 版本：$($Cfg.skill_version)")
  foreach ($s in $state) { $sec.Add("- 状态摘录：$($s.Trim() -replace '^[-*]\s+', '')") }
  $sec.Add('')
  $sec.Add('### 2. 本次目标与实际结果')
  $sec.Add("- 目标 / 原因：$Reason")
  $sec.Add("- 结果：$Result")
  $sec.Add("- 状态：$Status；证据：$Evidence")
  $sec.Add('')
  $sec.Add('### 3. 关键文件路径、版本、哈希')
  $sec.Add("- 涉及文件：$($Files -join '；')")
  $sec.Add("- 备份：$BackupPath；回滚：$Rollback")
  $sec.Add('')
  $sec.Add('### 4. 待验证与风险')
  $sec.Add("- $Note")
  $sec.Add('')
  $sec.Add('### 5. 最近 5 条落盘事件')
  if ($recent.Count) { foreach ($e in $recent) { $sec.Add(('- {0} ｜ {1} ｜ {2}' -f $e.id, $e.title, $e.result)) } } else { $sec.Add('- （无）') }
  $sec.Add('')
  $sec.Add('### 6. 下一项工作（取最近 TODO）')
  if ($todoEv.Count) { foreach ($t in $todoEv) { $sec.Add(('- {0} ｜ {1} ｜ {2}' -f $t.id, $t.title, $t.status)) } } else { $sec.Add('- 见 09_待办与后续计划.md') }
  $sec.Add('')
  $sec.Add('### 7. 对应知识库文件')
  $sec.Add('`00`/`01`/`09`/`11`；`17_技术知识地图.md`、`18_研究方向库.md`、`20_反汇编与二进制资产登记.md`、`21_知识状态与纠错登记.md`')
  $sec.Add('')
  $sec.Add('---')
  $sec.Add('')

  # V2.3.4 修复：旧实现插入到“第一个 --- 之后”，若首个历史节上方没有分隔线，
  # 新节会被排到那个旧节下面，导致“最新的在最上面”失效（2026-12-22 实测：
  # 顶部永久是 2026-12-18 22:32 那节）。改为插到头部说明块之后、第一条二级标题之前。
  $text = Read-Text $f
  $m1 = [regex]::Match($text, '(?m)^##\s')
  if ($m1.Success) {
    $insertAt = $m1.Index
    $new = $text.Substring(0, $insertAt) + ($sec -join "`n") + "`n" + $text.Substring($insertAt)
  } else {
    $new = $text + ($sec -join "`n")
  }
  Write-Text $f $new
  Write-Host "已更新交接摘要（最新在最上面）: $f" -ForegroundColor Green
  Write-SchedLog 'handoff' "OK $Title"
}

function Get-HeadingList([string]$path, [string]$pattern) {
  $md = Read-Text $path
  if (-not $md) { return @() }
  return @([regex]::Matches($md, $pattern) | ForEach-Object { $_.Groups[1].Value })
}

# V2.3.4：接手基线卡。一条命令给出“当前基线 / 上次做到哪 / 哪些方案已否决 /
# 还没完成什么 / 版本封条是否被绕过”，避免新会话去翻 3.5MB 交接摘要猜现状。
function Invoke-Baseline {
  $root = Split-Path -Parent $PSScriptRoot
  Write-Host '======== G22 接手基线卡（新会话第一条命令） ========' -ForegroundColor Cyan
  Write-Host "项目        : $($Cfg.project_name)   根: $($Cfg.project_root)"
  Write-Host "唯一服务端  : $($Cfg.server_root)"
  Write-Host "客户端      : $($Cfg.client_root)"
  Write-Host "记忆目录    : $Mem"
  Write-Host "技能版本    : $($Cfg.skill_version)（SKILL/config/脚本/AGENTS/迁移包 由 skillseal 封条校验）"
  Write-Host "保护账号    : 1111 / 123123 永不用于实验"
  Write-Host '权限边界    : A0/A1 只读与低风险自主；A2 逐项授权；A3 一律 BLOCKED；启停正式服务由用户手动（未授权＝未批准）'
  Write-Host ''
  Write-Host '---- 服务器 / 客户端分离（架构铁律，SKILL §46.9） ----' -ForegroundColor Yellow
  $arch = $Cfg.architecture
  if ($arch) {
    Write-Host "正式服务器 : $([string]$arch.server_host)"
    Write-Host '  只负责   : 服务端进程 / 数据库及配套 / 服务端日志监控备份 / 服务端资源部署'
    Write-Host '  不负责   : 跑游戏客户端 / 客户端画面与操作测试 / 当实机测试电脑 / 搭测试服-隔离服'
    Write-Host "  无 GPU   : $(if ($arch.server_no_gpu) { '是（无独立显卡、无 GPU 加速；GPU/图形/客户端实机任务不得排到服务器）' } else { '未登记' })"
    Write-Host "客户端测试 : $([string]$arch.client_test_machine)"
    Write-Host "  推送方式 : $([string]$arch.client_test_delivery)"
    Write-Host "  资源母本 : $([string]$Cfg.client_root)（仅打包/校验，不在本机跑客户端）"
    Write-Host "  硬证据   : $([string]$arch.server_gpu_evidence)"
  } else {
    Write-Host 'config.architecture 缺失：服务器/客户端分离规则未登记，先补 config.json（SKILL §46.9）' -ForegroundColor Red
  }
  Write-Host ''
  Write-Host '---- 空间生命周期（V2.3.8 §53：五分类 · 任务结束记增量 · 不为凑容量删冗余） ----' -ForegroundColor Yellow
  $sl = $Cfg.space_lifecycle
  if ($sl) {
    Write-Host "  五分类   : $(@($sl.file_classes) -join ' / ')"
    Write-Host "  执行层   : $([string]$sl.maint_script)（默认 DryRun，-Apply 才删）"
    Write-Host "  计划任务 : $([string]$sl.maint_task) ｜ $([string]$sl.maint_task_schedule)"
  } else {
    Write-Host '  config.space_lifecycle 缺失：先补 config.json（SKILL §53）' -ForegroundColor Red
  }
  Write-Host ''
  Write-Host '读取顺序（唯一口径，SKILL §0.0 六步）: baseline → AGENTS §1–§9 → brief → 19 第一条 → 04/14 检索 → 09 未完成项'
  Write-Host ''
  Write-Host '---- 版本封条 ----' -ForegroundColor Yellow
  $sealRc = Test-Seal
  Write-Host ''
  Write-Host '---- 最近 5 条交接（19，按时间倒序） ----' -ForegroundColor Yellow
  $hs = Get-HeadingList (Join-Path $Mem '19_交接摘要.md') '(?m)^##\s+(\d{4}-\d{2}-\d{2} \d{2}:\d{2}[^\r\n]*)'
  if ($hs.Count) { $hs | Sort-Object -Descending | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" } } else { Write-Host '  （无）' }
  Write-Host ''
  Write-Host '---- 已否决 / 挂起 / 暂缓方案（06 决策·最近 6 条摘录；完整否决须查 06 全表 + 05 实机否定项） ----' -ForegroundColor Yellow
  $ds = Get-HeadingList (Join-Path $Mem '06_技术决策记录.md') '(?m)^###\s+((D|DEC)-\d{8}-\d{3}[^\r\n]*)' |
    Where-Object { $_ -match '否决|挂起|暂缓|不采用|不做|放弃|停用|已推翻' } | Select-Object -Last 6
  if ($ds) { $ds | ForEach-Object { Write-Host "  $_" } } else { Write-Host '  （无命中，需查 05_失败尝试与纠正记录.md）' }
  Write-Host ''
  Write-Host '---- 禁止重提清单（用户红线·固定五条，不随 06 摘录漂移） ----' -ForegroundColor Yellow
  $fr = @($Cfg.forbidden_retry.items)
  if ($fr.Count -ge 1) {
    $n = 0
    foreach ($x in $fr) { $n++; Write-Host ('  [{0}] {1} ｜ {2} ｜ 依据: {3}' -f $n, [string]$x.id, [string]$x.title, [string]$x.source) }
    Write-Host '  判定: 上述任一项被再次提出＝违规；与红线冲突的新方案须先问用户，不得自行放宽。已否决事项一律查 06 全表 + 05 实机否定项，不得只看摘录。' -ForegroundColor DarkYellow
  } else {
    Write-Host '  config.forbidden_retry 缺失：禁止重提清单未登记，先补 config.json（G22-SKILL-006 F1）' -ForegroundColor Red
  }
  Write-Host ''
  Write-Host '---- 最近 5 条变更（03） ----' -ForegroundColor Yellow
  $cs = Get-HeadingList (Join-Path $Mem '03_修改变更记录.md') '(?m)^###\s+(CHG-\d{8}-\d{3}[^\r\n]*)' | Select-Object -Last 5
  if ($cs) { $cs | ForEach-Object { Write-Host "  $_" } } else { Write-Host '  （无）' }
  Write-Host ''
  Write-Host '---- 最近 3 条失败教训（05） ----' -ForegroundColor Yellow
  $fs = Get-HeadingList (Join-Path $Mem '05_失败尝试与纠正记录.md') '(?m)^###\s+((FAIL|FIX)-\d{8}-\d{3}[^\r\n]*)' | Select-Object -Last 3
  if ($fs) { $fs | ForEach-Object { Write-Host "  $_" } } else { Write-Host '  （无）' }
  Write-Host ''
  Write-Host '---- 未完成待办（事件流 todo 尾部 6 条） ----' -ForegroundColor Yellow
  if (Test-Path -LiteralPath $Registry) {
    $todos = @(Get-Content -LiteralPath $Registry -Encoding utf8 | Where-Object { $_.Trim() } | ForEach-Object { try { $_ | ConvertFrom-Json } catch { } } |
        Where-Object { $_.type -eq 'todo' } | Select-Object -Last 6)
    if ($todos.Count) { $todos | ForEach-Object { Write-Host ('  {0} ｜ {1} ｜ {2}' -f $_.id, $_.title, $_.status) } } else { Write-Host '  （无）' }
  } else { Write-Host '  （事件流缺失）' -ForegroundColor Red }
  Write-Host ''
  Write-Host '---- 快速完整性 ----' -ForegroundColor Yellow
  Invoke-Check -Quiet | Out-Null
}

# V2.3.4：版本封条。SKILL/config/脚本/AGENTS/迁移包 一旦改动而没走升级五步，
# 下一轮 selfcheck 直接 FAIL，堵住“偷偷改文件、11 不记版本”的漏洞（实测 12-17 发生过）。
function Get-SealPath { Join-Path $RegDir 'skill_seal.json' }

function Get-SealTargets {
  $root = Split-Path -Parent $PSScriptRoot
  $list = @(
    (Join-Path $root 'SKILL.md'),
    (Join-Path $root 'config.json'),
    (Join-Path $root 'scripts\mem.ps1'),
    [string]$Cfg.rules_file
  )
  if ($Cfg.migration_package) { $list += [string]$Cfg.migration_package }
  return $list | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
}

function Invoke-SkillSeal {
  $targets = Get-SealTargets
  $files = @()
  foreach ($p in $targets) { $files += [ordered]@{ path = $p; sha256 = (Get-Sha $p); size = (Get-Item -LiteralPath $p).Length } }
  $seal = [ordered]@{ version = [string]$Cfg.skill_version; sealed_at = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); machine = $env:COMPUTERNAME; files = $files }
  Write-Text (Get-SealPath) ($seal | ConvertTo-Json -Depth 5)
  Write-Host "已封版 v$($Cfg.skill_version)：$($files.Count) 个文件" -ForegroundColor Green
  $files | ForEach-Object { Write-Host ('  {0}  {1}' -f $_.sha256.Substring(0, 16), $_.path) }
  Write-SchedLog 'skillseal' "OK v$($Cfg.skill_version) $($files.Count) files"
  # G22-SKILL-009：封条写入成功后自动生成该版本完整 TXT 迁移包（不覆盖历史；失败即抛错，不宣布成功）
  $pack = New-FullMigrationPack -Auto
  Write-Host "已生成完整迁移包: $pack" -ForegroundColor Green
  Write-SchedLog 'skillseal-fullpack' ("OK " + [System.IO.Path]::GetFileName($pack))
}

function Test-Seal {
  $sp = Get-SealPath
  if (-not (Test-Path -LiteralPath $sp)) {
    Write-Host '封条缺失（先跑 mem.ps1 skillseal 建立基线）' -ForegroundColor Red
    return 1
  }
  $seal = Get-Content -LiteralPath $sp -Raw -Encoding utf8 | ConvertFrom-Json
  $bad = 0
  Write-Host "封条版本 : v$($seal.version)  封版时间: $($seal.sealed_at)"
  if ([string]$seal.version -ne [string]$Cfg.skill_version) {
    Write-Host "封条版本与 config 不一致：$($seal.version) / $($Cfg.skill_version)（先补记 11 再重封）" -ForegroundColor Red; $bad++
  }
  foreach ($f in $seal.files) {
    if (-not (Test-Path -LiteralPath $f.path)) { Write-Host "封条文件已消失: $($f.path)" -ForegroundColor Red; $bad++; continue }
    $now = Get-Sha $f.path
    if ($now -eq $f.sha256) { Write-Host "封条一致: $(Split-Path -Leaf $f.path)" -ForegroundColor Green }
    else {
      Write-Host ("封条漂移: {0}（封 {1} / 现 {2}）—— 改过却没走升级五步" -f $f.path, $f.sha256.Substring(0, 16), $now.Substring(0, 16)) -ForegroundColor Red
      $bad++
    }
  }
  return $bad
}

# ===== G22-SKILL-009（v2.3.5）：完整 TXT 迁移包 =====
# 目的：换任何 AI 只需这一份 .txt 即可逐字节恢复全部必要文件；不覆盖历史版本；生成后立即自校验。
function Get-PackMarkers {
  @{ Begin = ('@G22PACK FILE ' + 'BEGIN|'); Payload = '@G22PACK PAYLOAD'; End = ('@G22PACK FILE ' + 'END|') }
}

function Get-FullPackSpec {
  $root = Split-Path -Parent $PSScriptRoot
  $items = @(
    [ordered]@{ rel = 'skills/g22-permanent-memory/SKILL.md'; path = (Join-Path $root 'SKILL.md'); role = 'Skill 主指令：AI 直接加载的规则正文' },
    [ordered]@{ rel = 'skills/g22-permanent-memory/config.json'; path = (Join-Path $root 'config.json'); role = '运行配置：目录/版本/架构/自动化开关（路径字段须在新机器修改）' },
    [ordered]@{ rel = 'skills/g22-permanent-memory/scripts/mem.ps1'; path = (Join-Path $root 'scripts\mem.ps1'); role = '记忆管理脚本：baseline/brief/log/check/selfcheck/skillseal/fullpack' },
    [ordered]@{ rel = 'skills/g22-permanent-memory/scripts/Restore-G22FullPack.ps1'; path = (Join-Path $root 'scripts\Restore-G22FullPack.ps1'); role = '迁移包解包/校验/恢复工具（独立运行）' },
    [ordered]@{ rel = 'AGENTS.md'; path = [string]$Cfg.rules_file; role = '项目级规则 AGENTS：与 SKILL 互补的硬约束' }
  )
  $ok = @()
  foreach ($it in $items) { if ($it.path -and (Test-Path -LiteralPath $it.path)) { $ok += $it } }
  return $ok
}

function Get-PackFileInfo([string]$path) {
  $b = [System.IO.File]::ReadAllBytes($path)
  $t = [System.Text.Encoding]::UTF8.GetString($b)
  $bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
  $crlf = ([regex]::Matches($t, "`r`n")).Count
  $lf = ([regex]::Matches($t, "(?<!`r)`n")).Count
  $nl = if ($crlf -gt 0 -and $lf -gt 0) { 'mixed' } elseif ($crlf -gt 0) { 'crlf' } else { 'lf' }
  $enc = if ($bom) { 'utf8-bom' } else { 'utf8-nobom' }
  [ordered]@{ bytes = $b.Length; sha = (Get-Sha $path); enc = $enc; nl = $nl }
}

function Test-FullMigrationPack([string]$packPath) {
  $mk = Get-PackMarkers
  $bytes = [System.IO.File]::ReadAllBytes($packPath)
  $s = [System.Text.Encoding]::GetEncoding(28591).GetString($bytes)
  $hasher = [System.Security.Cryptography.SHA256]::Create()
  $spec = Get-FullPackSpec
  $seen = @{}
  $cursor = 0; $n = 0
  while ($true) {
    $i = $s.IndexOf($mk.Begin, $cursor, [System.StringComparison]::Ordinal)
    if ($i -lt 0) { break }
    $le = $s.IndexOf("`n", $i)
    if ($le -lt 0) { throw '包不完整：BEGIN 行未结束' }
    $f = $s.Substring($i + $mk.Begin.Length, $le - $i - $mk.Begin.Length).Split('|')
    if ($f.Count -ne 5) { throw ("BEGIN 行损坏: " + ($f -join '|')) }
    $rel = $f[0]; $sha = $f[1]; $size = 0
    if (-not [int]::TryParse($f[2], [ref]$size)) { throw "字节数字段非法: $rel" }
    $pl = $le + 1; $want = $mk.Payload + "`n"
    if ($pl + $want.Length -gt $s.Length -or [string]::CompareOrdinal($s, $pl, $want, 0, $want.Length) -ne 0) { throw "缺少 PAYLOAD 行: $rel" }
    $start = $pl + $want.Length
    $endMark = "`n" + $mk.End + $rel + "|" + $sha + "`n"
    $e = $s.IndexOf($endMark, $start, [System.StringComparison]::Ordinal)
    if ($e -lt 0) { throw "缺 END 标记（截断或正文被改）: $rel" }
    $len = $e - $start
    if ($len -ne $size) { throw ("长度不符: $rel 声明 $size 实际 $len") }
    $pb = New-Object byte[] $len
    [Array]::Copy($bytes, $start, $pb, 0, $len)
    $h = [System.BitConverter]::ToString($hasher.ComputeHash($pb)).Replace('-', '').ToLower()
    if ($h -ne $sha.ToLower()) { throw "SHA256 不符: $rel" }
    if ($rel -like '*.json') { try { [void]([System.Text.Encoding]::UTF8.GetString($pb) | ConvertFrom-Json) } catch { throw "JSON 解析失败: $rel" } }
    if ($rel -like '*.ps1') {
      $tk = $null; $er = $null
      [void][System.Management.Automation.Language.Parser]::ParseInput([System.Text.Encoding]::UTF8.GetString($pb), [ref]$tk, [ref]$er)
      if ($er -and $er.Count -gt 0) { throw ("PowerShell 语法错误: " + $rel + " :: " + $er[0].Message) }
    }
    $seen[$rel] = $true; $n++
    $cursor = $e + $endMark.Length
  }
  if ($n -eq 0) { throw '包内没有文件块' }
  foreach ($it in $spec) { if (-not $seen.ContainsKey($it.rel)) { throw "包内缺文件: $($it.rel)" } }
  if ($n -ne $spec.Count) { throw "文件块数量不符: 包 $n / 应有 $($spec.Count)" }
  return $n
}

function New-FullMigrationPack {
  param([switch]$Auto)
  $mk = Get-PackMarkers
  $spec = Get-FullPackSpec
  if ($spec.Count -lt 5) { throw "迁移包素材不足：找到 $($spec.Count)/5 个文件" }
  $ver = [string]$Cfg.skill_version
  $outDir = Join-Path $Mem '技术知识库'
  if (-not (Test-Path -LiteralPath $outDir)) { [void](New-Item -ItemType Directory -Path $outDir -Force) }
  $base = "G22-Permanent-Memory-v$ver-Full"
  $path = Join-Path $outDir ($base + '.txt')
  if (Test-Path -LiteralPath $path) {
    for ($k = 2; $k -lt 100; $k++) {
      $c = Join-Path $outDir ($base + "-r$k.txt")
      if (-not (Test-Path -LiteralPath $c)) { $path = $c; break }
    }
  }
  if (Test-Path -LiteralPath $path) { throw '无法分配不冲突的迁移包文件名（历史包不会被覆盖）' }

  $rows = @(); $total = 0
  foreach ($it in $spec) { $i2 = Get-PackFileInfo $it.path; $rows += [pscustomobject]@{ rel = $it.rel; path = $it.path; role = $it.role; b = $i2.bytes; sha = $i2.sha; enc = $i2.enc; nl = $i2.nl }; $total += $i2.bytes }

  $tbl = New-Object System.Text.StringBuilder
  foreach ($r in $rows) { [void]$tbl.Append(("- {0}`n    原参照路径: {1}`n    用途: {2}`n    大小: {3} B ｜ 编码: {4} ｜ 换行: {5}`n    SHA256: {6}`n" -f $r.rel, $r.path, $r.role, $r.b, $r.enc, $r.nl, $r.sha)) }

  $header = @'
============================================================
G22 永久记忆与自主维护体系 · 完整 TXT 迁移包（自包含，可独立迁移）
版本: {{VER}}
生成时间: {{GEN}}
生成方式: mem.ps1 -Action skillseal 封条成功后自动生成（G22-SKILL-009）；也可手工 mem.ps1 -Action fullpack
============================================================

【这是什么】
这不是说明书，是"带载荷的迁移包"。全部必要文件的原始字节都以文本块内嵌在本文件里，
因此换任何 AI、任何电脑，只要拿到这一个 .txt，就能逐字节恢复出与生成时完全一致的 Skill，
不需要旧电脑、旧目录、其他附件或压缩包。

【三十秒上手（给没有历史上下文的新 AI）】
1) 读完本段，然后按顺序找到以 @G22PACK FILE BEGIN 开头的文件块（其后紧跟一个竖线）。
2) 每个文件块由三行控制标记夹住正文，形状如下：
     @G22PACK FILE BEGIN |<相对路径>|<SHA256>|<字节数>|<编码>|<换行>
     @G22PACK PAYLOAD
     ……该文件的原始字节……
     @G22PACK FILE END |<相对路径>|<SHA256>
   BEGIN 行之后到 END 行之前的字节即为原文；恢复时把这段字节原样写出，
   不要再改换行或编码，否则 SHA256 会对不上（校验工具会直接报错）。
3) 恢复目标布局（<SKILL_ROOT> = AI 工具的技能目录，<PROJECT_ROOT> = 项目根目录）：
     <SKILL_ROOT>\g22-permanent-memory\SKILL.md
     <SKILL_ROOT>\g22-permanent-memory\config.json
     <SKILL_ROOT>\g22-permanent-memory\scripts\mem.ps1
     <SKILL_ROOT>\g22-permanent-memory\scripts\Restore-G22FullPack.ps1
     <PROJECT_ROOT>\AGENTS.md
   即包内 skills/g22-permanent-memory/... 对应 <SKILL_ROOT>/g22-permanent-memory/...；AGENTS.md 放项目根。
4) 推荐用包内自带工具恢复并校验（只做文件操作，不启动任何服务、不连游戏环境）：
     pwsh -File <SKILL_ROOT>\g22-permanent-memory\scripts\Restore-G22FullPack.ps1 -Pack <本文件> -VerifyOnly
     pwsh -File <SKILL_ROOT>\g22-permanent-memory\scripts\Restore-G22FullPack.ps1 -Pack <本文件> -Out <目标根>
   期望输出 VERIFY PASS / RESTORE PASS，且 5 个文件哈希与下表一致。
   缺标记、截断、长度不符、SHA256 不符、JSON 解析失败、脚本语法错误都会显式报错并以非 0 退出，不会假装成功。
5) 恢复后初始化：mem.ps1 -Action init → mem.ps1 -Action baseline → mem.ps1 -Action check → mem.ps1 -Action selfcheck
   全部通过后再 mem.ps1 -Action skillseal 重建本机封条（封条含机器名与时间，跨机器必须重建）。

【必须先改的地方（仅当前机器适用，不属于通用迁移内容）】
- config.json 的 project_root / memory_root / skill_root / legacy_skill_roots / server_root / client_root
  是生成时那台机器的绝对路径，恢复后必须改成新机器的实际路径，否则 baseline/check 会指错目录。
- SKILL.md 与 AGENTS.md 正文中的 D:\G22_CENTER 等路径仅作参照示例，按新环境替换路径前缀。
  规则条目本身不可删减、不可"精简"，只允许替换路径前缀。
- 封条（_registry\skill_seal.json）不随包分发：跨机器必须在恢复后重跑 skillseal 生成。

【包内文件清单】
{{TABLE}}
【载荷合计】{{N}} 个文件，{{TOTAL}} 字节

【版本与历史】
- 本包版本：{{VER}}。
- 历史迁移包一律保留、不覆盖：早期 V2.2 说明型包（只描述制度、不含文件载荷）留在原处，不再作为迁移依据。
- 自动化：每次正式版本变更并在 skillseal 封条成功后，mem.ps1 自动生成该版本完整 TXT；
  同名已存在时追加 -r2/-r3 后缀；生成后立即自校验，失败即抛错退出，不宣布迁移包更新成功。
============================================================
以下为文件正文，每个块可独立复制
============================================================

'@
  $header = $header.Replace('{{VER}}', $ver).Replace('{{GEN}}', (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')).Replace('{{TABLE}}', $tbl.ToString().TrimEnd()).Replace('{{N}}', [string]$rows.Count).Replace('{{TOTAL}}', [string]$total)

  $trailer = @'
============================================================
迁移包结束 · 人工核对表（与开头一致）
============================================================
{{TABLE}}
【自校验】把本文件交给 Restore-G22FullPack.ps1 -VerifyOnly，应对 {{N}} 个块输出 VERIFY PASS。
【载荷合计】{{TOTAL}} 字节
【说明】本文件自身的 SHA256 无法自指，故不在此登记；以各文件块声明的 SHA256 为唯一依据。
============================================================
'@
  $trailer = $trailer.Replace('{{TABLE}}', $tbl.ToString().TrimEnd()).Replace('{{N}}', [string]$rows.Count).Replace('{{TOTAL}}', [string]$total)

  $fs = [System.IO.File]::Create($path)
  try {
    $write = { param($txt) $bb = $Utf8.GetBytes($txt); $fs.Write($bb, 0, $bb.Length) }
    & $write $header
    foreach ($r in $rows) {
      & $write ($mk.Begin + $r.rel + '|' + $r.sha + '|' + $r.b + '|' + $r.enc + '|' + $r.nl + "`n")
      & $write ($mk.Payload + "`n")
      $pb = [System.IO.File]::ReadAllBytes($r.path)
      $fs.Write($pb, 0, $pb.Length)
      & $write ("`n" + $mk.End + $r.rel + '|' + $r.sha + "`n")
    }
    & $write $trailer
    $fs.Flush()
  } finally { $fs.Close() }

  try { [void](Test-FullMigrationPack $path) }
  catch {
    $msg = $_.Exception.Message
    Remove-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
    throw ("迁移包自校验失败，已删除半成品（" + [System.IO.Path]::GetFileName($path) + "）：" + $msg)
  }
  return $path
}

function Invoke-FullPack {
  $p = New-FullMigrationPack
  Write-Host ("完整迁移包: {0}" -f $p) -ForegroundColor Green
  Write-Host ("大小: {0} B" -f (Get-Item -LiteralPath $p).Length)
  Write-SchedLog 'fullpack' ("OK " + [System.IO.Path]::GetFileName($p))
  return 0
}

function Invoke-SelfCheck {
  $fail = 0
  Write-Host '---- 台账与目录 ----' -ForegroundColor Yellow
  foreach ($f in @('10_通用技术经验.md', '11_Skill版本与升级记录.md', '12_每日整理记录.md', '13_每周复盘记录.md',
      '14_成功修复条目索引.md', '15_回归测试登记.md', '16_隐式不变量登记.md',
      '17_技术知识地图.md', '18_研究方向库.md', '19_交接摘要.md', '20_反汇编与二进制资产登记.md', '21_知识状态与纠错登记.md')) {
    if (Test-Path -LiteralPath (Join-Path $Mem $f)) { Write-Host "存在: $f" -ForegroundColor Green } else { Write-Host "缺失: $f" -ForegroundColor Red; $fail++ }
  }
  foreach ($d in @('技术知识库', '技术知识库\_模板', '跨项目经验库', 'Skill历史版本', '自动化脚本', '备份', '每日工作日志')) {
    if (Test-Path -LiteralPath (Join-Path $Mem $d) -PathType Container) { Write-Host "存在目录: $d" -ForegroundColor Green } else { Write-Host "缺失目录: $d" -ForegroundColor Red; $fail++ }
  }
  Write-Host '---- V2.1/V2.2 模板 ----' -ForegroundColor Yellow
  foreach ($f in @('模板_成功修复条目.md', '模板_回归测试.md', '模板_隐式不变量.md', '模板_性能基准.md', '模板_代码精简评估.md',
      '模板_模块条目.md', '模板_研究方向.md', '模板_逆向研究记录.md', '模板_交接摘要.md')) {
    $p = Join-Path $Mem ('技术知识库\_模板\' + $f)
    if (Test-Path -LiteralPath $p) { Write-Host "存在模板: $f" -ForegroundColor Green } else { Write-Host "缺失模板: $f" -ForegroundColor Red; $fail++ }
  }
  Write-Host '---- Skill 文件 ----' -ForegroundColor Yellow
  $root = Split-Path -Parent $PSScriptRoot
  foreach ($f in @('SKILL.md', 'config.json', 'scripts\mem.ps1')) {
    $p = Join-Path $root $f
    if (Test-Path -LiteralPath $p) { Write-Host ("存在: {0} ({1} B)" -f $f, (Get-Item $p).Length) -ForegroundColor Green } else { Write-Host "缺失: $f" -ForegroundColor Red; $fail++ }
  }
  $skill = Read-Text (Join-Path $root 'SKILL.md')
  if ($skill -match '(?m)^---' -and $skill -match 'name:' -and $skill -match 'description:') { Write-Host 'SKILL.md frontmatter 可解析' -ForegroundColor Green } else { Write-Host 'SKILL.md frontmatter 异常' -ForegroundColor Red; $fail++ }
  $ver = if ($skill -match '(?m)^version:\s*([^\r\n]+)') { $Matches[1].Trim() } else { '' }
  if ($ver -eq [string]$Cfg.skill_version) { Write-Host "Skill 版本一致: $ver" -ForegroundColor Green } else { Write-Host "Skill 版本不一致: SKILL=$ver / config=$($Cfg.skill_version)" -ForegroundColor Red; $fail++ }
  Write-Host '---- 调度器健康 ----' -ForegroundColor Yellow
  $selfTask = 'G22_V2_完整性检查'
  $wantTasks = @()
  if ($Cfg.automation -and $Cfg.automation.task_names) { $wantTasks = @($Cfg.automation.task_names) }
  $ignoreTasks = @()
  if ($Cfg.automation -and $Cfg.automation.selfcheck_ignore_tasks) { $ignoreTasks = @($Cfg.automation.selfcheck_ignore_tasks) }
  foreach ($tn in $wantTasks) {
    $t = Get-ScheduledTask -TaskName $tn -ErrorAction SilentlyContinue
    if (-not $t) { Write-Host "缺失计划任务: $tn" -ForegroundColor Red; $fail++; continue }
    $info = Get-ScheduledTaskInfo -TaskName $tn -ErrorAction SilentlyContinue
    if ($tn -eq $selfTask) { Write-Host ("{0}: {1}（自身任务，不判自身结果）" -f $tn, $t.State) -ForegroundColor Green; continue }
    if ($ignoreTasks -contains $tn) { Write-Host ("{0}: {1}（按配置忽略）" -f $tn, $t.State) -ForegroundColor DarkYellow; continue }
    if ($info -and $info.LastTaskResult -ne 0 -and $info.LastRunTime.Year -ge 2000) {
      Write-Host ("{0}: {1}  最近一次 0x{2:X} 失败（{3}）" -f $tn, $t.State, $info.LastTaskResult, $info.LastRunTime) -ForegroundColor Red; $fail++
    } else { Write-Host ("{0}: {1}  最近结果正常" -f $tn, $t.State) -ForegroundColor Green }
  }
  $watchTasks = @()
  if ($Cfg.automation -and $Cfg.automation.watch_tasks) { $watchTasks = @($Cfg.automation.watch_tasks) }
  foreach ($tn in $watchTasks) {
    $t = Get-ScheduledTask -TaskName $tn -ErrorAction SilentlyContinue
    if (-not $t) { Write-Host "缺失计划任务: $tn" -ForegroundColor Red; $fail++; continue }
    $info = Get-ScheduledTaskInfo -TaskName $tn -ErrorAction SilentlyContinue
    if (-not $info -or $info.LastRunTime.Year -lt 2000) { Write-Host ("{0}: 尚未运行过（首次待跑，正常）" -f $tn) -ForegroundColor DarkYellow; continue }
    if ($info.LastTaskResult -ne 0) { Write-Host ("{0}: 最近一次 0x{1:X} 失败（{2}）" -f $tn, $info.LastTaskResult, $info.LastRunTime) -ForegroundColor Red; $fail++ }
    else { Write-Host ("{0}: 最近结果正常" -f $tn) -ForegroundColor Green }
  }
  Write-Host '---- 版本基线与镜像 ----' -ForegroundColor Yellow
  $curVer = [string]$Cfg.skill_version
  $histDir = Join-Path $Mem 'Skill历史版本'
  $hasBase = $false
  if (Test-Path -LiteralPath $histDir) { $hasBase = @(Get-ChildItem -LiteralPath $histDir -Directory | Where-Object { $_.Name -like "v$curVer*" }).Count -gt 0 }
  if ($hasBase) { Write-Host "当前版本 v$curVer 有历史基线" -ForegroundColor Green }
  else { Write-Host "当前版本 v$curVer 无历史基线（升级前必须先 skillbackup，否则无法回滚）" -ForegroundColor Red; $fail++ }
  $mirrors = @()
  if ($Cfg.legacy_skill_roots) { $mirrors = @($Cfg.legacy_skill_roots) }
  $skillSha = Get-Sha (Join-Path $root 'SKILL.md')
  foreach ($m in $mirrors) {
    $mf = Join-Path $m 'SKILL.md'
    if (-not (Test-Path -LiteralPath $mf)) { Write-Host "镜像目录无 SKILL.md（跳过）: $m" -ForegroundColor DarkYellow; continue }
    if ((Get-Sha $mf) -eq $skillSha) { Write-Host "镜像与主副本一致: $m" -ForegroundColor Green }
    else { Write-Host "镜像已漂移（会出现两个真身，须同步）: $m" -ForegroundColor Red; $fail++ }
  }
  Write-Host '---- 版本封条（防绕过升级五步） ----' -ForegroundColor Yellow
  $sealRc = Test-Seal
  if ($sealRc -ne 0) { $fail += $sealRc }
  Write-Host '---- Skill 升级台账 ↔ 事件流（ID 不重号、不脱账） ----' -ForegroundColor Yellow
  $h11 = Get-HeadingList (Join-Path $Mem '11_Skill版本与升级记录.md') '(?m)^###\s+(SKILL-\d{8}-\d{3})'
  if (@($h11).Count -eq 0) { Write-Host '11 未解析到 SKILL 条目（标题应为 ### SKILL-yyyyMMdd-NNN）' -ForegroundColor Red; $fail++ }
  else {
    $dupIds = @($h11 | Group-Object | Where-Object { $_.Count -gt 1 })
    if ($dupIds.Count) { $dupIds | ForEach-Object { Write-Host "11 编号重复: $($_.Name) ×$($_.Count)（同号两条，版本历史不可区分）" -ForegroundColor Red }; $fail++ }
    else { Write-Host "11 条目 $(@($h11).Count) 条，编号无重复" -ForegroundColor Green }
    $evIds = @{}
    if (Test-Path -LiteralPath $Registry) {
      foreach ($line in [System.IO.File]::ReadAllLines($Registry, $Utf8)) {
        if (-not $line.Trim()) { continue }
        try { $o = $line | ConvertFrom-Json; if ($o.id) { $evIds[[string]$o.id] = $true } } catch { }
      }
    }
    $missingEv = @($h11 | Where-Object { -not $evIds.ContainsKey($_) })
    if ($missingEv.Count) { Write-Host ("11 有、事件流无（人工写台账会脱账，导致下轮 Get-NextId 重号）: {0}" -f ($missingEv -join '、')) -ForegroundColor Red; $fail++ }
    else { Write-Host '11 每条均有对应事件行' -ForegroundColor Green }
  }
  Write-Host '---- 交接摘要顺序（最新必须在第一条） ----' -ForegroundColor Yellow
  $h19 = Get-HeadingList (Join-Path $Mem '19_交接摘要.md') '(?m)^##\s+(\d{4}-\d{2}-\d{2} \d{2}:\d{2})'
  if ($h19.Count -ge 2) {
    $first = $h19[0]
    $max = ($h19 | Sort-Object -Descending)[0]
    if ($first -eq $max) { Write-Host "顺序正确：首条 $first 即最新" -ForegroundColor Green }
    else { Write-Host "顺序错误：首条 $first 不是最新（最新 $max），新 AI 会把旧进度当现状" -ForegroundColor Red; $fail++ }
    Write-Host ("交接节数: {0}" -f $h19.Count)
  } else { Write-Host '交接摘要节数不足，跳过顺序判定' -ForegroundColor DarkYellow }
  Write-Host '---- 架构铁律（服务器 ≠ 测试机，SKILL §46.9） ----' -ForegroundColor Yellow
  $arch = $Cfg.architecture
  if (-not $arch) { Write-Host 'config.architecture 缺失（服务器/客户端分离规则未登记）' -ForegroundColor Red; $fail++ }
  else {
    foreach ($k in @('server_host', 'server_no_gpu', 'server_duties', 'client_test_machine', 'client_test_delivery')) {
      $v = $arch.$k
      $empty = ($null -eq $v) -or (($v -is [string]) -and (-not $v.Trim())) -or (($v -is [array]) -and ($v.Count -eq 0))
      if ($empty) { Write-Host "config.architecture.$k 缺失" -ForegroundColor Red; $fail++ }
      else { Write-Host "config.architecture.$k 已登记" -ForegroundColor Green }
    }
  }
  foreach ($k in @('无独立显卡', '另一台电脑', '测试启动器', '§46.9')) {
    if ($skill -match [regex]::Escape($k)) { Write-Host "SKILL 架构条款含「$k」" -ForegroundColor Green }
    else { Write-Host "SKILL 缺架构关键条款「$k」（架构规则被删/被改，立即恢复 §46.9）" -ForegroundColor Red; $fail++ }
  }
  $agentsTxt = Read-Text ([string]$Cfg.rules_file)
  if ($agentsTxt -match '服务器与客户端分离' -and $agentsTxt -match '46\.9') { Write-Host 'AGENTS.md 有架构条目并指向 §46.9' -ForegroundColor Green }
  else { Write-Host 'AGENTS.md 缺「服务器与客户端分离」条目或其 §46.9 指向' -ForegroundColor Red; $fail++ }
  Write-Host '---- 禁止重提清单与改动八件事（G22-SKILL-006） ----' -ForegroundColor Yellow
  $frItems = @()
  if ($Cfg.forbidden_retry) { $frItems = @($Cfg.forbidden_retry.items) }
  if ($frItems.Count -eq 5) { Write-Host "禁止重提清单: $($frItems.Count) 条已登记" -ForegroundColor Green }
  else { Write-Host "禁止重提清单条目数异常: $($frItems.Count)（应为 5）" -ForegroundColor Red; $fail++ }
  foreach ($x in $frItems) {
    if ([string]::IsNullOrWhiteSpace([string]$x.id) -or [string]::IsNullOrWhiteSpace([string]$x.title) -or [string]::IsNullOrWhiteSpace([string]$x.source)) {
      Write-Host ("禁止重提条目字段不完整: {0}" -f [string]$x.id) -ForegroundColor Red; $fail++
    }
  }
  foreach ($k in @('禁止重提清单', '改动八件事', '① 改前备份', '⑧ 记录新 SHA256')) {
    if ($skill -match [regex]::Escape($k)) { Write-Host "SKILL 含「$k」" -ForegroundColor Green }
    else { Write-Host "SKILL 缺「$k」（F1/F2 条款被删，立即恢复）" -ForegroundColor Red; $fail++ }
  }
  foreach ($k in @('改动八件事', '⑤ 改后复核', '⑧ 记录新 SHA256')) {
    if ($agentsTxt -match [regex]::Escape($k)) { Write-Host "AGENTS 含「$k」" -ForegroundColor Green }
    else { Write-Host "AGENTS 缺「$k」（F2 改前改后链路断，立即恢复 §3.1/§4）" -ForegroundColor Red; $fail++ }
  }  Write-Host '---- Git 版本管理（V2.3.6 §51） ----' -ForegroundColor Yellow
  $gitCfg = $Cfg.git_repos
  if (-not $gitCfg) { Write-Host 'config.git_repos 缺失（Gitea 版本管理未登记）' -ForegroundColor Red; $fail++ }
  else {
    foreach ($k in @('local_root', 'remote_url', 'default_branch')) {
      $v = [string]$gitCfg.$k
      if ([string]::IsNullOrWhiteSpace($v)) { Write-Host "config.git_repos.$k 缺失" -ForegroundColor Red; $fail++ }
      else { Write-Host "config.git_repos.$k = $v" -ForegroundColor Green }
    }
    if (-not $gitCfg.primary_repo) { Write-Host 'config.git_repos.primary_repo 缺失' -ForegroundColor Red; $fail++ }
  }
  foreach ($k in @('wenwen/g22-ops', '192.168.1.2:3000', 'G22_REPO')) {
    if ($skill -match [regex]::Escape($k)) { Write-Host "SKILL 含 Git 登记项「$k」" -ForegroundColor Green }
    else { Write-Host "SKILL 缺 Git 登记项「$k」（§51 被删/被改，立即恢复）" -ForegroundColor Red; $fail++ }
  }
  if ($agentsTxt -match 'Gitea' -and $agentsTxt -match '51') { Write-Host 'AGENTS.md 有 Gitea 条目并指向 §51' -ForegroundColor Green }
  else { Write-Host 'AGENTS.md 缺 Gitea 条目或其 §51 指向' -ForegroundColor Red; $fail++ }
  Write-Host '---- 空间生命周期（V2.3.8 §53） ----' -ForegroundColor Yellow
  $sl = $Cfg.space_lifecycle
  if (-not $sl) { Write-Host 'config.space_lifecycle 缺失（空间生命周期规则未登记）' -ForegroundColor Red; $fail++ }
  else {
    foreach ($k in @('section', 'maint_script', 'maint_task')) {
      $v = [string]$sl.$k
      if ([string]::IsNullOrWhiteSpace($v)) { Write-Host "config.space_lifecycle.$k 缺失" -ForegroundColor Red; $fail++ }
      else { Write-Host "config.space_lifecycle.$k = $v" -ForegroundColor Green }
    }
    if (@($sl.file_classes).Count -ne 5) { Write-Host "space_lifecycle.file_classes 应为 5 类，实际 $(@($sl.file_classes).Count)" -ForegroundColor Red; $fail++ }
    else { Write-Host 'space_lifecycle.file_classes = 5 类已登记' -ForegroundColor Green }
  }
  foreach ($k in @('§53', '现役资产', '原版母本', '必要备份', '历史归档', '临时产物', '空间增量')) {
    if ($skill -match [regex]::Escape($k)) { Write-Host "SKILL 含空间条款「$k」" -ForegroundColor Green }
    else { Write-Host "SKILL 缺空间条款「$k」（§53 被删/被改，立即恢复）" -ForegroundColor Red; $fail++ }
  }
  if ($agentsTxt -match '空间生命周期' -and $agentsTxt -match '53') { Write-Host 'AGENTS.md 有空间生命周期条目并指向 §53' -ForegroundColor Green }
  else { Write-Host 'AGENTS.md 缺「空间生命周期」条目或其 §53 指向' -ForegroundColor Red; $fail++ }
  Write-Host '---- 体量提示（只提示，不算失败） ----' -ForegroundColor Yellow
  foreach ($pair in @(@('19_交接摘要.md', 8MB), @('01_当前项目状态.md', 2MB), @('09_待办与后续计划.md', 2MB))) {
    $fp = Join-Path $Mem $pair[0]
    if (Test-Path -LiteralPath $fp) {
      $len = (Get-Item -LiteralPath $fp).Length
      if ($len -gt $pair[1]) { Write-Host ("{0}: {1:N1} MB（超过 {2:N0} MB，读取成本高，建议按年/按季归档切片）" -f $pair[0], ($len / 1MB), ($pair[1] / 1MB)) -ForegroundColor DarkYellow }
      else { Write-Host ("{0}: {1:N1} MB" -f $pair[0], ($len / 1MB)) -ForegroundColor Green }
    }
  }
  Write-Host '---- 台账完整性 ----' -ForegroundColor Yellow
  $checkRc = Invoke-Check -Quiet
  if ($checkRc -ne 0) { $fail++ }
  if ($fail -eq 0) { Write-Host 'selfcheck: PASS' -ForegroundColor Green; Write-SchedLog 'selfcheck' 'PASS'; return 0 }
  Write-Host "selfcheck: FAIL（$fail 项）" -ForegroundColor Red
  Write-SchedLog 'selfcheck' "FAIL $fail 项"
  return 1
}


try {
switch ($Action) {
  'init' { Invoke-Init }
  'brief' { Invoke-Brief }
  'baseline' { Invoke-Baseline }
  'skillseal' { Invoke-SkillSeal }
  'log' { Invoke-Log }
  'hash' { Invoke-Hash }
  'check' { $c = Invoke-Check; exit $c }
  'backup' { Invoke-Backup | Write-Host }
  'restore' { Invoke-Restore }
  'daily' { Invoke-Daily }
  'weekly' { Invoke-Weekly }
  'snapshot' { Invoke-Snapshot }
  'skillbackup' { Invoke-SkillBackup }
  'selfcheck' { $c = Invoke-SelfCheck; exit $c }
  'search' { Invoke-Search }
  'unhash' { Invoke-Unhash }
  'handoff' { Invoke-Handoff }
  'fullpack' { $c = Invoke-FullPack; exit $c }
}
} catch {
  $msg = $_.Exception.Message
  Write-Host ("执行失败: " + $msg) -ForegroundColor Red
  Write-SchedLog $Action ("FAIL " + $msg)
  exit 1
}
