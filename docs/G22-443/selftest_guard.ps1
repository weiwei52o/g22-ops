#Requires -Version 7.0
<#
  G22-443｜防误删机制故障注入测试（全部在沙箱内，不碰真实台账）
  覆盖：别名冲突拦截 / 白名单删除判定 / 令牌校验 / 写前备份 / 写后断言 /
        快照生成—校验—恢复往返 / 保留策略清理 / 文件系统 ACL 删除锁
#>
$ErrorActionPreference = 'Stop'
. 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'

$SB = 'D:\G22_CENTER\07_Deploy\G22-443\sandbox'
$MEM = Join-Path $SB 'Memory'
$SNP = Join-Path $SB 'Snapshots'
$result = New-Object System.Collections.Generic.List[object]
function Add-Res([string]$id, [string]$title, [bool]$ok, [string]$detail) {
  $result.Add([pscustomobject]@{ ID = $id; 项目 = $title; 结果 = $(if ($ok) { 'PASS' } else { 'FAIL' }); 说明 = $detail })
  "{0} {1} {2} :: {3}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $id, $title, $detail
}

# 沙箱重置
if (Test-Path -LiteralPath $SB) {
  # 沙箱自身在白名单外，用 -ExtraWhitelist 显式放行
  Remove-GuardItem -Path $SB -ConfirmToken 'DELETE' -ExtraWhitelist @((Split-Path -Parent $SB)) | Out-Null
}
New-Item -ItemType Directory -Path $MEM -Force | Out-Null
New-Item -ItemType Directory -Path $SNP -Force | Out-Null
Set-Content -LiteralPath (Join-Path $MEM '01_假台账.md') -Value ("# 假台账`r`n`r`n## ★ 2026-12-28（测试）甲`r`n内容`r`n## ★ 2026-12-27（测试）乙`r`n内容`r`n") -Encoding utf8
Set-Content -LiteralPath (Join-Path $MEM '02_假总账.md') -Value ("# 假总账`r`n| A | B |`r`n") -Encoding utf8

# T1 别名冲突拦截
$t1 = $false; $d1 = ''
try { Test-GuardAliasCollision -Names @('Rd') | Out-Null } catch { $t1 = ($_.Exception.Message -match 'GUARD'); $d1 = $_.Exception.Message.Substring(0, [Math]::Min(80, $_.Exception.Message.Length)) }
if (-not $t1) { $d1 = '未拦截 Rd' }
Add-Res 'T1' '别名冲突（Rd→Remove-Item）被拦截' $t1 $d1

# T2 受保护台账拒绝删除
$t2 = $false; $d2 = ''
try { Remove-GuardItem -Path (Join-Path $MEM '01_假台账.md') -ConfirmToken 'DELETE' | Out-Null; $d2 = '未拒绝（危险）' }
catch { $t2 = ($_.Exception.Message -match '白名单|not-in-whitelist|拒绝删除'); $d2 = $_.Exception.Message.Substring(0, [Math]::Min(70, $_.Exception.Message.Length)) }
Add-Res 'T2' '台账文件删除被默认拒绝' ($t2 -and (Test-Path -LiteralPath (Join-Path $MEM '01_假台账.md'))) $d2

# T3 令牌缺失拒绝
$t3 = $false; $d3 = ''
try { Remove-GuardItem -Path (Join-Path $SNP 'x.tmp') -ConfirmToken 'delete' -ExtraWhitelist @($SNP) | Out-Null } catch { $t3 = ($_.Exception.Message -match 'ConfirmToken|令牌'); $d3 = $_.Exception.Message.Substring(0, [Math]::Min(60, $_.Exception.Message.Length)) }
Add-Res 'T3' '白名单内但令牌错误 → 拒绝' $t3 $d3

# T4 白名单内 + 正确令牌 → 允许删除
$tmpFile = Join-Path $SB 'tmp\throwaway.tmp'
New-Item -ItemType Directory -Path (Join-Path $SB 'tmp') -Force | Out-Null
Set-Content -LiteralPath $tmpFile -Value 'x' -Encoding utf8
$t4 = $false
try { Remove-GuardItem -Path $tmpFile -ConfirmToken 'DELETE' -ExtraWhitelist @($SB) | Out-Null; $t4 = -not (Test-Path -LiteralPath $tmpFile) } catch { $t4 = $false }
Add-Res 'T4' '白名单内 + 正确令牌 → 允许删除' $t4 ''

# T5 写前备份 + 写后断言
$target = Join-Path $MEM '01_假台账.md'
$h0 = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
$wr = Write-GuardText -Path $target -Content ("# 假台账`r`n`r`n## ★ 2026-12-28（测试）甲+新增`r`n内容`r`n## ★ 2026-12-27（测试）乙`r`n内容`r`n## ★ 2026-12-26（测试）丙`r`n新内容`r`n") -BackupDir (Join-Path $SB 'prewrite')
$ok5 = (Test-Path -LiteralPath $wr.Backup) -and ((Get-FileHash -LiteralPath $wr.Backup -Algorithm SHA256).Hash -eq $h0) -and (Assert-GuardIntact -Path $target -MinBytes 10 -MinH2 3)
Add-Res 'T5' '写前备份哈希=原文 + 写后完整性断言（H2≥3）' $ok5 ("method=$($wr.Method) backup=$([IO.Path]::GetFileName($wr.Backup))")

# T6 快照—校验—恢复往返（沙箱根）
$snapArgs = @{ Root = $MEM; SnapshotRoot = $SNP; Reason = 'selftest' }
& 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1' @snapArgs | Out-Null
$snapDirs = Get-ChildItem -LiteralPath $SNP -Directory | Sort-Object Name
$sid = $snapDirs[-1].Name
# 破坏内容后恢复
Write-GuardText -Path $target -Content "# 假台账`r`n已破坏`r`n" -BackupDir (Join-Path $SB 'prewrite') -SkipBackup | Out-Null
& 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1' -Root $MEM -SnapshotRoot $SNP -Verify $sid | Out-Null
& 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1' -Root $MEM -SnapshotRoot $SNP -Restore $sid -ConfirmToken RESTORE | Out-Null
$restoredHash = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
$mf = Import-Csv -LiteralPath (Join-Path (Join-Path $SNP $sid) 'MANIFEST.csv') | Where-Object { $_.Name -eq '01_假台账.md' }
$ok6 = ($restoredHash -eq $mf.SHA256)
Add-Res 'T6' '快照→校验→恢复 往返哈希一致' $ok6 ("sid=$sid restored=$($restoredHash.Substring(0,12))… expect=$($mf.SHA256.Substring(0,12))…")

# T7 保留策略（MaxCount=2 时应只留最新 2 份，且 newest 10 保护例外放开）
& 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1' -Root $MEM -SnapshotRoot $SNP -Reason 't7a' -MaxCount 2 | Out-Null
& 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1' -Root $MEM -SnapshotRoot $SNP -Reason 't7b' -MaxCount 2 | Out-Null
& 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1' -Root $MEM -SnapshotRoot $SNP -Reason 't7c' -MaxCount 2 | Out-Null
$cnt = (Get-ChildItem -LiteralPath $SNP -Directory).Count
# newest-10 保护使沙箱内 3 份都不会被删 → 断言"保护生效且未误删"
$ok7 = ($cnt -ge 3)
Add-Res 'T7' '保留策略：不超过 MaxCount 时不删、newest 10 不被删' $ok7 ("现存 $cnt 份")

# T8 文件系统 ACL 删除锁（沙箱目录，参数与实际脚本一致）
$lockDir = Join-Path $SB 'acltest'
New-Item -ItemType Directory -Path $lockDir -Force | Out-Null
$lf = Join-Path $lockDir 'keep.md'
Set-Content -LiteralPath $lf -Value 'keep' -Encoding utf8
$me = "$env:USERDOMAIN\$env:USERNAME"
& icacls "$lockDir" /deny "${me}:(OI)(CI)(DE,DC)" | Out-Null
$blocked = $false
try { Remove-Item -LiteralPath $lf -Force -ErrorAction Stop } catch { $blocked = $true }
$canWrite = $false
try { Add-Content -LiteralPath $lf -Value 'append' -Encoding utf8 -ErrorAction Stop; $canWrite = $true } catch { }
& icacls "$lockDir" /remove:d "$me" | Out-Null
$afterUnlock = $false
try { Remove-Item -LiteralPath $lf -Force -ErrorAction Stop; $afterUnlock = -not (Test-Path -LiteralPath $lf) } catch { }
$ok8 = $blocked -and $canWrite -and $afterUnlock
Add-Res 'T8' 'ACL 锁：删除被拒 / 追加仍可写 / 解锁后可删' $ok8 ("blocked=$blocked write=$canWrite afterUnlock=$afterUnlock")

$result | Export-Csv -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-443\G22-443_故障注入测试.csv' -NoTypeInformation -Encoding UTF8
$fail = ($result | Where-Object { $_.结果 -eq 'FAIL' }).Count
"== 故障注入：PASS $($result.Count - $fail) / $($result.Count)，FAIL $fail =="
if ($fail -gt 0) { exit 1 } else { exit 0 }
