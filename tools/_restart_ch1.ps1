$ErrorActionPreference='Continue'
$server='D:\g22\_newshop\server'
$dir='GameServer64_ch1'
$full=Join-Path $server $dir
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'
$log="D:\g22\_logs\restart_ch1_$stamp.log"
function Say($m){ $t=("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'),$m); Add-Content -LiteralPath $log -Value $t -Encoding utf8 }
function Test-Port($port){ $l=(& "$env:SystemRoot\System32\netstat.exe" -ano) | Where-Object { $_ -match (':'+$port+'\s') -and $_ -match 'LISTENING' } | Select-Object -First 1; return [bool]$l }
Say "== 重启频道服 CH01 =="
$ps=Get-Process -Name 'GameServer(x64)' -ErrorAction SilentlyContinue
foreach($p in $ps){ Say ("停止 GameServer(x64) PID={0}" -f $p.Id); Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
for($i=0;$i -lt 30;$i++){ Start-Sleep -Seconds 1; if(-not (Test-Port 21020)){ break } }
Say "21020 已释放: $(-not (Test-Port 21020))"
Start-Sleep -Seconds 3
$out=Join-Path 'D:\g22\_logs' ("GameServerx64_ch1_{0}.log" -f $stamp)
Say "启动 GameServer(x64).exe（耐心模式，最多等 1200s）"
Start-Process -FilePath (Join-Path $full 'GameServer(x64).exe') -WorkingDirectory $full -WindowStyle Hidden -ArgumentList 'setting:"file://data/features.xml=Regular, China"' -RedirectStandardOutput $out -RedirectStandardError ($out -replace '\.log$','.err.log')
$ok=$false
for($i=0;$i -lt 1200;$i++){ if(Test-Port 21020){ $ok=$true; Say ("[ok] 21020 已监听（{0}s）" -f ($i+1)); break }; Start-Sleep -Seconds 1 }
if(-not $ok){ Say "[FAIL] 1200s 内 21020 未监听" }
if($ok){ for($i=0;$i -lt 180;$i++){ if(Test-Port 11022){ Say ("[ok] 11022 已监听（{0}s）" -f ($i+1)); break }; Start-Sleep -Seconds 1 } }
Say ("结束: 21020={0} 11022={1}" -f (Test-Port 21020),(Test-Port 11022))
