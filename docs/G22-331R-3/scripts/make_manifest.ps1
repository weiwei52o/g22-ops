param(
    [string]$Deliver = 'D:\G22_CENTER\07_Deploy\G22-331R-3'
)
# G22-331R-3 manifest builder: regenerates EVIDENCE_MANIFEST.csv, SHA256SUMS.txt
# and evidence\E07_NEW_MODIFIED_FILES_SHA256.txt from the current on-disk state.
# Does not modify any evidence or doc content.
$ErrorActionPreference = 'Stop'
function Hsh { param($p) (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToUpper() }

$ev = Join-Path $Deliver 'evidence'

# --- E07: snapshot of all R-3 new/modified files (except E07 itself, logs\* and CHECK.log)
$e07 = Join-Path $ev 'E07_NEW_MODIFIED_FILES_SHA256.txt'
$all = @(Get-ChildItem -LiteralPath $Deliver -Recurse -File | Where-Object { $_.FullName -ne $e07 -and $_.FullName -notmatch '\\logs\\' -and $_.Name -notin @('CHECK.log') } | Sort-Object FullName)
$lines = @('# E07 G22-331R-3 new/modified files SHA256 snapshot (excludes logs\*, CHECK.log, E07 itself)',
           '# generated=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'))
foreach ($f in $all) { $lines += ((Hsh $f.FullName) + '  ' + $f.Length + '  ' + $f.FullName.Substring($Deliver.Length + 1)) }
[System.IO.File]::WriteAllLines($e07, $lines, [System.Text.UTF8Encoding]::new($false))

# --- EVIDENCE_MANIFEST.csv (evidence files E01..E06, absolute path)
$rows = @('id,path,source,sha256,bytes')
foreach ($f in (Get-ChildItem -LiteralPath $ev -File -Filter 'E*.txt' | Sort-Object Name)) {
    if ($f.Name -like 'E07_*') { continue }
    $id = $f.Name.Substring(0, 3)
    $src = if ($f.Name -like 'E01_BASELINE*') { 'captured-readonly-raw-echo' } else { 'captured-readonly-evidence' }
    $rows += ('{0},{1},{2},{3},{4}' -f $id, $f.FullName, $src, (Hsh $f.FullName), $f.Length)
}
[System.IO.File]::WriteAllLines((Join-Path $Deliver 'EVIDENCE_MANIFEST.csv'), $rows, [System.Text.UTF8Encoding]::new($false))

# --- SHA256SUMS.txt (relative paths, non-volatile files)
$volatile = @('SHA256SUMS.txt','CHECK.log','EVIDENCE_MANIFEST.csv','logs\','evidence\E07_NEW_MODIFIED_FILES_SHA256.txt')
$files = @(Get-ChildItem -LiteralPath $Deliver -Recurse -File | ForEach-Object { $_.FullName.Substring($Deliver.Length + 1) } | Where-Object { $r = $_; $vol = $false; foreach ($v in $volatile) { if ($r -eq $v -or $r.StartsWith($v)) { $vol = $true } }; -not $vol } | Sort-Object)
$sums = foreach ($rel in $files) { (Hsh (Join-Path $Deliver $rel)) + ' *' + $rel }
[System.IO.File]::WriteAllLines((Join-Path $Deliver 'SHA256SUMS.txt'), @($sums), [System.Text.UTF8Encoding]::new($false))
Write-Host ('manifest: evidence=' + ($rows.Count - 1) + '  sums=' + $sums.Count + '  e07=' + ($lines.Count - 2))
