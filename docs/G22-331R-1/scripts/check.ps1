param(
    [string]$Root = 'D:\G22_CENTER',
    [switch]$SkipRemote,
    [switch]$AllowSkip
)
# G22-331R-1 gate script. Read-only with respect to the game server.
# Every gate prints [PASS]/[FAIL]/[SKIP] with its id; the exit code is 1 if any
# gate FAILs, or if any gate was SKIPped and -AllowSkip was not given.

$ErrorActionPreference = 'Continue'
$Deliver = Join-Path $Root '07_Deploy\G22-331R-1'
$ProdDir = Join-Path $Root '05_Tools\Scripts\_tools'
$ProdFile = Join-Path $ProdDir 'watch_ch01.ps1'
$RepoFile = Join-Path $Root '04_Repository\g22-ops\tools\watch_ch01.ps1'
$Payload = Join-Path $Deliver 'payload\05_Tools\Scripts\_tools\watch_ch01.ps1'
$Backup = Join-Path $Deliver 'BACKUP\watch_ch01.ps1_before'
$Ev = Join-Path $Deliver 'evidence'
$git = 'C:\Program Files\Git\cmd\git.exe'
$repo = Join-Path $Root '04_Repository\g22-ops'

$script:nPass = 0; $script:nFail = 0; $script:nSkip = 0
$placedHash = '91C9E111AF9D260C3E1E171AEF82694E49D9907F63BC17E995B06D967672AF05'
$placedBytes = 18783
$beforeHash = '1874736B5F95341907C7026EEC9F6FED72FB998A24108038B050C24085B3B8F5'
$batHash = '2B33BFC7C3A421EC71FFFA87506E6E36974ABD93411727CF24741E4566C80E76'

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

Write-Host ('# G22-331R-1 check  host=' + $PSVersionTable.PSVersion.ToString() + '  started=' + (Get-Date -Format 's'))
Write-Host ('# deliver=' + $Deliver)

# C-01 payload
Gate 'C-01' 'payload copy exists and matches pinned hash' ((FileHash $Payload) -eq $placedHash -and (Test-Path -LiteralPath $Payload)) ('bytes=' + $(if (Test-Path $Payload) { (Get-Item $Payload).Length } else { 'n/a' }))

# C-02 production placement
Gate 'C-02' 'production 05_Tools\Scripts\_tools\watch_ch01.ps1 placed with pinned hash' ((Test-Path -LiteralPath $ProdFile) -and ((FileHash $ProdFile) -eq $placedHash)) ('bytes=' + $(if (Test-Path $ProdFile) { (Get-Item $ProdFile).Length } else { 'n/a' }))

# C-03 repository source == payload
Gate 'C-03' 'repository tools\watch_ch01.ps1 equals payload byte-for-byte' ((FileHash $RepoFile) -eq (FileHash $Payload))

# C-04 / C-05 production directory diff
$after = @(if (Test-Path (Join-Path $Ev 'E02_PROD_TOOLS_AFTER.txt')) { Get-Content -LiteralPath (Join-Path $Ev 'E02_PROD_TOOLS_AFTER.txt') })
$before = @(if (Test-Path (Join-Path $Ev 'E01_PROD_TOOLS_BEFORE.txt')) { Get-Content -LiteralPath (Join-Path $Ev 'E01_PROD_TOOLS_BEFORE.txt') })
Gate 'C-04' 'after snapshot has 26 files (before 25 + 1)' ($after.Count -eq 26 -and $before.Count -eq 25) ('before=' + $before.Count + ' after=' + $after.Count)
$bmap = @{}; foreach ($l in $before) { $bmap[($l -split "`t")[0]] = $l }
$amap = @{}; foreach ($l in $after) { $amap[($l -split "`t")[0]] = $l }
$added = @($amap.Keys | Where-Object { -not $bmap.ContainsKey($_) })
$removed = @($bmap.Keys | Where-Object { -not $amap.ContainsKey($_) })
$changed = @($amap.Keys | Where-Object { $bmap.ContainsKey($_) -and $bmap[$_] -ne $amap[$_] })
Gate 'C-05' 'diff is exactly one added file, zero removed, zero content change' ($added.Count -eq 1 -and $removed.Count -eq 0 -and $changed.Count -eq 0 -and $added[0] -like '*watch_ch01.ps1*') ('+1 / -0 / ~0')

# C-06 syntax
$tok = $null; $err = $null
if (Test-Path $ProdFile) { [void][System.Management.Automation.Language.Parser]::ParseFile($ProdFile, [ref]$tok, [ref]$err) }
Gate 'C-06' 'placed script parses with 0 syntax errors' (@($err).Count -eq 0) ('errors=' + @($err).Count)

$ptext = if (Test-Path $ProdFile) { Get-Content -LiteralPath $ProdFile -Raw } else { '' }

# C-07 no process control
Gate 'C-07' 'placed script has no process control command' (-not ($ptext -match '(?i)\b(Start-Process|Stop-Process|taskkill|Stop-Service|Start-Service|Restart-Service)\b'))

# C-08 no legacy junction path
$legacy = @($ptext -split "`n" | Where-Object { $_ -match '^\s*\$Log\s*=' -and ($_ -match '_tools|_newshop|server_yd') })
Gate 'C-08' 'no $Log assignment depends on _tools/_newshop/server_yd; no old bat path literal' ((-not ($ptext -match [regex]::Escape('D:\g22\_tools\watch_ch01.ps1'))) -and $legacy.Count -eq 0)

# C-09 default log path
$resolved = ''
try {
    $sb = [scriptblock]::Create('. "' + $ProdFile + '"; Resolve-WatchLogPath')
    $resolved = & $sb
} catch { $resolved = 'ERROR: ' + $_.Exception.Message }
Gate 'C-09' 'default log path resolves to Production CH1 Log' ($resolved -eq 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\Log') ('resolved=' + $resolved)

# C-10 / C-11 runtime exit codes (read-only, temp path, 1 loop, 0 sleep)
$missing = Join-Path $env:TEMP ('g22_331r1_gate_' + [guid]::NewGuid().ToString('N'))
$pwsh = (Get-Process -Id $PID).Path
$o1 = & $pwsh -NoProfile -File $ProdFile -LogPath $missing -Loops 1 -PollSeconds 0 2>&1
$e1 = $LASTEXITCODE
$t1 = (($o1 | ForEach-Object { [string]$_ }) -join "`n")
Gate 'C-10' 'missing log dir -> exit 3 with [error]' ($e1 -eq 3 -and $t1 -match '\[error\] log directory not found') ('exit=' + $e1)
$o2 = & $pwsh -NoProfile -File $ProdFile -LogPath $missing -Loops 1 -PollSeconds 0 -AllowMissingLog 2>&1
$e2 = $LASTEXITCODE
$t2 = (($o2 | ForEach-Object { [string]$_ }) -join "`n")
Gate 'C-11' '-AllowMissingLog -> exit 0 with [warn], no [error]' ($e2 -eq 0 -and $t2 -match '\[warn\] log directory not found' -and -not ($t2 -match '\[error\] log directory not found')) ('exit=' + $e2)

# C-12 / C-13 test logs
$tlog = Join-Path $Deliver 'logs\TEST_331R1.log'
$tline = if (Test-Path $tlog) { (Get-Content -LiteralPath $tlog | Select-Object -Last 1) } else { '' }
Gate 'C-12' 'regression log shows PASS=27 FAIL=0' ($tline -match 'PASS=27\s+FAIL=0') ('last=' + $tline)
$rlog = Join-Path $Deliver 'logs\REHEARSE_ROLLBACK_331R1.log'
$rline = if (Test-Path $rlog) { (Get-Content -LiteralPath $rlog | Select-Object -Last 1) } else { '' }
Gate 'C-13' 'rollback rehearsal log shows PASS=6 FAIL=0' ($rline -match 'PASS=6\s+FAIL=0') ('last=' + $rline)

# C-14 retired bat untouched and not restored
$bat = Join-Path $repo 'server_root\_deprecated\10_频道进度监视.bat'
$prodRootBat = Join-Path $Root '01_Server\Production\10_频道进度监视.bat'
Gate 'C-14' 'retired bat keeps pinned hash and is absent from production' ((FileHash $bat) -eq $batHash -and -not (Test-Path $prodRootBat) -and -not (Test-Path (Join-Path $Root '01_Server\Production\GameServer64_ch1\10_频道进度监视.bat')) -and -not (Test-Path (Join-Path $ProdDir '10_频道进度监视.bat')))

# C-15 README status updated
$rm = Join-Path $repo 'server_root\_deprecated\README.md'
$rmText = if (Test-Path $rm) { Get-Content -LiteralPath $rm -Raw } else { '' }
Gate 'C-15' 'deprecated README records the G22-331R-1 placement status' ($rmText -match 'G22-331R-1' -and $rmText -match '91C9E111')

# C-16 production P hashes
$e6 = @(if (Test-Path (Join-Path $Ev 'E06_PROD_P_HASHES.txt')) { Get-Content -LiteralPath (Join-Path $Ev 'E06_PROD_P_HASHES.txt') | Where-Object { $_ -match '^P-' } })
$diff = @($e6 | Where-Object { $_ -notmatch 'SAME$' })
Gate 'C-16' 'P-11..P-19 all SAME as G22-460R-2 baseline' ($e6.Count -eq 9 -and $diff.Count -eq 0) ('rows=' + $e6.Count + ' diff=' + $diff.Count)

# C-17 required deliverables
$need = @('REPORT.md','CHANGELOG.md','FILE_INVENTORY.csv','EVIDENCE_MANIFEST.csv','SHA256SUMS.txt','ROLLBACK.md',
          'payload\05_Tools\Scripts\_tools\watch_ch01.ps1','scripts\apply_331R1.ps1','scripts\rollback_331R1.ps1',
          'tests\test_331R1.ps1','tests\rehearse_rollback_331R1.ps1')
$miss = @($need | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Deliver $_)) })
Gate 'C-17' 'all required deliverables present' ($miss.Count -eq 0) ('missing=' + ($miss -join ','))

# C-18 evidence manifest rows verifiable
$em = Join-Path $Deliver 'EVIDENCE_MANIFEST.csv'
$emRows = @(if (Test-Path $em) { (Get-Content -LiteralPath $em | Select-Object -Skip 1) | Where-Object { $_.Trim() } })
$emBad = @()
foreach ($r in $emRows) {
    $c = $r -split ','
    if ($c.Count -lt 3) { continue }
    $f = $c[1]; $h = $c[3]
    if (-not (Test-Path -LiteralPath $f)) { $emBad += $f + ' (missing)'; continue }
    if ((FileHash $f) -ne $h) { $emBad += $f + ' (hash)' }
}
Gate 'C-18' 'every EVIDENCE_MANIFEST row exists with matching SHA256' ($emRows.Count -gt 0 -and $emBad.Count -eq 0) ('rows=' + $emRows.Count + ' bad=' + $emBad.Count)

# C-19 SHA256SUMS
$sumFile = Join-Path $Deliver 'SHA256SUMS.txt'
$sumLines = @(if (Test-Path $sumFile) { Get-Content -LiteralPath $sumFile | Where-Object { $_.Trim() } })
$sumBad = @()
foreach ($l in $sumLines) {
    if ($l -notmatch '^([0-9A-Fa-f]{64})\s+\*(.+)$') { $sumBad += 'format: ' + $l; continue }
    $h = $Matches[1]; $rel = $Matches[2].Trim()
    $full = Join-Path $Deliver $rel
    if (-not (Test-Path -LiteralPath $full)) { $sumBad += 'missing: ' + $rel; continue }
    if ((FileHash $full) -ne $h.ToUpper()) { $sumBad += 'hash: ' + $rel }
}
Gate 'C-19' 'SHA256SUMS.txt verifies every listed file' ($sumLines.Count -gt 0 -and $sumBad.Count -eq 0) ('lines=' + $sumLines.Count + ' bad=' + $sumBad.Count)

# C-20 FILE_INVENTORY
$fi = Join-Path $Deliver 'FILE_INVENTORY.csv'
$fiRows = @(if (Test-Path $fi) { (Get-Content -LiteralPath $fi | Select-Object -Skip 1) | Where-Object { $_.Trim() } })
$fiBad = @($fiRows | ForEach-Object { ($_ -split ",")[0] } | Where-Object { $_ -and -not (Test-Path -LiteralPath $_) })
Gate 'C-20' 'FILE_INVENTORY.csv rows all exist on disk' ($fiRows.Count -gt 0 -and $fiBad.Count -eq 0) ('rows=' + $fiRows.Count + ' missing=' + $fiBad.Count)

# C-21 conflict duplicate must stay untracked
$tracked = @(& $git -C $repo ls-tree -r --name-only HEAD -- tools) 
$conflictTracked = @($tracked | Where-Object { $_ -match '冲突文件' })
Gate 'C-21' 'sync-conflict duplicate is not tracked in HEAD' ($conflictTracked.Count -eq 0) ('tracked tools files=' + $tracked.Count)

# C-22 changed paths whitelist
$headMsg = (& $git -C $repo log -1 --format='%s')
$isTaskCommit = ($headMsg -match '331R-1')
if ($isTaskCommit) {
    $tp = @(& $git -C $repo -c core.quotepath=false show --name-only --format= HEAD)
} else {
    $tp = @(& $git -C $repo -c core.quotepath=false status --porcelain | Where-Object { $_ -notmatch '^\?\?' } | ForEach-Object { $_.Substring(3).Trim() })
}
$allowedPrefix = @('docs/G22-331R-1/', 'tools/watch_ch01.ps1', 'TASKS.md', 'docs/known-issues/01-已知问题登记表.md', 'server_root/_deprecated/README.md')
$viol = @($tp | Where-Object { $p = $_.Trim(); if (-not $p) { return $false }; $ok = $false; foreach ($a in $allowedPrefix) { if ($p -eq $a -or $p.StartsWith($a)) { $ok = $true } }; -not $ok })
Gate 'C-22' 'changed paths stay inside the task whitelist' ($viol.Count -eq 0) ('mode=' + $(if ($isTaskCommit) { 'HEAD-commit' } else { 'working-tree' }) + ' paths=' + $tp.Count + ' viol=' + ($viol -join ';'))

# C-23 old tags unmoved
$e5 = @(if (Test-Path (Join-Path $Ev 'E05_GIT_REFS.txt')) { Get-Content -LiteralPath (Join-Path $Ev 'E05_GIT_REFS.txt') | Where-Object { $_ -match '^\S+ \| [0-9a-f]{40}$' } })
$tagBad = @()
foreach ($l in $e5) {
    $n = ($l -split '\|')[0].Trim(); $o = ($l -split '\|')[1].Trim()
    if ($n -eq 'g22-331r1-final') { continue }
    $cur = (& $git -C $repo rev-parse ('refs/tags/' + $n) 2>$null)
    if ($cur -ne $o) { $tagBad += $n }
}
Gate 'C-23' 'every pre-existing tag object is unchanged' ($e5.Count -ge 20 -and $tagBad.Count -eq 0) ('tags=' + $e5.Count + ' moved=' + ($tagBad -join ','))

# C-24 three-end main equality
if ($SkipRemote) {
    Skip 'C-24' 'local = gitea = github main' 'SkipRemote'
} else {
    $local = (& $git -C $repo rev-parse HEAD)
    $gtRaw = @(& $git -C $repo ls-remote origin refs/heads/main 2>$null)
    $gt = if ($gtRaw.Count -gt 0) { (([string]$gtRaw[0]) -split "`t") | Select-Object -First 1 } else { '' }
    $gh = ''
    foreach ($ip in @('140.82.113.4', '140.82.112.4', '140.82.114.4', '140.82.121.4')) {
        $opt = 'http.curloptResolve=github.com:443:' + $ip
        $ghRaw = @(& $git -C $repo -c http.version=HTTP/1.1 -c $opt ls-remote github refs/heads/main 2>$null)
        if ($ghRaw.Count -gt 0) { $gh = (([string]$ghRaw[0]) -split "`t") | Select-Object -First 1; break }
    }
    Gate 'C-24' 'local = gitea = github main' ([bool]$local -and [bool]$gt -and [bool]$gh -and $local -eq $gt -and $local -eq $gh) ('local=' + (Short7 $local) + ' gitea=' + (Short7 $gt) + ' github=' + (Short7 $gh))
}

# C-25 task scripts contain no server control
$scan = @(Get-ChildItem (Join-Path $Deliver 'scripts') -File -Filter '*.ps1') + @(Get-ChildItem (Join-Path $Deliver 'tests') -File -Filter '*.ps1') | Where-Object { $_.Name -notin @('check.ps1','test_331R1.ps1') }
$bad = @()
foreach ($f in $scan) {
    $tx = Get-Content -LiteralPath $f.FullName -Raw
    if ($tx -match '(?i)\b(Start-Process|Stop-Process|taskkill|Stop-Service|Start-Service|Restart-Service|Restart-Computer|shutdown)\b') { $bad += $f.Name }
}
Gate 'C-25' 'no task script contains a server/process control command' ($bad.Count -eq 0) ('scanned=' + $scan.Count + ' bad=' + ($bad -join ','))

# C-26 before-backup preserved and differs from placed file
Gate 'C-26' 'pre-task backup preserved (12396 B, pinned hash) and differs from placed file' ((Test-Path $Backup) -and ((FileHash $Backup) -eq $beforeHash) -and ((Get-Item $Backup).Length -eq 12396) -and ((FileHash $Backup) -ne (FileHash $ProdFile)))

Write-Host ''
Write-Host ('RESULT  PASS=' + $script:nPass + '  FAIL=' + $script:nFail + '  SKIP=' + $script:nSkip + '  ' + (Get-Date -Format 's'))
$rc = 0
if ($script:nFail -gt 0) { $rc = 1 }
if ($script:nSkip -gt 0 -and -not $AllowSkip) { $rc = 1 }
Write-Host ('EXIT=' + $rc)
exit $rc



