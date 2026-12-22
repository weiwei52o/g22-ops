# G22 服务端卡顿盯守：统计 Server Ting（服务端自检卡顿）+ 队列长度 + 各进程占核
# 用法： powershell -ExecutionPolicy Bypass -File D:\g22\_tools\watch_lag.ps1
#      powershell ... -Minutes 30       指定持续分钟数（默认 60）
param(
    [int]$Minutes = 60,
    [int]$IntervalSec = 10
)

$ErrorActionPreference = 'Continue'
$roots = @{
    'ch1'   = 'D:\g22\_newshop\server\GameServer64_ch1\Log'
    'house' = 'D:\g22\_newshop\server\GameServer64_house\Log'
}
$today = Get-Date -Format 'yyyyMMdd'
$logDir = 'D:\g22\_logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$out = Join-Path $logDir ("watch_lag_{0}.log" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))

function Emit($msg) {
    $line = '[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $msg
    Write-Host $line
    Add-Content -LiteralPath $out -Value $line -Encoding utf8
}

Emit "开始盯守，${Minutes} 分钟，每 ${IntervalSec}s 一次 -> $out"

$seen = @{}
foreach ($k in $roots.Keys) { $seen[$k] = 0 }
$prevCpu = @{}
Get-Process 'GameServer(x64)','ClientD' -ErrorAction SilentlyContinue | ForEach-Object { $prevCpu[$_.Id] = $_.CPU }

$endTime = (Get-Date).AddMinutes($Minutes)
$tingTotal = 0

while ((Get-Date) -lt $endTime) {
    foreach ($k in $roots.Keys) {
        $err = Join-Path $roots[$k] ("Common\Log{0}.error" -f $today)
        if (-not (Test-Path -LiteralPath $err)) { continue }
        $lines = @(Select-String -LiteralPath $err -Pattern 'Ting' -ErrorAction SilentlyContinue)
        $now = $lines.Count
        if ($now -gt $seen[$k]) {
            $new = $now - $seen[$k]
            $tingTotal += $new
            $seen[$k] = $now
            $last = $lines | Select-Object -Last 1
            Emit "[!] $k 新增 Ting $new 条（累计 $now）  末条: $($last.Line.Trim())"
        }
    }

    $q = (Get-Counter '\System\Processor Queue Length' -ErrorAction SilentlyContinue).CounterSamples[0].CookedValue
    $cpu = (Get-Counter '\Processor(_Total)\% Processor Time' -ErrorAction SilentlyContinue).CounterSamples[0].CookedValue
    $free = [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024)

    $perProc = @()
    Get-Process 'GameServer(x64)','ClientD' -ErrorAction SilentlyContinue | ForEach-Object {
        if ($prevCpu.ContainsKey($_.Id)) {
            $perProc += ('{0}#{1} {2:N1}核' -f $_.Name.Substring(0, [Math]::Min(6, $_.Name.Length)), $_.Id, (($_.CPU - $prevCpu[$_.Id]) / $IntervalSec))
        }
        $prevCpu[$_.Id] = $_.CPU
    }

    Emit ("队列 {0:N1} | CPU {1:N1}% | 可用 {2}MB | {3}" -f $q, $cpu, $free, ($perProc -join ' ; '))
    Start-Sleep -Seconds $IntervalSec
}

Emit ("盯守结束。本次共发现 Ting {0} 条（各频道累计计数：{1}）" -f $tingTotal, (($roots.Keys | ForEach-Object { "$_=$($seen[$_])" }) -join ', '))
