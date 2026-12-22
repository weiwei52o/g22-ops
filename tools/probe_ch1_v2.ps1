$ErrorActionPreference='Continue'
$server='D:\g22\_newshop\server'; $logDir='D:\g22\_logs'
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'; $log=Join-Path $logDir "probe2_$stamp.log"
function Say($m){ $t='[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'),$m; Add-Content -LiteralPath $log -Value $t -Encoding utf8 }
function Port($p){ $l=(& "$env:SystemRoot\System32\netstat.exe" -ano) | Where-Object { $_ -match (':'+$p+'\s') -and $_ -match 'LISTENING' } | Select-Object -First 1; if($l){$true}else{$false} }
function WaitP($p,$sec,$name){ for($i=0;$i -lt $sec;$i++){ if(Port $p){ Say "[ok] $name :$p ($($i+1)s)"; return $true }; Start-Sleep 1 }; Say "[WARN] $name :$p timeout"; return $false }
function StartSvc($dir,$exe,$args,$noRedir,$tag){
  $full=Join-Path $server $dir; $path=Join-Path $full $exe
  $sp=@{FilePath=$path;WorkingDirectory=$full;WindowStyle='Hidden';PassThru=$true}
  if(-not $noRedir){ $out=Join-Path $logDir ("probe2_$tag_$stamp.log"); $sp.RedirectStandardOutput=$out; $sp.RedirectStandardError=($out -replace '\.log$','.err.log') }
  if($args){ $sp.ArgumentList=$args }
  Start-Process @sp
}
Say "==== PROBE2 $stamp ===="
$feat='setting:"file://data/features.xml=Regular, China"'
Say 'login start'
StartSvc 'LoginServer64' 'LoginServer2.exe' ($feat+' sublocale:ServerGroup09') $false 'login1' | Out-Null
$ok=WaitP 21000 240 'Login'
if(-not $ok){ Say 'login retry'; Get-Process LoginServer2 -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 5
  StartSvc 'LoginServer64' 'LoginServer2.exe' ($feat+' sublocale:ServerGroup09') $false 'login2' | Out-Null
  $ok=WaitP 21000 420 'Login(retry)' }
if(-not $ok){ Say 'LOGIN FAILED - abort'; exit }
WaitP 12021 180 'LoginMgr' | Out-Null
StartSvc 'Coordinator64' 'Coordinator.exe' $feat $false 'coord' | Out-Null
if(-not (WaitP 11110 300 'Coordinator')){ Say 'COORD FAILED - abort'; exit }
StartSvc 'GameServer64_ch1' 'GameServer(x64).exe' $feat $false 'gs1' | Out-Null
Say 'gameserver launched'
$up=$false
for($i=0;$i -lt 300;$i++){
  Start-Sleep 4
  if(Port 21020){ $up=$true; Say "21020 UP after $($i*4)s"; break }
  if($i % 15 -eq 0){
    $g=Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Select-Object -First 1
    if($g){ Say ("boot t+{0}s mem={1}MB cpu={2}s thr={3}" -f ($i*4),[int]($g.WorkingSet64/1MB),[int]$g.CPU,$g.Threads.Count) }
  }
}
Say '---- idle 5min ----'
$g=Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Select-Object -First 1
$prev=0; if($g){$prev=$g.CPU}
for($k=0;$k -lt 15;$k++){
  Start-Sleep 20
  $g=Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Select-Object -First 1
  if($g){ $d=$g.CPU-$prev; $prev=$g.CPU; Say ("idle +{0}s WS={1}MB Priv={2}MB core%={3} thr={4}" -f (($k+1)*20),[int]($g.WorkingSet64/1MB),[int]($g.PrivateMemorySize64/1MB),[math]::Round($d/20*100,1),$g.Threads.Count) } else { Say 'GS gone'; break }
}
Say 'PROBE2 DONE'