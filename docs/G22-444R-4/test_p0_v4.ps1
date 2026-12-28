#Requires -Version 7.0
<#
  G22-444R-4 · P0 隔离恢复完整性（已记账移动项目标核验）+ 冲突/阻断幂等 + 反向检查
  覆盖 E01–E16：基线 / 删目标 / 改内容(同长) / 改长度 / 恢复后 CLEARED / 源复活 / 双缺重复 /
  崩溃窗口 / manifest+audit 交叉 / 键区分 / 旧入口阻断 / 反向检查
  产出：evidence\p0_quarantine_v4_run<N>.csv
  用法：pwsh -NoProfile -File test_p0_v4.ps1 [-Round N]
#>
param([int]$Round = 1)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'guard_v6.ps1')
$script:Sand = Join-Path $here 'sandbox'
$script:Results = @()
function T([string]$case, [string]$check, $exp, $act) {
  $ok = ("$exp" -eq "$act")
  $script:Results += [pscustomobject]@{ Case = $case; Check = $check; Expected = "$exp"; Actual = "$act"; Pass = $ok }
  if (-not $ok) { Write-Host ("  FAIL [{0}] {1} expected={2} actual={3}" -f $case, $check, $exp, $act) -ForegroundColor Red }
}
function New-QSet([string]$Name, [int]$Gens = 2) {
  $dir = Join-Path $script:Sand ('p0v4\' + $Name + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
  New-Item -ItemType Directory -Path $dir -Force | Out-Null
  $target = Join-Path $dir 'target.txt'
  [IO.File]::WriteAllText($target, 'live-v1')
  for ($i = 1; $i -le $Gens; $i++) {
    [IO.File]::WriteAllText((Join-Path $dir ('target.txt.g{0:D6}.new' -f $i)), ("orphan-$i-" + ('x' * 64)))
  }
  return [pscustomobject]@{ Dir = $dir; Target = $target; Q = (Join-Path $dir '_quarantine'); Stem = 'target.txt' }
}
function QDir($Set, [int]$Seq) { return (Join-Path $Set.Q ('target.txt\g{0:D6}' -f $Seq)) }
function Src($Set, [int]$Seq) { return (Join-Path $Set.Dir ('target.txt.g{0:D6}.new' -f $Seq)) }
function Dst($Set, [int]$Seq) { return (Join-Path (QDir $Set $Seq) ('target.txt.g{0:D6}.new' -f $Seq)) }
function Run-Move($Set, [string]$Fault) {
  $p = Start-Process -FilePath $script:PwshExe -ArgumentList @('-NoProfile', '-File', $script:Child, '-Path', $Set.Target, '-Q', $Set.Q, '-Fault', $Fault) -PassThru
  $p.WaitForExit(60000) | Out-Null
  return $p.ExitCode
}
function AddQ([string]$Run, $Obj) { [IO.File]::AppendAllText($Run, (($Obj | ConvertTo-Json -Compress -Depth 5) + "`n"), (New-Object Text.UTF8Encoding($false))) }
function QRecs([string]$Run) { return @(Get-QTxn $Run) }
function Sha([string]$Path) { return (Get-FileHashOf $Path) }
function NRec([string]$Run, [string]$State) { return @(QRecs $Run | Where-Object { $_.state -eq $State }).Count }
function NProb([string]$Run, [string]$Prob) { return @(QRecs $Run | Where-Object { $_.problem -eq $Prob }).Count }
$ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'
$script:PwshExe = (Get-Process -Id $PID).Path
$script:Child = Join-Path $here 'child_quarantine4.ps1'

Write-Host "== P0 v4 Round $Round ==" -ForegroundColor Cyan

# E01 基线：正常隔离 + 恢复零动作、全核验
$s = New-QSet 'e01-base' 2
T 'E01' 'child.exit' '0' (Run-Move $s 'none')
$run = Get-QRunFile $s.Q
$rp = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E01' 'code' 'RECOVERED' $rp.Code
T 'E01' 'actions' '0' $rp.Actions
T 'E01' 'verified' '2' $rp.Verified
T 'E01' 'unverified' '0' $rp.Unverified

# E02 已记账移动项的目标被删除 → 不得仍报 RECOVERED
Remove-Item -LiteralPath (Dst $s 1) -Force
$rp = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E02' 'code' 'RECOVERY-BLOCKED' $rp.Code
T 'E02' 'reason.dst-missing' 'True' ((@($rp.Blocked | Where-Object { $_.Reason -eq 'MOVED-DST-MISSING' })).Count -ge 1)
T 'E02' 'verified.counted' '1' $rp.Verified
T 'E02' 'unverified.counted' '1' $rp.Unverified
T 'E02' 'record.once' '1' (NProb $run 'MOVED-DST-MISSING')
$rp2 = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E02' 'second.actions' '0' $rp2.Actions
T 'E02' 'second.known' 'True' ($rp2.Known -ge 1)
T 'E02' 'second.no-dup' '1' (NProb $run 'MOVED-DST-MISSING')

# E03 目标内容被替换（等长）→ SHA 不符
$s = New-QSet 'e03-sha' 1
T 'E03' 'child.exit' '0' (Run-Move $s 'none')
$run = Get-QRunFile $s.Q
$d = Dst $s 1; $oldLen = (Get-Item -LiteralPath $d -Force).Length
[IO.File]::WriteAllText($d, ('y' * $oldLen))
$rp = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E03' 'code' 'RECOVERY-BLOCKED' $rp.Code
T 'E03' 'reason.sha-mismatch' 'True' ((@($rp.Blocked | Where-Object { $_.Reason -eq 'MOVED-DST-SHA-MISMATCH' })).Count -ge 1)
T 'E03' 'record.once' '1' (NProb $run 'MOVED-DST-SHA-MISMATCH')
$rp2 = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E03' 'second.actions' '0' $rp2.Actions
T 'E03' 'second.no-dup' '1' (NProb $run 'MOVED-DST-SHA-MISMATCH')
T 'E03' 'third.actions' '0' (Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q).Actions

# E04 目标被追加字节 → 长度不符（长度优先于 SHA 单列）
$s = New-QSet 'e04-len' 1
T 'E04' 'child.exit' '0' (Run-Move $s 'none')
$run = Get-QRunFile $s.Q
$d = Dst $s 1
[IO.File]::AppendAllText($d, 'TAIL')
$rp = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E04' 'reason.len-mismatch' 'True' ((@($rp.Blocked | Where-Object { $_.Reason -eq 'MOVED-DST-LEN-MISMATCH' })).Count -ge 1)
T 'E04' 'record.once' '1' (NProb $run 'MOVED-DST-LEN-MISMATCH')

# E05 事实恢复（内容还原）→ 追加 RECOVERY-CLEARED 且只一次，结论回到 RECOVERED
$s = New-QSet 'e05-clear' 1
T 'E05' 'child.exit' '0' (Run-Move $s 'none')
$run = Get-QRunFile $s.Q
$d = Dst $s 1
$origBytes = [IO.File]::ReadAllBytes($d)
[IO.File]::WriteAllText($d, 'broken')
$bad = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E05' 'blocked' 'RECOVERY-BLOCKED' $bad.Code
[IO.File]::WriteAllBytes($d, $origBytes)
$fix = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E05' 'cleared.action' 'True' (($fix.Actions -ge 1) -and ($fix.Cleared -ge 1))
T 'E05' 'cleared.record' 'True' ((NRec $run 'RECOVERY-CLEARED') -ge 1)
T 'E05' 'code.after-clear' 'RECOVERED' $fix.Code
$again = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E05' 'again.actions' '0' $again.Actions
T 'E05' 'cleared.once' '1' (NRec $run 'RECOVERY-CLEARED')

# E06 源复活（同内容双存）→ MOVED-SRC-RESURFACED，冲突且不删除任何文件
$s = New-QSet 'e06-resurfaced' 1
T 'E06' 'child.exit' '0' (Run-Move $s 'none')
$run = Get-QRunFile $s.Q
$srcP = Src $s 1; $dstP = Dst $s 1
[IO.File]::WriteAllText($srcP, ([IO.File]::ReadAllText($dstP)))
$shaSrc0 = Sha $srcP; $shaDst0 = Sha $dstP
$rp = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E06' 'code' 'RECOVERY-CONFLICT' $rp.Code
T 'E06' 'reason.resurfaced' 'True' ((@($rp.Conflicts | Where-Object { $_.Reason -eq 'MOVED-SRC-RESURFACED' })).Count -ge 1)
T 'E06' 'src.kept' $shaSrc0 (Sha $srcP)
T 'E06' 'dst.kept' $shaDst0 (Sha $dstP)
T 'E06' 'record.once' '1' (NProb $run 'MOVED-SRC-RESURFACED')
$rp2 = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E06' 'second.actions' '0' $rp2.Actions
T 'E06' 'second.no-dup' '1' (NProb $run 'MOVED-SRC-RESURFACED')

# E07 双缺计划项重复恢复 → BLOCKED 记录只写一次，三次后仍只一条
$s = New-QSet 'e07-both-missing' 1
$run = Get-QRunFile $s.Q
New-Item -ItemType Directory -Path (QDir $s 1) -Force | Out-Null
$srcF = Src $s 1; $dstF = Dst $s 1
AddQ $run ([ordered]@{ state = 'RUN-BEGIN'; run = 'r-e07'; target = $s.Stem; ts = $ts })
AddQ $run ([ordered]@{ state = 'ITEM-PLANNED'; run = 'r-e07'; seq = 1; kind = 'new'; gen_state = 'ORPHAN-NEW'; src = $srcF; dst = $dstF; bytes = (Get-Item -LiteralPath $srcF).Length; sha256 = (Sha $srcF); ts = $ts })
AddQ $run ([ordered]@{ state = 'PLAN-DONE'; run = 'r-e07'; items = 1; ts = $ts })
Remove-Item -LiteralPath $srcF -Force
$r1 = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
$r2 = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
$r3 = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E07' 'code' 'RECOVERY-BLOCKED' $r3.Code
T 'E07' 'first.actions' '1' $r1.Actions
T 'E07' 'second.actions' '0' $r2.Actions
T 'E07' 'third.actions' '0' $r3.Actions
T 'E07' 'blocked.record.once' '1' (NProb $run 'BOTH-MISSING')
T 'E07' 'no-file-invented' 'False' (Test-Path -LiteralPath $dstF)

# E08 崩溃窗口（第二件已搬移、记录未落盘）→ 补记后核验；随后删目标必须降级为 BLOCKED
$s = New-QSet 'e08-window' 2
T 'E08' 'child.killed' 'True' ((Run-Move $s 'move-nowrite-second') -ne 0)
$run = Get-QRunFile $s.Q
$r1 = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E08' 'recovered' 'RECOVERED' $r1.Code
T 'E08' 'verified' '2' $r1.Verified
T 'E08' 'second.actions' '0' (Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q).Actions
Remove-Item -LiteralPath (Dst $s 2) -Force
$r3 = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E08' 'after-delete.blocked' 'RECOVERY-BLOCKED' $r3.Code
T 'E08' 'after-delete.action' '1' $r3.Actions

# E09 manifest / 全局审计与事务记录交叉核对（审计行只增一次）
$s = New-QSet 'e09-audit' 2
T 'E09' 'child.exit' '0' (Run-Move $s 'none')
$run = Get-QRunFile $s.Q
$audit = Join-Path $s.Q 'quarantine_audit.csv'
$rows0 = @(Get-Content -LiteralPath $audit | Where-Object { $_.Trim() }).Count
$null = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
$null = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
$rows2 = @(Get-Content -LiteralPath $audit | Where-Object { $_.Trim() }).Count
T 'E09' 'audit.rows-stable' $rows0 $rows2
T 'E09' 'audit.rows' '3' $rows0
$mvSha = @(QRecs $run | Where-Object { $_.state -eq 'ITEM-MOVED' } | ForEach-Object { $_.sha256 })
$dstShaOk = $true
for ($i = 1; $i -le 2; $i++) { if ($mvSha -notcontains (Sha (Dst $s $i))) { $dstShaOk = $false } }
T 'E09' 'txn.sha-matches-disk' 'True' $dstShaOk

# E10 键区分：两个不同代际同一问题各自一条记录
$s = New-QSet 'e10-keys' 2
T 'E10' 'child.exit' '0' (Run-Move $s 'none')
$run = Get-QRunFile $s.Q
Remove-Item -LiteralPath (Dst $s 1) -Force
Remove-Item -LiteralPath (Dst $s 2) -Force
$r1 = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E10' 'two-records' '2' (NProb $run 'MOVED-DST-MISSING')
T 'E10' 'two-problems' '2' $r1.Blocked.Count
$null = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E10' 'second.no-dup' '2' (NProb $run 'MOVED-DST-MISSING')

# E11 旧入口 v3 一律阻断
$s = New-QSet 'e11-legacy' 1
$threw = ''
try { $null = Move-GuardOrphanToQuarantine3 -Path $s.Target -ConfirmToken QUARANTINE -QuarantineRoot $s.Q } catch { $threw = $_.Exception.Message }
T 'E11' 'move3.throws' 'True' ($threw -match 'GUARD6-DEPRECATED')
$threw2 = ''
try { $null = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q } catch { $threw2 = $_.Exception.Message }
T 'E11' 'repair3.throws' 'True' ($threw2 -match 'GUARD6-DEPRECATED')
T 'E11' 'src.untouched' 'True' (Test-Path -LiteralPath (Src $s 1))
T 'E11' 'no-run-file' 'False' (Test-Path -LiteralPath (Get-QRunFile $s.Q))

# E12 反向检查：RECOVERED 只在零冲突/零阻断/零未核验时出现
$s = New-QSet 'e12-reverse' 2
T 'E12' 'child.exit' '0' (Run-Move $s 'none')
[IO.File]::WriteAllText((Dst $s 1), 'x1')
$r = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E12' 'not-recovered' 'True' ($r.Code -ne 'RECOVERED')
T 'E12' 'verified-lt-files' 'True' ($r.Verified -lt 2)
Remove-Item -LiteralPath (Dst $s 2) -Force
[IO.File]::WriteAllBytes((Dst $s 1), [IO.File]::ReadAllBytes((Dst $s 1)))
$r2 = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E12' 'still-not-recovered' 'True' ($r2.Code -ne 'RECOVERED')

# E13 隔离前无候选 → NOTHING-TO-DO（回归）
$s = New-QSet 'e13-empty' 0
$r = Move-GuardOrphanToQuarantine4 -Path $s.Target -ConfirmToken QUARANTINE -QuarantineRoot $s.Q
T 'E13' 'code' 'NOTHING-TO-DO' $r.Code
T 'E13' 'no-qdir' 'False' (Test-Path -LiteralPath (Join-Path $s.Q $s.Stem))

# E14 事务记录状态顺序（正常路径）
$s = New-QSet 'e14-order' 2
T 'E14' 'child.exit' '0' (Run-Move $s 'none')
$run = Get-QRunFile $s.Q
T 'E14' 'states.order' 'RUN-BEGIN|ITEM-PLANNED|ITEM-PLANNED|PLAN-DONE|ITEM-MOVED|ITEM-MOVED|RUN-MANIFEST-DONE|RUN-AUDIT-DONE' (((QRecs $run) | ForEach-Object { $_.state }) -join '|')

# E15 隔离阶段目标已存在且不同 → ITEM-CONFLICT 保留，恢复延续为冲突
$s = New-QSet 'e15-dst-preexist' 1
New-Item -ItemType Directory -Path (QDir $s 1) -Force | Out-Null
[IO.File]::WriteAllText((Dst $s 1), 'preexisting-different')
$shaPre = Sha (Dst $s 1)
T 'E15' 'child.exit' '0' (Run-Move $s 'none')
$run = Get-QRunFile $s.Q
T 'E15' 'item.conflict' '1' (NRec $run 'ITEM-CONFLICT')
T 'E15' 'dst.unchanged' $shaPre (Sha (Dst $s 1))
$rp = Repair-GuardQuarantine4 -Path $s.Target -QuarantineRoot $s.Q
T 'E15' 'code' 'RECOVERY-CONFLICT' $rp.Code
T 'E15' 'dst.still' $shaPre (Sha (Dst $s 1))

# E16 ReadOnly 实测（沙箱内，不碰正式 ACL）：强删可用，仅为防误操作
$s = New-QSet 'e16-readonly' 0
$f1 = Join-Path $s.Dir 'ro-a.txt'; [IO.File]::WriteAllText($f1, 'ro'); [void](Set-GenReadOnly $f1)
T 'E16' 'attr' 'True' ((((Get-Item -LiteralPath $f1 -Force).Attributes -band [IO.FileAttributes]::ReadOnly) -ne 0))
$ok = $true; try { Remove-Item -LiteralPath $f1 -Force } catch { $ok = $false }
T 'E16' 'force-delete-works' 'True' $ok
$f2 = Join-Path $s.Dir 'ro-b.txt'; [IO.File]::WriteAllText($f2, 'ro'); [void](Set-GenReadOnly $f2)
[void](Clear-GenReadOnly $f2)
$ok2 = $true; try { [IO.File]::Delete($f2) } catch { $ok2 = $false }
T 'E16' 'clear-then-delete' 'True' $ok2

$fail = @($script:Results | Where-Object { -not $_.Pass }).Count
$csv = Join-Path $here ('evidence\p0_quarantine_v4_run' + $Round + '.csv')
@($script:Results) | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding utf8
Write-Host ("P0V4R{0} ASSERTIONS={1} FAIL={2} CSV={3}" -f $Round, $script:Results.Count, $fail, $csv) -ForegroundColor Cyan
if ($fail -eq 0) { Write-Host 'P0V4: PASS' -ForegroundColor Green; exit 0 } else { Write-Host 'P0V4: FAIL' -ForegroundColor Red; exit 1 }
