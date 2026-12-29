param(
    [string]$Deliver = 'D:\G22_CENTER\07_Deploy\G22-331R-1',
    [string]$CheckLog = ''
)
# G22-331R-1 self-check: verifies the gate run itself, the manifests, and that
# the delivered claims still hold at this moment. Read-only.
$ErrorActionPreference = 'Continue'
if ([string]::IsNullOrWhiteSpace($CheckLog)) { $CheckLog = Join-Path $Deliver 'CHECK.log' }
$sumFile = Join-Path $Deliver 'SHA256SUMS.txt'
$evFile = Join-Path $Deliver 'EVIDENCE_MANIFEST.csv'
$invFile = Join-Path $Deliver 'FILE_INVENTORY.csv'
$checkPs = Join-Path $Deliver 'scripts\check.ps1'
$prodFile = 'D:\G22_CENTER\05_Tools\Scripts\_tools\watch_ch01.ps1'
$pwsh = (Get-Process -Id $PID).Path

$nP = 0; $nF = 0
function S { param([string]$Id, [string]$Desc, [bool]$Ok, [string]$D = '') if ($Ok) { $script:nP++; Write-Host ('[PASS] ' + $Id + '  ' + $Desc + $(if ($D) { '  (' + $D + ')' } else { '' })) } else { $script:nF++; Write-Host ('[FAIL] ' + $Id + '  ' + $Desc + $(if ($D) { '  (' + $D + ')' } else { '' })) } }
function FileHash { param($f) if (Test-Path -LiteralPath $f) { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash } else { 'MISSING' } }

Write-Host ('# G22-331R-1 selfcheck  started=' + (Get-Date -Format 's') + '  check-log=' + $CheckLog)

# S-01 / S-02 gate log integrity
$cl = @(if (Test-Path $CheckLog) { Get-Content -LiteralPath $CheckLog })
$resLine = @($cl | Where-Object { $_ -match '^RESULT\s+PASS=' }) | Select-Object -Last 1
S 'S-01' 'gate log exists and carries a RESULT line' ($cl.Count -gt 10 -and [bool]$resLine) ('lines=' + $cl.Count)
$failZero = $false; $skipZero = $false; $passN = 0
if ($resLine -and $resLine -match 'PASS=(\d+)\s+FAIL=(\d+)\s+SKIP=(\d+)') {
    $passN = [int]$Matches[1]
    $failZero = ([int]$Matches[2] -eq 0)
    $skipZero = ([int]$Matches[3] -eq 0)
}
S 'S-02' 'gate log shows FAIL=0 and SKIP=0' ($failZero -and $skipZero) ($resLine)

# S-03 checksum list verifies
$sums = @(if (Test-Path $sumFile) { Get-Content -LiteralPath $sumFile | Where-Object { $_.Trim() } })
$bad = @()
foreach ($l in $sums) {
    if ($l -notmatch '^([0-9A-Fa-f]{64})\s+\*(.+)$') { $bad += 'fmt:' + $l; continue }
    $full = Join-Path $Deliver $Matches[2]
    if (-not (Test-Path -LiteralPath $full)) { $bad += 'missing:' + $Matches[2]; continue }
    if ((FileHash $full) -ne $Matches[1].ToUpper()) { $bad += 'hash:' + $Matches[2] }
}
S 'S-03' 'SHA256SUMS verifies in full' ($sums.Count -gt 5 -and $bad.Count -eq 0) ('lines=' + $sums.Count + ' bad=' + $bad.Count)

# S-04 checksum coverage vs inventory (excluding volatile meta)
$volatile = @('SHA256SUMS.txt', 'CHECK.log', 'SELFCHECK.log', 'EVIDENCE_MANIFEST.csv', 'FILE_INVENTORY.csv')
$inv = @(if (Test-Path $invFile) { (Get-Content -LiteralPath $invFile | Select-Object -Skip 1) | Where-Object { $_.Trim() } })
$expect = @($inv | ForEach-Object { ($_ -split ',')[0] } | Where-Object { $r = $_.Substring($Deliver.Length + 1); ($volatile -notcontains $r) -and ($r -notlike 'logs\*') })
$listed = @($sums | ForEach-Object { $_.Split('*', 2)[1].Trim() })
$notCovered = @($expect | Where-Object { $r = $_.Substring($Deliver.Length + 1); $listed -notcontains $r })
S 'S-04' 'checksum list covers every non-volatile file in the inventory' ($expect.Count -ge $listed.Count -and $notCovered.Count -eq 0) ('expect=' + $expect.Count + ' listed=' + $listed.Count + ' missing=' + $notCovered.Count)

# S-05 no stray temp files
$stray = @(Get-ChildItem $Deliver -Recurse -File | Where-Object { $_.Name -match '(?i)(\.tmp$|\.bak$|\.orig$|~$)' })
S 'S-05' 'no temporary/stray files in the delivery dir' ($stray.Count -eq 0) ('stray=' + $stray.Count)

# S-06 gate ids match between script and log
$src = if (Test-Path $checkPs) { Get-Content -LiteralPath $checkPs -Raw } else { '' }
$idsInScript = @([regex]::Matches($src, "Gate '(C-\d\d)'") | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$idsInLog = @([regex]::Matches(($cl -join "`n"), '\[(?:PASS|FAIL|SKIP)\]\s+(C-\d\d)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$diffIds = @(Compare-Object $idsInScript $idsInLog)
S 'S-06' 'every gate id declared in check.ps1 appears in the log' ($idsInScript.Count -ge 20 -and $diffIds.Count -eq 0) ('script=' + $idsInScript.Count + ' log=' + $idsInLog.Count)

# S-07 / S-08 rerun tests
$tlog = Join-Path $Deliver 'logs\TEST_331R1_S07_rerun.log'
$o = & $pwsh -NoProfile -File (Join-Path $Deliver 'tests\test_331R1.ps1') -LogFile $tlog 2>&1
$c = $LASTEXITCODE
$last = (Get-Content -LiteralPath $tlog -ErrorAction SilentlyContinue | Select-Object -Last 1)
S 'S-07' 'regression rerun PASS=27 FAIL=0 (exit 0)' ($c -eq 0 -and $last -match 'PASS=27\s+FAIL=0') ('exit=' + $c + ' ' + $last)
$rlog = Join-Path $Deliver 'logs\REHEARSE_ROLLBACK_S08_rerun.log'
$o2 = & $pwsh -NoProfile -File (Join-Path $Deliver 'tests\rehearse_rollback_331R1.ps1') -LogFile $rlog 2>&1
$c2 = $LASTEXITCODE
$last2 = (Get-Content -LiteralPath $rlog -ErrorAction SilentlyContinue | Select-Object -Last 1)
S 'S-08' 'rollback rehearsal rerun PASS=6 FAIL=0 (exit 0)' ($c2 -eq 0 -and $last2 -match 'PASS=6\s+FAIL=0') ('exit=' + $c2 + ' ' + $last2)

# S-09 placed file still the delivered bytes
S 'S-09' 'production placed script still has the delivered hash' ((FileHash $prodFile) -eq '91C9E111AF9D260C3E1E171AEF82694E49D9907F63BC17E995B06D967672AF05')

# S-10 evidence manifest rows verify
$em = @(if (Test-Path $evFile) { (Get-Content -LiteralPath $evFile | Select-Object -Skip 1) | Where-Object { $_.Trim() } })
$emBad = @()
foreach ($r in $em) {
    $c3 = $r -split ','
    if ($c3.Count -lt 4) { continue }
    if (-not (Test-Path -LiteralPath $c3[1])) { $emBad += 'missing:' + $c3[1]; continue }
    if ((FileHash $c3[1]) -ne $c3[3]) { $emBad += 'hash:' + $c3[1] }
}
S 'S-10' 'evidence manifest rows verify' ($em.Count -gt 10 -and $emBad.Count -eq 0) ('rows=' + $em.Count + ' bad=' + $emBad.Count)

# S-11 gate count sanity (guards against silently dropped gates)
S 'S-11' 'gate log PASS count equals declared gate count' ($passN -eq $idsInLog.Count) ('pass=' + $passN + ' ids=' + $idsInLog.Count)

Write-Host ''
Write-Host ('SELFCHECK RESULT  PASS=' + $nP + '  FAIL=' + $nF + '  ' + (Get-Date -Format 's'))
if ($nF -gt 0) { exit 1 } else { exit 0 }

