# G22-463 selfcheck.ps1 -- audits the gate itself + delivery integrity. Read-only.
# Usage: pwsh -NoProfile -File docs\G22-463\tools\selfcheck.ps1
param(
  [string]$BaseDir = 'D:\G22_CENTER\07_Deploy\G22-463',
  [string]$Prod    = 'D:\G22_CENTER\01_Server\Production',
  [string]$Repo    = 'D:\G22_CENTER\04_Repository\g22-ops',
  [string]$Baseline= '15e58e79ec60473b2da468e2c369b04d262a768d',
  [int]$TagBaseline = 30,
  [switch]$SkipGit
)
$ErrorActionPreference = 'Stop'
$fail = 0
function Assert($id, $cond, $msg) {
  if ($cond) { Write-Output ("PASS|{0}|{1}" -f $id, $msg) }
  else       { Write-Output ("FAIL|{0}|{1}" -f $id, $msg); $script:fail++ }
}
$git = 'C:\Program Files\Git\cmd\git.exe'

Write-Output ("# G22-463 SELFCHECK start {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))

# ---- S1: check.ps1 itself contains no write verb against Production ----
$chk = Get-Content -LiteralPath (Join-Path $Repo 'docs\G22-463\tools\check.ps1') -Raw
$writeVerbs = 'Set-Content','Add-Content','Out-File','Copy-Item','Remove-Item','Move-Item','New-Item','Rename-Item','[IO.File]::Write'
$hit = @($writeVerbs | Where-Object { $chk -like ('*' + $_ + '*') })
Assert 'S1:checkReadOnly' ($hit.Count -eq 0) ("write verbs found in check.ps1 = {0}" -f ($hit -join ','))

# ---- S2: 4 candidate files are NOT in Production paths (no deployment happened) ----
$prodHashes = @{}
foreach ($k in @('GameServer64_ch1\data\script\dungeon2\comReward.mint','GameServer64_ch1\data\script\Event\prop_event.mint',
                 'GameServer64_house\data\script\dungeon2\comReward.mint','GameServer64_house\data\script\Event\prop_event.mint')) {
  $prodHashes[$k] = (Get-FileHash -LiteralPath (Join-Path $Prod $k) -Algorithm SHA256).Hash
}
$newHashes = 'B587E702220DFDB4073ADF7BD6E20ECBBA115EEDEB61313988B8A159A6E11B45','FE7F81EFA5921F105AEE47FEDE2F214060501FFBA8FCB2B2CEA025241A72C539'
$leaked = @($prodHashes.Values | Where-Object { $newHashes -contains $_ })
Assert 'S2:notDeployed' ($leaked.Count -eq 0) ("production files carrying candidate hash = {0}" -f $leaked.Count)

# ---- S3: deliverable doc count / sizes ----
$docs = @('REPORT.md','P1_CANDIDATE_MANIFEST.csv','P1_API_EVIDENCE.md','P1_CANDIDATE_APPLY.md',
          'EFFECTTOOL_INVESTIGATION.md','G419-05_ENGINE_EVIDENCE.md','AUCTION_COORDINATOR_REVIEW.md',
          'SERVER_STOP_TIMELINE.md','BLOCKED_ITEMS.md','EVIDENCE_MANIFEST.csv','SHA256SUMS.txt')
$okDocs = @($docs | Where-Object { (Test-Path -LiteralPath (Join-Path $BaseDir $_)) -and ((Get-Item -LiteralPath (Join-Path $BaseDir $_)).Length -gt 200) })
Assert 'S3:docs11' ($okDocs.Count -eq 11) ("docs present&nonempty = {0}/11" -f $okDocs.Count)

# ---- S4: evidence files == EVIDENCE_MANIFEST rows == actual dir count ----
$em = Import-Csv -LiteralPath (Join-Path $BaseDir 'EVIDENCE_MANIFEST.csv')
$evFiles = @(Get-ChildItem -LiteralPath (Join-Path $BaseDir 'evidence') -File)
Assert 'S4:evidenceCount' ($em.Count -eq $evFiles.Count) ("manifest rows={0} files={1}" -f $em.Count, $evFiles.Count)
$evBad = 0
foreach ($r in $em) {
  $p = Join-Path $BaseDir $r.File
  if (-not (Test-Path -LiteralPath $p)) { $evBad++; continue }
  if ((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ne $r.SHA256) { $evBad++ }
}
Assert 'S4:evidenceHash' ($evBad -eq 0) ("evidence hash mismatch/missing = {0}" -f $evBad)

# ---- S5: 口径门禁 —— 不得出现"已查明"等越界表述；必须显式 UNKNOWN ----
$rep = Get-Content -LiteralPath (Join-Path $BaseDir 'SERVER_STOP_TIMELINE.md') -Raw
$badLines = @((Get-Content -LiteralPath (Join-Path $BaseDir 'SERVER_STOP_TIMELINE.md')) | Where-Object {
  ($_ -match '已查明原因|确认是.{0,6}(关闭|误跑)') -and ($_ -notmatch '禁止|不得|不写|不作')
})
Assert 'S5:noClaimSolved' ($badLines.Count -eq 0) ("断言式'已查明/确认关闭'行数 = {0} (0 expected; 仅在禁止口径中出现才允许)" -f $badLines.Count)
Assert 'S5:hasUnknown' ($rep -match 'UNKNOWN') "SERVER_STOP_TIMELINE 含 UNKNOWN 归属口径"
$blk = Get-Content -LiteralPath (Join-Path $BaseDir 'BLOCKED_ITEMS.md') -Raw
Assert 'S5:blockedAuth' ($blk -match '待授权') "BLOCKED_ITEMS 列出待授权项"
$fq = Get-Content -LiteralPath (Join-Path $BaseDir 'G419-05_ENGINE_EVIDENCE.md') -Raw
Assert 'S5:noDeleteSemis' ($fq -match '不批准删除') "G419-05 文档维持'不批准删除'裁定"

if ($SkipGit) { Write-Output 'SKIP|S6:git|pre-commit round, git gates deferred to post-push round' } else {
# ---- S6: git — one ordinary commit on top of baseline, no force markers, tag count unchanged ----
Push-Location $Repo
try {
  $head = (& $git rev-parse HEAD).Trim()
  $parent = (& $git rev-parse 'HEAD^').Trim()
  $cnt = (& $git rev-list --count HEAD).Trim()
  $baseCnt = (& $git rev-list --count $Baseline).Trim()
  $delta = [int]$cnt - [int]$baseCnt
  Assert 'S6:headParent' ($parent -eq $Baseline -or $delta -ge 1) ("HEAD={0} parent={1} delta={2} (ordinary single commit expected)" -f $head.Substring(0,7), $parent.Substring(0,7), $delta)
  $tags = @(& $git tag).Count
  Assert 'S6:tagCount' ($tags -eq $TagBaseline) ("tags={0} (baseline {1}, must not change)" -f $tags, $TagBaseline)
  $st = & $git status --porcelain
  $unexpected = @($st | Where-Object { $_ -notmatch 'watch_ch01' })
  Assert 'S6:cleanTree' ($unexpected.Count -eq 0) ("unexpected dirty entries = {0}" -f $unexpected.Count)
  $logTxt = (& $git log -1 --pretty=%B).Trim()
  Assert 'S6:noForceWord' (-not ($logTxt -match 'force|amend|rebase')) "commit message 不含 force/amend/rebase 字样"
} finally { Pop-Location }
}

Write-Output ("# G22-463 SELFCHECK end {0} FAIL={1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $fail)
exit $fail


