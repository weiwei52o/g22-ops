# G22-384 修正版校验：任务 id 以 <quest id="..."）为权威口径（覆盖 GameQuest / Quest / Arbeit 等）
$ErrorActionPreference = 'Stop'
$C1 = '<SERVER>\GameServer64_ch1\data'
$Ev = '<DEPLOY>\G22-384\EVIDENCE'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
function W($n, $t) { [IO.File]::WriteAllText((Join-Path $Ev $n), $t, (New-Object Text.UTF8Encoding($false))) }
function L($t) { Write-Host $t }

# 1) 全 db 目录扫描 <quest id="NNNNNN">
$questSrc = @{}
$qCount = 0
foreach ($f in (Get-ChildItem (Join-Path $C1 'db') -Recurse -File -Filter *.xml | Where-Object { $_.Name -notmatch '\.bak' })) {
  $t = ''
  try { $t = [IO.File]::ReadAllText($f.FullName) } catch { continue }
  if ($t -notmatch '<quest\s') { continue }
  foreach ($m in [regex]::Matches($t, '(?m)<quest\s+id="(\d+)"')) {
    $qCount++
    $id = $m.Groups[1].Value
    if (-not $questSrc.ContainsKey($id)) { $questSrc[$id] = New-Object System.Collections.Generic.List[string] }
    if (-not $questSrc[$id].Contains($f.Name)) { $questSrc[$id].Add($f.Name) }
  }
}
L ("任务定义点 = {0}  去重 quest id = {1}" -f $qCount, $questSrc.Count)
$dup = @($questSrc.Keys | Where-Object { $questSrc[$_].Count -gt 1 })
L ("同 id 出现在多个文件 = {0}" -f $dup.Count)

# 2) 引用悬空（用权威 id 集重算）
$rx = [regex]'(?i)(?:nextquest|next_quest|questid|quest_id)\s*[=:]\s*"?(\d{6})'
$bad = @{}
foreach ($dir in @((Join-Path $C1 'db'), (Join-Path $C1 'script'))) {
  foreach ($f in (Get-ChildItem $dir -Recurse -File | Where-Object { $_.Extension -in '.xml', '.mint' -and $_.Name -notmatch '\.bak' -and $_.Length -lt 60MB })) {
    $t = ''
    try { $t = [IO.File]::ReadAllText($f.FullName) } catch { continue }
    foreach ($m in $rx.Matches($t)) {
      $id = $m.Groups[1].Value
      if (-not $questSrc.ContainsKey($id)) {
        if (-not $bad.ContainsKey($id)) { $bad[$id] = @{ n = 0; src = @() } }
        $bad[$id].n++
        if ($bad[$id].src.Count -lt 3 -and $bad[$id].src -notcontains $f.Name) { $bad[$id].src += $f.Name }
      }
    }
  }
}
L ("任务引用悬空（权威口径）= {0}" -f $bad.Count)
$r = New-Object System.Collections.Generic.List[string]
$r.Add('悬空questid,引用次数,来源')
foreach ($k in ($bad.Keys | Sort-Object)) { $r.Add(('"{0}",{1},"{2}"' -f $k, $bad[$k].n, ($bad[$k].src -join ' | '))) }
W "11-quest-dangling-authoritative_$stamp.csv" ($r -join "`r`n")

# 3) 任务来源分布
$dist = @{}
foreach ($k in $questSrc.Keys) { foreach ($s in $questSrc[$k]) { if ($s -match '\.xml$') { } } }
$byDir = @{}
foreach ($f in (Get-ChildItem (Join-Path $C1 'db') -Recurse -File -Filter *.xml | Where-Object { $_.Name -notmatch '\.bak' })) {
  $t = ''
  try { $t = [IO.File]::ReadAllText($f.FullName) } catch { continue }
  $n = ([regex]::Matches($t, '(?m)<quest\s+id="(\d+)"')).Count
  if ($n -gt 0) {
    $top = $f.FullName.Substring((Join-Path $C1 'db').Length + 1).Split('\')[0]
    if (-not $byDir.ContainsKey($top)) { $byDir[$top] = 0 }
    $byDir[$top] += $n
  }
}
foreach ($k in $byDir.Keys) { L ("  任务定义分布 {0,-16} {1}" -f $k, $byDir[$k]) }

# 4) 全 db XML 计数（普查基线）
$xmlCount = (Get-ChildItem (Join-Path $C1 'db') -Recurse -File -Filter *.xml | Where-Object { $_.Name -notmatch '\.bak' }).Count
$mintCount = (Get-ChildItem (Join-Path $C1 'script') -Recurse -File -Filter *.mint).Count
L ("db XML 文件(不含bak) = {0}  script mint = {1}" -f $xmlCount, $mintCount)
