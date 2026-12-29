param(
    [string]$Root = 'D:\G22_CENTER',
    [switch]$SkipRemote,
    [switch]$AllowSkip
)
# G22-331R-2 gate script: authorization-evidence + git evidence-chain review.
# Read-only with respect to the game server, 331R-1 artifacts, and Git history.
# Every gate prints [PASS]/[FAIL]/[SKIP] with its id; the exit code is 1 if any
# gate FAILs, or if any gate was SKIPped and -AllowSkip was not given.

$ErrorActionPreference = 'Continue'
$Deliver  = Join-Path $Root '07_Deploy\G22-331R-2'
$R1       = Join-Path $Root '07_Deploy\G22-331R-1'
$ProdFile = Join-Path $Root '05_Tools\Scripts\_tools\watch_ch01.ps1'
$git      = 'C:\Program Files\Git\cmd\git.exe'
$repo     = Join-Path $Root '04_Repository\g22-ops'
$Ev       = Join-Path $Deliver 'evidence'

$script:nPass = 0; $script:nFail = 0; $script:nSkip = 0

$placedHash  = '91C9E111AF9D260C3E1E171AEF82694E49D9907F63BC17E995B06D967672AF05'
$beforeHash  = '1874736B5F95341907C7026EEC9F6FED72FB998A24108038B050C24085B3B8F5'
$batHash     = '2B33BFC7C3A421EC71FFFA87506E6E36974ABD93411727CF24741E4566C80E76'
$taskCardSha = 'acf28e66e2b3b82c6a4e84e311692a88b8f4b901a536a3f00b9f6563a8b8d674'
$e08Sha      = 'BD09B8B944541DE2D732BF9FCB6AD4B67011A620976A8E6A1A4E62A8528D85F8'
$cA = '2c945b6b1b556666feb78e6992633778c9a57d4d'
$cB = 'f68325d2329e6eeb42683fa555c20992c0a64a61'
$cC = 'f0934c47df17ac8fbc0bbcf64c4b1f82441df24c'
$t331R1Obj = '60d897b6af15c3127c7b00a39b1993edda015c33'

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

Write-Host ('# G22-331R-2 check  host=' + $PSVersionTable.PSVersion.ToString() + '  started=' + (Get-Date -Format 's'))
Write-Host ('# deliver=' + $Deliver)

# C-01 331R-1 deliverables unchanged (its own SHA256SUMS, 23 lines)
$r1sum = Join-Path $R1 'SHA256SUMS.txt'
$r1lines = @(if (Test-Path -LiteralPath $r1sum) { Get-Content -LiteralPath $r1sum | Where-Object { $_.Trim() } })
$r1ok = 0; $r1bad = @()
foreach ($l in $r1lines) {
    if ($l -notmatch '^([0-9A-Fa-f]{64})\s+\*?(.+)$') { $r1bad += ('fmt:' + $l); continue }
    $full = Join-Path $R1 $Matches[2].Trim()
    if (-not (Test-Path -LiteralPath $full)) { $r1bad += ('missing:' + $Matches[2]); continue }
    if ((FileHash $full) -eq $Matches[1].ToUpper()) { $r1ok++ } else { $r1bad += ('hash:' + $Matches[2]) }
}
Gate 'C-01' 'G22-331R-1 deliverables unchanged (23/23 by its SHA256SUMS)' ($r1lines.Count -eq 23 -and $r1ok -eq 23 -and $r1bad.Count -eq 0) ('lines=' + $r1lines.Count + ' ok=' + $r1ok + ' bad=' + $r1bad.Count)

# C-02 production placed script / repo source / payload still identical and pinned
$repoFile = Join-Path $repo 'tools\watch_ch01.ps1'
$payload  = Join-Path $R1 'payload\05_Tools\Scripts\_tools\watch_ch01.ps1'
$hP = FileHash $ProdFile; $hR = FileHash $repoFile; $hL = FileHash $payload
Gate 'C-02' 'placed script == repo source == 331R-1 payload == pinned 91C9E111...' ($hP -eq $placedHash -and $hR -eq $placedHash -and $hL -eq $placedHash) ('prod=' + (Short7 $hP) + ' repo=' + (Short7 $hR) + ' payload=' + (Short7 $hL))

# C-03 retired old bat untouched and still absent from production paths
$batRepo = Join-Path $repo 'server_root\_deprecated\10_频道进度监视.bat'
Gate 'C-03' 'retired bat hash pinned and absent from production paths' ((FileHash $batRepo) -eq $batHash -and -not (Test-Path -LiteralPath (Join-Path $Root '01_Server\Production\10_频道进度监视.bat')) -and -not (Test-Path -LiteralPath (Join-Path $Root '05_Tools\Scripts\_tools\10_频道进度监视.bat'))) ((Short7 (FileHash $batRepo)))

# C-04 tag baseline snapshot (29 tags incl. g22-331r1-final) all unchanged locally
$tagBase = Join-Path $Ev 'E08_TAGS_BEFORE.txt'
$trows = @(if (Test-Path -LiteralPath $tagBase) { Get-Content -LiteralPath $tagBase | Where-Object { $_ -and -not $_.StartsWith('#') } })
$tmoved = @()
foreach ($r in $trows) {
    $c = $r -split '\|'
    if ($c.Count -lt 3) { continue }
    $n = $c[0].Trim(); $o = $c[1].Trim(); $p = $c[2].Trim()
    $curO = (& $git -C $repo rev-parse ('refs/tags/' + $n) 2>$null)
    $curP = (& $git -C $repo rev-parse ('refs/tags/' + $n + '^{}') 2>$null)
    if ($curO -ne $o -or $curP -ne $p) { $tmoved += $n }
}
Gate 'C-04' 'all 29 baseline tag objects unchanged locally' ($trows.Count -eq 29 -and $tmoved.Count -eq 0) ('tags=' + $trows.Count + ' moved=' + ($tmoved -join ','))

# C-05 task card copy matches vm original bytes
$tc = Join-Path $Ev 'E01_TASK_CARD_331R1.md'
Gate 'C-05' '331R-1 task card copy == vm original (sha256 acf28e66..., 3653 B)' ((FileHash $tc) -eq $taskCardSha -and (Test-Path -LiteralPath $tc) -and ((Get-Item -LiteralPath $tc).Length -eq 3653)) ('bytes=' + $(if (Test-Path $tc) { (Get-Item -LiteralPath $tc).Length } else { 0 }))

# C-06 commit chain parents A/B/C linear: parent(B)=A, parent(C)=B, parent(A)=eb6edc6
$pB = (& $git -C $repo log -1 --format='%P' $cB 2>$null); $pC = (& $git -C $repo log -1 --format='%P' $cC 2>$null)
Gate 'C-06' 'commit chain linear A<-B<-C (parent(B)=A, parent(C)=B)' ($pB -eq $cA -and $pC -eq $cB) ('parent(B)=' + (Short7 $pB) + ' parent(C)=' + (Short7 $pC))

# C-07 331R-1 E08 original preserved + copied into E04
$e08 = Join-Path $R1 'evidence\E08_THREE_END_VERIFY.txt'
$e04 = Join-Path $Ev 'E04_E08_RECEIPT.txt'
$e04txt = if (Test-Path -LiteralPath $e04) { Get-Content -LiteralPath $e04 -Raw } else { '' }
Gate 'C-07' 'E08 original hash unchanged and E04 embeds its hash' ((FileHash $e08) -eq $e08Sha -and ($e04txt -match $e08Sha.Substring(0, 16)))

# C-08 commit B has 17 files, commit C has 5 files
$nb = @(& $git -C $repo -c core.quotepath=false show --name-only --format='' $cB | Where-Object { $_.Trim() }).Count
$nc = @(& $git -C $repo -c core.quotepath=false show --name-only --format='' $cC | Where-Object { $_.Trim() }).Count
Gate 'C-08' 'commit B = 17 files, commit C = 5 files' ($nb -eq 17 -and $nc -eq 5) ('B=' + $nb + ' C=' + $nc)

# C-09 this round only adds docs/G22-331R-2/ under f0934c4..HEAD
& $git -C $repo merge-base --is-ancestor $cC HEAD
$isDesc = $LASTEXITCODE
$changed = @(& $git -C $repo -c core.quotepath=false diff --name-only ($cC + '..HEAD') | Where-Object { $_.Trim() })
$outside = @($changed | Where-Object { -not $_.StartsWith('docs/G22-331R-2/') })
Gate 'C-09' 'R-2 commits only touch docs/G22-331R-2/ (f0934c4 is ancestor of HEAD)' ($isDesc -eq 0 -and $changed.Count -gt 0 -and $outside.Count -eq 0) ('is ancestor=' + $isDesc + ' changed=' + $changed.Count + ' outside=' + $outside.Count + ' head=' + (Short7 (& $git -C $repo rev-parse HEAD)))

# C-10 protected repo paths untouched since f0934c4
$prot = @(& $git -C $repo -c core.quotepath=false diff --name-only ($cC + '..HEAD') -- tools docs/G22-331R-1 TASKS.md server_root docs/known-issues | Where-Object { $_.Trim() })
Gate 'C-10' 'tools/, docs/G22-331R-1/, TASKS.md, server_root/, known-issues untouched' ($prot.Count -eq 0) ('touched=' + $prot.Count)

# C-11 required deliverables present
$need = @('REPORT.md','AUTH_CHECK.md','GIT_CHAIN.md','E08_SCOPE.md','BEFORE_AFTER.md','ROLLBACK.md','EVIDENCE_MANIFEST.csv','SHA256SUMS.txt',
          'scripts\check.ps1','scripts\selfcheck.ps1','scripts\run_check.ps1',
          'evidence\E01_TASK_CARD_331R1.md','evidence\E02_TASK_CARD_META.txt','evidence\E03_GIT_CHAIN.txt','evidence\E04_E08_RECEIPT.txt',
          'evidence\E05_THREE_END_VERIFY.txt','evidence\E06_R1_INTEGRITY_AND_PROD.txt','evidence\E07_AUTH_SEARCH.txt','evidence\E08_TAGS_BEFORE.txt')
$miss = @($need | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Deliver $_)) })
Gate 'C-11' 'all required deliverables present' ($miss.Count -eq 0) ('missing=' + ($miss -join ','))

# C-12 EVIDENCE_MANIFEST rows verify (path exists + sha256 match)
$em = Join-Path $Deliver 'EVIDENCE_MANIFEST.csv'
$emRows = @(if (Test-Path -LiteralPath $em) { (Get-Content -LiteralPath $em | Select-Object -Skip 1) | Where-Object { $_.Trim() } })
$emBad = @()
foreach ($r in $emRows) {
    $c = $r -split ','
    if ($c.Count -lt 4) { $emBad += 'fmt'; continue }
    $f = $c[1]; $h = $c[3]
    if (-not (Test-Path -LiteralPath $f)) { $emBad += ('missing:' + $f); continue }
    if ((FileHash $f) -ne $h) { $emBad += ('hash:' + $f) }
}
Gate 'C-12' 'EVIDENCE_MANIFEST rows verify (exists + sha256)' ($emRows.Count -ge 9 -and $emBad.Count -eq 0) ('rows=' + $emRows.Count + ' bad=' + $emBad.Count)

# C-13 SHA256SUMS.txt verifies every listed file
$sumFile = Join-Path $Deliver 'SHA256SUMS.txt'
$sumLines = @(if (Test-Path -LiteralPath $sumFile) { Get-Content -LiteralPath $sumFile | Where-Object { $_.Trim() } })
$sumBad = @()
foreach ($l in $sumLines) {
    if ($l -notmatch '^([0-9A-Fa-f]{64})\s+\*(.+)$') { $sumBad += ('fmt'); continue }
    $full = Join-Path $Deliver $Matches[2].Trim()
    if (-not (Test-Path -LiteralPath $full)) { $sumBad += ('missing:' + $Matches[2]); continue }
    if ((FileHash $full) -ne $Matches[1].ToUpper()) { $sumBad += ('hash:' + $Matches[2]) }
}
Gate 'C-13' 'SHA256SUMS.txt verifies every listed file' ($sumLines.Count -ge 15 -and $sumBad.Count -eq 0) ('lines=' + $sumLines.Count + ' bad=' + $sumBad.Count)

# C-14 coverage: every non-volatile deliverable file is listed in SHA256SUMS
# volatile = self-referential manifests / gate log / logs\ directory / E09 snapshot
$volatile = @('SHA256SUMS.txt','CHECK.log','EVIDENCE_MANIFEST.csv','evidence\E09_NEW_FILES_SHA256.txt')
$all = @(Get-ChildItem -LiteralPath $Deliver -Recurse -File | ForEach-Object { $_.FullName.Substring($Deliver.Length + 1) })
$expectCov = @($all | Where-Object { $volatile -notcontains $_ -and -not $_.StartsWith('logs\') })
$listed = @($sumLines | ForEach-Object { $_.Split('*', 2)[1].Trim() })
$notCov = @($expectCov | Where-Object { $listed -notcontains $_ })
Gate 'C-14' 'SHA256SUMS covers every non-volatile deliverable file' ($notCov.Count -eq 0 -and $expectCov.Count -ge $listed.Count) ('files=' + $all.Count + ' expect=' + $expectCov.Count + ' listed=' + $listed.Count + ' missing=' + ($notCov -join ','))

# C-15 R-2 scripts contain no process/server control command
$scan = @(Get-ChildItem (Join-Path $Deliver 'scripts') -File -Filter '*.ps1' | Where-Object { $_.Name -ne 'check.ps1' })
$bad = @()
foreach ($f in $scan) {
    $tx = Get-Content -LiteralPath $f.FullName -Raw
    if ($tx -match '(?i)\b(Start-Process|Stop-Process|taskkill|Stop-Service|Start-Service|Restart-Service|Restart-Computer|shutdown)\b') { $bad += $f.Name }
}
Gate 'C-15' 'no R-2 script (except the scanner check.ps1 itself) contains a process/server control command' ($bad.Count -eq 0) ('scanned=' + $scan.Count + ' bad=' + ($bad -join ','))

# C-16 sync-conflict duplicate stays untracked and out of the tree
$tree = @(& $git -C $repo -c core.quotepath=false ls-tree -r --name-only HEAD)
$conflict = @($tree | Where-Object { $_ -match '冲突文件' })
$st = @(& $git -C $repo -c core.quotepath=false status --porcelain)
$untrackedConflict = @($st | Where-Object { $_ -match '^\?\?.*冲突文件' })
Gate 'C-16' 'conflict duplicate is untracked, absent from HEAD tree' ($conflict.Count -eq 0 -and $untrackedConflict.Count -eq 1) ('tracked conflict=' + $conflict.Count + ' untracked=' + $untrackedConflict.Count)

# C-17 conclusion tokens present in report docs
$rep = if (Test-Path (Join-Path $Deliver 'REPORT.md')) { Get-Content -LiteralPath (Join-Path $Deliver 'REPORT.md') -Raw } else { '' }
$auth = if (Test-Path (Join-Path $Deliver 'AUTH_CHECK.md')) { Get-Content -LiteralPath (Join-Path $Deliver 'AUTH_CHECK.md') -Raw } else { '' }
Gate 'C-17' 'REPORT carries PASS/BLOCKED/NOT TESTED; AUTH_CHECK carries 动作级/未点名/审批' (($rep -match 'PASS') -and ($rep -match 'BLOCKED') -and ($rep -match 'NOT TESTED') -and ($auth -match '动作级') -and ($auth -match '未点名') -and ($auth -match '审批')) ''

# C-18 three-end main equality: local == gitea(origin) == github(REST API)
if ($SkipRemote) {
    Skip 'C-18' 'local = gitea = github main' 'SkipRemote'
} else {
    $local = ((& $git -C $repo rev-parse HEAD) | Out-String).Trim()
    $gtRaw = @(& $git -C $repo ls-remote origin refs/heads/main 2>$null)
    $gt = if ($gtRaw.Count -gt 0) { ((([string]$gtRaw[0]) -split "`t") | Select-Object -First 1).Trim() } else { '' }
    $gh = ''
    try {
        $api = Invoke-RestMethod -Uri 'https://api.github.com/repos/weiwei52o/g22-ops/commits/main' -Headers @{ 'User-Agent' = 'g22-331r2-gate' } -TimeoutSec 20 -ErrorAction Stop
        $gh = ([string]$api.sha).Trim()
    } catch { $gh = '' }
    Gate 'C-18' 'local = gitea = github main' ([bool]$local -and [bool]$gt -and [bool]$gh -and $local -eq $gt -and $local -eq $gh) ('local=' + (Short7 $local) + ' gitea=' + (Short7 $gt) + ' github=' + (Short7 $gh))
}

# C-19 R-2 tag: same annotated tag object on local / origin / github, and it peels to an ancestor of HEAD
if ($SkipRemote) {
    Skip 'C-19' 'g22-331r2-final same object on three ends' 'SkipRemote'
} else {
    $lt = ((& $git -C $repo rev-parse 'refs/tags/g22-331r2-final' 2>$null) | Out-String).Trim()
    $lp = ((& $git -C $repo rev-parse 'refs/tags/g22-331r2-final^{}' 2>$null) | Out-String).Trim()
    $gtTagRaw = @(& $git -C $repo ls-remote origin 'refs/tags/g22-331r2-final' 'refs/tags/g22-331r2-final^{}' 2>$null)
    $ot = ''
    foreach ($l in $gtTagRaw) { if ($l -match 'refs/tags/g22-331r2-final$') { $ot = (($l -split "`t") | Select-Object -First 1).Trim() } }
    $ghTag = ''
    try {
        $tr = Invoke-RestMethod -Uri 'https://api.github.com/repos/weiwei52o/g22-ops/git/ref/tags/g22-331r2-final' -Headers @{ 'User-Agent' = 'g22-331r2-gate' } -TimeoutSec 20 -ErrorAction Stop
        $ghTag = ([string]$tr.object.sha).Trim()
    } catch { $ghTag = '' }
    $anc = 0
    if ($lp) { & $git -C $repo merge-base --is-ancestor $lp HEAD; $anc = $LASTEXITCODE }
    Gate 'C-19' 'g22-331r2-final same annotated tag object on three ends, peels to ancestor of HEAD' ([bool]$lt -and $lt -eq $ot -and $lt -eq $ghTag -and $anc -eq 0) ('local=' + (Short7 $lt) + ' origin=' + (Short7 $ot) + ' github=' + (Short7 $ghTag) + ' peeled=' + (Short7 $lp))
}

# C-20 g22-331r1-final still the same annotated tag object -> B (local & origin)
$l1 = ((& $git -C $repo rev-parse 'refs/tags/g22-331r1-final' 2>$null) | Out-String).Trim()
$p1 = ((& $git -C $repo rev-parse 'refs/tags/g22-331r1-final^{}' 2>$null) | Out-String).Trim()
$o1 = ''
if (-not $SkipRemote) {
    $o1raw = @(& $git -C $repo ls-remote origin 'refs/tags/g22-331r1-final' 2>$null)
    if ($o1raw.Count -gt 0) { $o1 = ((([string]$o1raw[0]) -split "`t") | Select-Object -First 1).Trim() }
}
Gate 'C-20' 'g22-331r1-final still 60d897b... -> f68325d... (local; origin when not SkipRemote)' ($l1 -eq $t331R1Obj -and $p1 -eq $cB -and ($SkipRemote -or $o1 -eq $t331R1Obj)) ('local=' + (Short7 $l1) + ' peeled=' + (Short7 $p1) + ' origin=' + (Short7 $o1))

# C-21 no stray temp files in the deliverable
$stray = @(Get-ChildItem -LiteralPath $Deliver -Recurse -File | Where-Object { $_.Name -match '(?i)(\.tmp$|\.bak$|\.orig$|~$)' })
Gate 'C-21' 'no temp/stray files in R-2 deliverable' ($stray.Count -eq 0) ('stray=' + $stray.Count)

# C-22 working tree has no modified tracked files (only the untracked conflict copy)
$stMod = @($st | Where-Object { $_ -notmatch '^\?\?' })
Gate 'C-22' 'working tree: no modified/untracked besides conflict duplicate' ($stMod.Count -eq 0) ('dirty=' + $stMod.Count)

Write-Host ''
Write-Host ('RESULT  PASS=' + $script:nPass + '  FAIL=' + $script:nFail + '  SKIP=' + $script:nSkip + '  ' + (Get-Date -Format 's'))
$rc = 0
if ($script:nFail -gt 0) { $rc = 1 }
if ($script:nSkip -gt 0 -and -not $AllowSkip) { $rc = 1 }
Write-Host ('EXIT=' + $rc)
exit $rc