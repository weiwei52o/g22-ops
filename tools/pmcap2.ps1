$PM='D:\Tools\Procmon\Procmon64.exe'
$G='D:\g22\_newshop\server\GameServer64_ch1'
Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep 2
& $PM /AcceptEula /Quiet /Minimized /BackingFile 'D:\g22\_tools\pm.pml' | Out-Null
Start-Sleep 6
$p=Start-Process -FilePath "$G\GameServer(x64).exe" -ArgumentList 'setting:"file://data/features.xml=Regular, China" sublocale:ServerGroup09' -WorkingDirectory $G -PassThru
Start-Sleep 22
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
Start-Sleep 2
& $PM /Terminate | Out-Null
Start-Sleep 6
& $PM /ConvertTraceFile /TraceFile 'D:\g22\_tools\pm.pml' /OutputFile 'D:\g22\_tools\pm.csv' | Out-Null
Start-Sleep 4
'PM_DONE'
