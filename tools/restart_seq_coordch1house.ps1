#requires -version 5
$ErrorActionPreference='Continue'
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'
$log="D:\g22\_logs\seq_$stamp.log"
function Say($m){ $t=Get-Date -Format 'HH:mm:ss'; "$t $m" | Tee-Object -FilePath $log -Append }
function WaitPort($port,$timeout,$name){
  $el=0
  while($el -lt $timeout){
    if(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue){ Say "$name UP after ${el}s"; return }
    Start-Sleep 5; $el+=5
  }
  Say "$name TIMEOUT ${timeout}s"
}
$srv='D:\g22\_newshop\server'
Say '== 顺序重启开始 =='
Start-Process -FilePath "$srv\Coordinator64\Coordinator.exe" -WorkingDirectory "$srv\Coordinator64" -WindowStyle Hidden -ArgumentList @('setting:"file://data/features.xml=Regular, China"') -RedirectStandardOutput "D:\g22\_logs\coord2_$stamp.log" -RedirectStandardError "D:\g22\_logs\coord2_$stamp.err.log"
Say 'Coordinator started'
WaitPort 11110 180 'Coordinator'
Start-Sleep 8
Start-Process -FilePath "$srv\GameServer64_ch1\GameServer(x64).exe" -WorkingDirectory "$srv\GameServer64_ch1" -WindowStyle Hidden -ArgumentList @('setting:"file://data/features.xml=Regular, China"') -RedirectStandardOutput "D:\g22\_logs\ch1c_$stamp.log" -RedirectStandardError "D:\g22\_logs\ch1c_$stamp.err.log"
Say 'ch1 started'
WaitPort 21020 600 'ch1'
Start-Sleep 15
Start-Process -FilePath "$srv\GameServer64_house\GameServer(x64).exe" -WorkingDirectory "$srv\GameServer64_house" -WindowStyle Hidden -ArgumentList @('setting:"file://data/features.xml=Regular, China"') -RedirectStandardOutput "D:\g22\_logs\housec_$stamp.log" -RedirectStandardError "D:\g22\_logs\housec_$stamp.err.log"
Say 'house started'
WaitPort 11031 660 'house'
Say '== 顺序重启结束 =='
