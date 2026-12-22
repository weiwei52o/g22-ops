$ErrorActionPreference = 'Stop'

function Show-Now {
    Write-Host '--- Current pagefile ---'
    Get-WmiObject Win32_PageFileSetting | Select-Object Name, InitialSize, MaximumSize | Format-Table -AutoSize | Out-String | Write-Host
    Get-WmiObject Win32_PageFileUsage   | Select-Object Name, AllocatedBaseSize, CurrentUsage, PeakUsage | Format-Table -AutoSize | Out-String | Write-Host
    $auto = (Get-WmiObject Win32_ComputerSystem).AutomaticManagedPagefile
    Write-Host ("AutomaticManagedPagefile = {0}" -f $auto)
}

Write-Host '=== G22 pagefile tuning: C: 2G-4G, D: 8G-16G ==='
Show-Now

$cs = Get-WmiObject Win32_ComputerSystem
if ($cs.AutomaticManagedPagefile) {
    Write-Host 'Disabling automatic managed pagefile...'
    $cs.AutomaticManagedPagefile = $false
    $cs.Put() | Out-Null
}

function Set-PageFile([string]$name, [int]$init, [int]$max) {
    $pf = Get-WmiObject Win32_PageFileSetting | Where-Object { $_.Name -ieq $name }
    if ($pf) {
        $pf.InitialSize = $init
        $pf.MaximumSize = $max
        $pf.Put() | Out-Null
        Write-Host ("Updated {0} -> {1}MB / {2}MB" -f $name, $init, $max)
    } else {
        Set-WmiInstance -Class Win32_PageFileSetting -Arguments @{ Name = $name; InitialSize = $init; MaximumSize = $max } | Out-Null
        Write-Host ("Created {0} -> {1}MB / {2}MB" -f $name, $init, $max)
    }
}

Set-PageFile 'C:\pagefile.sys' 2048 4096
Set-PageFile 'D:\pagefile.sys' 8192 16384

Write-Host ''
Write-Host '--- After change (takes effect after reboot) ---'
Show-Now
Write-Host ''
Write-Host 'NOTE: reboot required. Estimated commit limit after reboot: 24GB RAM + 2GB(C) + 8GB(D) = ~34GB (max ~44GB).'
