$ErrorActionPreference='Continue'
$server='D:\g22\_newshop\server'
$logDir='D:\g22\_logs'
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'
$log=Join-Path $logDir "probe_ch1_$stamp.log"
function Say($m){ $t='[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'),$m; Add-Content -LiteralPath $log -Value $t -Encoding utf8 }
function Port($p){ $l=(& "$env:SystemRoot\System32\netstat.exe" -ano) | Where-Object { $_ -match (':'+$p+'\s') -and $_ -match 'LISTENING' } | Select-Object -First 1; if($l){$true}else{$false} }
function WaitP($p,$sec,$name){ for($i=0;$i -lt $sec;$i++){ if(Port $p){ Say "[ok] $name :$p ($($i+1)s)"; return $true }; Start-Sleep 1 }; Say "[WARN] $name :$p 未监听"; return $false }
function StartSvc($dir,$exe,$args,$noRedir){
  $full=Join-Path $server $dir; $path=Join-Path $full $exe
  if(-not (Test-Path -LiteralPath $path)){ Say "missing $exe"; return $null }
  $sp=@{FilePath=$path;WorkingDirectory=$full;WindowStyle='Hidden';PassThru=$true}
  if(-not $noRedir){ $out=Join-Path $logDir ("probe_"+($exe -replace '\.exe$','' -replace '[()]','')+"_$stamp.log"); $sp.RedirectStandardOutput=$out; $sp.RedirectStandardError=($out -replace '\.log$','.err.log') }
  if($args){ $sp.ArgumentList=$args }
  Start-Process @sp
}
Say "==== PROBE START $stamp ===="
$redisDir=Join-Path $server 'Redis-x64-3.2.100'
if(-not (Port 8379)){ Start-Process -FilePath (Join-Path $redisDir 'redis-server.exe') -ArgumentList 'redis.conf' -WorkingDirectory $redisDir -WindowStyle Hidden; WaitP 8379 10 'Redis' | Out-Null }
StartSvc 'DB_XMLServer' 'XMLDB.exe' '' $true | Out-Null
WaitP 13001 90 'XMLDB' | Out-Null
StartSvc 'MessengerServer' 'MabiMessengerServer.exe' '' $false | Out-Null
WaitP 8002 60 'Messenger' | Out-Null
StartSvc 'Authenticator' 'Authenticator_Console.exe' '' $true | Out-Null
WaitP 15001 90 'Auth' | Out-Null
$feat='setting:"file://data/features.xml=Regular, China"'
StartSvc 'LoginServer64' 'LoginServer2.exe' ($feat+' sublocale:ServerGroup09') $false | Out-Null
WaitP 21000 180 'Login' | Out-Null
WaitP 12021 120 'LoginMgr' | Out-Null
StartSvc 'Coordinator64' 'Coordinator.exe' $feat $false | Out-Null
$ok=WaitP 11110 300 'Coordinator'
if(-not $ok){ Say 'coordinator failed'; exit }
StartSvc 'GameServer64_ch1' 'GameServer(x64).exe' $feat $false | Out-Null
Say 'channel server launched, waiting 21020 (max 1200s)'
$up=$false
for($i=0;$i -lt 1200;$i++){
  Start-Sleep 5
  if(Port 21020){ $up=$true; Say "21020 UP after $($i*5)s"; break }
  if($i % 6 -eq 0){
    $g=Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Sort-Object StartTime | Select-Object -Last 1
    if($g){ Say ("boot t+{0}s mem={1}MB cpu={2}s threads={3}" -f ($i*5),[int]($g.WorkingSet64/1MB),[int]$g.CPU,$g.Threads.Count) }
  }
}
if(-not $up){ Say 'WARN 21020 never came up' }
Say '---- idle sampling 6 min ----'
$g=Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Sort-Object StartTime | Select-Object -Last 1
$prevCpu=0; if($g){ $prevCpu=$g.CPU }
for($k=0;$k -lt 18;$k++){
  Start-Sleep 20
  $g=Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Sort-Object StartTime | Select-Object -Last 1
  if($g){
    $d=$g.CPU-$prevCpu; $prevCpu=$g.CPU
    $pct=[math]::Round($d/20*100,1)
    Say ("idle +{0}s WS={1}MB Private={2}MB Cores%={3} Threads={4}" -f (($k+1)*20),[int]($g.WorkingSet64/1MB),[int]($g.PrivateMemorySize64/1MB),$pct,$g.Threads.Count)
  } else { Say 'GameServer gone'; break }
}
Say 'PROBE DONE'