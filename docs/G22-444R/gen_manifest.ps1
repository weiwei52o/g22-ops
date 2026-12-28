#Requires -Version 7.0
<# G22-444R · 生成 MANIFEST.csv 与 SHA256SUMS.txt（排除 sandbox 与门禁结果文件） #>
$ErrorActionPreference = 'Stop'
$R = 'D:\G22_CENTER\07_Deploy\G22-444R'
$exclude = @('MANIFEST.csv', 'SHA256SUMS.txt', 'check_result.txt', 'selfcheck_result.txt', 'mem_check_result.txt', 'mem_selfcheck_result.txt')
$files = @(Get-ChildItem -LiteralPath $R -Recurse -File | Where-Object {
    $_.FullName -notlike "*\sandbox\*" -and ($exclude -notcontains $_.Name)
  } | Sort-Object FullName)
$rows = @()
foreach ($f in $files) {
  $rel = $f.FullName.Substring($R.Length + 1)
  $cat = switch -Regex ($f.Name) {
    '^REPORT\.md$' { 'DOC-REPORT'; break }
    '^0\d_.*\.md$' { 'DOC'; break }
    '^guard_v3\.ps1$|^txn_lib\.ps1$' { 'CANDIDATE-LIB'; break }
    '^test_p0.*\.ps1$|^test_p1.*\.ps1$|^child_.*\.ps1$|^e_gen_.*\.ps1$' { 'TEST-TOOL'; break }
    '^check\.ps1$|^selfcheck\.ps1$|^gen_manifest\.ps1$' { 'GATE'; break }
    '^git_receipt\.txt$' { 'RECEIPT'; break }
    '\.csv$' { 'EVIDENCE'; break }
    default { 'OTHER' }
  }
  $rows += [pscustomobject]@{ Path = $rel; Category = $cat; Bytes = $f.Length; SHA256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash }
}
$csv = Join-Path $R 'MANIFEST.csv'
[IO.File]::WriteAllText($csv, (($rows | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
$sums = ($rows | ForEach-Object { "$($_.SHA256)  $($_.Path)" }) -join "`r`n"
[IO.File]::WriteAllText((Join-Path $R 'SHA256SUMS.txt'), $sums + "`r`n", (New-Object Text.UTF8Encoding($false)))
"MANIFEST=$($rows.Count) FILES"
$rows | Group-Object Category | ForEach-Object { "  $($_.Name)=$($_.Count)" }
exit 0
