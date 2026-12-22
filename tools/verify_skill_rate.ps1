<#
    技能修炼表可修性校验（G22）
    用途：改了 SkillLevelDescription.china.txt 的倍率后，验证"总量守恒、能练满"
    用法：
      pwsh -File verify_skill_rate.ps1
      pwsh -File verify_skill_rate.ps1 -New 'D:\path\SkillLevelDescription.china.txt' -Old 'D:\path\SkillLevelDescription.china.txt.bak_1x'
    判定：退出码 0 = 通过（无任何一行总分下降）；1 = 有下降，需回滚
#>
[CmdletBinding()]
param(
  [string]$New = 'D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt',
  [string]$Old = ''
)
$ErrorActionPreference = 'Stop'
if (-not $Old) { $Old = $New + '.bak_1x' }

function Parse-Table([string]$path) {
  if (-not (Test-Path -LiteralPath $path)) { throw "文件不存在: $path" }
  $t = [IO.File]::ReadAllText($path, [Text.Encoding]::Unicode)
  $map = @{}
  $rx = [regex]'add\(\s*([0-9]+(?:\.[0-9]+)?)\s*,\s*([0-9]+)'
  foreach ($line in ($t -split "`r?`n")) {
    $tab = $line.IndexOf("`t")
    if ($tab -le 0) { continue }
    $k = $line.Substring(0, $tab).Trim()
    if ($k -notmatch '^\d+$') { continue }
    $arr = New-Object System.Collections.ArrayList
    foreach ($m in $rx.Matches($line.Substring($tab + 1))) {
      [void]$arr.Add(@([double]$m.Groups[1].Value, [int]$m.Groups[2].Value))
    }
    if ($arr.Count -eq 0) { continue }
    if ($map.ContainsKey($k)) { $map[$k].AddRange($arr) } else { $map[$k] = $arr }
  }
  return $map
}

$n = Parse-Table $New
$o = Parse-Table $Old

$totN = 0.0; $totO = 0.0; $cN = 0; $cO = 0
$maxC = 0; $capCount = 0; $capScore = 0.0
$buckets = [ordered]@{ '1-255' = 0; '256-1000' = 0; '1001-5000' = 0; '5001-20000' = 0; '20001-32766' = 0; '32767' = 0 }
$bScore = [ordered]@{ '1-255' = 0.0; '256-1000' = 0.0; '1001-5000' = 0.0; '5001-20000' = 0.0; '20001-32766' = 0.0; '32767' = 0.0 }

foreach ($k in $n.Keys) {
  foreach ($p in $n[$k]) {
    $v = $p[0]; $c = $p[1]; $s = $v * $c
    $totN += $s; $cN++
    if ($c -gt $maxC) { $maxC = $c }
    $key = if ($c -le 255) { '1-255' } elseif ($c -le 1000) { '256-1000' } elseif ($c -le 5000) { '1001-5000' } elseif ($c -le 20000) { '5001-20000' } elseif ($c -lt 32767) { '20001-32766' } else { '32767' }
    $buckets[$key]++; $bScore[$key] += $s
    if ($c -eq 32767) { $capCount++; $capScore += $s }
  }
}
foreach ($k in $o.Keys) { foreach ($p in $o[$k]) { $totO += $p[0] * $p[1]; $cO++ } }

$bad = @()
$mismatch = @()
foreach ($k in $n.Keys) {
  if (-not $o.ContainsKey($k)) { $mismatch += "$k(新增)"; continue }
  if ($n[$k].Count -ne $o[$k].Count) { $mismatch += "$k($($o[$k].Count)->$($n[$k].Count))" }
  $sn = 0.0; foreach ($p in $n[$k]) { $sn += $p[0] * $p[1] }
  $so = 0.0; foreach ($p in $o[$k]) { $so += $p[0] * $p[1] }
  if ($sn -lt $so - 0.0001) { $bad += [pscustomobject]@{ idx = $k; new = [math]::Round($sn, 3); old = [math]::Round($so, 3); ratio = [math]::Round($sn / $so, 4) } }
}
foreach ($k in $o.Keys) { if (-not $n.ContainsKey($k)) { $mismatch += "$k(丢失)" } }

Write-Host "==== 技能修炼表可修性校验 ====" -ForegroundColor Cyan
Write-Host "新表: $New"
Write-Host "旧表: $Old"
Write-Host ("技能等级行: 新 {0} / 旧 {1}" -f $n.Count, $o.Count)
Write-Host ("修炼条目:   新 {0} / 旧 {1}" -f $cN, $cO)
Write-Host ("全表总分:   新 {0:N1} / 旧 {1:N1}  ->  {2:P4}" -f $totN, $totO, ($totN / $totO))
Write-Host ("单条最大次数: {0}   顶格 32767: {1} 条, 占总分 {2:P3}" -f $maxC, $capCount, ($capScore / $totN))
Write-Host ""
Write-Host "次数区间分布:" -ForegroundColor Yellow
foreach ($key in $buckets.Keys) {
  Write-Host ("  {0,-12} 条数={1,-6} 分数={2,-12} 占比={3,6:P3}" -f $key, $buckets[$key], [math]::Round($bScore[$key], 1), ($bScore[$key] / $totN))
}
Write-Host ""
if ($bad.Count -gt 0) {
  Write-Host ("[失败] 有 {0} 行总分下降，可能导致练不满：" -f $bad.Count) -ForegroundColor Red
  $bad | Sort-Object ratio | Select-Object -First 20 | Format-Table -AutoSize | Out-String -Width 120 | Write-Host
} else {
  Write-Host "[通过] 逐行总分无一下降，可修上限守恒。" -ForegroundColor Green
}
if ($mismatch.Count -gt 0) {
  Write-Host ("[警告] 条目数不一致 {0} 处: {1}" -f $mismatch.Count, (($mismatch | Select-Object -First 10) -join ' ')) -ForegroundColor Yellow
}
if ($bad.Count -gt 0) { exit 1 } else { exit 0 }
