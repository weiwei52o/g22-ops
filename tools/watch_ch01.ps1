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
#
# [G22-429A] READY is no longer triggered by "any listener on the port".
#   After selecting CH1, the script reads the Listen records and their
#   OwningProcess values. LISTENING - READY is printed only when the listening
#   PID set matches the selected CH1 PID. If HOUSE or any other PID owns the
#   port, the state stays NOT READY and polling continues; HOUSE is never
#   promoted to CH1. The three G22-429 fixes above are preserved.
#
# [G22-429A-1] Unknown listener ownership is never dropped or treated as READY.
#   Get-PortListenRecords keeps every Listen record. PID 0, missing OwningProcess
#   or an unreadable PID is recorded as PidValid=$false / OwnerStatus='unknown'.
#   Get-ListenerPids preserves PID 0. READY requires non-empty records, every
#   record with a valid positive PID, and all PID values equal to the selected
#   CH1 PID. Any unknown or different PID stays NOT READY.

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
            $p = [string]$_.Path
            $c = [string]$_.CommandLine
            $isHouse = (Test-HousePathText $p) -or (Test-HousePathText $c)
            $isCh1Text = (Test-Ch1PathText $p) -or (Test-Ch1PathText $c)
            $hasAnyText = (-not [string]::IsNullOrWhiteSpace($p)) -or (-not [string]::IsNullOrWhiteSpace($c))
            ([int]$_.Id -eq $PortOwnerPid) -and (-not $isHouse) -and ((-not $hasAnyText) -or $isCh1Text)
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

function Get-PortListenRecords {
    param([int]$Port = 21020)
    $records = @()
    try {
        $conns = @(Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
        foreach ($c in $conns) {
            $op = 0
            $valid = $false
            try {
                $raw = $c.OwningProcess
                if ($null -ne $raw) {
                    $tmp = [int]$raw
                    if ($tmp -gt 0) {
                        $op = $tmp
                        $valid = $true
                    }
                }
            } catch {
                $op = 0
                $valid = $false
            }
            $records += [pscustomobject]@{
                LocalAddress  = [string]$c.LocalAddress
                LocalPort     = [int]$c.LocalPort
                OwningProcess = $op
                PidValid      = $valid
                OwnerStatus   = $(if ($valid) { 'known' } else { 'unknown' })
                State         = [string]$c.State
            }
        }
    } catch { }
    return @($records)
}

function Get-ListenerRecordPid {
    param($Record)
    if ($null -eq $Record) { return 0 }
    $pv = $Record.PSObject.Properties['PidValid']
    if ($null -ne $pv -and $pv.Value -eq $false) { return 0 }
    $opProp = $Record.PSObject.Properties['OwningProcess']
    if ($null -eq $opProp -or $null -eq $opProp.Value) { return 0 }
    try {
        $op = [int]$opProp.Value
        if ($op -gt 0) { return $op }
    } catch { }
    return 0
}

function Get-ListenerPids {
    param($ListenerRecords)
    $pids = @()
    foreach ($r in @($ListenerRecords)) {
        if ($null -eq $r) { continue }
        $op = Get-ListenerRecordPid -Record $r
        if ($pids -notcontains $op) { $pids += $op }
    }
    return @($pids)
}

function Format-OwnerPids {
    param($Pids)
    $arr = @($Pids)
    if ($arr.Count -eq 0) { return 'none' }
    $parts = @()
    foreach ($p in $arr) {
        if ([int]$p -gt 0) { $parts += [string]$p } else { $parts += 'unknown(0)' }
    }
    return ($parts -join ',')
}

function Resolve-Ch1MonitorState {
    param($Ch1Process, $ListenerRecords, [int]$Port = 21020)
    $records = @(@($ListenerRecords) | Where-Object { $null -ne $_ })
    $pids = @(Get-ListenerPids -ListenerRecords $records)
    $invalid = @($records | Where-Object { (Get-ListenerRecordPid -Record $_) -le 0 })
    $ownerText = Format-OwnerPids -Pids $pids
    if ($null -eq $Ch1Process) {
        return [pscustomobject]@{
            Code              = 'WAITING'
            State             = 'WAITING - CH1 process not found'
            IsReady           = $false
            Ch1Pid            = 0
            OwnerPids         = $pids
            UnknownOwnerCount = $invalid.Count
        }
    }
    $ch1Pid = [int]$Ch1Process.Id
    if ($records.Count -eq 0) {
        return [pscustomobject]@{
            Code              = 'NOT_LISTENING'
            State             = ("NOT READY - port " + $Port + " not listening (CH1 PID " + $ch1Pid + ")")
            IsReady           = $false
            Ch1Pid            = $ch1Pid
            OwnerPids         = $pids
            UnknownOwnerCount = 0
        }
    }
    $other = @($pids | Where-Object { $_ -ne $ch1Pid })
    if ($invalid.Count -eq 0 -and $other.Count -eq 0 -and $ch1Pid -gt 0) {
        return [pscustomobject]@{
            Code              = 'READY'
            State             = 'LISTENING - READY'
            IsReady           = $true
            Ch1Pid            = $ch1Pid
            OwnerPids         = $pids
            UnknownOwnerCount = 0
        }
    }
    return [pscustomobject]@{
        Code              = 'NOT_READY'
        State             = ("NOT READY - port " + $Port + " owned by PID " + $ownerText + " (CH1 PID " + $ch1Pid + ")")
        IsReady           = $false
        Ch1Pid            = $ch1Pid
        OwnerPids         = $pids
        UnknownOwnerCount = $invalid.Count
    }
}

function Get-Ch1MonitorSnapshot {
    param([int]$Port = 21020)
    $item = Get-Ch1Process -Port $Port
    $records = @(Get-PortListenRecords -Port $Port)
    $st = Resolve-Ch1MonitorState -Ch1Process $item -ListenerRecords $records -Port $Port
    return [pscustomobject]@{
        Process         = $item
        ListenerRecords = $records
        State           = $st.State
        Code            = $st.Code
        IsReady         = $st.IsReady
        Ch1Pid          = $st.Ch1Pid
        OwnerPids       = $st.OwnerPids
    }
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
        $snap = Get-Ch1MonitorSnapshot -Port $Port
        $item = $snap.Process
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

        $nl = Get-NewestLog -Path $Log
        $logKb = if ($nl) { [int]($nl.Length / 1KB) } else { 0 }
        $state = [string]$snap.State

        Write-Host ("  {0,-8} {1,-8} {2,-5} {3,-8} {4,-6} {5}" -f $elS,$ws,$thr,$cpu,$logKb,$state)
        if ($nl -and $nl.Length -gt 0) {
            $last = Get-Content -LiteralPath $nl.FullName -Tail 1 -ErrorAction SilentlyContinue
            if ($last) {
                $lastTrim = ([string]$last).Trim()
                Write-Host ("      last: " + $lastTrim.Substring(0, [Math]::Min(110, $lastTrim.Length)))
            }
        }

        if ($snap.IsReady) {
            Write-Host ""
            Write-Host ("  CH01 is up. Port " + $Port + " is listening (PID " + $snap.Ch1Pid + ").")
            break
        }
        $n++
        if ($Loops -gt 0 -and $n -ge $Loops) { break }
        if ($PollSeconds -gt 0) { Start-Sleep -Seconds $PollSeconds }
    }
}