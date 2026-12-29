# G22-461 交付自检（selfcheck）：校验 SHA256SUMS.txt 与报告口径
$ErrorActionPreference = 'Stop'
$Pkg = 'D:\G22_CENTER\07_Deploy\G22-461'
$pass = 0; $fail = 0
function C($cond, $name) { if ($cond) { $script:pass++; Write-Output "PASS  $name" } else { $script:fail++; Write-Output "FAIL  $name" } }
$sumFile = Join-Path $Pkg 'SHA256SUMS.txt'
$entries = @{}
foreach ($line in Get-Content -LiteralPath $sumFile) {
    if ($line -match '^([0-9A-Fa-f]{64})\s+\*?(.+)$') { $entries[($Matches[2].Trim() -replace '/','\')] = $Matches[1].ToUpper() }
}
foreach ($rel in $entries.Keys) {
    $p = Join-Path $Pkg $rel
    if (-not (Test-Path -LiteralPath $p)) { C $false "SHA256SUMS entry exists: $rel"; continue }
    $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
    C ($h -eq $entries[$rel]) "sha256 match: $rel"
}
$actual = Get-ChildItem -LiteralPath $Pkg -Recurse -File | ForEach-Object { $_.FullName.Substring($Pkg.Length + 1) } | Where-Object { $_ -notin @('SHA256SUMS.txt','logs\selfcheck.log') }
$missingInSums = @($actual | Where-Object { -not $entries.ContainsKey($_) })
C ($missingInSums.Count -eq 0) "all deliverable files listed in SHA256SUMS.txt (missing=$($missingInSums -join ','))"
$report = Get-Content -LiteralPath (Join-Path $Pkg 'REPORT.md') -Raw
$items  = Get-Content -LiteralPath (Join-Path $Pkg 'FIX_ITEMS.md') -Raw
C ($report -match 'CANDIDATE / NOT DEPLOYED') 'REPORT states CANDIDATE / NOT DEPLOYED'
C ($report -match 'NOT TESTED') 'REPORT states NOT TESTED for runtime'
C ($items -match 'comReward' -and $items -match 'prop_event' -and $items -match 'effecttool') 'FIX_ITEMS documents 3 deferred P1'
C ($report -match 'G419-05') 'REPORT covers G419-05'
C ($report -match '54 PASS / 0 FAIL') 'REPORT reports verify 54/0'
$manifest = Import-Csv -LiteralPath (Join-Path $Pkg 'EVIDENCE_MANIFEST.csv')
C ($manifest.Count -ge 20) "EVIDENCE_MANIFEST rows = $($manifest.Count)"
Write-Output "SELFCHECK_SUMMARY PASS=$pass FAIL=$fail"
if ($fail -gt 0) { exit 1 } else { exit 0 }
