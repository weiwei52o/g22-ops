#requires -version 5
$ErrorActionPreference = 'Continue'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$log = "D:\g22\_logs\boot_virtio_$stamp.log"
function Say($m) { $t = Get-Date -Format 'HH:mm:ss'; "$t $m" | Tee-Object -FilePath $log -Append }

function Wait-Port($port, $timeoutSec, $name) {
  $el = 0
  while ($el -lt $timeoutSec) {
    $hit = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
    if ($hit) { Say "$name port $port UP after ${el}s"; return $true }
    Start-Sleep 5; $el += 5
  }
  Say "$name port $port TIMEOUT after ${timeoutSec}s"
  return $false
}

$srv = 'D:\g22\_newshop\server'

Say "== boot start =="

Start-Process -FilePath "$srv\DB_XMLServer\XMLDB.exe" -WorkingDirectory "$srv\DB_XMLServer" -WindowStyle Hidden
Say "XMLDB started"; Start-Sleep 8
Wait-Port 13001 120 'XMLDB' | Out-Null

Start-Process -FilePath "$srv\MessengerServer\MabiMessengerServer.exe" -WorkingDirectory "$srv\MessengerServer" -WindowStyle Hidden -RedirectStandardOutput "D:\g22\_logs\msg_$stamp.log" -RedirectStandardError "D:\g22\_logs\msg_$stamp.err.log"
Say "Messenger started"
Start-Process -FilePath "$srv\Authenticator\Authenticator_Console.exe" -WorkingDirectory "$srv\Authenticator" -WindowStyle Hidden
Say "Authenticator started"; Start-Sleep 6
Wait-Port 8002 60 'Messenger' | Out-Null
Wait-Port 15001 60 'Authenticator' | Out-Null

$args = @('setting:"file://data/features.xml=Regular, China"','sublocale:ServerGroup09')
Start-Process -FilePath "$srv\LoginServer64\LoginServer2.exe" -WorkingDirectory "$srv\LoginServer64" -WindowStyle Hidden -ArgumentList $args -RedirectStandardOutput "D:\g22\_logs\login_$stamp.log" -RedirectStandardError "D:\g22\_logs\login_$stamp.err.log"
Say "Login started"
Wait-Port 21000 300 'Login' | Out-Null

Start-Process -FilePath "$srv\Coordinator64\Coordinator.exe" -WorkingDirectory "$srv\Coordinator64" -WindowStyle Hidden -ArgumentList @('setting:"file://data/features.xml=Regular, China"') -RedirectStandardOutput "D:\g22\_logs\coord_$stamp.log" -RedirectStandardError "D:\g22\_logs\coord_$stamp.err.log"
Say "Coordinator started"
Wait-Port 11110 180 'Coordinator' | Out-Null

Start-Process -FilePath "$srv\AuctionServer\Auction.exe" -WorkingDirectory "$srv\AuctionServer" -WindowStyle Hidden -RedirectStandardOutput "D:\g22\_logs\auction_$stamp.log" -RedirectStandardError "D:\g22\_logs\auction_$stamp.err.log"
Say "Auction started"; Start-Sleep 10

Start-Process -FilePath "$srv\GameServer64_ch1\GameServer(x64).exe" -WorkingDirectory "$srv\GameServer64_ch1" -WindowStyle Hidden -ArgumentList @('setting:"file://data/features.xml=Regular, China"') -RedirectStandardOutput "D:\g22\_logs\ch1_$stamp.log" -RedirectStandardError "D:\g22\_logs\ch1_$stamp.err.log"
Say "ch1 started"
Wait-Port 21020 660 'ch1' | Out-Null

Start-Process -FilePath "$srv\GameServer64_house\GameServer(x64).exe" -WorkingDirectory "$srv\GameServer64_house" -WindowStyle Hidden -ArgumentList @('setting:"file://data/features.xml=Regular, China"') -RedirectStandardOutput "D:\g22\_logs\house_$stamp.log" -RedirectStandardError "D:\g22\_logs\house_$stamp.err.log"
Say "house started"
Wait-Port 11031 660 'house' | Out-Null

Say "== boot finish =="
