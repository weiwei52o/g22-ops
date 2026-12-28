#Requires -Version 7.0
<#
  G22-444 生成 MANIFEST.csv 与 SHA256SUMS.txt
  范围：本目录（不含 sandbox\、不含 MANIFEST/SHA256SUMS/门禁结果文件本身）
  仅写本目录，不触碰生产。
#>
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-444')
$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding($false)
$exclude = @('MANIFEST.csv', 'SHA256SUMS.txt', 'check_result.txt', 'selfcheck_result.txt', 'mem_check_result.txt', 'mem_selfcheck_result.txt')
function Get-Category([string]$rel) {
  if ($rel -like 'evidence\*') { return 'EVIDENCE' }
  if ($rel -match '^(probe_s1|set_deny)\.ps1$') { return 'PROCESS-DO-NOT-CITE' }
  if ($rel -match '^0\d_.*\.md$' -or $rel -eq 'REPORT.md') { return 'DOC' }
  if ($rel -match '^(gen_manifest|check|selfcheck)\.ps1$') { return 'GATE' }
  if ($rel -match '^(guard_v2|id_alloc)\.ps1$') { return 'CANDIDATE-LIB' }
  if ($rel -match '^(test_|e_|p2_)') { return 'TEST-EVIDENCE-TOOL' }
  if ($rel -match '^child_') { return 'TEST-FIXTURE' }
  return 'OTHER'
}
$items = Get-ChildItem -LiteralPath $Root -File -Recurse |
  Where-Object { $_.FullName -notlike "$Root\sandbox\*" -and ($exclude -notcontains $_.Name) } |
  Sort-Object FullName
$rows = foreach ($f in $items) {
  $rel = $f.FullName.Substring($Root.Length + 1)
  [pscustomobject]@{
    RelativePath = $rel
    Bytes        = $f.Length
    SHA256       = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    Category     = (Get-Category $rel)
  }
}
$csv = ($rows | ConvertTo-Csv -NoTypeInformation) -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Root 'MANIFEST.csv'), $csv + "`r`n", $utf8)
$sums = ($rows | ForEach-Object { "$($_.SHA256)  $($_.RelativePath)" }) -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Root 'SHA256SUMS.txt'), $sums + "`r`n", $utf8)
"MANIFEST: $($rows.Count) 项"
$rows | Group-Object Category | ForEach-Object { "  {0,-22} {1}" -f $_.Name, $_.Count }
$rows | Format-Table -AutoSize | Out-String -Width 200
if ($rows.Count -lt 20) { throw "MANIFEST 项数异常：$($rows.Count)" }
