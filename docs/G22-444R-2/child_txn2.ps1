#Requires -Version 7.0
param(
  [Parameter(Mandatory)][string]$Mode,
  [Parameter(Mandatory)][string]$Root,
  [string]$Title = 'txn2-child',
  [int]$LockTimeoutMs = 30000,
  [string]$FaultPoint = 'none'
)
$ErrorActionPreference = 'Stop'
. 'D:\G22_CENTER\07_Deploy\G22-444R-2\txn_lib2.ps1'
switch ($Mode) {
  'one' {
    $r = Invoke-TxnLog2 -Root $Root -Title $Title -LockTimeoutMs $LockTimeoutMs -FaultPoint $FaultPoint
    ($r | ConvertTo-Json -Compress -Depth 4)
    if ($r.Code -like 'LOCK-TIMEOUT*') { exit 3 }
    if (-not $r.Ok) { exit 4 }
    exit 0
  }
  'hold-lock' {
    $mtx = New-Object Threading.Mutex($false, (Get-TxnMutexName2 $Root))
    [void]$mtx.WaitOne(5000)
    Start-Sleep -Seconds ([int]$Title)
    [void]$mtx.ReleaseMutex(); $mtx.Dispose()
    exit 0
  }
  'hold-kill' {
    $mtx = New-Object Threading.Mutex($false, (Get-TxnMutexName2 $Root))
    [void]$mtx.WaitOne(5000)
    Start-Sleep -Milliseconds 200
    [Diagnostics.Process]::GetCurrentProcess().Kill()
    exit 9
  }
  default { Write-Error "unknown mode $Mode"; exit 2 }
}
