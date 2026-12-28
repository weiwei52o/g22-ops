#Requires -Version 7.0
<#
  G22-444R · P0 代际发布恢复机制 故障注入（T1–T8）
  仅作用于 D:\G22_CENTER\07_Deploy\G22-444R\sandbox\，不触碰任何正式文件。
#>
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-444R\sandbox'
$Pwsh = [Diagnostics.Process]::GetCurrentProcess().Path
. 'D:\G22_CENTER\07_Deploy\G22-444R\guard_v3.ps1'

function Add-DenySddl([string]$path, [int]$mask, [string]$aceFlags) {
  $acl = Get-Acl -LiteralPath $path
  $s = $acl.GetSecurityDescriptorSddlForm('All')
  $i = $s.IndexOf('D:'); $j = $s.IndexOf('S:', $i); if ($j -lt 0) { $j = $s.Length }
  $pre = $s.Substring(0, $i); $dacl = $s.Substring($i + 2, $j - $i - 2); $post = $s.Substring($j)
  $ctl = ''
  while ($dacl -match '^(AI|PA|P)') { $ctl += $Matches[1]; $dacl = $dacl.Substring($Matches[1].Length) }
  $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
  $ace = '(D;' + $aceFlags + ';0x' + $mask.ToString('X') + ';;;' + $sid + ')'
  $fs = New-Object Security.AccessControl.FileSecurity
  $fs.SetSecurityDescriptorSddlForm($pre + 'D:' + $ctl + $ace + $dacl + $post)
  Set-Acl -LiteralPath $path -AclObject $fs
}
function Clear-Deny([string]$path) {
  if (-not (Test-Path -LiteralPath $path)) { return }
  $acl = Get-Acl -LiteralPath $path
  $changed = $false
  foreach ($r in @($acl.Access | Where-Object { $_.AccessControlType -eq 'Deny' })) { [void]$acl.RemoveAccessRule($r); $changed = $true }
  if ($changed) { try { Set-Acl -LiteralPath $path -AclObject $acl } catch { } }
}

$script:R = @()
function Chk([string]$Case, [string]$Check, $Expected, $Actual) {
  $pass = ($Expected -eq $Actual)
  $script:R += [pscustomobject]@{ Case = $Case; Check = $Check; Expected = "$Expected"; Actual = "$Actual"; Pass = $pass }
  return $pass
}
function New-Case([string]$Name) {
  $d = Join-Path $Root $Name
  if (Test-Path -LiteralPath $d) { Get-ChildItem -LiteralPath $d -Recurse -File -Force | ForEach-Object { Clear-Deny $_.FullName }; Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue }
  New-Item -ItemType Directory -Path $d -Force | Out-Null
  $p = Join-Path $d 'ledger.md'
  [IO.File]::WriteAllText($p, 'LIVE-ORIGINAL', (New-Object Text.UTF8Encoding($false)))
  Add-DenySddl $p 0x10000 ''
  return $p
}
function Run-Child([string[]]$A) {
  $out = & $Pwsh -NoProfile -File (Join-Path 'D:\G22_CENTER\07_Deploy\G22-444R' 'child_gen.ps1') @A 2>&1
  return ($out -join ' ')
}
function Write-Content([string]$dir, [string]$name, [string]$content) {
  $f = Join-Path $dir $name
  [IO.File]::WriteAllText($f, $content, (New-Object Text.UTF8Encoding($false)))
  return $f
}

if (Test-Path -LiteralPath $Root) {
  Get-ChildItem -LiteralPath $Root -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object { Clear-Deny $_.FullName }
  Remove-Item -LiteralPath $Root -Recurse -Force -ErrorAction SilentlyContinue
}
New-Item -ItemType Directory -Path $Root -Force | Out-Null

# ---------------- T1 正常发布 + 读者读最新已提交代 ----------------
$p = New-Case 'T1'
$live0 = Get-FileHashOf $p
$r1 = Write-GuardText3 -Path $p -Content 'V1-CONTENT'
$r2 = Write-GuardText3 -Path $p -Content 'V2-CONTENT-LONGER'
$rd = Read-GuardText3 -Path $p
[void](Chk 'T1' 'method-routeB' 'gen-publish' $r1.Method)
[void](Chk 'T1' 'seq-monotonic' '1,2' ("$($r1.Seq),$($r2.Seq)"))
[void](Chk 'T1' 'reader-latest' 'V2-CONTENT-LONGER' $rd.Text)
[void](Chk 'T1' 'reader-source' 'generation' $rd.Source)
[void](Chk 'T1' 'live-unmodified' $live0 (Get-FileHashOf $p))
$inv = @(Get-GuardInventory -Path $p)
[void](Chk 'T1' 'all-committed' 2 (@($inv | Where-Object { $_.State -eq 'COMMITTED' }).Count))
$attrOk = [bool]((Get-Item -LiteralPath (Get-GenPath $p 2 'new') -Force).Attributes -band [IO.FileAttributes]::ReadOnly)
[void](Chk 'T1' 'gen-readonly-protected' $true $attrOk)

# ---------------- T2 写入 .new 中途强制终止 ----------------
$p = New-Case 'T2'
$cf = Write-Content (Split-Path -Parent $p) 'c2.txt' ('P2-PARTIAL-' + ('x' * 400))
$null = Run-Child @('-Mode', 'partial-new', '-Path', $p, '-ContentFile', $cf)
$inv = @(Get-GuardInventory -Path $p)
[void](Chk 'T2' 'state' 'INTERRUPTED-WRITING' (@($inv | Where-Object { $_.Seq -eq 1 })[0].State))
$rd = Read-GuardText3 -Path $p
[void](Chk 'T2' 'reader-fallback-live' 'LIVE-ORIGINAL' $rd.Text)
[void](Chk 'T2' 'partial-new-kept' $true (Test-Path -LiteralPath (Get-GenPath $p 1 'new')))
[void](Chk 'T2' 'no-ok' $false (Test-Path -LiteralPath (Get-GenPath $p 1 'ok')))

# ---------------- T3 .new 写完、提交标记未生成时终止 ----------------
$p = New-Case 'T3'
$cf = Write-Content (Split-Path -Parent $p) 'c3.txt' 'P3-FULL-NEW-NO-MARKER'
$null = Run-Child @('-Mode', 'full-new-no-ok', '-Path', $p, '-ContentFile', $cf)
$inv = @(Get-GuardInventory -Path $p)
$g = @($inv | Where-Object { $_.Seq -eq 1 })[0]
[void](Chk 'T3' 'state' 'INTERRUPTED-WRITING' $g.State)
[void](Chk 'T3' 'new-bytes-match' $true ($g.Bytes -eq (Get-Item -LiteralPath $cf).Length))
[void](Chk 'T3' 'reader-fallback-live' 'LIVE-ORIGINAL' (Read-GuardText3 -Path $p).Text)

# ---------------- T4 .ok 存在但内容损坏 ----------------
$p = New-Case 'T4'
$null = Write-GuardText3 -Path $p -Content 'T4-V1'
$null = Write-GuardText3 -Path $p -Content 'T4-V2'
$ok2 = Get-GenPath $p 2 'ok'
[void](Clear-GenReadOnly $ok2)
[IO.File]::WriteAllText($ok2, '{ this is not json', (New-Object Text.UTF8Encoding($false)))
$inv = @(Get-GuardInventory -Path $p)
[void](Chk 'T4a' 'state' 'MARKER-CORRUPT' (@($inv | Where-Object { $_.Seq -eq 2 })[0].State))
[void](Chk 'T4a' 'reader-skips-corrupt' 'T4-V1' (Read-GuardText3 -Path $p).Text)
$bad = [ordered]@{ schema_version = 1; seq = 2; sha256 = 'DEADBEEF'; bytes = 6; ts = 'x'; pid = 1 } | ConvertTo-Json -Compress
[IO.File]::WriteAllText($ok2, $bad, (New-Object Text.UTF8Encoding($false)))
$inv = @(Get-GuardInventory -Path $p)
[void](Chk 'T4b' 'state' 'MARKER-MISMATCH' (@($inv | Where-Object { $_.Seq -eq 2 })[0].State))
[void](Chk 'T4b' 'reader-skips-mismatch' 'T4-V1' (Read-GuardText3 -Path $p).Text)

# ---------------- T5 孤儿 .new 扫描/保留/隔离/回放 ----------------
$p = New-Case 'T5'
$orphan = Get-GenPath $p 1 'new'
[IO.File]::WriteAllText($orphan, 'ORPHAN-CONTENT-NO-CLAIM', (New-Object Text.UTF8Encoding($false)))
$inv = @(Get-GuardInventory -Path $p)
[void](Chk 'T5' 'state' 'ORPHAN-NEW' (@($inv | Where-Object { $_.Seq -eq 1 })[0].State))
[void](Chk 'T5' 'reader-does-not-use-orphan' 'LIVE-ORIGINAL' (Read-GuardText3 -Path $p).Text)
$null = Get-GuardInventory -Path $p
$cl = Remove-GuardGeneration3 -Path $p -Keep 2 -ConfirmToken DELETE
[void](Chk 'T5' 'orphan-survives-cleanup' $true (Test-Path -LiteralPath $orphan))
$q = Move-GuardOrphanToQuarantine -Path $p -ConfirmToken QUARANTINE
[void](Chk 'T5' 'quarantined-count' 1 @($q).Count)
[void](Chk 'T5' 'orphan-moved-away' $false (Test-Path -LiteralPath $orphan))
[void](Chk 'T5' 'audit-csv-exists' $true (Test-Path -LiteralPath (Join-Path (Split-Path -Parent $p) '_quarantine\quarantine_audit.csv')))
$null = Restore-GuardQuarantine -Path $p -Seq 1
[void](Chk 'T5' 'restore-returns-orphan' 'ORPHAN-NEW' (@(Get-GuardInventory -Path $p | Where-Object { $_.Seq -eq 1 })[0].State))

# ---------------- T6 清理过程中进程中断 + 清理顺序门禁 ----------------
$p = New-Case 'T6'
$null = Write-GuardText3 -Path $p -Content 'T6-V1'
$null = Write-GuardText3 -Path $p -Content 'T6-V2'
$null = Write-GuardText3 -Path $p -Content 'T6-V3'
$null = Run-Child @('-Mode', 'cleanup-kill', '-Path', $p, '-BreakSeq', '1')
$inv = @(Get-GuardInventory -Path $p)
[void](Chk 'T6' 'interrupted-cleanup-state' 'DATA-MISSING' (@($inv | Where-Object { $_.Seq -eq 1 })[0].State))
[void](Chk 'T6' 'reader-ok-after-interrupt' 'T6-V3' (Read-GuardText3 -Path $p).Text)
$script:LastRecoveryScan = $null
$threw = $false
try { $null = Remove-GuardGeneration3 -Path $p -Keep 1 -ConfirmToken DELETE } catch { $threw = $true }
[void](Chk 'T6' 'cleanup-requires-scan' $true $threw)
$null = Get-GuardInventory -Path $p
$cl = Remove-GuardGeneration3 -Path $p -Keep 2 -ConfirmToken DELETE
[void](Chk 'T6' 'cleanup-warnings-empty' 0 @($cl.Warnings).Count)
[void](Chk 'T6' 'reader-after-cleanup' 'T6-V3' (Read-GuardText3 -Path $p).Text)

# ---------------- T7 多代并发发布，读者始终读完整已提交代 ----------------
$p = New-Case 'T7'
$contents = @()
$procs = @()
for ($i = 1; $i -le 5; $i++) {
  $c = "T7-CONCURRENT-$i-" + ('Y' * (100 * $i))
  $contents += $c
  $cf = Write-Content (Split-Path -Parent $p) "c7_$i.txt" $c
  $procs += Start-Process -FilePath $Pwsh -ArgumentList @('-NoProfile', '-File', 'D:\G22_CENTER\07_Deploy\G22-444R\child_gen.ps1', '-Mode', 'publish', '-Path', $p, '-ContentFile', $cf) -PassThru
}
$reads = @()
for ($k = 0; $k -lt 40; $k++) {
  try { $reads += (Read-GuardText3 -Path $p).Text } catch { $reads += "ERROR:$($_.Exception.Message)" }
  Start-Sleep -Milliseconds 25
}
foreach ($pr in $procs) { $pr.WaitForExit() }
$valid = @('LIVE-ORIGINAL') + $contents
$bad = @($reads | Where-Object { $valid -notcontains $_ })
[void](Chk 'T7' 'reads-all-complete' 0 $bad.Count)
$inv = @(Get-GuardInventory -Path $p)
$dupSeq = @($inv | Group-Object Seq | Where-Object { $_.Count -gt 1 }).Count
[void](Chk 'T7' 'committed-count' 5 (@($inv | Where-Object { $_.State -eq 'COMMITTED' }).Count))
[void](Chk 'T7' 'no-seq-collision' 0 $dupSeq)

# ---------------- T8 保留策略执行后仍可恢复最近有效代 ----------------
$p = New-Case 'T8'
for ($i = 1; $i -le 4; $i++) { $null = Write-GuardText3 -Path $p -Content "T8-V$i" }
$null = Get-GuardInventory -Path $p
$cl = Remove-GuardGeneration3 -Path $p -Keep 2 -ConfirmToken DELETE
$inv = @(Get-GuardInventory -Path $p)
[void](Chk 'T8' 'kept-committed' 2 (@($inv | Where-Object { $_.State -eq 'COMMITTED' }).Count))
[void](Chk 'T8' 'min-seq-kept' 3 (($inv | Where-Object { $_.State -eq 'COMMITTED' } | Measure-Object -Property Seq -Minimum).Minimum))
[void](Chk 'T8' 'reader-latest-after-retention' 'T8-V4' (Read-GuardText3 -Path $p).Text)
[void](Chk 'T8' 'retention-warnings' 0 @($cl.Warnings).Count)

# ---------------- 汇总 ----------------
$csv = Join-Path 'D:\G22_CENTER\07_Deploy\G22-444R\evidence' 'p0_recovery.csv'
[IO.File]::WriteAllText($csv, (($script:R | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
$fail = @($script:R | Where-Object { -not $_.Pass })
"P0-TOTAL=$($script:R.Count) FAIL=$($fail.Count)"
$fail | ForEach-Object { "FAILED: $($_.Case)/$($_.Check) expected=$($_.Expected) actual=$($_.Actual)" }
# 清理沙箱 ACL 以便保留现场可读
Get-ChildItem -LiteralPath $Root -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object { Clear-Deny $_.FullName }
if ($fail.Count -eq 0) { exit 0 } else { exit 1 }
