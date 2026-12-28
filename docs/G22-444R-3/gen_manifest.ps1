#Requires -Version 7.0
<# G22-444R-3 · gen_manifest.ps1：生成 MANIFEST.csv 与 SHA256SUMS.txt（交付根 + docs + evidence；不含 sandbox / repo-sync / 自指文件） #>
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-444R-3'
$selfRef = @('MANIFEST.csv', 'SHA256SUMS.txt', 'check_result.txt', 'selfcheck_result.txt', 'git_receipt.txt')
$items = @()
foreach ($f in @(Get-ChildItem -LiteralPath $root -File -Force | Sort-Object Name)) { $items += $f }
foreach ($sub in @('docs', 'evidence')) {
  $p = Join-Path $root $sub
  if (Test-Path -LiteralPath $p) {
    foreach ($f in @(Get-ChildItem -LiteralPath $p -File -Force | Sort-Object Name)) { $items += $f }
  }
}
$rows = @()
foreach ($f in $items) {
  $rel = $f.FullName.Substring($root.Length + 1)
  if ($f.Name -in $selfRef) { continue }
  $sha = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToUpper()
  $rows += [pscustomobject]@{ Path = $rel; Bytes = $f.Length; Sha256 = $sha }
}
[IO.File]::WriteAllText((Join-Path $root 'MANIFEST.csv'), (($rows | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
$sums = @($rows | ForEach-Object { "$($_.Sha256)  *$($_.Path)" })
[IO.File]::WriteAllText((Join-Path $root 'SHA256SUMS.txt'), (($sums -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding($false)))
"MANIFEST items=$($rows.Count)"
