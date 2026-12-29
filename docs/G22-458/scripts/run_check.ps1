# G22-458 run_check.ps1 —— 生成 CHECK.log（先 check 段，后 selfcheck 段，末尾登记自哈希）
$ErrorActionPreference = 'Continue'
$root = 'D:\G22_CENTER\07_Deploy\G22-458'
$log = Join-Path $root 'CHECK.log'
$pwshPath = (Get-Process -Id $PID).Path

$head = @()
$head += '# G22-458 CHECK.log（实测输出，未修饰）'
$head += ('# 生成时间 = ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$head += ('# 执行环境 = ' + [Environment]::OSVersion.VersionString + ' / PowerShell ' + $PSVersionTable.PSVersion.ToString())
$head += ('# 交付目录 = ' + $root)
$head += '# 说明：本文件由 scripts\run_check.ps1 顺序调用 scripts\check.ps1 与 scripts\selfcheck.ps1 生成，逐项结果与退出码原样保留。'
$head += ''
[IO.File]::WriteAllLines($log, $head, (New-Object Text.UTF8Encoding($false)))

$cmd = '& ' + "'" + $pwshPath + "'" + ' -NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $root 'scripts\check.ps1') + '" 2>&1'
$o1 = & $pwshPath -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'scripts\check.ps1') 2>&1
$e1 = $LASTEXITCODE
$sec = @()
$sec += ('[CMD] ' + $cmd)
$sec += '----- CHECK OUTPUT BEGIN -----'
foreach ($l in $o1) { $sec += [string]$l }
$sec += '----- CHECK OUTPUT END -----'
$sec += ('CHECK EXIT=' + $e1)
$sec += ''
[IO.File]::AppendAllLines($log, [string[]]$sec)

$cmd2 = '& ' + "'" + $pwshPath + "'" + ' -NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $root 'scripts\selfcheck.ps1') + '" 2>&1'
$o2 = & $pwshPath -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'scripts\selfcheck.ps1') 2>&1
$e2 = $LASTEXITCODE
$sec2 = @()
$sec2 += ('[CMD] ' + $cmd2)
$sec2 += '----- SELFCHECK OUTPUT BEGIN -----'
foreach ($l in $o2) { $sec2 += [string]$l }
$sec2 += '----- SELFCHECK OUTPUT END -----'
$sec2 += ('SELFCHECK EXIT=' + $e2)
$sec2 += ''
$sec2 += ('结论：CHECK EXIT=' + $e1 + '，SELFCHECK EXIT=' + $e2 + '；任一非 0 则本轮门禁不通过。')
[IO.File]::AppendAllLines($log, [string[]]$sec2)

$h = (Get-FileHash -LiteralPath $log -Algorithm SHA256).Hash
[IO.File]::AppendAllLines($log, [string[]]@('', ('# SELF_SHA256（本行追加前的全文哈希）= ' + $h), ('# SELF_SHA256_DATE = ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))))

Write-Output ('CHECK EXIT=' + $e1 + '  SELFCHECK EXIT=' + $e2)
Write-Output ('CHECK.log SELF_SHA256=' + $h)
