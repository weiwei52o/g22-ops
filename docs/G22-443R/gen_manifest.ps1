# 生成 443R 交付目录 MANIFEST.csv 与 SHA256SUMS.txt（排除自身与 logs）
#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
$R = 'D:\G22_CENTER\07_Deploy\G22-443R'
$files = @(Get-ChildItem -LiteralPath $R -Recurse -File | Where-Object {
  $_.FullName -notlike "$R\MANIFEST.csv" -and $_.FullName -notlike "$R\SHA256SUMS.txt" -and $_.FullName -notlike "$R\logs\*"
} | Sort-Object FullName)
$rows = foreach ($f in $files) {
  [pscustomobject]@{ Path = $f.FullName; Bytes = $f.Length; SHA256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash }
}
$rows | Export-Csv -LiteralPath (Join-Path $R 'MANIFEST.csv') -NoTypeInformation -Encoding utf8
$sums = foreach ($row in $rows) { '{0}  {1}' -f $row.SHA256, $row.Path }
$sums | Set-Content -LiteralPath (Join-Path $R 'SHA256SUMS.txt') -Encoding utf8
"MANIFEST: $($rows.Count) 条 / $(($rows | Measure-Object Bytes -Sum).Sum) B"
