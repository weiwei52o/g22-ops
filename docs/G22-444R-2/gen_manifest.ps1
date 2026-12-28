#Requires -Version 7.0
<# G22-444R-2 · 生成 MANIFEST.csv 与 SHA256SUMS.txt（仅交付根与 evidence，不含 sandbox） #>
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-444R-2'
$items = @()
foreach ($f in @(Get-ChildItem -LiteralPath $root -File -Force | Sort-Object Name)) { $items += $f }
foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $root 'evidence') -File -Force | Sort-Object Name)) { $items += $f }
$rows = @()
foreach ($f in $items) {
  if ($f.Name -in @('MANIFEST.csv', 'SHA256SUMS.txt', 'check_result.txt', 'selfcheck_result.txt', 'git_receipt.txt')) { continue }
  $sha = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToUpper()
  $rel = $f.FullName.Substring($root.Length + 1)
  $rows += [pscustomobject]@{ Path = $rel; Bytes = $f.Length; Sha256 = $sha }
}
[IO.File]::WriteAllText((Join-Path $root 'MANIFEST.csv'), (($rows | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
$sums = @($rows | ForEach-Object { "$($_.Sha256)  *$($_.Path)" })
[IO.File]::WriteAllText((Join-Path $root 'SHA256SUMS.txt'), (($sums -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding($false)))
"MANIFEST items=$($rows.Count)"
