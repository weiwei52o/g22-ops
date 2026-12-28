#Requires -Version 7.0
<#
  G22-444R-3 · P0 隔离崩溃窗口 / 恢复幂等 / 旧入口阻断 / ReadOnly 定级 复核
  产出：evidence\p0_quarantine_v3_run<N>.csv
  用法：pwsh -NoProfile -File test_p0_v3.ps1 [-Round N]
#>
param([int]$Round = 1)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'guard_v5.ps1')
$script:Sand = Join-Path $here 'sandbox'
$script:Results = @()
function T([string]$case, [string]$check, $exp, $act) {
  $ok = ("$exp" -eq "$act")
  $script:Results += [pscustomobject]@{ Case = $case; Check = $check; Expected = "$exp"; Actual = "$act"; Pass = $ok }
  if (-not $ok) { Write-Host ("  FAIL [{0}] {1} expected={2} actual={3}" -f $case, $check, $exp, $act) -ForegroundColor Red }
}
function New-QSet([string]$Name, [int]$Gens = 2) {
  $dir = Join-Path $script:Sand ('p0\' + $Name + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
  New-Item -ItemType Directory -Path $dir -Force | Out-Null
  $target = Join-Path $dir 'target.txt'
  [IO.File]::WriteAllText($target, 'live-v1')
  for ($i = 1; $i -le $Gens; $i++) {
    [IO.File]::WriteAllText((Join-Path $dir ('target.txt.g{0:D6}.new' -f $i)), ("orphan-$i-" + ('x' * 64)))
  }
  return [pscustomobject]@{ Dir = $dir; Target = $target; Q = (Join-Path $dir '_quarantine'); Stem = 'target.txt' }
}
function QDir([string]$Dir, [string]$Stem, [int]$Seq) { return (Join-Path (Join-Path $Dir '_quarantine') (Join-Path $Stem ('g{0:D6}' -f $Seq))) }
function Run-Move($Set, [string]$Fault) {
  $p = Start-Process -FilePath $script:PwshExe -ArgumentList @('-NoProfile', '-File', $script:Child, '-Path', $Set.Target, '-Q', $Set.Q, '-Fault', $Fault) -PassThru
  $p.WaitForExit(60000) | Out-Null
  return $p.ExitCode
}
function AddQ([string]$Run, $Obj) { [IO.File]::AppendAllText($Run, (($Obj | ConvertTo-Json -Compress -Depth 5) + "`n"), (New-Object Text.UTF8Encoding($false))) }
function QRecs([string]$Run) { return @(Get-QTxn $Run) }
function Sha([string]$Path) { return (Get-FileHashOf $Path) }
$ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'
$script:PwshExe = (Get-Process -Id $PID).Path
$script:Child = Join-Path $here 'child_quarantine3.ps1'

Write-Host "== P0 Round $Round ==" -ForegroundColor Cyan

# C01 无候选 → NOTHING-TO-DO，不动文件
$s = New-QSet 'c01-empty' 0
$r = Move-GuardOrphanToQuarantine3 -Path $s.Target -ConfirmToken QUARANTINE -QuarantineRoot $s.Q
T 'C01' 'code' 'NOTHING-TO-DO' $r.Code
T 'C01' 'no-quarantine-dir' 'False' (Test-Path -LiteralPath (Join-Path $s.Q $s.Stem))

# C02 正常隔离两代两文件
$s = New-QSet 'c02-normal' 2
$ec = Run-Move $s 'none'
T 'C02' 'child.exit' '0' $ec
$run = Get-QRunFile $s.Q
$recs = @(QRecs $run)
T 'C02' 'states.order' 'RUN-BEGIN|ITEM-PLANNED|ITEM-PLANNED|PLAN-DONE|ITEM-MOVED|ITEM-MOVED|RUN-MANIFEST-DONE|RUN-AUDIT-DONE' (($recs | ForEach-Object { $_.state }) -join '|')
T 'C02' 'g1.file' 'True' (Test-Path -LiteralPath (Join-Path (QDir $s.Dir $s.Stem 1) 'target.txt.g000001.new'))
T 'C02' 'g2.file' 'True' (Test-Path -LiteralPath (Join-Path (QDir $s.Dir $s.Stem 2) 'target.txt.g000002.new'))
T 'C02' 'src.gone' 'False' (Test-Path -LiteralPath (Join-Path $s.Dir 'target.txt.g000001.new'))
T 'C02' 'manifest.csv.g1' 'True' (Test-Path -LiteralPath (Join-Path (QDir $s.Dir $s.Stem 1) 'manifest.csv'))
T 'C02' 'audit.rows' '2' (@(Get-Content -LiteralPath (Join-Path $s.Q 'quarantine_audit.csv') | Where-Object { $_ -match ',target.txt$' }).Count)
$rp = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C02' 'repair.noop' '0' $rp.Actions
T 'C02' 'repair.verified' '2' $rp.Verified
T 'C02' 'repair.code' 'RECOVERED' $rp.Code

# C03 移动第一件后、ITEM-MOVED 未落盘即强杀 → 恢复补记
$s = New-QSet 'c03-nowrite-first' 2
$ec = Run-Move $s 'move-nowrite-first'
T 'C03' 'child.killed' 'True' ($ec -ne 0)
$run = Get-QRunFile $s.Q
T 'C03' 'pre.no-moved-record' '0' (@(QRecs $run | Where-Object { $_.state -eq 'ITEM-MOVED' }).Count)
T 'C03' 'pre.dst-exists' 'True' (Test-Path -LiteralPath (Join-Path (QDir $s.Dir $s.Stem 1) 'target.txt.g000001.new'))
$rp = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C03' 'code' 'RECOVERED' $rp.Code
T 'C03' 'actions' 'True' ($rp.Actions -ge 2)
T 'C03' 'records.recovered' '1' (@(QRecs $run | Where-Object { $_.state -eq 'ITEM-MOVED' -and $_.recovered_record }).Count)
T 'C03' 'verified' '2' $rp.Verified
T 'C03' 'no-src-left' '0' (@(Get-ChildItem -LiteralPath $s.Dir -File -Filter 'target.txt.g*.new' -ErrorAction SilentlyContinue).Count)
$rp2 = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C03' 'second.actions' '0' $rp2.Actions
T 'C03' 'second.code' 'RECOVERED' $rp2.Code
$rp3 = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C03' 'third.actions' '0' $rp3.Actions

# C04 第二件移动后未记录即强杀
$s = New-QSet 'c04-nowrite-second' 2
$ec = Run-Move $s 'move-nowrite-second'
T 'C04' 'child.killed' 'True' ($ec -ne 0)
$run = Get-QRunFile $s.Q
T 'C04' 'pre.moved-record-1' '1' (@(QRecs $run | Where-Object { $_.state -eq 'ITEM-MOVED' }).Count)
$rp = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C04' 'code' 'RECOVERED' $rp.Code
T 'C04' 'verified' '2' $rp.Verified
T 'C04' 'records.recovered' '1' (@(QRecs $run | Where-Object { $_.state -eq 'ITEM-MOVED' -and $_.recovered_record }).Count)

# C05 第一件已记录，第二件前强杀（普通中断，续移）
$s = New-QSet 'c05-after-first' 2
$ec = Run-Move $s 'after-move-first'
T 'C05' 'child.killed' 'True' ($ec -ne 0)
$rp = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C05' 'code' 'RECOVERED' $rp.Code
T 'C05' 'verified' '2' $rp.Verified
T 'C05' 'second-moved-by-resume' 'True' ((@(QRecs (Get-QRunFile $s.Q) | Where-Object { $_.state -eq 'ITEM-MOVED' -and $_.recovery_action -eq 'RESUME-MOVE' }).Count) -ge 1)

# C06 manifest 写入中断（截断尾行）→ 不得猜测，BLOCKED
$s = New-QSet 'c06-manifest-cut' 2
$ec = Run-Move $s 'manifest-cut'
T 'C06' 'child.killed' 'True' ($ec -ne 0)
$rp = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C06' 'code' 'RECOVERY-BLOCKED' $rp.Code
T 'C06' 'detected.truncated' 'True' ((@($rp.Rows | Where-Object { $_.Detected -eq 'MANIFEST-TRUNCATED' })).Count -ge 1)
T 'C06' 'files.kept' '2' (@(Get-ChildItem -LiteralPath $s.Q -Recurse -File -Filter 'target.txt.g*.new').Count)

# C07 全局审计写入中断 → 补审计
$s = New-QSet 'c07-audit-cut' 2
$ec = Run-Move $s 'audit-cut'
T 'C07' 'child.killed' 'True' ($ec -ne 0)
$rp = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C07' 'code' 'RECOVERED' $rp.Code
T 'C07' 'audit.done' 'True' (@(QRecs (Get-QRunFile $s.Q) | Where-Object { $_.state -eq 'RUN-AUDIT-DONE' }).Count -ge 1)
T 'C07' 'audit.rows' '2' (@(Get-Content -LiteralPath (Join-Path $s.Q 'quarantine_audit.csv') | Where-Object { $_ -match 'RECOVERED' }).Count)

# C08 目标已存在且内容不同 → 冲突，不覆盖
$s = New-QSet 'c08-dst-conflict' 1
$dstDir = QDir $s.Dir $s.Stem 1
New-Item -ItemType Directory -Path $dstDir -Force | Out-Null
$dstFile = Join-Path $dstDir 'target.txt.g000001.new'
[IO.File]::WriteAllText($dstFile, 'preexisting-different')
$dstSha0 = Sha $dstFile
$ec = Run-Move $s 'none'
$run = Get-QRunFile $s.Q
T 'C08' 'conflict.recorded' '1' (@(QRecs $run | Where-Object { $_.state -eq 'ITEM-CONFLICT' }).Count)
T 'C08' 'dst.unchanged' $dstSha0 (Sha $dstFile)
T 'C08' 'src.kept' 'True' (Test-Path -LiteralPath (Join-Path $s.Dir 'target.txt.g000001.new'))
$rp = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C08' 'code.conflict' 'RECOVERY-CONFLICT' $rp.Code
T 'C08' 'dst.still-unchanged' $dstSha0 (Sha $dstFile)

# C09 双存（源与目标同内容）→ 冲突，均不删除
$s = New-QSet 'c09-dual' 1
$run = Get-QRunFile $s.Q
New-Item -ItemType Directory -Path (QDir $s.Dir $s.Stem 1) -Force | Out-Null
$srcF = Join-Path $s.Dir 'target.txt.g000001.new'
$dstF = Join-Path (QDir $s.Dir $s.Stem 1) 'target.txt.g000001.new'
[IO.File]::WriteAllText($dstF, ([IO.File]::ReadAllText($srcF)))
AddQ $run ([ordered]@{ state = 'RUN-BEGIN'; run = 'r-c09'; target = $s.Stem; ts = $ts })
AddQ $run ([ordered]@{ state = 'ITEM-PLANNED'; run = 'r-c09'; seq = 1; kind = 'new'; gen_state = 'ORPHAN-NEW'; src = $srcF; dst = $dstF; bytes = (Get-Item -LiteralPath $srcF).Length; sha256 = (Sha $srcF); ts = $ts })
AddQ $run ([ordered]@{ state = 'PLAN-DONE'; run = 'r-c09'; items = 1; ts = $ts })
$rp = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C09' 'code.conflict' 'RECOVERY-CONFLICT' $rp.Code
T 'C09' 'reason.duplicate' 'True' ((@($rp.Conflicts | Where-Object { $_.Reason -eq 'SRC-DST-DUPLICATE' })).Count -ge 1)
T 'C09' 'src.kept' 'True' (Test-Path -LiteralPath $srcF)
T 'C09' 'dst.kept' 'True' (Test-Path -LiteralPath $dstF)

# C10 双缺（计划后源被外部删除且目标从未生成）→ RECOVERY-BLOCKED
$s = New-QSet 'c10-both-missing' 1
$run = Get-QRunFile $s.Q
New-Item -ItemType Directory -Path (QDir $s.Dir $s.Stem 1) -Force | Out-Null
$srcF = Join-Path $s.Dir 'target.txt.g000001.new'
AddQ $run ([ordered]@{ state = 'RUN-BEGIN'; run = 'r-c10'; target = $s.Stem; ts = $ts })
AddQ $run ([ordered]@{ state = 'ITEM-PLANNED'; run = 'r-c10'; seq = 1; kind = 'new'; gen_state = 'ORPHAN-NEW'; src = $srcF; dst = (Join-Path (QDir $s.Dir $s.Stem 1) 'target.txt.g000001.new'); bytes = 74; sha256 = (Sha $srcF); ts = $ts })
AddQ $run ([ordered]@{ state = 'PLAN-DONE'; run = 'r-c10'; items = 1; ts = $ts })
Remove-Item -LiteralPath $srcF -Force
$rp = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C10' 'code.blocked' 'RECOVERY-BLOCKED' $rp.Code
T 'C10' 'reason.both-missing' 'True' ((@($rp.Blocked | Where-Object { $_.Reason -eq 'BOTH-MISSING' })).Count -ge 1)
T 'C10' 'no-file-invented' 'False' (Test-Path -LiteralPath (Join-Path (QDir $s.Dir $s.Stem 1) 'target.txt.g000001.new'))

# C11 目标已存在但内容不符（记录未落盘窗口里的坏目标）→ CONFLICT，不覆盖
$s = New-QSet 'c11-dst-mismatch' 1
$run = Get-QRunFile $s.Q
New-Item -ItemType Directory -Path (QDir $s.Dir $s.Stem 1) -Force | Out-Null
$srcF = Join-Path $s.Dir 'target.txt.g000001.new'
$dstF = Join-Path (QDir $s.Dir $s.Stem 1) 'target.txt.g000001.new'
$origSha = Sha $srcF
AddQ $run ([ordered]@{ state = 'RUN-BEGIN'; run = 'r-c11'; target = $s.Stem; ts = $ts })
AddQ $run ([ordered]@{ state = 'ITEM-PLANNED'; run = 'r-c11'; seq = 1; kind = 'new'; gen_state = 'ORPHAN-NEW'; src = $srcF; dst = $dstF; bytes = (Get-Item -LiteralPath $srcF).Length; sha256 = $origSha; ts = $ts })
AddQ $run ([ordered]@{ state = 'PLAN-DONE'; run = 'r-c11'; items = 1; ts = $ts })
[IO.File]::WriteAllText($dstF, 'corrupted-in-flight')
Remove-Item -LiteralPath $srcF -Force
$badSha = Sha $dstF
$rp = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
T 'C11' 'code.conflict' 'RECOVERY-CONFLICT' $rp.Code
T 'C11' 'reason.mismatch' 'True' ((@($rp.Conflicts | Where-Object { $_.Reason -match 'DST-CONTENT-MISMATCH' })).Count -ge 1)
T 'C11' 'dst.not-overwritten' $badSha (Sha $dstF)
T 'C11' 'no-moved-record' '0' (@(QRecs $run | Where-Object { $_.state -eq 'ITEM-MOVED' -and $_.run -eq 'r-c11' }).Count)

# C12 重复恢复（三次）不产生重复审计行
$s = New-QSet 'c12-idempotent' 2
$null = Run-Move $s 'move-nowrite-first'
$r1 = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
$auditRows1 = @(Get-Content -LiteralPath (Join-Path $s.Q 'quarantine_audit.csv') | Where-Object { $_.Trim() }).Count
$r2 = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
$r3 = Repair-GuardQuarantine3 -Path $s.Target -QuarantineRoot $s.Q
$auditRows3 = @(Get-Content -LiteralPath (Join-Path $s.Q 'quarantine_audit.csv') | Where-Object { $_.Trim() }).Count
T 'C12' 'first.actions' 'True' ($r1.Actions -ge 1)
T 'C12' 'second.actions' '0' $r2.Actions
T 'C12' 'third.actions' '0' $r3.Actions
T 'C12' 'audit.rows.stable' $auditRows1 $auditRows3
T 'C12' 'verified.stable' '2' $r3.Verified

# C13 旧入口必须阻断（抛错且不动文件）
$s = New-QSet 'c13-legacy-blocked' 1
$srcF = Join-Path $s.Dir 'target.txt.g000001.new'
$threw = ''
try { $null = Move-GuardOrphanToQuarantine -Path $s.Target -ConfirmToken QUARANTINE -QuarantineRoot $s.Q } catch { $threw = $_.Exception.Message }
T 'C13' 'throws' 'True' ($threw -match 'GUARD5-DEPRECATED')
T 'C13' 'src.untouched' 'True' (Test-Path -LiteralPath $srcF)
T 'C13' 'no-quarantine' 'False' (Test-Path -LiteralPath (Join-Path $s.Q $s.Stem))
T 'C13' 'no-run-file' 'False' (Test-Path -LiteralPath (Get-QRunFile $s.Q))

# C14 旧签名保留（调用方会立刻命中）→ 兼容性可判定
$cmd = Get-Command Move-GuardOrphanToQuarantine
T 'C14' 'param.Path' 'True' ($cmd.Parameters.ContainsKey('Path'))
T 'C14' 'param.Seq' 'True' ($cmd.Parameters.ContainsKey('Seq'))
T 'C14' 'param.ConfirmToken' 'True' ($cmd.Parameters.ContainsKey('ConfirmToken'))
T 'C14' 'param.QuarantineRoot' 'True' ($cmd.Parameters.ContainsKey('QuarantineRoot'))

# C15 ReadOnly 实测定级（沙箱内，不碰正式 ACL）
$s = New-QSet 'c15-readonly' 0
$f1 = Join-Path $s.Dir 'ro-a.txt'; [IO.File]::WriteAllText($f1, 'ro')
[void](Set-GenReadOnly $f1)
T 'C15' 'attr.has-readonly' 'True' (((Get-Item -LiteralPath $f1 -Force).Attributes -band [IO.FileAttributes]::ReadOnly) -ne 0)
$forceOk = $true
try { Remove-Item -LiteralPath $f1 -Force } catch { $forceOk = $false }
T 'C15' 'force-delete-works' 'True' $forceOk
T 'C15' 'gone' 'False' (Test-Path -LiteralPath $f1)
$f2 = Join-Path $s.Dir 'ro-b.txt'; [IO.File]::WriteAllText($f2, 'ro'); [void](Set-GenReadOnly $f2)
[void](Clear-GenReadOnly $f2)
$delOk = $true; try { [IO.File]::Delete($f2) } catch { $delOk = $false }
T 'C15' 'clear-then-delete' 'True' $delOk
$f3 = Join-Path $s.Dir 'ro-c.txt'; [IO.File]::WriteAllText($f3, 'ro'); [void](Set-GenReadOnly $f3)
$mvOk = $true; try { Move-Item -LiteralPath $f3 -Destination (Join-Path $s.Dir 'ro-c2.txt') -Force } catch { $mvOk = $false }
T 'C15' 'rename-works-without-clear' 'True' $mvOk

# C16 隔离搬迁时 ReadOnly 代际文件同样被正确处理
$s = New-QSet 'c16-ro-move' 1
$srcF = Join-Path $s.Dir 'target.txt.g000001.new'
[void](Set-GenReadOnly $srcF)
$sha0 = Sha $srcF
$null = Run-Move $s 'none'
$dstF = Join-Path (QDir $s.Dir $s.Stem 1) 'target.txt.g000001.new'
T 'C16' 'moved' 'True' (Test-Path -LiteralPath $dstF)
T 'C16' 'sha.equal' $sha0 (Sha $dstF)

# 汇总
$fail = @($script:Results | Where-Object { -not $_.Pass }).Count
$csv = Join-Path $here ('evidence\p0_quarantine_v3_run' + $Round + '.csv')
$script:Results | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding utf8
Write-Host ("P0R{0} ASSERTIONS={1} FAIL={2} CSV={3}" -f $Round, $script:Results.Count, $fail, $csv) -ForegroundColor Cyan
if ($fail -eq 0) { Write-Host 'P0: PASS' -ForegroundColor Green; exit 0 } else { Write-Host 'P0: FAIL' -ForegroundColor Red; exit 1 }
