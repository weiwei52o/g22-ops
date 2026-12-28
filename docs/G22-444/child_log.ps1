#Requires -Version 7.0
# G22-444 P1 子进程：在临时 mem 副本上取号/写事件
#   orig        = 复刻 mem.ps1 原算法（只扫 events、无锁、读后停顿以放大竞态）
#   alloc-log   = 候选修复：互斥取号→写事件→写台账→标记 DONE
#   reserve-only= 取号后直接退出（模拟占号成功但事件丢失）
#   fail-once   = 取号后第一次写事件失败，重试一次成功（同号重试）
#   timeout     = 以 3s 超时取号（用于锁超时测试）
param(
  [Parameter(Mandatory)][string]$AllocPath,
  [Parameter(Mandatory)][string]$MemRoot,
  [string]$Prefix = 'CHG',
  [ValidateSet('orig','alloc-log','reserve-only','fail-once','timeout')][string]$Mode = 'alloc-log',
  [string]$FailFlag = ''
)
$ErrorActionPreference = 'Stop'
. $AllocPath
$ev = Join-Path $MemRoot '_registry\events.jsonl'
$t3 = Join-Path $MemRoot '03_修改变更记录.md'
$utf8 = New-Object Text.UTF8Encoding($false)

switch ($Mode) {
  'orig' {
    # 原算法：只扫 events.jsonl，取 max+1，中间停顿 400ms 放大竞态，然后追加事件
    $d = Get-Date -Format 'yyyyMMdd'; $max = 0
    if (Test-Path -LiteralPath $ev) {
      foreach ($line in (Get-LinesShared -Path $ev)) {
        if (-not $line.Trim()) { continue }
        try { $o = $line | ConvertFrom-Json; if ($o.id -like "$Prefix-$d-*") { $n = [int]($o.id.Substring($o.id.LastIndexOf('-') + 1)); if ($n -gt $max) { $max = $n } } } catch { }
      }
    }
    $id = '{0}-{1}-{2:D3}' -f $Prefix, $d, ($max + 1)
    Start-Sleep -Milliseconds 400
    $rec = [ordered]@{ id = $id; type = 'change'; time = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); title = "orig-$PID" } | ConvertTo-Json -Compress
    Add-TextAppend -Path $ev -Text ($rec + "`n")
    "ID $id"
  }
  'alloc-log' {
    $r = Get-NextId2 -MemRoot $MemRoot -Prefix $Prefix
    Start-Sleep -Milliseconds (Get-Random -Minimum 20 -Maximum 200)
    $rec = [ordered]@{ id = $r.Id; type = 'change'; time = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); title = "alloc-$PID" } | ConvertTo-Json -Compress
    Add-TextAppend -Path $ev -Text ($rec + "`n")
    Add-TextAppend -Path $t3 -Text ("`n### $($r.Id) ｜ child-$PID`n")
    Complete-Reservation -ReservationFile $r.ReservationFile -Id $r.Id -Token $r.Token
    "ID $($r.Id)"
  }
  'reserve-only' {
    $r = Get-NextId2 -MemRoot $MemRoot -Prefix $Prefix
    "RESERVED $($r.Id)"
  }
  'fail-once' {
    $r = Get-NextId2 -MemRoot $MemRoot -Prefix $Prefix
    $failed = $false
    for ($try = 1; $try -le 3; $try++) {
      try {
        if ($FailFlag -and (Test-Path -LiteralPath $FailFlag) -and -not $failed) { $failed = $true; throw 'SIMULATED-EVENT-APPEND-FAILURE' }
        $rec = [ordered]@{ id = $r.Id; type = 'change'; time = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); title = "retry-$PID"; attempt = $try } | ConvertTo-Json -Compress
        Add-TextAppend -Path $ev -Text ($rec + "`n")
        Add-TextAppend -Path $t3 -Text ("`n### $($r.Id) ｜ child-$PID`n")
        Complete-Reservation -ReservationFile $r.ReservationFile -Id $r.Id -Token $r.Token
        "ID $($r.Id) attempts=$try"
        break
      } catch { if ($try -eq 3) { throw } }
    }
  }
  'timeout' {
    try { $r = Get-NextId2 -MemRoot $MemRoot -Prefix $Prefix -TimeoutMs 3000; "ID $($r.Id)" }
    catch { "TIMEOUT $($_.Exception.Message)"; exit 3 }
  }
}