#requires -version 5
$sw=[Diagnostics.Stopwatch]::StartNew()
while($sw.Elapsed.TotalSeconds -lt 620){
  $p = Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Where-Object { $_.Modules | Where-Object { $_.FileName -like '*GameServer64_house*' } } | Select-Object -First 1
  if($p){
    $listen = Get-NetTCPConnection -LocalPort 11031 -State Listen -ErrorAction SilentlyContinue
    "$(Get-Date -Format HH:mm:ss) t=$([int]$sw.Elapsed.TotalSeconds)s MB=$([int]($p.WorkingSet64/1MB)) CPU=$([int]$p.TotalProcessorTime.TotalSeconds) 11031=$(if($listen){'UP'}else{'-'})"
    if($listen){ 'HOUSE_READY'; break }
  } else { "$(Get-Date -Format HH:mm:ss) 房屋服进程不存在"; break }
  Start-Sleep 20
}
