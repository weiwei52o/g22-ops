$ErrorActionPreference='Continue'
& wpr -cancel 2>$null
Start-Sleep 2
& wpr -start FileIO -FileMode
Start-Sleep 3
$G='D:\g22\_newshop\server\GameServer64_ch1'
Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep 1
$p=Start-Process -FilePath "$G\GameServer(x64).exe" -ArgumentList 'setting:"file://data/features.xml=Regular, China" sublocale:ServerGroup09' -WorkingDirectory $G -PassThru
Start-Sleep 12
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
Start-Sleep 2
& wpr -stop 'D:\g22\_tools\io.etl'
Start-Sleep 4
& tracerpt 'D:\g22\_tools\io.etl' -o 'D:\g22\_tools\io.csv' -of CSV -y
Start-Sleep 3
'DONE' | Set-Content 'D:\g22\_tools\io_done.txt' -Encoding ASCII
