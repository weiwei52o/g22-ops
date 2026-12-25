# G22-379 dump_apppool.ps1 —— 提权只读导出应用池进程模型/回收设置（不修改任何配置）
$ErrorActionPreference = 'Continue'
$Ev = '<DEPLOY-ROOT>\G22-379\EVIDENCE'
if (-not (Test-Path -LiteralPath $Ev)) { New-Item -ItemType Directory -Path $Ev -Force | Out-Null }
$o = Join-Path $Ev '01-apppool.txt'
$appcmd = "$env:SystemRoot\System32\inetsrv\appcmd.exe"
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('G22-379 应用池只读取证  时间=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$rows.Add('IsAdmin=' + (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
$rows.Add('')
$rows.Add('---- appcmd list apppool /name:DefaultAppPool ----')
$rows.Add((& $appcmd list apppool /name:DefaultAppPool 2>&1 | Out-String).Trim())
$rows.Add('')
$rows.Add('---- appcmd list config -section:system.applicationHost/applicationPools ----')
$rows.Add((& $appcmd list config /section:system.applicationHost/applicationPools 2>&1 | Out-String))
$rows.Add('')
$rows.Add('---- 站点状态 ----')
$rows.Add((& $appcmd list site /name:mabinogi-web 2>&1 | Out-String).Trim())
$rows.Add('')
$rows.Add('---- 当前 w3wp 进程（只读） ----')
$rows.Add((Get-Process w3wp -ErrorAction SilentlyContinue | Select-Object Id, StartTime, Path | Format-Table -AutoSize | Out-String).Trim())
$rows -join "`r`n" | Set-Content -LiteralPath $o -Encoding utf8
exit 0
