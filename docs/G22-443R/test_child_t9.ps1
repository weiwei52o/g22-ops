# T9 子进程：进入真实 Write-GuardText 写路径后被外部强杀
param([Parameter(Mandatory)][string]$Target, [Parameter(Mandatory)][string]$PhaseFile, [int]$Mb = 80)
$ErrorActionPreference = 'Stop'
. 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'
$content = ('G22-443R-FAULTINJECT ' + ('x' * ($Mb * 1MB)))
[IO.File]::WriteAllText($PhaseFile, "enter-write $Mb MB $((Get-Date).ToString('HH:mm:ss.fff'))", (New-Object Text.UTF8Encoding($false)))
Write-GuardText -Path $Target -Content $content -SkipBackup | Out-Null
[IO.File]::WriteAllText($PhaseFile + '.done', 'completed', (New-Object Text.UTF8Encoding($false)))
