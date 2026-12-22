$ErrorActionPreference = 'Continue'
$log = 'D:\g22\_logs\iis_drop8080_20261128.log'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$cfg = "$env:SystemRoot\System32\inetsrv\config\applicationHost.config"
$bak = "D:\g22\_backups\applicationHost_before_drop8080_$stamp.config"
function L($m) { Add-Content -LiteralPath $log -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) -Encoding utf8 }
Set-Content -LiteralPath $log -Value ("==== drop 8080 binding {0} ====" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) -Encoding utf8

Import-Module WebAdministration

New-Item -ItemType Directory -Path 'D:\g22\_backups' -Force | Out-Null
Copy-Item -LiteralPath $cfg -Destination $bak -Force
L ("config backup -> " + $bak + " (" + (Get-Item $bak).Length + " bytes)")

function DumpBindings($tag) {
    L $tag
    foreach ($s in (Get-WebSite)) {
        $b = ($s.Bindings.Collection | ForEach-Object { $_.bindingInformation }) -join ' , '
        L ("  " + $s.Name + " | " + $s.State + " | " + $b)
    }
}

DumpBindings '--- before ---'

$site = Get-WebSite 'web'
foreach ($bi in $site.Bindings.Collection) {
    if ($bi.bindingInformation -like '*:8080:*') {
        L ("removing binding: " + $bi.bindingInformation)
        try {
            Remove-WebBinding -Name 'web' -Protocol $bi.protocol -BindingInformation $bi.bindingInformation -ErrorAction Stop
            L '  removed ok'
        } catch { L ('  remove failed: ' + $_.Exception.Message) }
    }
}
Start-Sleep -Seconds 2
DumpBindings '--- after ---'
L ("site web state now: " + (Get-WebSite 'web').State)

L '--- port check ---'
$n = (& "$env:SystemRoot\System32\netstat.exe" -ano)
foreach ($p in 8080, 18085) {
    $hit = $n | Where-Object { $_ -match (':' + $p + '\s') -and $_ -match 'LISTENING' } | Select-Object -First 1
    L ("  port " + $p + ": " + $(if ($hit) { 'LISTENING' } else { 'no listener' }))
}

L '--- probes ---'
foreach ($u in 'http://rd.343499.xyz:18085/Launcher/version.txt', 'http://rd.343499.xyz:18085/Launcher/files.txt', 'http://rd.343499.xyz:18085/webshop/Login.aspx', 'http://rd.343499.xyz:18085/Guild/') {
    try { $r = Invoke-WebRequest $u -UseBasicParsing -TimeoutSec 10; L ("  " + $u + " -> " + $r.StatusCode + " (" + $r.RawContentLength + "B)") }
    catch { L ("  " + $u + " -> FAIL " + $_.Exception.Message) }
}
L '==== done ===='
