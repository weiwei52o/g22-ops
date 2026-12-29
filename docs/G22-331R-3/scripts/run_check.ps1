param(
    [string]$Round = 'final',
    [switch]$SkipRemote,
    [switch]$AllowSkip,
    [string]$Deliver = 'D:\G22_CENTER\07_Deploy\G22-331R-3'
)
# G22-331R-3 runner: check -> log, then selfcheck -> log.
# Use a fresh -Round name each time so previous logs are never overwritten.
$ErrorActionPreference = 'Continue'
$pwsh = (Get-Process -Id $PID).Path
$git = 'C:\Program Files\Git\cmd\git.exe'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$logs = Join-Path $Deliver 'logs'
if (-not (Test-Path $logs)) { New-Item -ItemType Directory -Path $logs -Force | Out-Null }
$checkLog = Join-Path $logs ('{0}_check.log' -f $Round)
$selfLog  = Join-Path $logs ('{0}_selfcheck.log' -f $Round)

$head = ((& $git -C $repo rev-parse HEAD) | Out-String).Trim()
$porc = @(& $git -C $repo -c core.quotepath=false status --porcelain)
Write-Host ('[run] round=' + $Round + '  head=' + $head + '  porcelainLines=' + $porc.Count)
$porc | ForEach-Object { Write-Host ('      wt| ' + $_) }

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