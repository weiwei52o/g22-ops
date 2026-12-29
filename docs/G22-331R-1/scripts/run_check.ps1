param(
    [string]$Round = 'round1',
    [switch]$SkipRemote,
    [switch]$AllowSkip,
    [string]$Deliver = 'D:\G22_CENTER\07_Deploy\G22-331R-1'
)
# G22-331R-1 runner: check -> log, then selfcheck -> log.
# Log names are built with -f formatting on purpose: string interpolation like
# "round$Round_check.log" would be parsed as $Round_check and silently collapse
# into a single shared name (a real defect from an earlier task).
$ErrorActionPreference = 'Continue'
$pwsh = (Get-Process -Id $PID).Path
$logs = Join-Path $Deliver 'logs'
if (-not (Test-Path $logs)) { New-Item -ItemType Directory -Path $logs -Force | Out-Null }
$checkLog = Join-Path $logs ('{0}_check.log' -f $Round)
$selfLog = Join-Path $logs ('{0}_selfcheck.log' -f $Round)

$checkArgs = @('-NoProfile', '-File', (Join-Path $Deliver 'scripts\check.ps1'))
if ($SkipRemote) { $checkArgs += '-SkipRemote' }
if ($AllowSkip) { $checkArgs += '-AllowSkip' }
$out = & $pwsh @checkArgs 2>&1
$rc = $LASTEXITCODE
$out | Set-Content -LiteralPath $checkLog -Encoding UTF8
Write-Host ('[run] check exit=' + $rc + ' log=' + $checkLog)
$out | Select-Object -Last 4 | ForEach-Object { Write-Host ('      ' + $_) }

$out2 = & $pwsh -NoProfile -File (Join-Path $Deliver 'scripts\selfcheck.ps1') -CheckLog $checkLog 2>&1
$rc2 = $LASTEXITCODE
$out2 | Set-Content -LiteralPath $selfLog -Encoding UTF8
Write-Host ('[run] selfcheck exit=' + $rc2 + ' log=' + $selfLog)
$out2 | Select-Object -Last 3 | ForEach-Object { Write-Host ('      ' + $_) }

if ($rc -ne 0 -or $rc2 -ne 0) { Write-Host ('[run] NOT CLEAN: check=' + $rc + ' selfcheck=' + $rc2); exit 1 }
Write-Host '[run] BOTH PASS'
exit 0
