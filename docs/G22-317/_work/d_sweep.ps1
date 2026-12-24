# G22-317 D 段取证（只读）
# 1) CH1/HOUSE 路径集差 -> house_only.csv（HOUSE 独有文件清单）
# 2) 把 HOUSE 独有文件复制成临时树，补跑 G22-316 的 rules2/rules3 规则（补齐覆盖缺口）
# 3) 全树「先扣后发」定向扫描 -> takefirst.csv（本类漏洞的同源写法普查）
param(
  [string]$Root = 'D:\G22_CENTER',
  [string]$Work = 'D:\G22_CENTER\06_Documentation\G22-317\_work'
)
$ErrorActionPreference = 'Stop'
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
$pwsh = 'C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\pwsh\pwsh.exe'
$ch1 = "$Root\01_Server\Production\GameServer64_ch1\data\script"
$hs = "$Root\01_Server\Production\GameServer64_house\data\script"

function Read-Mint([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return [Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2) }
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3) }
  try { return (New-Object System.Text.UTF8Encoding($false, $true)).GetString($b) } catch { return [Text.Encoding]::GetEncoding(949).GetString($b) }
}

Write-Host '== [1/3] CH1 / HOUSE 路径集差 =='
$c1 = Get-ChildItem -LiteralPath $ch1 -Recurse -File -Filter *.mint | ForEach-Object { $_.FullName.Substring($ch1.Length + 1) }
$hsAll = Get-ChildItem -LiteralPath $hs -Recurse -File -Filter *.mint | ForEach-Object { $_.FullName.Substring($hs.Length + 1) }
$setC = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($x in $c1) { [void]$setC.Add($x) }
$setH = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($x in $hsAll) { [void]$setH.Add($x) }
$houseOnly = @($hsAll | Where-Object { -not $setC.Contains($_) })
$ch1Only = @($c1 | Where-Object { -not $setH.Contains($_) })
Write-Host ("CH1 mint={0}  HOUSE mint={1}  HOUSE 独有={2}  CH1 独有={3}" -f $setC.Count, $setH.Count, $houseOnly.Count, $ch1Only.Count)
$houseOnly | ForEach-Object { [pscustomobject]@{ 相对路径 = $_; 字节 = (Get-Item -LiteralPath (Join-Path $hs $_)).Length } } |
Export-Csv -LiteralPath "$Work\house_only.csv" -NoTypeInformation -Encoding utf8
$ch1Only | ForEach-Object { "CH1 独有: $_" } | Write-Host
$dirs = $houseOnly | ForEach-Object { Split-Path $_ -Parent } | Group-Object | Sort-Object Count -Descending | Select-Object -First 6
$dirs | ForEach-Object { "  目录 {0}  {1} 个" -f $_.Name, $_.Count } | Write-Host

Write-Host '== [2/3] HOUSE 独有文件规则扫描（复用 G22-316 rules2/rules3） =='
$tree = "$Work\house537_tree"
if (Test-Path -LiteralPath $tree) { Remove-Item -LiteralPath $tree -Recurse -Force }
foreach ($r in $houseOnly) {
  $src = Join-Path $hs $r
  $dst = Join-Path $tree $r
  $d = Split-Path -Parent $dst
  if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
  Copy-Item -LiteralPath $src -Destination $dst
}
$outR = "$Work\house537_rules"
if (-not (Test-Path -LiteralPath $outR)) { New-Item -ItemType Directory -Path $outR -Force | Out-Null }
foreach ($s in @('scan_rules2.ps1', 'scan_rules3.ps1')) {
  Write-Host "-- 跑 $s --"
  & $pwsh -NoProfile -File "$Root\06_Documentation\G22-316\_work\$s" -Root $tree -OutDir $outR 2>&1 | Select-Object -Last 8 | Write-Host
}
foreach ($c in @('rule_hits2.csv', 'rule_hits3.csv')) {
  $f = Join-Path $outR $c
  if (Test-Path -LiteralPath $f) {
    $rows = Import-Csv $f
    Write-Host ("{0}: {1} 行；按规则分布：" -f $c, $rows.Count)
    $rows | Group-Object 规则 | Sort-Object Count -Descending | ForEach-Object { "   {0,-16} {1}" -f $_.Name, $_.Count } | Write-Host
  }
}

Write-Host '== [3/3] 全树「先扣后发」定向扫描 =='
$giveRe = '\.(AddItem|AddItemEx|AddItemWithEffect|AddItemBundle|AddItemExWithLog|AddItemBundleWithLog|RcvItem|RcvItemWithRewardView|GiveItem|GenerateAndDropItem)\s*\('
$takeRe = '\.(RemoveItemCls|RemoveItem|DestroyItem|DecreaseItemBundleCount|DecreaseMoney|TakeItem)\s*\('
$sigRe = '^\s*(server|client)\s+[^\{;]*?(\w+)\s*\('
$rows = New-Object System.Collections.Generic.List[object]
$files = 0; $funcs = 0; $t1 = 0; $t2 = 0
foreach ($f in (Get-ChildItem -LiteralPath $ch1 -Recurse -File -Filter *.mint)) {
  $files++
  $lines = (Read-Mint $f.FullName) -split "`n"
  for ($i = 0; $i -lt $lines.Count; $i++) {
    $m = [regex]::Match($lines[$i], $sigRe); if (-not $m.Success) { continue }
    $j = $i; $g = 0
    while ($j -lt $lines.Count -and $lines[$j] -notmatch '\{') { $j++; $g++; if ($g -gt 3) { break } }
    if ($j -ge $lines.Count -or $lines[$j] -notmatch '\{') { continue }
    $depth = 0; $end = $j; $started = $false
    for ($k = $j; $k -lt $lines.Count; $k++) {
      $depth += ([regex]::Matches($lines[$k], '\{')).Count - ([regex]::Matches($lines[$k], '\}')).Count
      if ($depth -gt 0) { $started = $true }
      if ($started -and $depth -le 0) { $end = $k; break }
    }
    $body = ($lines[$j..$end] -join "`n")
    $funcs++
    $tk = [regex]::Match($body, $takeRe); $gv = [regex]::Match($body, $giveRe)
    if (-not $tk.Success -or -not $gv.Success) { continue }
    if ($tk.Index -gt $gv.Index) { continue }   # 只看先扣后发
    $tail = $body.Substring($gv.Index, [Math]::Min(600, $body.Length - $gv.Index))
    $hasNull = $tail -match 'IsNull\(\)|IsValid\(\)|==\s*null'
    $tLineNo = $j + ([regex]::Matches($body.Substring(0, $tk.Index), "`n")).Count + 1
    $gLineNo = $j + ([regex]::Matches($body.Substring(0, $gv.Index), "`n")).Count + 1
    $tStmt = $lines[$tLineNo - 1].Trim()
    $singleArg = $tStmt -match 'RemoveItemCls\(\s*[^,()]+\)\s*;'
    $cls = if ($hasNull) { 'T2-已判空/已判存在' } else { 'T1-未判空' }
    if ($hasNull) { $t2++ } else { $t1++ }
    $rows.Add([pscustomobject]@{
        类别       = $cls
        文件       = $f.FullName.Substring($ch1.Length + 1)
        函数       = $m.Groups[2].Value
        函数起始行 = $j + 1
        扣减行     = $tLineNo
        扣减语句   = $tStmt
        发奖行     = $gLineNo
        发奖语句   = $lines[$gLineNo - 1].Trim()
        单参清空   = $singleArg
      })
  }
}
$rows | Export-Csv -LiteralPath "$Work\takefirst.csv" -NoTypeInformation -Encoding utf8
Write-Host ("扫描 mint={0} 函数={1} 先扣后发命中={2}（T1 未判空={3} / T2 已判空={4}）" -f $files, $funcs, $rows.Count, $t1, $t2)
$rows | Group-Object 类别 | ForEach-Object { "   {0,-16} {1}" -f $_.Name, $_.Count } | Write-Host
$rows | Where-Object { $_.类别 -eq 'T1-未判空' } | Group-Object 文件 | Sort-Object Count -Descending | Select-Object -First 15 | ForEach-Object { "   {0,3}  {1}" -f $_.Count, $_.Name } | Write-Host
Remove-Item -LiteralPath $tree -Recurse -Force -ErrorAction SilentlyContinue
Write-Host '（已清理 house537_tree 临时树）'
