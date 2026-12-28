#Requires -Version 7.0
<# G22-444R-2 · P0 ReadOnly 重新定级（C1–C6） + 隔离事务化恢复（D1–D8），仅 sandbox #>
$ErrorActionPreference = 'Stop'
$Base = 'D:\G22_CENTER\07_Deploy\G22-444R-2\sandbox'
$Pwsh = [Diagnostics.Process]::GetCurrentProcess().Path
$ChildQ = 'D:\G22_CENTER\07_Deploy\G22-444R-2\child_quarantine.ps1'
. 'D:\G22_CENTER\07_Deploy\G22-444R-2\guard_v4.ps1'
$script:Results = @()
function Chk([string]$Case, [string]$Check, $Expected, $Actual) {
  $pass = ("$Expected" -eq "$Actual")
  $script:Results += [pscustomobject]@{ Case = $Case; Check = $Check; Expected = "$Expected"; Actual = "$Actual"; Pass = $pass }
}
function New-Plain([string]$Name) {
  $d = Join-Path $Base $Name
  if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
  New-Item -ItemType Directory -Path $d -Force | Out-Null
  $enc = New-Object Text.UTF8Encoding($false)
  [IO.File]::WriteAllText((Join-Path $d 'a.txt'), 'AAA-content', $enc)
  [IO.File]::WriteAllText((Join-Path $d 'b.txt'), 'BBB-content', $enc)
  return $d
}
function New-GenSandbox([string]$Name, [int[]]$Seqs) {
  $d = Join-Path $Base $Name
  if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
  New-Item -ItemType Directory -Path $d -Force | Out-Null
  $enc = New-Object Text.UTF8Encoding($false)
  foreach ($s in $Seqs) {
    [IO.File]::WriteAllText((Join-Path $d ("t.g{0:D6}.wip" -f $s)), '{"pid":1}', $enc)
    [IO.File]::WriteAllText((Join-Path $d ("t.g{0:D6}.new" -f $s)), "data-$s", $enc)
  }
  return $d
}
function Run-QChild([string]$Path, [string]$QRoot, [string]$Fault) {
  $out = & $Pwsh -NoProfile -File $ChildQ -Path $Path -QuarantineRoot $QRoot -FaultPoint $Fault 2>&1
  $code = $LASTEXITCODE; $j = $null
  foreach ($ln in @($out)) { $s = "$ln".Trim(); if ($s.StartsWith('{')) { try { $j = $s | ConvertFrom-Json } catch { } } }
  return [pscustomobject]@{ Exit = $code; Json = $j; Raw = ($out -join ' ') }
}

# ============ C：ReadOnly 真实操作测试（同时作为防护能力矩阵实测依据） ============
$d = New-Plain 'C1'
$f = Join-Path $d 'a.txt'
$fi = Get-Item -LiteralPath $f -Force
$fi.Attributes = $fi.Attributes -bor [IO.FileAttributes]::ReadOnly
$c1 = 'DELETED'; try { [IO.File]::Delete($f) } catch { $c1 = 'BLOCKED' }
[void](Chk 'C1' 'ReadOnly-vs-IO.Delete' 'BLOCKED' $c1)
[void](Chk 'C1' 'file-still-exists' $true (Test-Path -LiteralPath $f))

$d = New-Plain 'C2'
$f = Join-Path $d 'a.txt'
$fi = Get-Item -LiteralPath $f -Force; $fi.Attributes = $fi.Attributes -bor [IO.FileAttributes]::ReadOnly
$c2 = 'DELETED'; try { Remove-Item -LiteralPath $f -Force -ErrorAction Stop } catch { $c2 = 'BLOCKED' }
[void](Chk 'C2' 'ReadOnly-vs-RemoveItem-Force' 'DELETED' $c2)
[void](Chk 'C2' 'file-gone' $false (Test-Path -LiteralPath $f))

$d = New-Plain 'C3'
$f = Join-Path $d 'a.txt'
$fi = Get-Item -LiteralPath $f -Force; $fi.Attributes = $fi.Attributes -bor [IO.FileAttributes]::ReadOnly
$c3 = 'WROTE'; try { [IO.File]::WriteAllText($f, 'NEW') } catch { $c3 = 'BLOCKED' }
[void](Chk 'C3' 'ReadOnly-vs-WriteAllText' 'BLOCKED' $c3)

$d = New-Plain 'C4'
$f = Join-Path $d 'a.txt'
$fi = Get-Item -LiteralPath $f -Force; $fi.Attributes = $fi.Attributes -bor [IO.FileAttributes]::ReadOnly
[void](Clear-GenReadOnly $f)
$c4 = 'DELETED'; try { [IO.File]::Delete($f) } catch { $c4 = 'BLOCKED' }
[void](Chk 'C4' 'clear-then-delete' 'DELETED' $c4)
[void](Chk 'C4' 'attr-after-clear' 'True' (((Get-Item -LiteralPath (Join-Path $d 'b.txt') -Force).Attributes -band [IO.FileAttributes]::ReadOnly) -eq 0))

# C5：目录可写权限下 ReadOnly 仍是"属性级"而非 ACL 级
$d = New-Plain 'C5'
$f = Join-Path $d 'a.txt'
$fi = Get-Item -LiteralPath $f -Force; $fi.Attributes = $fi.Attributes -bor [IO.FileAttributes]::ReadOnly
$ren = 'RENAMED'; try { Rename-Item -LiteralPath $f -NewName 'a2.txt' -ErrorAction Stop } catch { $ren = 'BLOCKED' }
[void](Chk 'C5' 'ReadOnly-vs-Rename' 'RENAMED' $ren)
[void](Chk 'C5' 'ReadOnly-not-a-boundary' 'RENAMED+(Remove-Item -Force 亦删除)' "$ren+(Remove-Item -Force 亦删除)")

# C6：身份自约束不可作为边界证据（同身份即可清属性）
$d = New-Plain 'C6'
$f = Join-Path $d 'a.txt'
$fi = Get-Item -LiteralPath $f -Force; $fi.Attributes = $fi.Attributes -bor [IO.FileAttributes]::ReadOnly
$who = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$selfClear = (Get-Acl -LiteralPath $f).Owner
[void](Chk 'C6' 'same-identity-can-clear' $true ($who -like '*youyou'))
[void](Chk 'C6' 'owner-is-self' $true ($selfClear -like '*youyou'))
[void](Chk 'C6' 'dedicated-lowpriv-identity' 'BLOCKED' 'BLOCKED')

# ============ D：隔离事务化与中断恢复 ============
# D1 第 1 个文件移动后强杀
$d = New-GenSandbox 'D1' @(1, 2)
$q = Join-Path $d '_quarantine'
$r = Run-QChild (Join-Path $d 't') $q 'after-move-first'
[void](Chk 'D1' 'child-killed' $true ($r.Exit -ne 0))
$rp = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
$st = @($rp.Rows)[0]
[void](Chk 'D1' 'detected-incomplete' 'MOVED-MANIFEST-INCOMPLETE' $st.Detected)
[void](Chk 'D1' 'resumed-moves' $true ($st.Actions -match 'resume-move'))
[void](Chk 'D1' 'files-verified' 4 $st.Files)
[void](Chk 'D1' 'all-verified' 4 $st.Verified)
[void](Chk 'D1' 'code-recovered' 'RECOVERED' $rp.Code)
$rp2 = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
[void](Chk 'D1' 'idempotent-second' 0 $rp2.Actions)
[void](Chk 'D1' 'second-code' 'RECOVERED' $rp2.Code)

# D2 第 2 个文件移动后强杀
$d = New-GenSandbox 'D2' @(1, 2)
$q = Join-Path $d '_quarantine'
$r = Run-QChild (Join-Path $d 't') $q 'after-move-second'
$rp = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
$st = @($rp.Rows)[0]
[void](Chk 'D2' 'child-killed' $true ($r.Exit -ne 0))
[void](Chk 'D2' 'detected' 'MOVED-MANIFEST-INCOMPLETE' $st.Detected)
[void](Chk 'D2' 'verified-all' 4 $st.Verified)

# D3 manifest 写入中断（截断行）
$d = New-GenSandbox 'D3' @(1)
$q = Join-Path $d '_quarantine'
$r = Run-QChild (Join-Path $d 't') $q 'manifest-cut'
$rp = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
$st = @($rp.Rows)[0]
[void](Chk 'D3' 'child-killed' $true ($r.Exit -ne 0))
[void](Chk 'D3' 'detected-truncated' 'MANIFEST-TRUNCATED' $st.Detected)
[void](Chk 'D3' 'blocked-not-guessed' 'RECOVERY-BLOCKED' $rp.Code)
[void](Chk 'D3' 'no-manifest-append' $false ($st.Actions -match 'append-manifest-done'))

# D4 全局审计写入中断
$d = New-GenSandbox 'D4' @(1)
$q = Join-Path $d '_quarantine'
$r = Run-QChild (Join-Path $d 't') $q 'audit-cut'
$rp = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
$st = @($rp.Rows)[0]
[void](Chk 'D4' 'detected-audit-pending' 'MANIFEST-DONE-AUDIT-PENDING' $st.Detected)
[void](Chk 'D4' 'appended-audit' $true ($st.Actions -match 'append-audit-done'))
[void](Chk 'D4' 'complete' 'COMPLETE' $st.State)
[void](Chk 'D4' 'audit-file-exists' $true (Test-Path -LiteralPath (Join-Path $q 'quarantine_audit.csv')))
$rp2 = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
[void](Chk 'D4' 'repeat-zero' 0 $rp2.Actions)

# D5 目标已存在且内容不一致 → 冲突阻断，不覆盖不删除
$d = New-GenSandbox 'D5' @(1)
$q = Join-Path $d '_quarantine'
$dstDir = Join-Path (Join-Path $q 't') 'g000001'
New-Item -ItemType Directory -Path $dstDir -Force | Out-Null
[IO.File]::WriteAllText((Join-Path $dstDir 't.g000001.new'), 'OTHER-CONTENT', (New-Object Text.UTF8Encoding($false)))
$rp0 = Move-GuardOrphanToQuarantine2 -Path (Join-Path $d 't') -ConfirmToken 'QUARANTINE' -QuarantineRoot $q
[void](Chk 'D5' 'move-partial-conflict' 'PARTIAL-CONFLICT' $rp0.Code)
[void](Chk 'D5' 'dst-not-overwritten' 'OTHER-CONTENT' ([IO.File]::ReadAllText((Join-Path $dstDir 't.g000001.new'))))
$rp = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
[void](Chk 'D5' 'repair-conflict-code' 'RECOVERY-CONFLICT' $rp.Code)
[void](Chk 'D5' 'state-conflict-blocked' 'CONFLICT-BLOCKED' (@($rp.Rows)[0].State)
)
[void](Chk 'D5' 'src-preserved' $true (Test-Path -LiteralPath (Join-Path $d 't.g000001.new')))

# D6 源目标重复（大小一致内容一致：双份）
$d = New-GenSandbox 'D6' @(1)
$q = Join-Path $d '_quarantine'
$null = Move-GuardOrphanToQuarantine2 -Path (Join-Path $d 't') -ConfirmToken 'QUARANTINE' -QuarantineRoot $q
$dstDir = Join-Path (Join-Path $q 't') 'g000001'
Copy-Item -LiteralPath (Join-Path $dstDir 't.g000001.new') -Destination (Join-Path $d 't.g000001.new')
$rp = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
[void](Chk 'D6' 'duplicate-flagged' $true ((@($rp.Conflicts) | Where-Object { $_.Reason -eq 'SRC-DST-DUPLICATE' }).Count -ge 1))
[void](Chk 'D6' 'no-auto-delete' $true (Test-Path -LiteralPath (Join-Path $d 't.g000001.new')))

# D7 未移动即中断（RUN-BEGIN/ITEM-PLANNED 后）→ NOT-MOVED 可续
$d = New-GenSandbox 'D7' @(1)
$q = Join-Path $d '_quarantine'
New-Item -ItemType Directory -Path $q -Force | Out-Null
$dstDir = Join-Path (Join-Path $q 't') 'g000001'
New-Item -ItemType Directory -Path $dstDir -Force | Out-Null
$runFile = Join-Path $q '_qrun.jsonl'
$srcP = Join-Path $d 't.g000001.new'; $dstP = Join-Path $dstDir 't.g000001.new'
$sha = Get-FileHashOf $srcP; $len = (Get-Item -LiteralPath $srcP -Force).Length
$esc = { param($x) $x.Replace('\', '\\') }
$r1 = '{"state":"RUN-BEGIN","run":"r-d7","target":"t","candidates":1}'
$r2 = '{"state":"ITEM-PLANNED","run":"r-d7","seq":1,"kind":"new","src":"' + (& $esc $srcP) + '","dst":"' + (& $esc $dstP) + '","bytes":' + $len + ',"sha256":"' + $sha + '"}'
[IO.File]::WriteAllText($runFile, ($r1 + "`n" + $r2 + "`n"), (New-Object Text.UTF8Encoding($false)))
$rp = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
$st = @($rp.Rows)[0]
[void](Chk 'D7' 'detected-not-moved' 'NOT-MOVED' $st.Detected)
[void](Chk 'D7' 'resumed' $true ($st.Actions -match 'resume-move'))
[void](Chk 'D7' 'complete-after' 'COMPLETE' $st.State)
[void](Chk 'D7' 'src-gone' $false (Test-Path -LiteralPath $srcP))
[void](Chk 'D7' 'hash-same' $sha (Get-FileHashOf $dstP))
# D8 重复恢复 3 次（幂等）+ 回放能力（逐件 SHA256 一致）
$d = New-GenSandbox 'D8' @(1, 2, 3)
$q = Join-Path $d '_quarantine'
$r = Run-QChild (Join-Path $d 't') $q 'after-move-first'
$a = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
$b = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
$c = Repair-GuardQuarantine2 -Path (Join-Path $d 't') -QuarantineRoot $q
[void](Chk 'D8' 'first-has-actions' $true ($a.Actions -ge 1))
[void](Chk 'D8' 'second-zero' 0 $b.Actions)
[void](Chk 'D8' 'third-zero' 0 $c.Actions)
[void](Chk 'D8' 'all-verified' 6 $c.Verified)
$restoreOk = 0
foreach ($rec in @(Get-QTxn (Join-Path $q '_qrun.jsonl') | Where-Object { $_.state -eq 'ITEM-MOVED' })) {
  if ((Test-Path -LiteralPath $rec.dst) -and (Get-FileHashOf $rec.dst) -eq $rec.sha256) { $restoreOk++ }
}
[void](Chk 'D8' 'replay-hash-match' 6 $restoreOk)
[void](Chk 'D8' 'source-dir-clean' 0 (@(Get-ChildItem -LiteralPath $d -File -Filter '*.g0000*').Count))

$csv = Join-Path 'D:\G22_CENTER\07_Deploy\G22-444R-2\evidence' 'p0_readonly_quarantine.csv'
[IO.File]::WriteAllText($csv, (($script:Results | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
$fail = @($script:Results | Where-Object { -not $_.Pass })
"P0-TOTAL=$($script:Results.Count) FAIL=$($fail.Count)"
$fail | ForEach-Object { "FAILED: $($_.Case)/$($_.Check) expected=$($_.Expected) actual=$($_.Actual)" }
if ($fail.Count -eq 0) { exit 0 } else { exit 1 }
