#Requires -Version 7.0
param(
  [Parameter(Mandatory)][string]$Path,
  [Parameter(Mandatory)][string]$QuarantineRoot,
  [string]$FaultPoint = 'none'
)
$ErrorActionPreference = 'Stop'
. 'D:\G22_CENTER\07_Deploy\G22-444R-2\guard_v4.ps1'
$r = Move-GuardOrphanToQuarantine2 -Path $Path -ConfirmToken 'QUARANTINE' -QuarantineRoot $QuarantineRoot -FaultPoint $FaultPoint
($r | Select-Object Code, @{n = 'MovedCount'; e = { @($_.Moved).Count } } | ConvertTo-Json -Compress)
exit 0
