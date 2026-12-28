#Requires -Version 7.0
param([Parameter(Mandatory)][string]$Mode, [Parameter(Mandatory)][string]$Root, [string]$Title = 'txn-child', [int]$LockTimeoutMs = 30000, [string]$FaultPoint = 'none')
$ErrorActionPreference = 'Stop'
. 'D:\G22_CENTER\07_Deploy\G22-444R\txn_lib.ps1'
switch ($Mode) {
  'one' {
    $r = Invoke-TxnLog -Root $Root -Title $Title -LockTimeoutMs $LockTimeoutMs -FaultPoint $FaultPoint
    ($r | ConvertTo-Json -Compress)
    if ($r.Code -eq 'LOCK-TIMEOUT') { exit 3 }
    if (-not $r.Ok) { exit 4 }
    exit 0
  }
  'hold-lock' {
    $mtx = New-Object Threading.Mutex($false, (Get-TxnMutexName $Root))
    [void]$mtx.WaitOne(5000)
    Start-Sleep -Seconds ([int]$Title)
    [void]$mtx.ReleaseMutex(); $mtx.Dispose()
    exit 0
  }
  default { Write-Error "unknown mode $Mode"; exit 2 }
}
