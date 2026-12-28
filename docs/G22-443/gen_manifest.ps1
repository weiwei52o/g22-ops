#Requires -Version 7.0
# G22-443 MANIFEST 生成（只读源文件，只写 MANIFEST.csv / SHA256SUMS.txt）
$ErrorActionPreference = 'Stop'
$D = 'D:\G22_CENTER\07_Deploy\G22-443'
$rows = @()
$files = Get-ChildItem -LiteralPath $D -Recurse -File |
  Where-Object { $_.Name -notin @('MANIFEST.csv', 'SHA256SUMS.txt') -and $_.FullName -notmatch '\\logs\\' }
foreach ($f in $files) {
  $rows += [pscustomobject]@{
    RelPath = $f.FullName.Substring($D.Length + 1)
    Bytes = $f.Length
    SHA256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    LastWrite = $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
  }
}
# 本轮新增/改动的外部资产（不在交付目录内，单独登记）
$ext = @(
  'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1',
  'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1',
  'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1',
  'D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md',
  'D:\g20s2\docs\G20魔改知识档案.md'
)
foreach ($p in $ext) {
  if (Test-Path -LiteralPath $p) {
    $f = Get-Item -LiteralPath $p
    $rows += [pscustomobject]@{
      RelPath = "[EXT] $p"
      Bytes = $f.Length
      SHA256 = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
      LastWrite = $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    }
  }
}
$rows | Sort-Object RelPath | Export-Csv -LiteralPath (Join-Path $D 'MANIFEST.csv') -NoTypeInformation -Encoding UTF8
$rows | Sort-Object RelPath | ForEach-Object { '{0}  {1}' -f $_.SHA256, $_.RelPath } |
  Set-Content -LiteralPath (Join-Path $D 'SHA256SUMS.txt') -Encoding utf8
"MANIFEST: $($rows.Count) 条，合计 $(($rows | Measure-Object Bytes -Sum).Sum) B"
