param(
    [string]$Deliver = 'D:\G22_CENTER\07_Deploy\G22-331R-3',
    [string]$CheckLog = ''
)
# G22-331R-3 self-check: verifies the gate run itself, that the gate ran at this HEAD,
# the manifests, and that the reviewed facts still hold. Read-only.
$ErrorActionPreference = 'Continue'
if ([string]::IsNullOrWhiteSpace($CheckLog)) { $CheckLog = Join-Path $Deliver 'logs\final_check.log' }
$sumFile = Join-Path $Deliver 'SHA256SUMS.txt'
$evFile  = Join-Path $Deliver 'EVIDENCE_MANIFEST.csv'
$checkPs = Join-Path $Deliver 'scripts\check.ps1'
$prodFile = 'D:\G22_CENTER\05_Tools\Scripts\_tools\watch_ch01.ps1'
$r2 = 'D:\G22_CENTER\07_Deploy\G22-331R-2'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$git = 'C:\Program Files\Git\cmd\git.exe'

$nP = 0; $nF = 0
function S { param([string]$Id, [string]$Desc, [bool]$Ok, [string]$D = '') if ($Ok) { $script:nP++; Write-Host ('[PASS] ' + $Id + '  ' + $Desc + $(if ($D) { '  (' + $D + ')' } else { '' })) } else { $script:nF++; Write-Host ('[FAIL] ' + $Id + '  ' + $Desc + $(if ($D) { '  (' + $D + ')' } else { '' })) } }
function FileHash { param($f) if (Test-Path -LiteralPath $f) { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash } else { 'MISSING' } }

Write-Host ('# G22-331R-3 selfcheck  started=' + (Get-Date -Format 's') + '  check-log=' + $CheckLog)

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
    if ($l -notmatch '^([0-9A-Fa-f]{64})\s+\*(.+)$') { $bad += 'fmt'; continue }
    $full = Join-Path $Deliver $Matches[2].Trim()
    if (-not (Test-Path -LiteralPath $full)) { $bad += ('missing:' + $Matches[2]); continue }
    if ((FileHash $full) -ne $Matches[1].ToUpper()) { $bad += ('hash:' + $Matches[2]) }
}
S 'S-03' 'SHA256SUMS verifies in full' ($sums.Count -ge 10 -and $bad.Count -eq 0) ('lines=' + $sums.Count + ' bad=' + $bad.Count)

# S-04 checksum coverage
$volatile = @('SHA256SUMS.txt','CHECK.log','EVIDENCE_MANIFEST.csv','evidence\E07_NEW_MODIFIED_FILES_SHA256.txt')
$all = @(Get-ChildItem -LiteralPath $Deliver -Recurse -File | ForEach-Object { $_.FullName.Substring($Deliver.Length + 1) })
$expectCov = @($all | Where-Object { $volatile -notcontains $_ -and -not $_.StartsWith('logs\') })
$listed = @($sums | ForEach-Object { $_.Split('*', 2)[1].Trim() })
$notCov = @($expectCov | Where-Object { $listed -notcontains $_ })
S 'S-04' 'checksum list covers every non-volatile file' ($notCov.Count -eq 0) ('expect=' + $expectCov.Count + ' listed=' + $listed.Count + ' missing=' + ($notCov -join ','))

# S-05 no stray temp files
$stray = @(Get-ChildItem $Deliver -Recurse -File | Where-Object { $_.Name -match '(?i)(\.tmp$|\.bak$|\.orig$|~$)' })
S 'S-05' 'no temporary/stray files in the delivery dir' ($stray.Count -eq 0) ('stray=' + $stray.Count)

# S-06 gate ids declared in check.ps1 match log
$src = if (Test-Path $checkPs) { Get-Content -LiteralPath $checkPs -Raw } else { '' }
$idsInScript = @([regex]::Matches($src, "Gate '(C-\d\d)'") | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$idsInLog = @([regex]::Matches(($cl -join "`n"), '\[(?:PASS|FAIL|SKIP)\]\s+(C-\d\d)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$diffIds = @(Compare-Object $idsInScript $idsInLog)
S 'S-06' 'every gate id declared in check.ps1 appears in the log' ($idsInScript.Count -ge 20 -and $diffIds.Count -eq 0) ('script=' + $idsInScript.Count + ' log=' + $idsInLog.Count)

# S-07 evidence manifest rows verify
$em = @(if (Test-Path $evFile) { (Get-Content -LiteralPath $evFile | Select-Object -Skip 1) | Where-Object { $_.Trim() } })
$emBad = @()
foreach ($r in $em) {
    $c3 = $r -split ','
    if ($c3.Count -lt 4) { continue }
    if (-not (Test-Path -LiteralPath $c3[1])) { $emBad += ('missing:' + $c3[1]); continue }
    if ((FileHash $c3[1]) -ne $c3[3].ToUpper()) { $emBad += ('hash:' + $c3[1]) }
}
S 'S-07' 'evidence manifest rows verify' ($em.Count -ge 5 -and $emBad.Count -eq 0) ('rows=' + $em.Count + ' bad=' + $emBad.Count)

# S-08 placed production script still the delivered bytes
S 'S-08' 'production placed script still has pinned hash 91C9E111...' ((FileHash $prodFile) -eq '91C9E111AF9D260C3E1E171AEF82694E49D9907F63BC17E995B06D967672AF05')

# S-09 R-2 delivery files still verify 18/18
$r2lines = @(Get-Content -LiteralPath (Join-Path $r2 'SHA256SUMS.txt') | Where-Object { $_.Trim() })
$r2ok = 0
foreach ($l in $r2lines) {
    if ($l -match '^([0-9A-Fa-f]{64})\s+\*(.+)$') { $full = Join-Path $r2 $Matches[2].Trim(); if ((Test-Path -LiteralPath $full) -and ((FileHash $full) -eq $Matches[1].ToUpper())) { $r2ok++ } }
}
S 'S-09' 'G22-331R-2 delivery files still verify 18/18' ($r2ok -eq 18) ('ok=' + $r2ok)

# S-10 PASS count equals declared gate count
S 'S-10' 'gate log PASS count equals declared gate count' ($passN -eq $idsInLog.Count -and $passN -eq $idsInScript.Count) ('pass=' + $passN + ' ids=' + $idsInLog.Count)

# S-11 gate log header head == current HEAD (dual check really ran at this commit)
$headLog = @($cl | Where-Object { $_ -match '^# head=' }) | Select-Object -First 1
$headNow = ((& $git -C $repo rev-parse HEAD) | Out-String).Trim()
$headOk = ($headLog -and $headLog -match ('^# head=([0-9a-f]{40})') -and $Matches[1] -eq $headNow)
S 'S-11' 'gate log header HEAD equals current git HEAD' ([bool]$headOk) ('log=' + $(if ($headLog) { $headLog.Substring(7, 7) } else { 'none' }) + ' now=' + $headNow.Substring(0, 7))

# S-12 R-2 final receipt exists in repo tree with pinned hash and E01 raw echo present
$f3e = FileHash (Join-Path $repo 'docs\G22-331R-2\logs\final_three_end.txt')
$e01 = if (Test-Path (Join-Path $Deliver 'evidence\E01_BASELINE_THREE_END_154e49c.txt')) { Get-Content -LiteralPath (Join-Path $Deliver 'evidence\E01_BASELINE_THREE_END_154e49c.txt') -Raw } else { '' }
S 'S-12' 'repo has final_three_end.txt (pinned) and E01 raw echo says three-end YES' ($f3e -eq 'E83CF5F3C282046C1A5255949A1C4C7AAD35BF5B26B9A0730F4D24A977FFBA61' -and $e01 -match '三端 main 一致 = YES') ('repo=' + $f3e.Substring(0, 7))

Write-Host ''
Write-Host ('SELFCHECK RESULT  PASS=' + $nP + '  FAIL=' + $nF + '  ' + (Get-Date -Format 's'))
if ($nF -gt 0) { exit 1 } else { exit 0 }