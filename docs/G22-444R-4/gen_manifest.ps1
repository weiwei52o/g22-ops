#Requires -Version 7.0
<# G22-444R-4 · gen_manifest.ps1：扫交付根 + docs\ + evidence\ 生成 MANIFEST.csv 与 SHA256SUMS.txt（排除自指与沙箱） #>
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-444R-4'
$selfRef = @('MANIFEST.csv', 'SHA256SUMS.txt', 'check_result.txt', 'selfcheck_result.txt', 'git_receipt.txt')
$rows = @(); $sums = @()
foreach ($f in @(Get-ChildItem -LiteralPath $root -File -Force | Where-Object { $_.Name -notin $selfRef } | Sort-Object Name)) {
  $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToUpper()
  $rows += [pscustomobject]@{ Path = $f.Name; Bytes = $f.Length; Sha256 = $h }
  $sums += ("{0} *{1}" -f $h, $f.Name)
}
foreach ($sub in @('docs', 'evidence')) {
  foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $root $sub) -File -Force | Sort-Object Name)) {
    $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToUpper()
    $rows += [pscustomobject]@{ Path = "$sub\$($f.Name)"; Bytes = $f.Length; Sha256 = $h }
    $sums += ("{0} *{1}\{2}" -f $h, $sub, $f.Name)
  }
}
$rows | Export-Csv -LiteralPath (Join-Path $root 'MANIFEST.csv') -NoTypeInformation -Encoding utf8
[IO.File]::WriteAllLines((Join-Path $root 'SHA256SUMS.txt'), $sums, (New-Object Text.UTF8Encoding($false)))
"MANIFEST=$($rows.Count) SUMS=$($sums.Count)"
