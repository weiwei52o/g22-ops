$root = 'D:\g22\_newshop\server'
$log  = 'D:\g22\_tools\_restart2.log'
function Log($m) { "$(Get-Date -Format 'HH:mm:ss') $m" | Out-File -Append -FilePath $log -Encoding UTF8 }

Log '===== R2 STOP ====='
foreach ($id in 11972, 15844) { $p = Get-Process -Id $id -ErrorAction SilentlyContinue; if ($p) { $p.Kill(); Log ('killed ' + $id) } }
Start-Sleep -Seconds 6

$c06 = (Get-ChildItem $root -Filter '06_*.bat').FullName
Log ('ch1=' + $c06)
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', $c06 -WindowStyle Minimized
$t = 0
while ($t -lt 720) {
    Start-Sleep -Seconds 15; $t += 15
    if (Get-NetTCPConnection -LocalPort 21020 -State Listen -ErrorAction SilentlyContinue) { Log ('21020 up after ' + $t + 's'); break }
}
Log ('ch1 end t=' + $t)

$c07 = (Get-ChildItem $root -Filter '07_*.bat').FullName
Log ('house=' + $c07)
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', $c07 -WindowStyle Minimized
$t = 0
while ($t -lt 600) {
    Start-Sleep -Seconds 15; $t += 15
    if (Get-NetTCPConnection -LocalPort 11033 -State Listen -ErrorAction SilentlyContinue) { Log ('11033 up after ' + $t + 's'); break }
}
Log ('house end t=' + $t)
Start-Sleep -Seconds 20

# 登录服最后重启，让它从 Coordinator 拉取完整列表
$login = (Get-CimInstance Win32_Process -Filter "Name='LoginServer2.exe'" | Select-Object -First 1)
if ($login) { Stop-Process -Id $login.ProcessId -Force; Log ('killed login ' + $login.ProcessId) }
Start-Sleep -Seconds 5
$c04 = (Get-ChildItem $root -Filter '04_*.bat').FullName
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', $c04 -WindowStyle Minimized
Start-Sleep -Seconds 40
Log ('21000 listen=' + [bool](Get-NetTCPConnection -LocalPort 21000 -State Listen -ErrorAction SilentlyContinue))

$b1 = (Get-ChildItem $root -Filter '08_*.bat').FullName
$b2 = (Get-ChildItem $root -Filter '08b_*.bat').FullName
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', $b1 -WindowStyle Minimized
Start-Sleep -Seconds 12
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', $b2 -WindowStyle Minimized
Start-Sleep -Seconds 140

Log '===== R2 FINAL ====='
foreach ($pt in 21020, 21000, 11031, 11033, 11022) {
    Log ('LISTEN ' + $pt + ' = ' + [bool](Get-NetTCPConnection -LocalPort $pt -State Listen -ErrorAction SilentlyContinue))
}
Get-NetTCPConnection -LocalPort 11022, 11033 -State Established -ErrorAction SilentlyContinue | ForEach-Object { Log ('EST local=' + $_.LocalPort + ' remote=' + $_.RemotePort) }
Get-Process -Name ClientD -ErrorAction SilentlyContinue | ForEach-Object { Log ('ClientD ' + $_.Id) }
Log 'DONE'
