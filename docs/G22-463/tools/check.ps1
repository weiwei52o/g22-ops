# G22-463 check.ps1 -- read-only gate. Writes nothing to Production.
# Usage: pwsh -NoProfile -File docs\G22-463\tools\check.ps1  (run from repo root or anywhere; uses absolute paths)
param(
  [string]$BaseDir = 'D:\G22_CENTER\07_Deploy\G22-463',
  [string]$Prod    = 'D:\G22_CENTER\01_Server\Production'
)
$ErrorActionPreference = 'Stop'
$fail = 0
function Assert($id, $cond, $msg) {
  if ($cond) { Write-Output ("PASS|{0}|{1}" -f $id, $msg) }
  else       { Write-Output ("FAIL|{0}|{1}" -f $id, $msg); $script:fail++ }
}

Write-Output ("# G22-463 CHECK start {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Write-Output ("# BaseDir={0}" -f $BaseDir)
Write-Output ("# Prod={0} (read-only)" -f $Prod)

# ---- G1: 11 deliverable docs exist and non-empty ----
$docs = 'REPORT.md','P1_CANDIDATE_MANIFEST.csv','P1_API_EVIDENCE.md','P1_CANDIDATE_APPLY.md',
        'EFFECTTOOL_INVESTIGATION.md','G419-05_ENGINE_EVIDENCE.md','AUCTION_COORDINATOR_REVIEW.md',
        'SERVER_STOP_TIMELINE.md','BLOCKED_ITEMS.md','EVIDENCE_MANIFEST.csv','SHA256SUMS.txt'
foreach ($d in $docs) {
  $p = Join-Path $BaseDir $d
  $ok = (Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p).Length -gt 200)
  $sz = if (Test-Path -LiteralPath $p) { (Get-Item -LiteralPath $p).Length } else { 'MISSING' }
  Assert ("G1:" + $d) $ok ("{0} size={1}" -f $d, $sz)
}

# ---- G2: manifest 4 rows, 12 columns ----
$mf = Import-Csv -LiteralPath (Join-Path $BaseDir 'P1_CANDIDATE_MANIFEST.csv')
Assert 'G2:rows' ($mf.Count -eq 4) ("manifest rows={0}" -f $mf.Count)
$badCols = @($mf | Where-Object { @($_.PSObject.Properties).Count -ne 12 })
Assert 'G2:cols' ($badCols.Count -eq 0) ("rows with !=12 columns={0}" -f $badCols.Count)

# ---- G3: candidate files hash == expected New ----
$exp = @{
  'candidate\ch1\comReward.mint'   = @{ H='B587E702220DFDB4073ADF7BD6E20ECBBA115EEDEB61313988B8A159A6E11B45'; B=41487 };
  'candidate\house\comReward.mint' = @{ H='B587E702220DFDB4073ADF7BD6E20ECBBA115EEDEB61313988B8A159A6E11B45'; B=41487 };
  'candidate\ch1\prop_event.mint'  = @{ H='FE7F81EFA5921F105AEE47FEDE2F214060501FFBA8FCB2B2CEA025241A72C539'; B=339304 };
  'candidate\house\prop_event.mint'= @{ H='FE7F81EFA5921F105AEE47FEDE2F214060501FFBA8FCB2B2CEA025241A72C539'; B=339304 }
}
foreach ($k in $exp.Keys) {
  $p = Join-Path $BaseDir $k
  $ok = (Test-Path -LiteralPath $p)
  if ($ok) { $ok = ((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -eq $exp[$k].H) -and ((Get-Item -LiteralPath $p).Length -eq $exp[$k].B) }
  Assert ("G3:" + $k) $ok ("{0} -> New hash/bytes match" -f $k)
}

# ---- G4/G5: production 4 targets still equal Orig, and rollback == production ----
$orig = @{
  'GameServer64_ch1\data\script\dungeon2\comReward.mint'  = '9DF69DEFCAC9051CC4E682EC63330679B91C82CB1639E37B7A62A935CEBD03AE';
  'GameServer64_ch1\data\script\Event\prop_event.mint'    = 'AEB15E7EDE528C21761146CA224F4F02CAD1862F05F94973DF23BE7CB611C526';
  'GameServer64_house\data\script\dungeon2\comReward.mint'= '9DF69DEFCAC9051CC4E682EC63330679B91C82CB1639E37B7A62A935CEBD03AE';
  'GameServer64_house\data\script\Event\prop_event.mint'  = 'AEB15E7EDE528C21761146CA224F4F02CAD1862F05F94973DF23BE7CB611C526'
}
$prodOk = 0; $rbOk = 0
foreach ($k in $orig.Keys) {
  $f = Join-Path $Prod $k
  if ((Test-Path -LiteralPath $f) -and ((Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash -eq $orig[$k])) { $prodOk++ }
  $dir = if ($k -like 'GameServer64_ch1*') { 'ch1' } else { 'house' }
  $name = Split-Path $k -Leaf
  $rb = Join-Path $BaseDir ("rollback\" + $dir + "\" + $name)
  if ((Test-Path -LiteralPath $rb) -and ((Get-FileHash -LiteralPath $rb -Algorithm SHA256).Hash -eq $orig[$k])) { $rbOk++ }
}
Assert 'G4:prodOrig' ($prodOk -eq 4) ("production 4 targets == Orig = {0}/4 (candidate NOT deployed)" -f $prodOk)
Assert 'G5:rollback' ($rbOk -eq 4) ("rollback 4 files == Orig = {0}/4" -f $rbOk)

# ---- G6: itemdb four versions unchanged ----
$iv = Import-Csv -LiteralPath (Join-Path $BaseDir 'evidence\ITEMDB_4VERSIONS.csv')
$idbOk = 0
foreach ($r in $iv) {
  if ((Test-Path -LiteralPath $r.File) -and ((Get-FileHash -LiteralPath $r.File -Algorithm SHA256).Hash -eq $r.SHA256)) { $idbOk++ }
}
Assert 'G6:itemdb' ($idbOk -eq $iv.Count -and $iv.Count -eq 4) ("itemdb unchanged = {0}/{1}" -f $idbOk, $iv.Count)

# ---- G7: FieldQuestServer.xml 7 copies unchanged (semicolon NOT deleted) ----
$fq = @(
  @{ p=Join-Path $Prod 'GameServer64_ch1\data\db\FieldQuestServer.xml';      h='B37DBC9E758B16FEE75DDC773421475C9C72AA0F0CF86493E00AB2F851DF704B'; b=17312 },
  @{ p=Join-Path $Prod 'GameServer64_house\data\db\FieldQuestServer.xml';    h='B37DBC9E758B16FEE75DDC773421475C9C72AA0F0CF86493E00AB2F851DF704B'; b=17312 },
  @{ p=Join-Path $Prod 'AuctionServer\data\db\FieldQuestServer.xml';         h='B37DBC9E758B16FEE75DDC773421475C9C72AA0F0CF86493E00AB2F851DF704B'; b=17312 },
  @{ p=Join-Path $Prod 'Coordinator64\data\db\FieldQuestServer.xml';         h='B37DBC9E758B16FEE75DDC773421475C9C72AA0F0CF86493E00AB2F851DF704B'; b=17312 },
  @{ p=Join-Path $Prod 'LoginServer64\data\db\FieldQuestServer.xml';         h='C32A436F18FF6F96619F465A18B613E0EEEE785700B1F36706792BD66B0E176C'; b=17298 },
  @{ p=Join-Path $Prod 'LoginServer64\data_2025原版\db\FieldQuestServer.xml'; h='053865E77A015913BE07AE84297DB49745BE6F0EBF9BE7EC44765AD6434311B9'; b=14286 },
  @{ p=Join-Path $Prod 'MabiPacker\G20服务端原始data\db\fieldquestserver.xml'; h='A796E253ABA0273F69E82BBC5BD68452B680C60D6504E985A0F822660F8B8345'; b=89372 }
)
$fqOk = 0
foreach ($x in $fq) {
  if ((Test-Path -LiteralPath $x.p) -and ((Get-Item -LiteralPath $x.p).Length -eq $x.b) -and ((Get-FileHash -LiteralPath $x.p -Algorithm SHA256).Hash -eq $x.h)) { $fqOk++ }
}
Assert 'G7:fieldquest' ($fqOk -eq 7) ("FieldQuestServer 7 copies unchanged = {0}/7" -f $fqOk)

# ---- G8: no server process running (task never started one) ----
$procHit = @(Get-Process | Where-Object { $_.ProcessName -match 'GameServer|NpcClient|LoginServer|Coordinator|AuctionServer|Auction$' })
Assert 'G8:noServerProc' ($procHit.Count -eq 0) ("server-like processes = {0} (0 expected)" -f $procHit.Count)

# ---- G9: no new .dmp inside the stop window ----
$dmp = @(Get-ChildItem -LiteralPath $Prod -Recurse -Include *.dmp -File -ErrorAction SilentlyContinue |
         Where-Object { $_.LastWriteTime -ge (Get-Date '2026-12-29 18:00:00') })
Assert 'G9:noDmp' ($dmp.Count -eq 0) ("dmp written >= 18:00 today = {0}" -f $dmp.Count)

# ---- G10: SHA256SUMS covers every file and every hash matches ----
$root = $BaseDir
$sums = @{}
foreach ($line in (Get-Content -LiteralPath (Join-Path $root 'SHA256SUMS.txt'))) {
  if ($line -match '^([0-9A-F]{64})  (.+)$') { $sums[$matches[2]] = $matches[1] }
}
$all = @(Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object { $_.Name -ne 'SHA256SUMS.txt' })
$miss = 0; $mismatch = 0
foreach ($f in $all) {
  $rel = $f.FullName.Substring($root.Length + 1)
  if (-not $sums.ContainsKey($rel)) { $miss++; continue }
  if ((Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash -ne $sums[$rel]) { $mismatch++ }
}
Assert 'G10:sumsCover' ($miss -eq 0 -and $sums.Count -eq $all.Count) ("files={0} entries={1} missing={2}" -f $all.Count, $sums.Count, $miss)
Assert 'G10:sumsMatch' ($mismatch -eq 0) ("hash mismatches={0}" -f $mismatch)

Write-Output ("# G22-463 CHECK end {0} FAIL={1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $fail)
exit $fail


