#Requires -Version 7.0
<#
  G22-444R-3 · 子进程：占用编号事务 Mutex，用于 abandoned / 超时 注入
  Mode:
    hold              取得 Mutex 后写 held.txt，然后长时间睡眠；被外部强杀 → abandoned
    reserve-then-hold 取得 Mutex 后写一条 RESERVED（journal + reservations）与残留事件/台账半成品，再写 held.txt 睡眠
  进程被强杀时不 ReleaseMutex，内核对象由父进程的 keeper 句柄维持，下一等待者收到 AbandonedMutexException。
#>
param(
  [Parameter(Mandatory)][string]$Root,
  [string]$Mode = 'hold',
  [int]$HoldMs = 60000,
  [string]$Marker = ''
)
$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'txn_lib3.ps1')
$mtx = New-Object Threading.Mutex($false, (Get-TxnMutexName3 $Root))
$got = $false
try { $got = $mtx.WaitOne(5000) } catch { $got = $true }
if (-not $got) { [IO.File]::WriteAllText((Join-Path $Root 'nohold.txt'), 'no-lock'); exit 3 }
if ($Mode -eq 'reserve-then-hold') {
  $p = Get-MemPaths3 $Root
  $txn = 'deadbeef0001'
  $id = 'CHG-20261228-900'
  $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'
  Add-Journal3 $Root ([ordered]@{ txn = $txn; id = $id; type = 'CHG'; title = 'child-reserve'; state = 'RESERVED'; ts = $ts; pid = $PID; event_line = (([ordered]@{ ts = $ts; type = 'CHG'; id = $id; title = 'child-reserve'; txn = $txn }) | ConvertTo-Json -Compress); ledger_text = "`r`n### $id child-reserve`r`n- 事务：$txn`r`n" })
  Add-Reservation3 $Root ([ordered]@{ id = $id; type = 'CHG'; txn = $txn; ts = $ts; pid = $PID; state = 'RESERVED' })
}
if ($Marker) { [IO.File]::WriteAllText($Marker, 'held') }
Start-Sleep -Milliseconds $HoldMs
# 正常退出也不释放：模拟"持锁进程异常消失"，由内核判 abandoned
exit 0
