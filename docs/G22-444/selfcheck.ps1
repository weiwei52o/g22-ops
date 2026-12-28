#Requires -Version 7.0
<#
  G22-444 selfcheck：在 check 之上校验交付物自身完整性（只读，只写 selfcheck_result.txt）
   1) SHA256SUMS.txt 每条哈希与磁盘一致
   2) 目录内应有文件全部被 MANIFEST 列出（除 sandbox 与排除项），无遗漏/无多余条目
   3) check_result.txt 必须存在且以 PASS（FAIL=0）结束
   任一条 FAIL 即 exit 1。
#>
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-444')
$ErrorActionPreference = 'Continue'
$utf8 = New-Object Text.UTF8Encoding($false)
$log = New-Object Collections.Generic.List[string]
$fail = 0
function Assert([string]$id, [string]$what, [bool]$ok, [string]$detail = '') {
  $tag = if ($ok) { 'PASS' } else { 'FAIL'; }
  if (-not $ok) { $script:fail++ }
  $line = "[{0}] {1,-6} {2} {3}" -f $id, $tag, $what, $detail
  $script:log.Add($line); $line
}

# 1 哈希逐条复核
$sumsPath = Join-Path $Root 'SHA256SUMS.txt'
$entries = @()
if (Test-Path -LiteralPath $sumsPath) {
  foreach ($line in [IO.File]::ReadLines($sumsPath)) {
    if (-not $line.Trim()) { continue }
    $parts = $line -split '  ', 2
    if ($parts.Count -eq 2) { $entries += [pscustomobject]@{ Hash = $parts[0]; Rel = $parts[1] } }
  }
}
$badHash = @()
foreach ($e in $entries) {
  $p = Join-Path $Root $e.Rel
  if (-not (Test-Path -LiteralPath $p)) { $badHash += "$($e.Rel):MISSING"; continue }
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  if ($h -ne $e.Hash) { $badHash += "$($e.Rel):MISMATCH" }
}
Assert 'F01' 'SHA256SUMS 逐条与磁盘一致' ($entries.Count -ge 20 -and $badHash.Count -eq 0) ("entries=$($entries.Count) bad=" + ($badHash -join ','))

# 2 MANIFEST 覆盖完整
$exclude = @('MANIFEST.csv', 'SHA256SUMS.txt', 'check_result.txt', 'selfcheck_result.txt', 'mem_check_result.txt', 'mem_selfcheck_result.txt')
$onDisk = @(Get-ChildItem -LiteralPath $Root -File -Recurse |
  Where-Object { $_.FullName -notlike "$Root\sandbox\*" -and ($exclude -notcontains $_.Name) } |
  ForEach-Object { $_.FullName.Substring($Root.Length + 1) })
$man = @()
$manPath = Join-Path $Root 'MANIFEST.csv'
if (Test-Path -LiteralPath $manPath) { $man = @(Import-Csv -LiteralPath $manPath | ForEach-Object { $_.RelativePath }) }
$missingInMan = @($onDisk | Where-Object { $man -notcontains $_ })
$extraInMan = @($man | Where-Object { $onDisk -notcontains $_ })
Assert 'F02' 'MANIFEST 与磁盘文件集合完全一致' ($missingInMan.Count -eq 0 -and $extraInMan.Count -eq 0) ("disk=$($onDisk.Count) man=$($man.Count) missing=" + ($missingInMan -join ',') + " extra=" + ($extraInMan -join ','))

# 3 check 结果必须 PASS
$cr = Join-Path $Root 'check_result.txt'
$crText = if (Test-Path -LiteralPath $cr) { [IO.File]::ReadAllText($cr, [Text.Encoding]::UTF8) } else { '' }
Assert 'F03' 'check_result.txt 存在且 FAIL=0' ($crText -match 'FAIL=0') ''

# 4 沙箱现场保留（复核需要，非交付）
Assert 'F04' 'sandbox\p0 与 sandbox\p1 现场仍在' ((Test-Path -LiteralPath (Join-Path $Root 'sandbox\p0')) -and (Test-Path -LiteralPath (Join-Path $Root 'sandbox\p1'))) ''

$n = $log.Count
$log.Add("---- G22-444 selfcheck：FAIL=$fail / 共 $n 条 ----")
$log | ForEach-Object { $_ }
[IO.File]::WriteAllText((Join-Path $Root 'selfcheck_result.txt'), (($log -join "`r`n") + "`r`n"), $utf8)
if ($fail -gt 0) { exit 1 } else { exit 0 }
