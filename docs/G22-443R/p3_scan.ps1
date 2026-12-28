# G22-443R P3-A：ID 来源覆盖、历史重号、引用完整性（只读）
#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
$M = 'D:\G22_CENTER\03_Project_Memory'
$reg = Join-Path $M '_registry\events.jsonl'
$las = Join-Path $M '02_历史工作总账.md'
$out = 'D:\G22_CENTER\07_Deploy\G22-443R\evidence'
$res = @()

$ev = @()
foreach ($l in (Get-Content -LiteralPath $reg -Encoding utf8)) {
  if (-not $l.Trim()) { continue }
  try { $o = $l | ConvertFrom-Json; if ($o.id) { $ev += [pscustomobject]@{ id = $o.id; time = $o.time; type = $o.type; title = $o.title } } } catch { }
}
$la = @()
foreach ($l in (Get-Content -LiteralPath $las -Encoding utf8)) {
  $mm = [regex]::Match($l, '^\|\s*((?:CHG|BUG|FAIL|D|TEST|TODO|FIX|REV|INV|SKILL)-\d{8}-\d{3})\s*\|')
  if ($mm.Success) { $la += $mm.Groups[1].Value }
}
"events.jsonl 条数 = $($ev.Count)；02 条数 = $($la.Count)；02 去重 = $(($la | Sort-Object -Unique).Count)"

$dupEv = $ev | Group-Object id | Where-Object Count -gt 1
$dupLa = $la | Group-Object | Where-Object Count -gt 1
$res += [pscustomobject]@{ 检查 = 'events.jsonl 内重号'; 数量 = @($dupEv).Count; 明细 = (($dupEv | ForEach-Object { "$($_.Name)x$($_.Count)" }) -join ';') }
$res += [pscustomobject]@{ 检查 = '02_历史工作总账 内重号'; 数量 = @($dupLa).Count; 明细 = (($dupLa | ForEach-Object { "$($_.Name)x$($_.Count)" }) -join ';') }
$onlyLa = @($la | Sort-Object -Unique | Where-Object { $ev.id -notcontains $_ })
$onlyEv = @($ev.id | Sort-Object -Unique | Where-Object { $la -notcontains $_ })
$res += [pscustomobject]@{ 检查 = '02 有但 events.jsonl 无（引用缺口）'; 数量 = $onlyLa.Count; 明细 = (($onlyLa | Select-Object -First 40) -join ';') }
$res += [pscustomobject]@{ 检查 = 'events.jsonl 有但 02 无'; 数量 = $onlyEv.Count; 明细 = (($onlyEv | Select-Object -First 40) -join ';') }

# 每条 events 的 id 是否能在其 target 台账文件中找到
$targets = @('03_修改变更记录.md','04_Bug及修复记录.md','05_失败尝试与纠正记录.md','06_技术决策记录.md','08_测试验收记录.md','09_待办与后续计划.md','14_成功修复条目索引.md','16_隐式不变量登记.md','20_反汇编与二进制资产登记.md','11_Skill版本与升级记录.md')
$cache = @{}
foreach ($t in $targets) { $p = Join-Path $M $t; if (Test-Path -LiteralPath $p) { $cache[$t] = [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) } }
$missT = @()
foreach ($e in $ev) {
  $prefix = $e.id.Split('-')[0]
  $t = switch ($prefix) { 'CHG'{'03_修改变更记录.md'} 'BUG'{'04_Bug及修复记录.md'} 'FAIL'{'05_失败尝试与纠正记录.md'} 'D'{'06_技术决策记录.md'} 'TEST'{'08_测试验收记录.md'} 'TODO'{'09_待办与后续计划.md'} 'FIX'{'14_成功修复条目索引.md'} 'INV'{'16_隐式不变量登记.md'} 'REV'{'20_反汇编与二进制资产登记.md'} 'SKILL'{'11_Skill版本与升级记录.md'} }
  if (-not $t) { continue }
  if ($cache[$t] -and $cache[$t].Contains($e.id)) { continue }
  $missT += "$($e.id)->$t"
}
$res += [pscustomobject]@{ 检查 = 'events 条目在对应台账正文中缺失'; 数量 = $missT.Count; 明细 = (@($missT | Select-Object -First 40) -join ';') }

$res | Format-List
$res | Export-Csv -LiteralPath (Join-Path $out 'p3_idsource.csv') -NoTypeInformation -Encoding utf8

# 按日期看序号连续性（events.jsonl 版）
"--- 各日 events 序号连续性（同日同前缀） ---"
$cont = @()
foreach ($g in ($ev | Group-Object { $_.id.Substring(0, $_.id.LastIndexOf('-')) } | Sort-Object Name)) {
  $nums = @($g.Group | ForEach-Object { [int]($_.id.Substring($_.id.LastIndexOf('-') + 1)) } | Sort-Object -Unique)
  $gaps = @()
  if ($nums.Count -gt 0) {
    for ($i = $nums[0]; $i -le $nums[-1]; $i++) { if ($nums -notcontains $i) { $gaps += $i } }
  }
  $cont += [pscustomobject]@{ 键 = $g.Name; 条数 = $nums.Count; 最小 = $nums[0]; 最大 = $nums[-1]; 缺号 = ($gaps -join ',') }
}
$cont | Where-Object { $_.缺号 } | Format-Table -AutoSize
"有缺号的键 = $(@($cont | Where-Object { $_.缺号 }).Count) / 总键 $($cont.Count)"
$cont | Export-Csv -LiteralPath (Join-Path $out 'p3_sequence.csv') -NoTypeInformation -Encoding utf8
