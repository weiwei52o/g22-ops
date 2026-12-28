#Requires -Version 7.0
<#
  G22-444R-4 · 只读静态盘点（不修改任何正式文件、不迁移读者入口）
  范围：D:\G22_CENTER\05_Tools\Scripts\_tools 的正式运维脚本 + 现役 Skill 的 scripts
  1) 读者入口：直接读取在世文件的行（Get-Content/ReadAllText/StreamReader/File::Open/Import-Csv）
  2) 该行是否命中"在世文件"字面（台账/状态/知识档案/events/registry），据此给迁移建议：
     MUST-MIGRATE（绕过保护且命中在世文件）/ KEEP（已走 GuardText）/ UNCERTAIN（绕过但未命中在世文件字面，可能经变量拼接）
  3) 旧隔离入口调用点：Move-GuardOrphanToQuarantine / ...2 / ...3
#>
param([string]$Out = '')
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Out) { $Out = Join-Path $here 'evidence' }
New-Item -ItemType Directory -Path $Out -Force | Out-Null
$roots = @(
  'D:\G22_CENTER\05_Tools\Scripts\_tools',
  'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts'
) | Where-Object { Test-Path -LiteralPath $_ }

$readerPatterns = @('Get-Content', 'ReadAllText', 'StreamReader', 'File]::Open', 'Import-Csv')
$liveNames = @('03_修改变更记录.md', '01_当前项目状态.md', '02_历史工作总账.md', 'G20魔改知识档案.md', 'events.jsonl', 'id_reservations.jsonl', 'txn_journal.jsonl', '_registry')
$rows = @(); $legacy = @(); $fileRows = @()
foreach ($root in $roots) {
  $files = @(Get-ChildItem -LiteralPath $root -File -Filter '*.ps1' -ErrorAction SilentlyContinue)
  foreach ($f in $files) {
    $text = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8)
    $layers = @()
    if ($text -match 'New-Object Threading\.Mutex') { $layers += 'MUTEX' }
    if ($text -match 'function\s+Read-GuardText') { $layers += 'GUARDTEXT' }
    if ($text -match 'AtomicWrite|guardtmp') { $layers += 'ATOMIC' }
    if ($layers.Count -eq 0) { $layers += 'NONE' }
    $cls = $(if ($text -match 'function\s+Read-GuardText') { 'GUARDED-OWNER' } elseif ($text -match 'Read-GuardText') { 'GUARDED-CLIENT' } else { 'BYPASS-CANDIDATE' })
    $hits = 0; $n = 0
    foreach ($ln in ($text -split "`r?`n")) {
      $n++
      $pat = @($readerPatterns | Where-Object { $ln.Contains($_) })
      if ($pat.Count -eq 0) { continue }
      if ($ln.TrimStart().StartsWith('#')) { continue }
      $hits++
      $liveHit = @($liveNames | Where-Object { $ln.Contains($_) })
      $advice = $(if ($cls -ne 'BYPASS-CANDIDATE') { 'KEEP' } elseif ($liveHit.Count -gt 0) { 'MUST-MIGRATE' } else { 'UNCERTAIN' })
      $rows += [pscustomobject]@{ File = $f.FullName; Name = $f.Name; Line = $n; Pattern = ($pat -join '/'); Class = $cls; LiveHit = ($liveHit -join '|'); Advice = $advice; Snippet = ($ln.Trim() -replace '\s+', ' ') }
      if ($ln -match 'Move-GuardOrphanToQuarantine3?\b') {
        $legacy += [pscustomobject]@{ File = $f.FullName; Name = $f.Name; Line = $n; Entry = $(if ($ln -match 'Move-GuardOrphanToQuarantine3') { 'MOVE3' } elseif ($ln -match 'Move-GuardOrphanToQuarantine2') { 'MOVE2' } else { 'MOVE-LEGACY' }); Snippet = ($ln.Trim() -replace '\s+', ' ') }
      }
    }
    $fileRows += [pscustomobject]@{ File = $f.FullName; Name = $f.Name; Bytes = $f.Length; ReaderLines = $hits; Class = $cls; Layers = ($layers -join '+'); Advice = $(if ($cls -ne 'BYPASS-CANDIDATE') { 'KEEP' } elseif (@($rows | Where-Object { $_.Name -eq $f.Name -and $_.Advice -eq 'MUST-MIGRATE' }).Count -gt 0) { 'MUST-MIGRATE' } elseif ($hits -gt 0) { 'UNCERTAIN' } else { 'N/A' }) }
  }
}
$rows | Export-Csv -LiteralPath (Join-Path $Out 'readers_inventory_v4.csv') -NoTypeInformation -Encoding utf8
$fileRows | Export-Csv -LiteralPath (Join-Path $Out 'readers_files_v4.csv') -NoTypeInformation -Encoding utf8
$legacy | Export-Csv -LiteralPath (Join-Path $Out 'legacy_calls_v4.csv') -NoTypeInformation -Encoding utf8
$sum = @(
  "SCAN_ROOTS=" + ($roots -join '; '),
  "FILES_SCANNED=" + $fileRows.Count,
  "READER_HITS=" + $rows.Count,
  "READER_FILES=" + (@($rows | Select-Object -ExpandProperty Name -Unique).Count),
  "READER_DISTRIBUTION=" + ((@($rows | Group-Object Name | ForEach-Object { "{0}({1})" -f $_.Name, $_.Count })) -join ', '),
  "BYPASS_CANDIDATE_FILES=" + ((@($fileRows | Where-Object { $_.Class -eq 'BYPASS-CANDIDATE' -and $_.ReaderLines -gt 0 } | ForEach-Object { "{0}({1})" -f $_.Name, $_.ReaderLines })) -join ', '),
  "GUARDED_FILES=" + ((@($fileRows | Where-Object { $_.Class -ne 'BYPASS-CANDIDATE' } | ForEach-Object { $_.Name })) -join ', '),
  "MUST_MIGRATE=" + ((@($rows | Where-Object { $_.Advice -eq 'MUST-MIGRATE' } | ForEach-Object { "{0}:{1}" -f $_.Name, $_.Line })) -join ', '),
  "UNCERTAIN=" + ((@($rows | Where-Object { $_.Advice -eq 'UNCERTAIN' } | ForEach-Object { "{0}:{1}" -f $_.Name, $_.Line })) -join ', '),
  "LEGACY_CALLS=" + $legacy.Count,
  "LEGACY_FILES=" + (@($legacy | Select-Object -ExpandProperty Name -Unique).Count)
)
[IO.File]::WriteAllLines((Join-Path $Out 'scan_summary_v4.txt'), $sum, (New-Object Text.UTF8Encoding($false)))
$sum -join "`n"
