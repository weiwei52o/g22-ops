param([int]$Loops = 0)
# G22 CH01 startup progress monitor
# Sampling only. Never touches the GameServer process.

$Log = "D:\g22\_newshop\server\GameServer64_ch1\Log"
$Port = 21020

function Get-GS {
    Get-Process | Where-Object { $_.ProcessName -like 'GameServer*' } | Select-Object -First 1
}

function Get-NewestLog {
    Get-ChildItem $Log -Recurse -File -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
}

Write-Host ""
Write-Host "  G22 CH01 progress monitor   (Ctrl+C to exit)"
Write-Host "  ------------------------------------------------------"
Write-Host ("  {0,-8} {1,-8} {2,-5} {3,-8} {4,-6} {5}" -f "elapsed","memMB","thr","cpuSec","logKB","state")
Write-Host "  ------------------------------------------------------"

$start = $null
$n = 0
while ($true) {
    $p = Get-GS
    if ($null -eq $p) {
        Write-Host "  [waiting] no GameServer process found"
        Start-Sleep -Seconds 5
        continue
    }
    if ($null -eq $start) { $start = $p.StartTime }
    $el = [int]((Get-Date) - $start).TotalSeconds
    $elS = "{0:mm\:ss}" -f ([datetime]::MinValue + [timespan]::FromSeconds($el))
    $ws = [int]($p.WorkingSet64 / 1MB)
    $thr = $p.Threads.Count
    $cpu = [int]$p.TotalProcessorTime.TotalSeconds

    $nl = Get-NewestLog
    $logKb = if ($nl) { [int]($nl.Length / 1KB) } else { 0 }
    $state = "self-check"
    if (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue) {
        $state = "LISTENING - READY"
    }

    Write-Host ("  {0,-8} {1,-8} {2,-5} {3,-8} {4,-6} {5}" -f $elS,$ws,$thr,$cpu,$logKb,$state)
    if ($nl -and $nl.Length -gt 0) {
        $last = Get-Content $nl.FullName -Tail 1 -ErrorAction SilentlyContinue
        if ($last) { Write-Host ("      last: " + ($last -replace '\s+$','').Substring(0, [Math]::Min(110,$last.Trim().Length))) }
    }

    if ($state -eq "LISTENING - READY") {
        Write-Host ""
        Write-Host "  CH01 is up. Port 21020 is listening."
        break
    }
    $n++
    if ($Loops -gt 0 -and $n -ge $Loops) { break }
    Start-Sleep -Seconds 8
}
