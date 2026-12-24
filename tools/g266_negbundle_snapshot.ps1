#Requires -Version 7.0
<#
G22-266 T2 / P3：负 bundle 只读快照工具（可重复执行）

用法：
  pwsh -File g266_negbundle_snapshot.ps1 -Tag before     # 开服前
  pwsh -File g266_negbundle_snapshot.ps1 -Tag after      # 关服后
  pwsh -File g266_negbundle_snapshot.ps1 -Tag adhoc      # 随时

行为：
  1) 只读 SELECT，扫描 CharItemSmall / CharItemLarge 中 bundle<0 的全部记录
  2) 输出固定字段 CSV 到 D:\G22_CENTER\05_Tools\G22_DIAG\audit\negbundle_<Tag>_<yyyyMMdd_HHmmss>.txt
  3) 若存在上一份同 Tag 或任意同目录快照，自动与最近一份做差异比对（新增/消失/数值变化/未变化）
  4) 绝不执行 INSERT/UPDATE/DELETE，绝不修改任何数据

红线：不修正、不归零、不删除、不人为制造负值、不扩大写操作范围。
#>
[CmdletBinding()]
param(
  [ValidateSet('before', 'after', 'adhoc')]
  [string]$Tag = 'adhoc'
)

$ErrorActionPreference = 'Stop'
$OutDir = 'D:\G22_CENTER\05_Tools\G22_DIAG\audit'
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

$SqlFile = Join-Path $env:TEMP 'g266_negbundle_scan.sql'
$sql = @'
SET NOCOUNT ON;
SELECT 'CharItemSmall' AS tbl, s.id AS charid, ISNULL(c.name,'') AS charname,
       s.itemID, s.itemLoc, s.pocketid, s.class, s.pos_x, s.pos_y,
       s.bundle, s.price, s.sellingprice, s.flag, s.expiration, s.update_time
FROM dbo.CharItemSmall s LEFT JOIN dbo.Character c ON c.id = s.id
WHERE s.bundle < 0
UNION ALL
SELECT 'CharItemLarge', l.id, ISNULL(c2.name,''),
       l.itemID, l.itemLoc, l.pocketid, l.class, l.pos_x, l.pos_y,
       l.bundle, l.price, l.sellingprice, l.flag, l.expiration, l.update_time
FROM dbo.CharItemLarge l LEFT JOIN dbo.Character c2 ON c2.id = l.id
WHERE l.bundle < 0
ORDER BY tbl, charid, itemID;
'@
[System.IO.File]::WriteAllText($SqlFile, $sql, (New-Object System.Text.UTF8Encoding($true)))

$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$outFile = Join-Path $OutDir ("negbundle_{0}_{1}.txt" -f $Tag, $stamp)

$raw = & sqlcmd -S '.\SQLEXPRESS' -d mabinogi -E -C -i $SqlFile -W -s"|" -f 65001 -h -1 2>&1
$rows = @()
foreach ($line in $raw) {
  $t = "$line".Trim()
  if (-not $t) { continue }
  if ($t -match '^\(|rows affected') { continue }
  $p = $t -split '\|'
  if ($p.Count -lt 15) { continue }
  $rows += [pscustomobject]@{
    tbl = $p[0]; charid = $p[1]; charname = $p[2]; itemID = $p[3]; itemLoc = $p[4]
    pocketid = $p[5]; class = $p[6]; pos_x = $p[7]; pos_y = $p[8]; bundle = $p[9]
    price = $p[10]; sellingprice = $p[11]; flag = $p[12]; expiration = $p[13]; update_time = $p[14]
  }
}

$header = "G22 负 bundle 快照 | Tag=$Tag | 采集时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') | 主机=$env:COMPUTERNAME | 库=mabinogi"
$content = @($header, "命中记录数=$($rows.Count)", '')
if ($rows.Count -eq 0) {
  $content += '（无 bundle<0 记录）'
} else {
  $content += ($rows | ConvertTo-Csv -NoTypeInformation)
}
[System.IO.File]::WriteAllLines($outFile, $content, (New-Object System.Text.UTF8Encoding($true)))

Write-Host ("快照已写出: {0}（命中 {1} 条）" -f $outFile, $rows.Count) -ForegroundColor Green

# ---- 与最近一份历史快照比对 ----
$prev = Get-ChildItem -LiteralPath $OutDir -Filter 'negbundle_*.txt' |
        Where-Object { $_.FullName -ne $outFile } |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($prev) {
  Write-Host ("对比基线: {0}" -f $prev.Name) -ForegroundColor Cyan
  $prevRows = @()
  $prevLines = Get-Content -LiteralPath $prev.FullName -Encoding UTF8
  $startIdx = ($prevLines | Select-String -Pattern '^"tbl"' | Select-Object -First 1).LineNumber
  if ($startIdx) {
    $csvText = ($prevLines[($startIdx - 1)..($prevLines.Count - 1)]) -join "`r`n"
    $prevRows = @($csvText | ConvertFrom-Csv)
  }
  $keyOf = { param($r) "$($r.tbl)|$($r.charid)|$($r.itemID)" }
  $prevMap = @{}; foreach ($r in $prevRows) { $prevMap[(& $keyOf $r)] = $r }
  $curMap  = @{}; foreach ($r in $rows)     { $curMap[(& $keyOf $r)]  = $r }

  $newOnes = @(); $gone = @(); $changed = @(); $same = 0
  foreach ($k in $curMap.Keys) {
    if (-not $prevMap.ContainsKey($k)) { $newOnes += $curMap[$k] }
    else {
      if ("$($prevMap[$k].bundle)" -ne "$($curMap[$k].bundle)") { $changed += [pscustomobject]@{ key=$k; before=$prevMap[$k].bundle; after=$curMap[$k].bundle } }
      else { $same++ }
    }
  }
  foreach ($k in $prevMap.Keys) { if (-not $curMap.ContainsKey($k)) { $gone += $prevMap[$k] } }

  $diffFile = Join-Path $OutDir ("negbundle_diff_{0}_{1}.txt" -f $Tag, $stamp)
  $d = @()
  $d += "G22 负 bundle 差异报告 | Tag=$Tag | $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
  $d += "基线=$($prev.Name)  当前=$([System.IO.Path]::GetFileName($outFile))"
  $d += ''
  $d += "新增=$($newOnes.Count)  消失=$($gone.Count)  数值变化=$($changed.Count)  未变化=$same"
  $d += ''
  $d += '--- 新增 ---'; if ($newOnes.Count) { $d += ($newOnes | ConvertTo-Csv -NoTypeInformation) } else { $d += '（无）' }
  $d += '--- 消失 ---'; if ($gone.Count) { $d += ($gone | ConvertTo-Csv -NoTypeInformation) } else { $d += '（无）' }
  $d += '--- 数值变化 ---'; if ($changed.Count) { $d += ($changed | ConvertTo-Csv -NoTypeInformation) } else { $d += '（无）' }
  [System.IO.File]::WriteAllLines($diffFile, $d, (New-Object System.Text.UTF8Encoding($true)))
  Write-Host ("差异报告: {0}" -f $diffFile) -ForegroundColor Yellow
  Write-Host ("新增={0} 消失={1} 变化={2} 未变={3}" -f $newOnes.Count, $gone.Count, $changed.Count, $same)
} else {
  Write-Host '无历史快照可比对（本次为首份基线）' -ForegroundColor DarkGray
}
