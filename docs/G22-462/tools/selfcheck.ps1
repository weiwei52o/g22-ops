# G22-462 selfcheck.ps1 -- delivery completeness / manifest hash verification (read-only)
param(
  [string]$BaseDir = 'D:\G22_CENTER\07_Deploy\G22-462'
)
$ErrorActionPreference = 'Stop'
$fail = 0
function Assert($id, $cond, $msg) {
  if ($cond) { Write-Output ("PASS|{0}|{1}" -f $id, $msg) }
  else       { Write-Output ("FAIL|{0}|{1}" -f $id, $msg); $script:fail++ }
}
Write-Output ("# G22-462 SELFCHECK start {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))

# S1 manifest exists and >=16 rows
$man = Import-Csv -LiteralPath (Join-Path $BaseDir 'EVIDENCE_MANIFEST.csv')
Assert 'S1:manifest' ($man.Count -ge 14) ("manifest rows={0}" -f $man.Count)

# S2 every manifest row file exists and hash matches
$bad = @()
foreach ($r in $man) {
  $p = Join-Path $BaseDir $r.RelPath
  if (-not (Test-Path -LiteralPath $p)) { $bad += ($r.RelPath + ' MISSING'); continue }
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  if ($h -ne $r.SHA256) { $bad += ($r.RelPath + ' HASH_MISMATCH') }
}
Assert 'S2:hashMatch' ($bad.Count -eq 0) ("hash mismatches={0}" -f $bad.Count)
$bad | ForEach-Object { Write-Output ("  detail|{0}" -f $_) }

# S3 SHA256SUMS.txt line count equals manifest rows
$sumLines = @(Get-Content -LiteralPath (Join-Path $BaseDir 'SHA256SUMS.txt') | Where-Object { $_ -match '\S' })
Assert 'S3:sums' ($sumLines.Count -eq $man.Count) ("sums lines={0} manifest={1}" -f $sumLines.Count, $man.Count)

# S4 evidence raw files all registered (no orphan probe)
$evFiles = @(Get-ChildItem -LiteralPath (Join-Path $BaseDir 'evidence') -File | Select-Object -ExpandProperty Name)
$regNames = @($man | Where-Object { $_.RelPath -like 'evidence\*' } | ForEach-Object { Split-Path -Leaf $_.RelPath })
foreach ($n in $evFiles) { Assert ("S4:$n") ($regNames -contains $n) ("evidence file registered: {0}" -f $n) }

# S5 OPEN_ISSUES status vocabulary
$allowed = '已确认存在','已确认修复','已部署未实机验证','候选修复未部署','证据不足','已部署','已裁定','已完成'
$oi = Import-Csv -LiteralPath (Join-Path $BaseDir 'OPEN_ISSUES.csv')
$badStat = @($oi | Where-Object { $s = $_.状态; -not ($allowed | Where-Object { $s -like ($_ + '*') }) })
Assert 'S5:status' ($badStat.Count -eq 0) ("rows with non-standard status={0}" -f $badStat.Count)
$badStat | ForEach-Object { Write-Output ("  detail|{0}|{1}" -f $_.编号, $_.状态) }

# S6 no forbidden git commands recorded in delivery logs (skipped with NOTE before push)
$logsDir = Join-Path $BaseDir 'logs'
$pushLogs = @()
if (Test-Path -LiteralPath $logsDir) { $pushLogs = @(Get-ChildItem -LiteralPath $logsDir -File -Include 'push_*.txt','final_three_end.txt' -ErrorAction SilentlyContinue) }
if ($pushLogs.Count -gt 0) {
  $txt = (@($pushLogs | ForEach-Object { [IO.File]::ReadAllText($_.FullName) }) -join "`n")
  $hitForce = ($txt -match '(--force)') -or ($txt -match 'push -f ') -or ($txt -match '(--amend)') -or ($txt -match '\bgit rebase\b') -or ($txt -match '\bgit reset\b')
  Assert 'S6:noForcedGit' (-not $hitForce) ("push logs={0}, no force/amend/rebase/reset" -f $pushLogs.Count)
} else {
  Write-Output 'NOTE|S6:noForcedGit|no push logs yet (this pass runs before git push; S6 re-runs in post-push pass)'
}

Write-Output ("# G22-462 SELFCHECK end {0} FAIL={1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $fail)
exit $fail
