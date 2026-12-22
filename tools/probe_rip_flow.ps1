#requires -version 5
$ErrorPackage = $null
$exe = 'D:\g22\_newshop\server\GameServer64_ch1\GameServer(x64).exe'
$wd  = 'D:\g22\_newshop\server\GameServer64_ch1'

Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.Id -Force }
Start-Sleep 8

Start-Process -FilePath $exe -WorkingDirectory $wd -WindowStyle Hidden -ArgumentList @('setting:"file://data/features.xml=Regular, China"') -RedirectStandardOutput 'D:\g22\_logs\ch1rip.log' -RedirectStandardError 'D:\g22\_logs\ch1rip.err.log'
Start-Sleep 4
$p = Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Select-Object -First 1
"启动 PID=$($p.Id) $(Get-Date -Format HH:mm:ss)"

$sw = [Diagnostics.Stopwatch]::StartNew()
while($sw.Elapsed.TotalSeconds -lt 300){
  Start-Sleep 10
  $p.Refresh()
  "$(Get-Date -Format HH:mm:ss) MB=$([int]($p.WorkingSet64/1MB)) CPU=$([int]$p.TotalProcessorTime.TotalSeconds)"
  if($p.WorkingSet64/1MB -lt 80 -and $sw.Elapsed.TotalSeconds -gt 150){ break }
  if($p.WorkingSet64/1MB -gt 500){ "已经正常加载，无需采样"; exit }
}

$spinner = $p.Threads | Sort-Object TotalProcessorTime -Descending | Select-Object -First 1
"疑似空转线程 TID=$($spinner.Id) CPU=$([math]::Round($spinner.TotalProcessorTime.TotalSeconds,1))s"
'Sampling RIP...'
& 'D:\g22\_tools\sample_rip.ps1' $p.Id $spinner.Id 300
