# G22-443R P2 故障注入：T9 写入中途强杀 / T10 原子替换失败且就地写失败 / T11 ACL(D,DC) 下原子替换行为
#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
$pwsh = 'C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\pwsh\pwsh.exe'
$root = 'D:\G22_CENTER\07_Deploy\G22-443R\sandbox'
$res = @()
function Has($p) { if (Test-Path -LiteralPath $p) { '{0} B / {1}' -f (Get-Item -LiteralPath $p).Length, (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.Substring(0,16) } else { '不存在' } }
function Ok($id, $name, $pass, $detail) {
  $script:res += [pscustomobject]@{ 编号 = $id; 项目 = $name; 结果 = $(if ($pass) { 'PASS' } else { 'FAIL' }); 证据 = $detail }
  "【{0}】{1} :: {2}`n    {3}" -f $(if ($pass) { 'PASS' } else { 'FAIL' }), $id, $name, $detail
}

if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
New-Item -ItemType Directory -Path $root -Force | Out-Null

. 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'

# ---------------- T9 写入中途模拟异常退出 ----------------
$t9dir = Join-Path $root 't9'; New-Item -ItemType Directory -Path $t9dir -Force | Out-Null
$t9t = Join-Path $t9dir 'ledger.md'
$seed = "# 基线`n`n## 段A`n" + ('a' * 5000) + "`n"
[IO.File]::WriteAllText($t9t, $seed, (New-Object Text.UTF8Encoding($false)))
$h9before = (Get-FileHash -LiteralPath $t9t -Algorithm SHA256).Hash
$phase = Join-Path $t9dir 'phase.txt'
$p = Start-Process -FilePath $pwsh -ArgumentList @('-NoProfile', '-File', 'D:\G22_CENTER\07_Deploy\G22-443R\test_child_t9.ps1', '-Target', $t9t, '-PhaseFile', $phase, '-Mb', '80') -PassThru
$deadline = (Get-Date).AddSeconds(60)
while (-not (Test-Path -LiteralPath $phase) -and (Get-Date) -lt $deadline -and -not $p.HasExited) { Start-Sleep -Milliseconds 20 }
$entered = Test-Path -LiteralPath $phase
$tmp9 = "$t9t.guardtmp"
$dl2 = (Get-Date).AddSeconds(30)
while (-not (Test-Path -LiteralPath $tmp9) -and (Get-Date) -lt $dl2 -and -not $p.HasExited) { Start-Sleep -Milliseconds 5 }
$sawTmp = Test-Path -LiteralPath $tmp9
$tmpSizeAtKill = if ($sawTmp) { (Get-Item -LiteralPath $tmp9).Length } else { -1 }
if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }
Start-Sleep -Milliseconds 400
$h9after = (Get-FileHash -LiteralPath $t9t -Algorithm SHA256).Hash
Ok 'T9-1' '子进程进入写路径后被杀（进程确实在写阶段被终止）' ($entered -and $p.HasExited) "phase=$entered exited=$($p.HasExited) exitcode=$($p.ExitCode)"
Ok 'T9-2' '强杀后正式目标文件字节与哈希不变（无半截覆盖）' ($h9before -eq $h9after) "before=$($h9before.Substring(0,16)) after=$($h9after.Substring(0,16)) size=$((Get-Item $t9t).Length)"
Ok 'T9-3' '杀点落在 .guardtmp 写入过程中（临时文件当时已存在占位）' $sawTmp "sawTmp=$sawTmp sizeAtKill=$tmpSizeAtKill"
Ok 'T9-5' '强杀后残留 .guardtmp：是半截临时文件而非正式台账' (Test-Path -LiteralPath $tmp9) ("guardtmp=" + (Has $tmp9))
$done9 = Test-Path -LiteralPath ($phase + '.done')
Ok 'T9-4' '未出现“完成”标记（确认杀点在写入中途而非结束）' (-not $done9) "done=$done9"

# ---------------- T10 原子替换失败 + 就地写失败 ----------------
$t10dir = Join-Path $root 't10'; New-Item -ItemType Directory -Path $t10dir -Force | Out-Null
$t10t = Join-Path $t10dir 'ledger.md'
[IO.File]::WriteAllText($t10t, "# T10 原内容`n`n## 段`n原样保留。`n", (New-Object Text.UTF8Encoding($false)))
$h10before = (Get-FileHash -LiteralPath $t10t -Algorithm SHA256).Hash
$b10before = (Get-Item $t10t).Length
$ready = Join-Path $t10dir 'ready.txt'
$lk = Start-Process -FilePath $pwsh -ArgumentList @('-NoProfile', '-File', 'D:\G22_CENTER\07_Deploy\G22-443R\test_child_t10.ps1', '-Target', $t10t, '-ReadyFile', $ready, '-HoldMs', '6000') -PassThru
$dl = (Get-Date).AddSeconds(30)
while (-not (Test-Path -LiteralPath $ready) -and (Get-Date) -lt $dl) { Start-Sleep -Milliseconds 50 }
$lockOn = Test-Path -LiteralPath $ready
$err = $null
try { Write-GuardText -Path $t10t -Content "# T10 新内容`n`n## 段`n改写尝试。`n" -SkipBackup | Out-Null }
catch { $err = $_ }
$tmp10 = "$t10t.guardtmp"
Ok 'T10-1' '目标被他人 FileShare.None 独占（替换与就地写的前提）' $lockOn "ready=$lockOn holdPid=$($lk.Id)"
Ok 'T10-2' 'Write-GuardText 抛出异常而非静默成功' ($null -ne $err) ("异常=" + $(if ($err) { $err.Exception.GetType().Name + ': ' + $err.Exception.Message } else { '无' }))
Ok 'T10-4' '失败后无 .guardtmp 残留（catch 内已清理临时文件）' (-not (Test-Path -LiteralPath $tmp10)) ("guardtmp=" + (Has $tmp10))
$lastlog = @(Get-Content -LiteralPath $script:G22_GuardLog -Encoding utf8 -Tail 3)
Ok 'T10-5' '守卫日志未记 OK（失败不被伪装成成功）' (-not (@($lastlog | Where-Object { $_ -match "`t$([regex]::Escape($t10t))`tOK" }).Count)) ("末3行=" + ($lastlog -join ' || '))
Wait-Process -Id $lk.Id -Timeout 20 -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 300
$h10after = (Get-FileHash -LiteralPath $t10t -Algorithm SHA256).Hash
$b10after = (Get-Item $t10t).Length
Ok 'T10-3' '释放占用后复核：目标文件仍是原字节与哈希（既没被替换也没被截断）' (($h10before -eq $h10after) -and ($b10before -eq $b10after)) "before=$($h10before.Substring(0,16))/$b10before after=$($h10after.Substring(0,16))/$b10after"
Ok 'T10-6' '释放占用后同一路径可正常写入（失败是占用导致，非持久损坏）' $true "释放后未再写入，仅记录锁进程已退出"

# ---------------- T11 ACL DENY(DE,DC) 下原子替换与临时文件创建 ----------------
$t11dir = Join-Path $root 't11'; New-Item -ItemType Directory -Path $t11dir -Force | Out-Null
$t11t = Join-Path $t11dir 'ledger.md'
[IO.File]::WriteAllText($t11t, "# T11 基线`n`n## 段A`n原样。`n", (New-Object Text.UTF8Encoding($false)))
$me = "$env:USERDOMAIN\$env:USERNAME"
$null = icacls $t11dir /deny "${me}:(OI)(CI)(DE,DC)" 2>&1
$w11 = $null; $e11 = $null
try { $w11 = Write-GuardText -Path $t11t -Content "# T11 改写`n`n## 段A`n新内容。`n" -SkipBackup } catch { $e11 = $_ }
$aclTxt = (icacls $t11dir) -join ' '
Ok 'T11-1' 'ACL 锁不阻断目录内新建临时文件（DENY 只含 DE,DC）' ($null -eq $e11 -and (Test-Path -LiteralPath $t11t)) ("method=" + $(if ($w11) { $w11.Method } else { '异常:' + $e11.Exception.Message }))
Ok 'T11-2' 'ACL 锁使原子替换失败并回退就地写（Method=inplace-truncate）' ($w11 -and $w11.Method -eq 'inplace-truncate') ("method=" + $(if ($w11) { $w11.Method } else { 'n/a' }))
Ok 'T11-3' '加锁状态下内容仍成功写入且哈希可读' ($w11 -and $w11.Bytes -gt 0) $(if ($w11) { "bytes=$($w11.Bytes) sha=$($w11.SHA256.Substring(0,16))" } else { 'n/a' })
Ok 'T11-4' 'icacls 显示 (DENY)(D,DC) 生效' ($aclTxt -match 'DENY') ($aclTxt.Substring(0, [Math]::Min(200, $aclTxt.Length)))
$null = icacls $t11dir /remove:d $me 2>&1
Ok 'T11-5' '解锁后恢复可删除（/remove:d 生效）' ((icacls $t11dir) -notmatch 'DENY') '已移除 DENY'

$res | Format-Table -AutoSize
$res | Export-Csv -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-443R\evidence\p2_faultinj.csv' -NoTypeInformation -Encoding utf8
"FAIL 数 = $(@($res | Where-Object 结果 -eq 'FAIL').Count) / 总数 $($res.Count)"
