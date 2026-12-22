$root = 'D:\g22\_newshop\server'
$log  = 'D:\g22\_tools\_restart_all.log'
function Log($m) { "$(Get-Date -Format 'HH:mm:ss') $m" | Out-File -Append -FilePath $log -Encoding UTF8 }

Log '===== STOP ====='
foreach ($id in 2248, 5524, 6324, 8536, 10548) {
    $p = Get-Process -Id $id -ErrorAction SilentlyContinue
    if ($p) { $p.Kill(); Log ("killed " + $id) } else { Log ("absent " + $id) }
}
Start-Sleep -Seconds 6

$c05 = (Get-ChildItem $root -Filter '05_*Coordinator*.bat').FullName
Log ('coord=' + $c05)
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', $c05 -WindowStyle Minimized
Start-Sleep -Seconds 30

$c06 = (Get-ChildItem $root -Filter '06_*.bat').FullName
Log ('ch1=' + $c06)
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', $c06 -WindowStyle Minimized
$t = 0
while ($t -lt 520) {
    Start-Sleep -Seconds 15; $t += 15
    if (Get-NetTCPConnection -LocalPort 21020 -State Listen -ErrorAction SilentlyContinue) { Log ('21020 up after ' + $t + 's'); break }
}
Log ('ch1 wait ended t=' + $t)

$c07 = (Get-ChildItem $root -Filter '07_*.bat').FullName
Log ('house=' + $c07)
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', $c07 -WindowStyle Minimized
$t = 0
while ($t -lt 420) {
    Start-Sleep -Seconds 15; $t += 15
    if (Get-NetTCPConnection -LocalPort 11033 -State Listen -ErrorAction SilentlyContinue) { Log ('11033 up after ' + $t + 's'); break }
}
Log ('house wait ended t=' + $t)
Start-Sleep -Seconds 15

$b1 = (Get-ChildItem $root -Filter '08_*.bat').FullName
$b2 = (Get-ChildItem $root -Filter '08b_*.bat').FullName
Log ('npc ch1=' + $b1)
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', $b1 -WindowStyle Minimized
Start-Sleep -Seconds 12
Log ('npc house=' + $b2)
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', $b2 -WindowStyle Minimized
Start-Sleep -Seconds 130

Log '===== FINAL ====='
foreach ($pt in 21020, 21000, 11031, 11033, 11022) {
    $l = Get-NetTCPConnection -LocalPort $pt -State Listen -ErrorAction SilentlyContinue
    Log ('LISTEN ' + $pt + ' = ' + [bool]$l)
}
Get-NetTCPConnection -LocalPort 11022, 11033 -State Established -ErrorAction SilentlyContinue | ForEach-Object { Log ('EST local=' + $_.LocalPort + ' remote=' + $_.RemotePort) }
Get-Process -Name ClientD -ErrorAction SilentlyContinue | ForEach-Object { Log ('ClientD ' + $_.Id + ' start=' + $_.StartTime) }
Log 'DONE'
