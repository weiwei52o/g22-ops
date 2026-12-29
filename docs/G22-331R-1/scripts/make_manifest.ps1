param(
    [string]$Deliver = 'D:\G22_CENTER\07_Deploy\G22-331R-1'
)
# G22-331R-1 manifest builder.
# Writes EVIDENCE_MANIFEST.csv (evidence + scripts + payload + backup),
# FILE_INVENTORY.csv (everything on disk right now) and SHA256SUMS.txt
# (stable files only: run logs are volatile and are deliberately excluded,
#  so that the checksum list does not chase its own tail).
$ErrorActionPreference = 'Stop'
$ev = Join-Path $Deliver 'evidence'
$volatile = @('SHA256SUMS.txt', 'CHECK.log', 'SELFCHECK.log', 'EVIDENCE_MANIFEST.csv', 'FILE_INVENTORY.csv')
function FileHash { param($f) (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash }
function Rel { param($f) $f.Substring($Deliver.Length + 1) }

# --- EVIDENCE_MANIFEST.csv ---
$rows = @('id,path,source,sha256,bytes')
$id = 0
$evidenceScope = @()
foreach ($d in @('evidence', 'payload', 'BACKUP', 'scripts', 'tests')) {
    $p = Join-Path $Deliver $d
    if (Test-Path $p) { $evidenceScope += @(Get-ChildItem $p -Recurse -File | Sort-Object FullName) }
}
foreach ($f in $evidenceScope) {
    $id++
    $source = switch -Wildcard ($f.FullName) {
        '*\evidence\*' { 'captured-readonly-evidence' }
        '*\payload\*' { 'corrected-script-payload' }
        '*\BACKUP\*' { 'pre-task-backup' }
        '*\scripts\*' { 'task-script' }
        '*\tests\*'   { 'task-test' }
        default { 'deliverable' }
    }
    $rows += ('E{0:D2},{1},{2},{3},{4}' -f $id, $f.FullName, $source, (FileHash $f.FullName), $f.Length)
}
$rows | Set-Content -LiteralPath (Join-Path $Deliver 'EVIDENCE_MANIFEST.csv') -Encoding UTF8

# --- SHA256SUMS.txt (stable files only) ---
$all = @(Get-ChildItem $Deliver -Recurse -File | Sort-Object FullName)
$sum = @()
foreach ($f in $all) {
    $r = Rel $f.FullName
    if ($volatile -contains $r) { continue }
    if ($r -like 'logs\*') { continue }
    $sum += ((FileHash $f.FullName) + ' *' + $r)
}
$sum | Set-Content -LiteralPath (Join-Path $Deliver 'SHA256SUMS.txt') -Encoding UTF8

# --- FILE_INVENTORY.csv ---
$inv = @('path,category,bytes,sha256,note')
foreach ($f in $all) {
    $r = Rel $f.FullName
    if ($r -eq 'FILE_INVENTORY.csv') { continue }
    $cat = switch -Wildcard ($r) {
        'payload\*'  { 'payload' }
        'BACKUP\*'   { 'backup' }
        'scripts\*'  { 'script' }
        'tests\*'    { 'test' }
        'evidence\*' { 'evidence' }
        'logs\*'     { 'log' }
        '*.md'       { 'doc' }
        default      { 'meta' }
    }
    $note = switch ($r) {
        'REPORT.md' { 'main report' }
        'CHANGELOG.md' { 'change log' }
        'ROLLBACK.md' { 'rollback plan + rehearsal result' }
        'CHECK.log' { 'gate run output' }
        'SHA256SUMS.txt' { 'checksum list (stable files)' }
        'EVIDENCE_MANIFEST.csv' { 'evidence index with hashes' }
        'FILE_INVENTORY.csv' { 'this file' }
        default { '' }
    }
    $inv += ('{0},{1},{2},{3},{4}' -f $f.FullName, $cat, $f.Length, (FileHash $f.FullName), $note)
}
$inv | Set-Content -LiteralPath (Join-Path $Deliver 'FILE_INVENTORY.csv') -Encoding UTF8

Write-Host ('[manifest] evidence rows = ' + ($rows.Count - 1) + ', sums = ' + $sum.Count + ', inventory = ' + ($inv.Count - 1))
exit 0

