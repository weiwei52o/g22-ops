#Requires -Version 7.0
# G22-444 P0-2：原子写入候选修复的故障注入（7 项），全部在沙箱目录执行，生产零接触
param(
  [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-444',
  [string]$PwshExe = 'C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\pwsh\pwsh.exe'
)
$ErrorActionPreference = 'Continue'
$utf8 = New-Object Text.UTF8Encoding($false)
$OutDir = Join-Path $Root 'evidence'
$Sand = Join-Path $Root 'sandbox\p0'
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
if (Test-Path -LiteralPath $Sand) { Remove-Item -LiteralPath $Sand -Recurse -Force }
New-Item -ItemType Directory -Path $Sand -Force | Out-Null

$Guard = Join-Path $Root 'guard_v2.ps1'
$Child = Join-Path $Root 'child_pub.ps1'
. $Guard

$me = "$env:USERDOMAIN\$env:USERNAME"
$sid = (New-Object Security.Principal.NTAccount($me)).Translate([Security.Principal.SecurityIdentifier]).Value
function AddDenySddl([string]$p, [int]$mask, [string]$flags) {
  $acl = Get-Acl -LiteralPath $p
  $s = $acl.GetSecurityDescriptorSddlForm('All')
  $i = $s.IndexOf('D:'); $j = $s.IndexOf('S:', $i); if ($j -lt 0) { $j = $s.Length }
  $pre = $s.Substring(0, $i); $dacl = $s.Substring($i + 2, $j - $i - 2); $post = $s.Substring($j)
  $ctl = ''; while ($dacl -match '^(AI|PA|P)') { $ctl += $Matches[1]; $dacl = $dacl.Substring($Matches[1].Length) }
  $ace = '(D;' + $flags + ';0x' + $mask.ToString('X') + ';;;' + $sid + ')'
  $fs = New-Object Security.AccessControl.FileSecurity
  $fs.SetSecurityDescriptorSddlForm($pre + 'D:' + $ctl + $ace + $dacl + $post)
  Set-Acl -LiteralPath $p -AclObject $fs
}
function Sha([string]$p) { if (Test-Path -LiteralPath $p) { return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash } return '' }
function Len([string]$p) { if (Test-Path -LiteralPath $p) { return (Get-Item -LiteralPath $p).Length } return -1 }
function NewCase([string]$name, [string]$denyFlags, [int]$denyMask, [bool]$existFile = $true) {
  $d = Join-Path $Sand $name
  New-Item -ItemType Directory -Path $d -Force | Out-Null
  $t = Join-Path $d 'live.md'
  if ($existFile) { [IO.File]::WriteAllText($t, ('LIVE-ORIGINAL-' + ('Z' * 400)), $utf8) }
  if ($denyMask -gt 0) {
    AddDenySddl $d $denyMask $denyFlags
    if ($existFile) { AddDenySddl $t $denyMask '' }
  }
  Set-GuardLog2 (Join-Path $d 'guard.log')
  return [pscustomobject]@{ Dir = $d; Target = $t }
}

$rows = @()
function AddRow($id, $scenario, $expect, $observed, $pass, $note) {
  $script:rows += [pscustomobject]@{ Id = $id; Scenario = $scenario; Expect = $expect; Observed = $observed; Pass = $pass; Note = $note }
}

# ---------- T01 正常原子替换（无 DENY） ----------
$c = NewCase 'T01' '' 0
$before = Sha $c.Target; $beforeLen = Len $c.Target
$newText = 'T01-NEW-CONTENT-' + ('A' * 500)
$r = $null
try { $r = Write-GuardText2 -Path $c.Target -Content $newText } catch { $r = $null; $err = $_.Exception.Message }
$after = Sha $c.Target
AddRow 'T01' '无 ACL 限制下正常发布' 'method=atomic-replace 且 live 更新为新内容、写后哈希吻合' `
  ("method=" + $(if ($r) { $r.Method } else { 'THROW' }) + " liveChanged=" + ($after -ne $before) + " bytes=" + (Len $c.Target) + $(if ($r) { " warnings=" + ($r.Warnings -join ';') } else { " err=$err" })) `
  ([bool]($r -and $r.Method -eq 'atomic-replace' -and $after -ne $before -and (Len $c.Target) -eq [Text.Encoding]::UTF8.GetByteCount($newText))) `
  ("before=$before($beforeLen) after=$after")

# ---------- T02 生产等价 DENY 下发布（必须走 gen-publish，live 不变） ----------
$c = NewCase 'T02' 'OICI' 0x10040
$before = Sha $c.Target; $beforeLen = Len $c.Target
$newText = 'T02-NEW-CONTENT-' + ('B' * 500)
$r = $null
try { $r = Write-GuardText2 -Path $c.Target -Content $newText } catch { $r = $null; $err = $_.Exception.Message }
$after = Sha $c.Target
$read = $null
try { $read = Read-GuardText2 -Path $c.Target } catch { $read = '' }
$gens = @(Get-GuardGenerations $c.Target)
$committed = @($gens | Where-Object { $_.State -eq 'COMMITTED' })
AddRow 'T02' '生产等价 DENY(0x10040) 下发布' 'method=gen-publish、live 字节不变、读者取到新内容、恰有 1 个 COMMITTED 代际' `
  ("method=" + $(if ($r) { $r.Method } else { 'THROW' }) + " liveUnchanged=" + ($after -eq $before) + " readerGotNew=" + ($read -eq $newText) + " committed=" + $committed.Count + $(if ($r) { " warnings=" + ($r.Warnings -join ';') } else { " err=$err" })) `
  ([bool]($r -and $r.Method -eq 'gen-publish' -and $after -eq $before -and $read -eq $newText -and $committed.Count -eq 1)) `
  ("before=$before($beforeLen) after=$after readerLen=" + $read.Length)

# ---------- T03 写数据中途进程被杀 ----------
$c = NewCase 'T03' 'OICI' 0x10040
$before = Sha $c.Target
$psi = New-Object Diagnostics.ProcessStartInfo
$psi.FileName = $PwshExe; $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true
$psi.ArgumentList.Add('-NoProfile'); $psi.ArgumentList.Add('-File'); $psi.ArgumentList.Add($Child)
$psi.ArgumentList.Add('-GuardPath'); $psi.ArgumentList.Add($Guard)
$psi.ArgumentList.Add('-Target'); $psi.ArgumentList.Add($c.Target)
$psi.ArgumentList.Add('-Content'); $psi.ArgumentList.Add(('T03-HALF-' + ('C' * 2000)))
$psi.ArgumentList.Add('-Mode'); $psi.ArgumentList.Add('partial')
$ps = [Diagnostics.Process]::Start($psi)
$line = $ps.StandardOutput.ReadLine()
Start-Sleep -Milliseconds 300
$ps.Kill($true); $ps.WaitForExit()
$after = Sha $c.Target
$gens = @(Get-GuardGenerations $c.Target)
$committed = @($gens | Where-Object { $_.State -eq 'COMMITTED' })
$orphanNew = @(Get-ChildItem -LiteralPath $c.Dir -File -Filter 'live.md.g*.new' -ErrorAction SilentlyContinue)
$read = Read-GuardText2 -Path $c.Target
AddRow 'T03' '代际数据写到一半进程被强杀（Kill -Force）' 'live 哈希不变、无 COMMITTED 代际、读者仍返回原内容、孤儿 .new 可枚举' `
  ("childSaid=" + $line + " liveUnchanged=" + ($after -eq $before) + " committed=" + $committed.Count + " orphanNew=" + $orphanNew.Count + " readerIsOriginal=" + ($read -like 'LIVE-ORIGINAL*')) `
  ([bool]($after -eq $before -and $committed.Count -eq 0 -and $orphanNew.Count -ge 1 -and $read -like 'LIVE-ORIGINAL*')) `
  ("orphans=" + (($orphanNew | ForEach-Object { $_.Name + ':' + $_.Length }) -join ','))

# ---------- T04 提交成功但清理失败（DENY 下删不掉） ----------
$c = NewCase 'T04' 'OICI' 0x10040
$r1 = $null; $r2 = $null
try { $r1 = Write-GuardText2 -Path $c.Target -Content ('T04-G1-' + ('D' * 300)) } catch { $err = $_.Exception.Message }
try { $r2 = Write-GuardText2 -Path $c.Target -Content ('T04-G2-' + ('E' * 300)) } catch { $err = $_.Exception.Message }
# 说明：实测新建的 .new/.ok 不会继承目录 DENY（DACL 未传播到新子项），因此"清理失败"要用显式 DENY 注入
$g1new = Join-Path $c.Dir 'live.md.g000001.new'
$g1ok  = Join-Path $c.Dir 'live.md.g000001.ok'
AddDenySddl $g1new 0x10000 ''
AddDenySddl $g1ok 0x10000 ''
$cl = $null
try { $cl = Remove-GuardGeneration -Path $c.Target -Keep 1 -ConfirmToken 'DELETE' } catch { $cl = $null; $cerr = $_.Exception.Message }
$gens = @(Get-GuardGenerations $c.Target)
AddRow 'T04' '提交成功后清理旧代际失败（DENY 拦删除）' '清理不抛未捕获异常、Warnings 非空、旧代际仍存在、最新代际仍为 G2' `
  ("gen1=" + $(if ($r1) { $r1.Gen } else { 'THROW' }) + " gen2=" + $(if ($r2) { $r2.Gen } else { 'THROW' }) + " warnCount=" + $(if ($cl) { $cl.Warnings.Count } else { 'THROW' }) + " gensStill=" + $gens.Count + " latest=" + (Get-GuardLatestGen $c.Target).Seq) `
  ([bool]($r1 -and $r2 -and $cl -and $cl.Warnings.Count -ge 1 -and $gens.Count -ge 2 -and (Get-GuardLatestGen $c.Target).Seq -eq 'g000002')) `
  ("warn=" + $(if ($cl) { ($cl.Warnings -join ' | ') } else { $cerr }))

# ---------- T05 写入被拒（模拟磁盘/权限写失败：目录 DENY(FILE_ADD_FILE)） ----------
$c = NewCase 'T05' '' 0
$before = Sha $c.Target; $beforeLen = Len $c.Target
AddDenySddl $c.Dir 0x2 'OICI'   # FILE_ADD_FILE
$threw = $false; $msg = ''
try { $null = Write-GuardText2 -Path $c.Target -Content ('T05-' + ('F' * 300)) } catch { $threw = $true; $msg = $_.Exception.Message }
$acl2 = Get-Acl -LiteralPath $c.Dir; $acl2.Access | Where-Object { $_.AccessControlType -eq 'Deny' } | ForEach-Object { [void]$acl2.RemoveAccessRule($_) }; Set-Acl -LiteralPath $c.Dir -AclObject $acl2
$after = Sha $c.Target
$markers = @(Get-ChildItem -LiteralPath $c.Dir -File -Filter '*.ok' -ErrorAction SilentlyContinue)
AddRow 'T05' '写入阶段被拒（模拟磁盘/权限失败：DENY FILE_ADD_FILE）' '抛异常、live 哈希与长度不变、无任何 .ok 标记' `
  ("threw=" + $threw + " liveUnchanged=" + (($after -eq $before) -and ((Len $c.Target) -eq $beforeLen)) + " markers=" + $markers.Count + " msg=" + $msg) `
  ([bool]($threw -and $after -eq $before -and $markers.Count -eq 0)) `
  'SIMULATED：用 ACL 拒绝新增文件模拟磁盘写入失败，非物理磁盘故障'

# ---------- T06 发布后进程强杀 + 恢复扫描（不删任何东西） ----------
$c = NewCase 'T06' 'OICI' 0x10040
$before = Sha $c.Target
$r = $null
try { $r = Write-GuardText2 -Path $c.Target -Content ('T06-COMMITTED-' + ('G' * 400)) } catch { $err = $_.Exception.Message }
# 再制造一个"数据写完但未提交"的孤儿
$psi = New-Object Diagnostics.ProcessStartInfo
$psi.FileName = $PwshExe; $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true
$psi.ArgumentList.Add('-NoProfile'); $psi.ArgumentList.Add('-File'); $psi.ArgumentList.Add($Child)
$psi.ArgumentList.Add('-GuardPath'); $psi.ArgumentList.Add($Guard)
$psi.ArgumentList.Add('-Target'); $psi.ArgumentList.Add($c.Target)
$psi.ArgumentList.Add('-Content'); $psi.ArgumentList.Add('T06-ORPHAN')
$psi.ArgumentList.Add('-Mode'); $psi.ArgumentList.Add('kill-after-data')
$ps = [Diagnostics.Process]::Start($psi); $null = $ps.StandardOutput.ReadToEnd(); $ps.WaitForExit()
$gens = @(Get-GuardGenerations $c.Target)
$committed = @($gens | Where-Object { $_.State -eq 'COMMITTED' })
$orphans = @(Get-ChildItem -LiteralPath $c.Dir -File -Filter 'live.md.g*.new' -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '\.g000001\.' })
$read = Read-GuardText2 -Path $c.Target
AddRow 'T06' '已提交 1 代 + 追加一个未提交孤儿 .new，做恢复扫描' 'live 哈希不变、COMMITTED=1、孤儿 .new 存在且未被删、读者取已提交代' `
  ("liveUnchanged=" + ((Sha $c.Target) -eq $before) + " committed=" + $committed.Count + " orphans=" + $orphans.Count + " readerIsCommitted=" + ($read -eq ('T06-COMMITTED-' + ('G' * 400)))) `
  ([bool](((Sha $c.Target) -eq $before) -and $committed.Count -eq 1 -and $orphans.Count -ge 1 -and $read -like 'T06-COMMITTED*')) `
  ("orphans=" + (($orphans | ForEach-Object { $_.Name + ':' + $_.Length }) -join ','))

# ---------- T07 并发发布（2 进程同时写同一目标） ----------
$c = NewCase 'T07' 'OICI' 0x10040
$before = Sha $c.Target
$procs = @()
foreach ($i in 1..3) {
  $psi = New-Object Diagnostics.ProcessStartInfo
  $psi.FileName = $PwshExe; $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true
  $psi.ArgumentList.Add('-NoProfile'); $psi.ArgumentList.Add('-File'); $psi.ArgumentList.Add($Child)
  $psi.ArgumentList.Add('-GuardPath'); $psi.ArgumentList.Add($Guard)
  $psi.ArgumentList.Add('-Target'); $psi.ArgumentList.Add($c.Target)
  $psi.ArgumentList.Add('-Content'); $psi.ArgumentList.Add("T07-WRITER-$i")
  $psi.ArgumentList.Add('-Mode'); $psi.ArgumentList.Add('normal')
  $procs += [Diagnostics.Process]::Start($psi)
}
$outs = @()
foreach ($p in $procs) { $outs += $p.StandardOutput.ReadToEnd(); $p.WaitForExit() }
$gens = @(Get-GuardGenerations $c.Target)
$committed = @($gens | Where-Object { $_.State -eq 'COMMITTED' })
$seqs = @($gens | ForEach-Object { $_.Seq })
$dup = @($seqs | Group-Object | Where-Object { $_.Count -gt 1 })
$read = Read-GuardText2 -Path $c.Target
AddRow 'T07' '3 进程并发发布同一目标（DENY 下 gen-publish）' '代际序号无重复、全部可读、live 哈希不变、读者取到最新已提交代' `
  ("seqs=" + ($seqs -join ',') + " dupSeqs=" + $dup.Count + " committed=" + $committed.Count + " liveUnchanged=" + ((Sha $c.Target) -eq $before) + " reader=" + $read) `
  ([bool]($dup.Count -eq 0 -and $committed.Count -ge 1 -and ((Sha $c.Target) -eq $before) -and $read -match '^T07-WRITER-')) `
  ("stdout=" + ($outs -join ' / ').Replace("`n", ' '))

$csv = Join-Path $OutDir 'p0_faultinjection.csv'
[IO.File]::WriteAllText($csv, (($rows | ConvertTo-Csv -NoTypeInformation) -join "`n"), $utf8)
$rows | Format-List Id,Pass,Scenario,Observed,Note | Out-String -Width 400
$fail = @($rows | Where-Object { -not $_.Pass }).Count
"---- P0 故障注入：PASS $($rows.Count - $fail) / $($rows.Count)，FAIL $fail ----"
"CSV: $csv"
if ($fail -gt 0) { exit 1 } else { exit 0 }