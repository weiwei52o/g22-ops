param(
    [int]$Loops = 0,
    [string]$LogPath = '',
    [string]$Ch1Dir = '',
    [int]$Port = 21020,
    [int]$PollSeconds = 8,
    [switch]$NoRun
)
# G22 CH01 startup progress monitor
# Sampling only. Never touches the GameServer process.
#
# [G22-429] Three fixes applied together:
#   1) The log directory is resolved from the explicit Production path
#      (D:\G22_CENTER\01_Server\Production\GameServer64_ch1\Log), or from
#      -Ch1Dir / -LogPath. It no longer depends on the D:\g22\_newshop junction.
#   2) Only the CH1 instance (GameServer64_ch1) is selected. HOUSE
#      (GameServer64_house) is excluded by executable path / command line, and
#      the port-owner fallback rejects HOUSE as well.
#   3) The script is staged for placement at
#      D:\G22_CENTER\05_Tools\Scripts\_tools\watch_ch01.ps1. The 10_ progress
#      watcher bat still points at D:\g22\_tools\watch_ch01.ps1.

$DefaultCh1Dir = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1'

function Resolve-WatchLogPath {
    param([string]$Ch1Dir = '', [string]$LogPath = '')
    if (-not [string]::IsNullOrWhiteSpace($LogPath)) {
        return [IO.Path]::GetFullPath($LogPath)
    }
    if (-not [string]::IsNullOrWhiteSpace($Ch1Dir)) {
        return [IO.Path]::GetFullPath((Join-Path $Ch1Dir 'Log'))
    }
    return [IO.Path]::GetFullPath((Join-Path $DefaultCh1Dir 'Log'))
}

function Test-Ch1PathText {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return $false }
    return ($Text -match '(?i)\\GameServer64_ch1(\\|$)')
}

function Test-HousePathText {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return $false }
    return ($Text -match '(?i)\\GameServer64_house(\\|$)')
}

function Select-GameServerProcess {
    param($Processes, [int]$PortOwnerPid = 0)
    $all = @($Processes | Where-Object { $null -ne $_ })
    $gs = @($all | Where-Object { ([string]$_.ProcessName) -like 'GameServer*' })
    $ch1 = @($gs | Where-Object {
        $p = [string]$_.Path
        $c = [string]$_.CommandLine
        ((-not (Test-HousePathText $p)) -and (-not (Test-HousePathText $c))) -and ((Test-Ch1PathText $p) -or (Test-Ch1PathText $c))
    })
    if ($ch1.Count -gt 0) { return $ch1[0] }
    if ($PortOwnerPid -gt 0) {
        $byPid = @($gs | Where-Object {
            ([int]$_.Id -eq $PortOwnerPid) -and (-not (Test-HousePathText ([string]$_.Path))) -and (-not (Test-HousePathText ([string]$_.CommandLine)))
        })
        if ($byPid.Count -gt 0) { return $byPid[0] }
    }
    return $null
}

function Get-Ch1Process {
    param([int]$Port = 21020)
    $raw = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like 'GameServer*' })
    $cimMap = @{}
    try {
        $cimList = @(Get-CimInstance Win32_Process -Filter "Name LIKE 'GameServer%'" -ErrorAction Stop)
        foreach ($c in $cimList) { $cimMap[[int]$c.ProcessId] = $c }
    } catch { }
    $items = @()
    foreach ($p in $raw) {
        $path = ''
        try { $path = [string]$p.Path } catch { }
        $cmd = ''
        $exe = ''
        if ($cimMap.ContainsKey([int]$p.Id)) {
            $cmd = [string]$cimMap[[int]$p.Id].CommandLine
            $exe = [string]$cimMap[[int]$p.Id].ExecutablePath
        }
        if ([string]::IsNullOrWhiteSpace($path) -and -not [string]::IsNullOrWhiteSpace($exe)) { $path = $exe }
        $items += [pscustomobject]@{
            Id          = [int]$p.Id
            ProcessName = $p.ProcessName
            Path        = $path
            CommandLine = $cmd
            Proc        = $p
        }
    }
    $ownerPid = 0
    try {
        $conn = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($conn) { $ownerPid = [int]$conn.OwningProcess }
    } catch { }
    return (Select-GameServerProcess -Processes $items -PortOwnerPid $ownerPid)
}

function Get-NewestLog {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { return $null }
    Get-ChildItem -LiteralPath $Path -Recurse -File -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
}

if (-not $NoRun -and $MyInvocation.InvocationName -ne '.') {
    $Log = Resolve-WatchLogPath -Ch1Dir $Ch1Dir -LogPath $LogPath
    Write-Host ""
    Write-Host "  G22 CH01 progress monitor   (Ctrl+C to exit)"
    Write-Host "  ------------------------------------------------------"
    Write-Host ("  log: " + $Log)
    if (-not (Test-Path -LiteralPath $Log -PathType Container)) {
        Write-Host ("  [warn] log directory not found: " + $Log + " (logKB stays 0)")
    }
    Write-Host ("  {0,-8} {1,-8} {2,-5} {3,-8} {4,-6} {5}" -f "elapsed","memMB","thr","cpuSec","logKB","state")
    Write-Host "  ------------------------------------------------------"

    $start = $null
    $n = 0
    while ($true) {
        $item = Get-Ch1Process -Port $Port
        if ($null -eq $item) {
            Write-Host "  [waiting] CH1 (GameServer64_ch1) process not found; HOUSE is ignored"
            $n++
            if ($Loops -gt 0 -and $n -ge $Loops) { break }
            if ($PollSeconds -gt 0) { Start-Sleep -Seconds $PollSeconds }
            continue
        }
        $p = $item.Proc
        if ($null -eq $start) {
            try { $start = $p.StartTime } catch { $start = Get-Date }
        }
        $el = [int]((Get-Date) - $start).TotalSeconds
        if ($el -lt 0) { $el = 0 }
        $elS = "{0:mm\:ss}" -f ([datetime]::MinValue + [timespan]::FromSeconds($el))
        $ws = [int]($p.WorkingSet64 / 1MB)
        $thr = $p.Threads.Count
        $cpu = [int]$p.TotalProcessorTime.TotalSeconds

        $logDirOk = Test-Path -LiteralPath $Log -PathType Container
        $nl = Get-NewestLog -Path $Log
        $logKb = if ($nl) { [int]($nl.Length / 1KB) } else { 0 }
        $state = "self-check"
        if (-not $logDirOk) { $state = "self-check (log dir missing)" }
        if (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue) {
            $state = "LISTENING - READY"
        }

        Write-Host ("  {0,-8} {1,-8} {2,-5} {3,-8} {4,-6} {5}" -f $elS,$ws,$thr,$cpu,$logKb,$state)
        if ($nl -and $nl.Length -gt 0) {
            $last = Get-Content -LiteralPath $nl.FullName -Tail 1 -ErrorAction SilentlyContinue
            if ($last) {
                $lastTrim = ([string]$last).Trim()
                Write-Host ("      last: " + $lastTrim.Substring(0, [Math]::Min(110, $lastTrim.Length)))
            }
        }

        if ($state -eq "LISTENING - READY") {
            Write-Host ""
            Write-Host ("  CH01 is up. Port " + $Port + " is listening.")
            break
        }
        $n++
        if ($Loops -gt 0 -and $n -ge $Loops) { break }
        if ($PollSeconds -gt 0) { Start-Sleep -Seconds $PollSeconds }
    }
}