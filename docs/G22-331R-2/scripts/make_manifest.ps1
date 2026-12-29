param(
    [string]$Deliver = 'D:\G22_CENTER\07_Deploy\G22-331R-2'
)
# G22-331R-2 manifest builder: regenerates EVIDENCE_MANIFEST.csv, SHA256SUMS.txt
# and evidence\E09_NEW_FILES_SHA256.txt from the current on-disk state.
# Does not modify any evidence or doc content.
$ErrorActionPreference = 'Stop'
function Hsh { param($p) (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToUpper() }

$ev = Join-Path $Deliver 'evidence'

# --- E09: snapshot of all files under the deliverable (except E09 itself and logs)
$e09 = Join-Path $ev 'E09_NEW_FILES_SHA256.txt'
$all = @(Get-ChildItem -LiteralPath $Deliver -Recurse -File | Where-Object { $_.FullName -ne $e09 -and $_.FullName -notmatch '\\logs\\' -and $_.Name -notin @('CHECK.log') } | Sort-Object FullName)
$lines = @('# E09 R-2 新增文件 SHA256 快照（不含 logs\* 与 CHECK.log 与 E09 自身）',
           '# generated=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'))
foreach ($f in $all) { $lines += ((Hsh $f.FullName) + '  ' + $f.Length + '  ' + $f.FullName.Substring($Deliver.Length + 1)) }
[System.IO.File]::WriteAllLines($e09, $lines, [System.Text.UTF8Encoding]::new($false))

# --- EVIDENCE_MANIFEST.csv (evidence files E01..E09, absolute path)
$rows = @('id,path,source,sha256,bytes')
foreach ($f in (Get-ChildItem -LiteralPath $ev -File -Filter 'E*.txt' | Sort-Object Name)) {
    $id = $f.Name.Substring(0, 3)
    $rows += ('{0},{1},captured-readonly-evidence,{2},{3}' -f $id, $f.FullName, (Hsh $f.FullName), $f.Length)
}
$e01 = Join-Path $ev 'E01_TASK_CARD_331R1.md'
$rows += ('E01b,{0},copied-from-vm-attachment-bytes,{1},{2}' -f $e01, (Hsh $e01), (Get-Item -LiteralPath $e01).Length)
[System.IO.File]::WriteAllLines((Join-Path $Deliver 'EVIDENCE_MANIFEST.csv'), $rows, [System.Text.UTF8Encoding]::new($false))

# --- SHA256SUMS.txt (relative paths, non-volatile files)
$volatile = @('SHA256SUMS.txt','CHECK.log','EVIDENCE_MANIFEST.csv','logs\','evidence\E09_NEW_FILES_SHA256.txt')
$files = @(Get-ChildItem -LiteralPath $Deliver -Recurse -File | ForEach-Object { $_.FullName.Substring($Deliver.Length + 1) } | Where-Object { $r = $_; $vol = $false; foreach ($v in $volatile) { if ($r -eq $v -or $r.StartsWith($v)) { $vol = $true } }; -not $vol } | Sort-Object)
$sums = foreach ($rel in $files) { (Hsh (Join-Path $Deliver $rel)) + ' *' + $rel }
[System.IO.File]::WriteAllLines((Join-Path $Deliver 'SHA256SUMS.txt'), @($sums), [System.Text.UTF8Encoding]::new($false))
Write-Host ('manifest: evidence=' + ($rows.Count - 1) + '  sums=' + $sums.Count + '  e09=' + ($lines.Count - 2))

