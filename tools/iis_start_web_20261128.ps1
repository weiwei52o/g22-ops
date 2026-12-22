$ErrorActionPreference = 'Continue'
$log = 'D:\g22\_logs\iis_start_web_20261128.log'
function L($m) { Add-Content -LiteralPath $log -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) -Encoding utf8 }
Set-Content -LiteralPath $log -Value ("==== start site web {0} ====" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) -Encoding utf8

Import-Module WebAdministration

$site = Get-WebSite 'web'
L ("site web state=" + $site.State + " path=" + $site.PhysicalPath + " pool=" + $site.ApplicationPool)
$ap = $site.ApplicationPool
L ("apppool " + $ap + " state=" + (Get-WebAppPoolState $ap).Value)

$appcmd = "$env:SystemRoot\System32\inetsrv\appcmd.exe"

L '--- start apppool ---'
(& $appcmd start apppool $ap 2>&1) | ForEach-Object { L ('  ' + $_) }
Start-Sleep -Seconds 2
L ("apppool now=" + (Get-WebAppPoolState $ap).Value)

L '--- start site ---'
(& $appcmd start site web 2>&1) | ForEach-Object { L ('  ' + $_) }
Start-Sleep -Seconds 3
L ("site now=" + (Get-WebSite 'web').State)

L '--- probe ---'
foreach ($u in 'http://127.0.0.1:8080/', 'http://rd.343499.xyz:18085/Launcher/version.txt', 'http://rd.343499.xyz:18085/Launcher/files.txt') {
    try { $r = Invoke-WebRequest $u -UseBasicParsing -TimeoutSec 10; L ("  " + $u + " -> " + $r.StatusCode + " (" + $r.RawContentLength + " bytes)") }
    catch { L ("  " + $u + " -> FAIL " + $_.Exception.Message) }
}

L '--- recent IIS events ---'
try {
    $ev = Get-WinEvent -LogName 'System' -MaxEvents 60 -ErrorAction Stop
    $ev | Where-Object { $_.ProviderName -match 'W3SVC|IIS|WAS' } | Select-Object -First 6 | ForEach-Object {
        $msg = ($_.Message -replace "`r`n", ' ')
        if ($msg.Length -gt 150) { $msg = $msg.Substring(0, 150) }
        L ('  ' + $_.TimeCreated.ToString('HH:mm:ss') + ' | ' + $msg)
    }
} catch { L ('event read failed: ' + $_.Exception.Message) }

L '==== done ===='
