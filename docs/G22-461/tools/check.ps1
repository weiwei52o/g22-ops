# G22-461 交付自检（check）：只读调用 verify.ps1 + 交付物完整性检查
$ErrorActionPreference = 'Continue'
$Pkg = 'D:\G22_CENTER\07_Deploy\G22-461'
$pass = 0; $fail = 0
function C($cond, $name) { if ($cond) { $script:pass++; Write-Output "PASS  $name" } else { $script:fail++; Write-Output "FAIL  $name" } }
$vout = & (Join-Path $Pkg 'tools\verify.ps1') 2>&1
$vcode = $LASTEXITCODE
$vout | ForEach-Object { Write-Output $_ }
C ($vcode -eq 0) 'verify.ps1 exit code 0'
C ([bool]($vout -match 'SUMMARY PASS=\d+ FAIL=0')) 'verify.ps1 SUMMARY has FAIL=0'
foreach ($f in 'REPORT.md','FIX_ITEMS.md','CORRECTION_LOG.md','payload\BUILD_SUMMARY.csv','logs\build_staged.log','logs\patch_diff.txt','logs\verify.log','logs\apply_dryrun.log','logs\rollback_dryrun.log','logs\negative_control.txt','evidence\PROD_BASELINE_SHA256.csv','evidence\fieldquest_before_after.txt') {
    C (Test-Path -LiteralPath (Join-Path $Pkg $f)) "exists: $f"
}
$sum = Import-Csv -LiteralPath (Join-Path $Pkg 'payload\BUILD_SUMMARY.csv')
C ($sum.Count -eq 7) 'payload manifest rows = 7'
C (+(Get-ChildItem -LiteralPath (Join-Path $Pkg 'payload') -Recurse -File | Where-Object { $_.Name -ne 'BUILD_SUMMARY.csv' }).Count -eq 7) 'payload staged files = 7'
C (+(Get-ChildItem -LiteralPath (Join-Path $Pkg 'rollback') -Recurse -File).Count -eq 14) 'rollback original copies = 14'
C ((Get-Content -LiteralPath (Join-Path $Pkg 'logs\negative_control.txt') -Raw) -match 'N1:' -and (Get-Content -LiteralPath (Join-Path $Pkg 'logs\negative_control.txt') -Raw) -match 'N2:') 'negative control log contains N1/N2'
C ((Get-Content -LiteralPath (Join-Path $Pkg 'logs\apply_dryrun.log') -Raw) -match 'DRYRUN_DONE') 'apply dryrun completed with no writes'
C ((Get-Content -LiteralPath (Join-Path $Pkg 'logs\rollback_dryrun.log') -Raw) -match 'DRYRUN_DONE') 'rollback dryrun completed with no writes'
Write-Output "CHECK_SUMMARY PASS=$pass FAIL=$fail"
if ($fail -gt 0) { exit 1 } else { exit 0 }