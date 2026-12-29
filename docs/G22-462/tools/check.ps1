# G22-462 check.ps1  -- read-only gate. Writes nothing to Production.
# Usage: powershell -File tools\check.ps1
param(
  [string]$BaseDir = 'D:\G22_CENTER\07_Deploy\G22-462',
  [string]$Prod    = 'D:\G22_CENTER\01_Server\Production'
)
$ErrorActionPreference = 'Stop'
$fail = 0
function Assert($id, $cond, $msg) {
  if ($cond) { Write-Output ("PASS|{0}|{1}" -f $id, $msg) }
  else       { Write-Output ("FAIL|{0}|{1}" -f $id, $msg); $script:fail++ }
}

Write-Output ("# G22-462 CHECK start {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Write-Output ("# BaseDir={0}" -f $BaseDir)
Write-Output ("# Prod={0} (read-only)" -f $Prod)

# G1 five main docs exist and are non-empty
$docs = 'REPORT.md','OPEN_ISSUES.csv','NEXT_FIX_PLAN.md','BLOCKED_ITEMS.md','EVIDENCE_MANIFEST.csv'
foreach ($d in $docs) {
  $p = Join-Path $BaseDir $d
  $ok = (Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p).Length -gt 200)
  Assert "G1:$d" $ok ("{0} size={1}" -f $d, $(if (Test-Path -LiteralPath $p) { (Get-Item -LiteralPath $p).Length } else { 'MISSING' }))
}

# G2 OPEN_ISSUES.csv: >=20 data rows, 12 columns each
$oi = Import-Csv -LiteralPath (Join-Path $BaseDir 'OPEN_ISSUES.csv')
Assert 'G2:rows' ($oi.Count -ge 20) ("OPEN_ISSUES rows={0}" -f $oi.Count)
$badCols = @($oi | Where-Object { @($_.PSObject.Properties).Count -ne 12 })
Assert 'G2:cols' ($badCols.Count -eq 0) ("rows with !=12 columns={0}" -f $badCols.Count)

# G3 evidence dir has >=9 files
$ev = @(Get-ChildItem -LiteralPath (Join-Path $BaseDir 'evidence') -File)
Assert 'G3:evidence' ($ev.Count -ge 9) ("evidence files={0}" -f $ev.Count)

# G4 production zero-write after 19:00 today
$cut = Get-Date '2026-12-29 19:00:00'
$touched = @(Get-ChildItem -LiteralPath $Prod -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $cut })
Assert 'G4:zeroWrite' ($touched.Count -eq 0) ("prod files modified >= 19:00 = {0}" -f $touched.Count)
if ($touched.Count -gt 0) { $touched | Select-Object -First 5 | ForEach-Object { Write-Output ("  detail|{0}|{1}" -f $_.LastWriteTime, $_.FullName) } }

# G5-G6 12 R-1 targets still equal R-3 after-hash
$ah = Import-Csv -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-461R-3\evidence\AFTER_HASHES.csv'
$okCount = 0
foreach ($r in $ah) {
  $f = Join-Path (Join-Path $Prod $r.Server) $r.Rel
  if (-not (Test-Path -LiteralPath $f)) { continue }
  if (((Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash) -eq $r.AfterSHA256) { $okCount++ }
}
Assert 'G5:r3_12files' ($okCount -eq 12) ("targets matching R3 AfterSHA256 = {0}/12" -f $okCount)

# G7 FieldQuestServer.xml untouched
$fq = Join-Path $Prod 'GameServer64_ch1\data\db\FieldQuestServer.xml'
$fqOk = (Test-Path -LiteralPath $fq) -and ((Get-Item -LiteralPath $fq).Length -eq 17312) -and (((Get-FileHash -LiteralPath $fq -Algorithm SHA256).Hash) -eq 'B37DBC9E758B16FEE75DDC773421475C9C72AA0F0CF86493E00AB2F851DF704B')
Assert 'G7:fieldquest' $fqOk ("FieldQuestServer.xml = 17312B / B37DBC9E...DF704B")

# G8 itemdb four versions unchanged vs HASH_TABLE.csv
$ht = Import-Csv -LiteralPath (Join-Path $BaseDir 'evidence\HASH_TABLE.csv')
$idbOk = 0; $idbTotal = 0
foreach ($r in ($ht | Where-Object { $_.Category -like 'ITEMDB_*' })) {
  $idbTotal++
  $f = Join-Path $Prod $r.RelPath
  if ((Test-Path -LiteralPath $f) -and ((Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash -eq $r.SHA256)) { $idbOk++ }
}
Assert 'G8:itemdb' ($idbOk -eq $idbTotal -and $idbTotal -ge 10) ("itemdb files unchanged = {0}/{1}" -f $idbOk, $idbTotal)

# G9 no server process running at check time (informational, must be true => we never started one)
$procHit = @(Get-Process | Where-Object { $_.ProcessName -match 'GameServer|NpcClient|LoginServer|Coordinator|AuctionServer' })
Assert 'G9:noServerProc' ($procHit.Count -eq 0) ("server-like processes = {0} (0 expected: task did not start any)" -f $procHit.Count)

Write-Output ("# G22-462 CHECK end {0} FAIL={1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $fail)
exit $fail
