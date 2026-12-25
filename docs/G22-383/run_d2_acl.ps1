# G22-383 T18：目录权限拒绝（deny W）下的 D2 fail-closed 实测（需管理员）
# 只在测试目录上临时加 Deny，跑完立即移除并校验恢复；不触碰生产与真实 _gmfail
$ErrorActionPreference = 'Stop'
$Out = '<DEPLOY-ROOT>\G22-383'
$ev  = Join-Path $Out 'EVIDENCE'
$root = Join-Path $Out 'work\guardtest_acl'
$stDir = Join-Path $root '_gmfail'
$exe = Join-Path $Out 'work\bin\guardtest_383_v2.exe'
$rows = New-Object System.Collections.Generic.List[string]
$isAdmin = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$user = "$env:USERDOMAIN\$env:USERNAME"
$rows.Add("G22-383 T18 目录权限拒绝实测  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  IsAdmin=$isAdmin  用户=$user")
if (-not $isAdmin) { $rows.Add('FAIL 需要管理员会话'); $rows -join "`r`n" | Set-Content -LiteralPath (Join-Path $ev '04-d2-acl.txt') -Encoding utf8; $rows -join "`r`n"; exit 3 }

# 准备
if (Test-Path -LiteralPath $root) { & icacls $root /remove:d $user 2>&1 | Out-Null; Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
$null = New-Item -ItemType Directory -Path $stDir -Force
[IO.File]::WriteAllText((Join-Path $stDir 'state.tsv'), "203.0.113.50`t1`t0`t0`n", (New-Object Text.UTF8Encoding($false)))
$rows.Add('  测试目录=' + $stDir)
$rows.Add('  种子 state.tsv 内容: 203.0.113.50 / fails=1')

# 加 Deny 写
& icacls $stDir /deny "${user}:(W,D)" 2>&1 | ForEach-Object { $rows.Add('    ' + $_) }
$aclTxt = (& icacls $stDir 2>&1 | Out-String)
$denyOk = ($aclTxt -match '\(DENY\)') -and ($aclTxt -match '\(W')
$rows.Add(('  ' + $(if ($denyOk) { 'PASS' } else { 'FAIL' }) + '  Deny(W,D) 已生效'))

# 运行 ACL 探针
$env:G22_GM_DIR = $root
$outTxt = (& $exe d2acl 2>&1 | Out-String)
$code = $LASTEXITCODE
$env:G22_GM_DIR = $null
foreach ($l in ($outTxt -split "`r?`n")) { if ($l.Trim().Length -gt 0) { $rows.Add('    ' + $l.TrimEnd()) } }
$rows.Add(('  ' + $(if ($code -eq 0) { 'PASS' } else { 'FAIL' }) + "  探针退出码=$code"))

# 恢复 ACL 并验证
& icacls $stDir /remove:d $user 2>&1 | ForEach-Object { $rows.Add('  恢复: ' + $_) }
$aclAfter = (& icacls $stDir 2>&1 | Out-String)
$rows.Add(('  ' + $(if ($aclAfter -match '\(DENY\)') { 'FAIL' } else { 'PASS' }) + '  Deny 条目已移除'))
$probe = Join-Path $stDir '.restore_probe.tmp'
$wOk = $true
try { [IO.File]::WriteAllText($probe, 'x'); Remove-Item -LiteralPath $probe -Force } catch { $wOk = $false }
$rows.Add(('  ' + $(if ($wOk) { 'PASS' } else { 'FAIL' }) + '  恢复后可写（探测文件可创建/删除）'))
$rows.Add("  生产未触碰：本脚本只作用于 $root")
$verdict = ($denyOk -and $code -eq 0 -and (-not ($aclAfter -match '\(DENY\)')) -and $wOk)
$rows.Add('T18 结论：' + $(if ($verdict) { 'PASS' } else { 'FAIL' }))
$rows -join "`r`n" | Set-Content -LiteralPath (Join-Path $ev '04-d2-acl.txt') -Encoding utf8
$rows -join "`r`n"
exit $(if ($verdict) { 0 } else { 1 })
