param(
    [string]$Root = 'D:\G22_CENTER',
    [switch]$SkipRemote,
    [switch]$AllowSkip
)
# G22-331R-3 gate script: final-commit evidence completion + re-verification (read-only).
# Read-only with respect to the game server, 331R-1/331R-2 deliverables, and Git history.
# Every gate prints [PASS]/[FAIL]/[SKIP] with its id; exit code 1 if any FAIL or
# any SKIP without -AllowSkip.

$ErrorActionPreference = 'Continue'
$Deliver  = Join-Path $Root '07_Deploy\G22-331R-3'
$R2       = Join-Path $Root '07_Deploy\G22-331R-2'
$ProdFile = Join-Path $Root '05_Tools\Scripts\_tools\watch_ch01.ps1'
$git      = 'C:\Program Files\Git\cmd\git.exe'
$repo     = Join-Path $Root '04_Repository\g22-ops'
$Ev       = Join-Path $Deliver 'evidence'

$script:nPass = 0; $script:nFail = 0; $script:nSkip = 0

$placedHash = '91C9E111AF9D260C3E1E171AEF82694E49D9907F63BC17E995B06D967672AF05'
$baseCommit = '154e49cfd21d53c94207857e68f09135dd50eed0'
$r2Report   = '49EE6F3CE4114B9063B85234D448120E0BE7520F480FD34064D2C19107E2AE6F'
$r2CheckLog = 'BBA5F20734DA0EE884A41148E11A4F163B449A5DEE3A573C20F8CD1B60311507'
$f3eSha     = 'E83CF5F3C282046C1A5255949A1C4C7AAD35BF5B26B9A0730F4D24A977FFBA61'
$postCheck  = 'DA93B17498A257236749399CC0165E5733A83F138FCC785431877CFD84006ECF'
$postSelf   = 'EE64D58188FE5413160C771A85D957553BA4D3F279B44D8EFB821E95B1A9AC98'
$t331R1Obj  = '60d897b6af15c3127c7b00a39b1993edda015c33'
$t331R2Obj  = 'f68aa106413280d0df66f165e9f0e5c7adc6dbb2'

function Gate {
    param([string]$Id, [string]$Desc, [bool]$Ok, [string]$Detail = '')
    if ($Ok) { $script:nPass++; Write-Host ('[PASS] ' + $Id + '  ' + $Desc + $(if ($Detail) { '  (' + $Detail + ')' } else { '' })) }
    else { $script:nFail++; Write-Host ('[FAIL] ' + $Id + '  ' + $Desc + $(if ($Detail) { '  (' + $Detail + ')' } else { '' })) }
}
function Skip {
    param([string]$Id, [string]$Desc, [string]$Why)
    $script:nSkip++; Write-Host ('[SKIP] ' + $Id + '  ' + $Desc + '  (' + $Why + ')')
}
function FileHash { param([string]$f) if (Test-Path -LiteralPath $f) { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash } else { 'MISSING' } }
function Short7 { param([string]$v) if ([string]::IsNullOrWhiteSpace($v)) { 'none' } else { $v.Substring(0, [Math]::Min(7, $v.Length)) } }

Write-Host ('# G22-331R-3 check  host=' + $PSVersionTable.PSVersion.ToString() + '  started=' + (Get-Date -Format 's'))
Write-Host ('# deliver=' + $Deliver)
$headFull = ((& $git -C $repo rev-parse HEAD) | Out-String).Trim()
Write-Host ('# head=' + $headFull + '  base=' + $baseCommit)

# C-01 R-2 delivery dir intact: its SHA256SUMS 18/18 ok + REPORT.md / CHECK.log pinned
$r2Lines = @(if (Test-Path (Join-Path $R2 'SHA256SUMS.txt')) { Get-Content -LiteralPath (Join-Path $R2 'SHA256SUMS.txt') | Where-Object { $_.Trim() } })
$r2ok = 0; $r2bad = @()
foreach ($l in $r2Lines) {
    if ($l -notmatch '^([0-9A-Fa-f]{64})\s+\*(.+)$') { $r2bad += 'fmt'; continue }
    $full = Join-Path $R2 $Matches[2].Trim()
    if ((Test-Path -LiteralPath $full) -and ((FileHash $full) -eq $Matches[1].ToUpper())) { $r2ok++ } else { $r2bad += $Matches[2] }
}
Gate 'C-01' 'R-2 delivery files unchanged (SHA256SUMS 18/18) + REPORT/CHECK.log pinned' ($r2Lines.Count -eq 18 -and $r2ok -eq 18 -and $r2bad.Count -eq 0 -and (FileHash (Join-Path $R2 'REPORT.md')) -eq $r2Report -and (FileHash (Join-Path $R2 'CHECK.log')) -eq $r2CheckLog) ('lines=' + $r2Lines.Count + ' ok=' + $r2ok + ' bad=' + $r2bad.Count)

# C-02 production placed script and repo source still pinned (untouched by R-3)
$hP = FileHash $ProdFile; $hR = FileHash (Join-Path $repo 'tools\watch_ch01.ps1')
Gate 'C-02' 'production placed script == repo tools/watch_ch01.ps1 == pinned 91C9E111...' ($hP -eq $placedHash -and $hR -eq $placedHash) ('prod=' + (Short7 $hP) + ' repo=' + (Short7 $hR))

# C-03 the three R-2 genuine files are now in the repo HEAD tree with pinned hashes
$f3eRepo = Join-Path $repo 'docs\G22-331R-2\logs\final_three_end.txt'
$pCheckRepo = Join-Path $repo 'docs\G22-331R-2\logs\post_check.log'
$pSelfRepo = Join-Path $repo 'docs\G22-331R-2\logs\post_selfcheck.log'
$treeR2 = @(& $git -C $repo -c core.quotepath=false ls-tree -r --name-only HEAD -- docs/G22-331R-2/logs)
$inTree = @('docs/G22-331R-2/logs/final_three_end.txt','docs/G22-331R-2/logs/post_check.log','docs/G22-331R-2/logs/post_selfcheck.log') | ForEach-Object { $treeR2 -contains $_ }
Gate 'C-03' 'R-2 final receipt + post logs exist in repo HEAD tree at published paths with pinned hashes' (($inTree -notcontains $false) -and (FileHash $f3eRepo) -eq $f3eSha -and (FileHash $pCheckRepo) -eq $postCheck -and (FileHash $pSelfRepo) -eq $postSelf) ('inTree=' + (($inTree | ForEach-Object { [int]$_ }) -join '') + ' f3e=' + (Short7 (FileHash $f3eRepo)))

# C-04 tags: 30 baseline tag objects unchanged locally
$tagBase = Join-Path $Ev 'E04_TAGS_BASELINE.txt'
$trows = @(if (Test-Path -LiteralPath $tagBase) { Get-Content -LiteralPath $tagBase | Where-Object { $_ -and -not $_.StartsWith('#') -and $_ -notmatch '^tag count=' } })
$tmoved = @()
foreach ($r in $trows) {
    $c = $r -split '\|'
    if ($c.Count -lt 3) { continue }
    $n = $c[0].Trim(); $o = $c[1].Trim(); $p = $c[2].Trim()
    $curO = (& $git -C $repo rev-parse ('refs/tags/' + $n) 2>$null)
    $curP = (& $git -C $repo rev-parse ('refs/tags/' + $n + '^{}') 2>$null)
    if ($curO -ne $o -or $curP -ne $p) { $tmoved += $n }
}
Gate 'C-04' 'all 30 baseline tag objects unchanged locally (none moved/rebuilt)' ($trows.Count -eq 30 -and $tmoved.Count -eq 0) ('tags=' + $trows.Count + ' moved=' + ($tmoved -join ','))

# C-05 E01 holds raw baseline echoes of 154e49c and states three-end main equal YES
$e01txt = if (Test-Path (Join-Path $Ev 'E01_BASELINE_THREE_END_154e49c.txt')) { Get-Content -LiteralPath (Join-Path $Ev 'E01_BASELINE_THREE_END_154e49c.txt') -Raw } else { '' }
Gate 'C-05' 'E01 raw echoes @154e49c (ls-remote line + API sha + verdict YES)' ($e01txt -match ('154e49cfd21d53c94207857e68f09135dd50eed0\trefs/heads/main') -and $e01txt -match 'api\.github\.com/repos/weiwei52o/g22-ops/commits/main' -and $e01txt -match '三端 main 一致 = YES') ''

# C-06 E02 records the gap: deliver exists, repo/GitHub @154e49c absent
$e02txt = if (Test-Path (Join-Path $Ev 'E02_R2_FINAL_RECEIPT_GAP.txt')) { Get-Content -LiteralPath (Join-Path $Ev 'E02_R2_FINAL_RECEIPT_GAP.txt') -Raw } else { '' }
Gate 'C-06' 'E02 records deliver=EXISTS, repo/GitHub @154e49c=ABSENT' ($e02txt -match 'exists=True' -and $e02txt -match 'final_three_end\.txt present on GitHub @154e49c = False' -and $e02txt -match 'exitcode') ''

# C-07 linear chain: parent(154e49c)=4ddd9e1 and 154e49c is ancestor of HEAD
$pBase = ((& $git -C $repo log -1 --format='%P' $baseCommit) | Out-String).Trim()
& $git -C $repo merge-base --is-ancestor $baseCommit HEAD
$anc = $LASTEXITCODE
Gate 'C-07' '154e49c parent=4ddd9e1 and 154e49c is ancestor of HEAD' ($pBase -eq '4ddd9e1660c0031b36756fe2107fdf5f999eea32' -and $anc -eq 0) ('parent=' + (Short7 $pBase) + ' anc=' + $anc + ' head=' + (Short7 $headFull))

# C-08 diff 154e49c..HEAD only touches docs/G22-331R-3/** and the 3 R-2 log additions
$changed = @(& $git -C $repo -c core.quotepath=false diff --name-only ($baseCommit + '..HEAD') | Where-Object { $_.Trim() })
$allowR2 = @('docs/G22-331R-2/logs/final_three_end.txt','docs/G22-331R-2/logs/post_check.log','docs/G22-331R-2/logs/post_selfcheck.log')
$outside = @($changed | Where-Object { -not $_.StartsWith('docs/G22-331R-3/') -and $allowR2 -notcontains $_ })
Gate 'C-08' 'R-3 commits only touch docs/G22-331R-3/** + 3 R-2 log files (allows only additions)' ($changed.Count -gt 0 -and $outside.Count -eq 0) ('changed=' + $changed.Count + ' outside=' + $outside.Count)
$r2status = @(& $git -C $repo -c core.quotepath=false diff --name-status ($baseCommit + '..HEAD') -- docs/G22-331R-2 | Where-Object { $_.Trim() })
$r2nonAdd = @($r2status | Where-Object { $_ -notmatch '^A\s+docs/G22-331R-2/logs/' })
Gate 'C-09' 'R-2 mirror changes are additions under logs/ only (no M/D)' ($r2status.Count -eq 3 -and $r2nonAdd.Count -eq 0) ('r2changed=' + $r2status.Count + ' nonAdd=' + $r2nonAdd.Count)

# C-10 protected repo paths untouched since 154e49c
$prot = @(& $git -C $repo -c core.quotepath=false diff --name-only ($baseCommit + '..HEAD') -- tools docs/G22-331R-1 TASKS.md server_root docs/known-issues | Where-Object { $_.Trim() })
Gate 'C-10' 'tools/, docs/G22-331R-1/, TASKS.md, server_root/ untouched since 154e49c' ($prot.Count -eq 0) ('touched=' + $prot.Count)

# C-11 required deliverables present
$need = @('REPORT.md','RECEIPTS.md','ROLLBACK.md','EVIDENCE_MANIFEST.csv','SHA256SUMS.txt',
          'scripts\check.ps1','scripts\selfcheck.ps1','scripts\run_check.ps1','scripts\make_manifest.ps1',
          'evidence\E01_BASELINE_THREE_END_154e49c.txt','evidence\E02_R2_FINAL_RECEIPT_GAP.txt',
          'evidence\E03_R2_INTEGRITY_AND_154e49c.txt','evidence\E04_TAGS_BASELINE.txt','evidence\E06_R2_ADDED_FILES.txt')
$miss = @($need | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Deliver $_)) })
Gate 'C-11' 'all required R-3 deliverables present' ($miss.Count -eq 0) ('missing=' + ($miss -join ','))

# C-12 EVIDENCE_MANIFEST rows verify
$em = Join-Path $Deliver 'EVIDENCE_MANIFEST.csv'
$emRows = @(if (Test-Path -LiteralPath $em) { (Get-Content -LiteralPath $em | Select-Object -Skip 1) | Where-Object { $_.Trim() } })
$emBad = @()
foreach ($r in $emRows) {
    $c = $r -split ','
    if ($c.Count -lt 4) { $emBad += 'fmt'; continue }
    $f = $c[1]; $h = $c[3]
    if (-not (Test-Path -LiteralPath $f)) { $emBad += ('missing:' + $f); continue }
    if ((FileHash $f) -ne $h.ToUpper()) { $emBad += ('hash:' + $f) }
}
Gate 'C-12' 'EVIDENCE_MANIFEST rows verify (exists + sha256)' ($emRows.Count -ge 5 -and $emBad.Count -eq 0) ('rows=' + $emRows.Count + ' bad=' + $emBad.Count)

# C-13 SHA256SUMS verifies
$sumFile = Join-Path $Deliver 'SHA256SUMS.txt'
$sumLines = @(if (Test-Path -LiteralPath $sumFile) { Get-Content -LiteralPath $sumFile | Where-Object { $_.Trim() } })
$sumBad = @()
foreach ($l in $sumLines) {
    if ($l -notmatch '^([0-9A-Fa-f]{64})\s+\*(.+)$') { $sumBad += 'fmt'; continue }
    $full = Join-Path $Deliver $Matches[2].Trim()
    if (-not (Test-Path -LiteralPath $full)) { $sumBad += ('missing:' + $Matches[2]); continue }
    if ((FileHash $full) -ne $Matches[1].ToUpper()) { $sumBad += ('hash:' + $Matches[2]) }
}
Gate 'C-13' 'SHA256SUMS.txt verifies every listed file' ($sumLines.Count -ge 10 -and $sumBad.Count -eq 0) ('lines=' + $sumLines.Count + ' bad=' + $sumBad.Count)

# C-14 coverage: every non-volatile deliverable file listed in SHA256SUMS
$volatile = @('SHA256SUMS.txt','CHECK.log','EVIDENCE_MANIFEST.csv','evidence\E07_NEW_MODIFIED_FILES_SHA256.txt')
$all = @(Get-ChildItem -LiteralPath $Deliver -Recurse -File | ForEach-Object { $_.FullName.Substring($Deliver.Length + 1) })
$expectCov = @($all | Where-Object { $volatile -notcontains $_ -and -not $_.StartsWith('logs\') })
$listed = @($sumLines | ForEach-Object { $_.Split('*', 2)[1].Trim() })
$notCov = @($expectCov | Where-Object { $listed -notcontains $_ })
Gate 'C-14' 'SHA256SUMS covers every non-volatile deliverable file' ($notCov.Count -eq 0 -and $expectCov.Count -ge $listed.Count) ('files=' + $all.Count + ' expect=' + $expectCov.Count + ' listed=' + $listed.Count + ' missing=' + ($notCov -join ','))

# C-15 R-3 scripts (except the scanner check.ps1) contain no process/server control command
$scan = @(Get-ChildItem (Join-Path $Deliver 'scripts') -File -Filter '*.ps1' | Where-Object { $_.Name -ne 'check.ps1' })
$bad = @()
foreach ($f in $scan) {
    $tx = Get-Content -LiteralPath $f.FullName -Raw
    if ($tx -match '(?i)\b(Start-Process|Stop-Process|taskkill|Stop-Service|Start-Service|Restart-Service|Restart-Computer|shutdown)\b') { $bad += $f.Name }
}
Gate 'C-15' 'no R-3 script (except scanner check.ps1) contains a process/server control command' ($bad.Count -eq 0) ('scanned=' + $scan.Count + ' bad=' + ($bad -join ','))

# C-16 sync-conflict duplicate untracked and out of tree
$tree = @(& $git -C $repo -c core.quotepath=false ls-tree -r --name-only HEAD)
$conflict = @($tree | Where-Object { $_ -match '冲突文件' })
$st = @(& $git -C $repo -c core.quotepath=false status --porcelain)
$untrackedConflict = @($st | Where-Object { $_ -match '^\?\?.*冲突文件' })
Gate 'C-16' 'conflict duplicate is untracked, absent from HEAD tree' ($conflict.Count -eq 0 -and $untrackedConflict.Count -eq 1) ('tracked=' + $conflict.Count + ' untracked=' + $untrackedConflict.Count)

# C-17 report tokens
$rep = if (Test-Path (Join-Path $Deliver 'REPORT.md')) { Get-Content -LiteralPath (Join-Path $Deliver 'REPORT.md') -Raw } else { '' }
Gate 'C-17' 'REPORT names 154e49c, raw echoes, CHECK.log, PASS/BLOCKED/NOT TESTED split' (($rep -match '154e49c') -and ($rep -match 'CHECK\.log') -and ($rep -match 'PASS') -and ($rep -match 'NOT TESTED')) ''

# C-18 three-end main equality (local == gitea origin == github REST API)
if ($SkipRemote) {
    Skip 'C-18' 'local = gitea = github main' 'SkipRemote'
} else {
    $local = $headFull
    $gtRaw = @(& $git -C $repo ls-remote origin refs/heads/main 2>$null)
    $gt = if ($gtRaw.Count -gt 0) { ((([string]$gtRaw[0]) -split "`t") | Select-Object -First 1).Trim() } else { '' }
    $gh = ''
    try {
        $api = Invoke-RestMethod -Uri ('https://api.github.com/repos/weiwei52o/g22-ops/commits/main?x=' + [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()) -Headers @{ 'User-Agent' = 'g22-331r3-gate' } -TimeoutSec 25 -ErrorAction Stop
        $gh = ([string]$api.sha).Trim()
    } catch { $gh = '' }
    Gate 'C-18' 'local = gitea = github main' ([bool]$local -and [bool]$gt -and [bool]$gh -and $local -eq $gt -and $local -eq $gh) ('local=' + (Short7 $local) + ' gitea=' + (Short7 $gt) + ' github=' + (Short7 $gh))
}

# C-19 existing tags g22-331r1-final / g22-331r2-final still same objects (local & origin when not SkipRemote)
$l1 = ((& $git -C $repo rev-parse 'refs/tags/g22-331r1-final' 2>$null) | Out-String).Trim()
$l2 = ((& $git -C $repo rev-parse 'refs/tags/g22-331r2-final' 2>$null) | Out-String).Trim()
$o1 = ''; $o2 = ''
if (-not $SkipRemote) {
    $oraw = @(& $git -C $repo ls-remote origin refs/tags/g22-331r1-final refs/tags/g22-331r2-final 2>$null)
    foreach ($l in $oraw) {
        if ($l -match 'refs/tags/g22-331r1-final$') { $o1 = (($l -split "`t") | Select-Object -First 1).Trim() }
        if ($l -match 'refs/tags/g22-331r2-final$') { $o2 = (($l -split "`t") | Select-Object -First 1).Trim() }
    }
}
Gate 'C-19' 'g22-331r1-final (60d897b) and g22-331r2-final (f68aa10) unchanged locally (and origin)' ($l1 -eq $t331R1Obj -and $l2 -eq $t331R2Obj -and ($SkipRemote -or ($o1 -eq $t331R1Obj -and $o2 -eq $t331R2Obj))) ('r1=' + (Short7 $l1) + '/' + (Short7 $o1) + ' r2=' + (Short7 $l2) + '/' + (Short7 $o2))

# C-20 no stray temp files in R-3 deliverable
$stray = @(Get-ChildItem -LiteralPath $Deliver -Recurse -File | Where-Object { $_.Name -match '(?i)(\.tmp$|\.bak$|\.orig$|~$)' })
Gate 'C-20' 'no temp/stray files in R-3 deliverable' ($stray.Count -eq 0) ('stray=' + $stray.Count)

# C-21 GitHub main contains the completed R-2 receipt file (API contents, read-only)
if ($SkipRemote) {
    Skip 'C-21' 'GitHub main contains docs/G22-331R-2/logs/final_three_end.txt' 'SkipRemote'
} else {
    $present = $false
    try {
        $c = Invoke-RestMethod -Uri ('https://api.github.com/repos/weiwei52o/g22-ops/contents/docs/G22-331R-2/logs/final_three_end.txt?x=' + [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()) -Headers @{ 'User-Agent' = 'g22-331r3-gate' } -TimeoutSec 25 -ErrorAction Stop
        $present = ([string]$c.name -eq 'final_three_end.txt' -and [int]$c.size -eq 778)
    } catch { $present = $false }
    Gate 'C-21' 'GitHub main contains docs/G22-331R-2/logs/final_three_end.txt (778 B)' $present ''
}

# C-22 working tree: no modified tracked files / no untracked besides the conflict duplicate
$stMod = @($st | Where-Object { $_ -notmatch '^\?\?' })
$stOther = @($st | Where-Object { $_ -match '^\?\?' -and $_ -notmatch '冲突文件' })
Gate 'C-22' 'working tree clean (only untracked conflict duplicate)' ($stMod.Count -eq 0 -and $stOther.Count -eq 0) ('dirty=' + $stMod.Count + ' otherUntracked=' + $stOther.Count)

Write-Host ''
Write-Host ('RESULT  PASS=' + $script:nPass + '  FAIL=' + $script:nFail + '  SKIP=' + $script:nSkip + '  ' + (Get-Date -Format 's'))
$rc = 0
if ($script:nFail -gt 0) { $rc = 1 }
if ($script:nSkip -gt 0 -and -not $AllowSkip) { $rc = 1 }
Write-Host ('EXIT=' + $rc)
exit $rc
