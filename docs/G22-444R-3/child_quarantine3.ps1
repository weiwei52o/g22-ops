#Requires -Version 7.0
<#
  G22-444R-3 · 子进程：执行一次事务化隔离，可在指定故障点自我强杀
  用法：pwsh -NoProfile -File child_quarantine3.ps1 -Path <目标文件> -Q <隔离根> -Fault <none|plan-cut|move-nowrite-first|move-nowrite-second|after-move-first|after-move-second|manifest-cut|audit-cut>
  退出码：0=正常完成，非 0=在故障点被杀（父进程按退出码判定即可）
#>
param(
  [Parameter(Mandatory)][string]$Path,
  [Parameter(Mandatory)][string]$Q,
  [string]$Fault = 'none'
)
$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'guard_v5.ps1')
$r = Move-GuardOrphanToQuarantine3 -Path $Path -ConfirmToken QUARANTINE -QuarantineRoot $Q -FaultPoint $Fault
Write-Output ("CHILD-OK code={0} moved={1}" -f $r.Code, @($r.Moved).Count)
exit 0
