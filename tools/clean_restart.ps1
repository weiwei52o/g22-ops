$log='D:\g22\_tools\clean_restart.log'
"=== 开始 $(Get-Date -Format 'HH:mm:ss') ===" | Out-File $log -Encoding UTF8
"--- 1. 停 RCS 两个服务 ---" | Out-File $log -Append -Encoding UTF8
foreach($s in 'RCClient','RCServer'){ sc.exe stop $s | Out-Null }
Start-Sleep 5
Get-Service RCClient,RCServer -ErrorAction SilentlyContinue | Select-Object Name,Status | Format-Table -AutoSize | Out-File $log -Append -Encoding UTF8
"--- 2. 杀光 D:\g22 下所有进程 ---" | Out-File $log -Append -Encoding UTF8
for($i=0;$i -lt 3;$i++){
  $procs=Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like 'D:\g22\*' }
  if(-not $procs){ break }
  foreach($p in $procs){ "  kill $($p.ProcessId) $($p.Name)" | Out-File $log -Append -Encoding UTF8; Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue }
  Start-Sleep 3
}
"--- 3. 残留复查 ---" | Out-File $log -Append -Encoding UTF8
$left=Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like 'D:\g22\*' }
if($left){ $left | ForEach-Object { "  还在: $($_.ProcessId) $($_.Name)" | Out-File $log -Append -Encoding UTF8 } } else { "  已清空" | Out-File $log -Append -Encoding UTF8 }
foreach($port in 13001,8002,15001,21000,21020,11110){
  $c=Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue
  "  端口 $port 监听数=$($c.Count)" | Out-File $log -Append -Encoding UTF8
}
"--- 4. 按顺序启动 ---" | Out-File $log -Append -Encoding UTF8
$base='D:\g22\_newshop\server'
$steps=@(
 @{n='XMLDB';           d="$base\DB_XMLServer";        e='XMLDB.exe';                 a=''},
 @{n='Messenger';       d="$base\MessengerServer";     e='MabiMessengerServer.exe';   a=''},
 @{n='Authenticator';   d="$base\Authenticator";       e='Authenticator_Console.exe'; a=''},
 @{n='LoginServer2';    d="$base\LoginServer64";       e='LoginServer2.exe';          a='setting:"file://data/features.xml=Regular, China" sublocale:ServerGroup09'},
 @{n='Coordinator';     d="$base\Coordinator64";       e='Coordinator.exe';           a='setting:"file://data/features.xml=Regular, China"'}
)
foreach($s in $steps){
  "  start $($s.n)" | Out-File $log -Append -Encoding UTF8
  if($s.a){ Start-Process -FilePath "$($s.d)\$($s.e)" -ArgumentList $s.a -WorkingDirectory $s.d } else { Start-Process -FilePath "$($s.d)\$($s.e)" -WorkingDirectory $s.d }
  Start-Sleep 10
}
"  等协调服 launcher:on" | Out-File $log -Append -Encoding UTF8
Start-Sleep 15
"  11110 监听: " + ((Get-NetTCPConnection -State Listen -LocalPort 11110 -ErrorAction SilentlyContinue).Count) | Out-File $log -Append -Encoding UTF8
"--- 5. 起主服 ---" | Out-File $log -Append -Encoding UTF8
$g="$base\GameServer64_ch1"
$gs=Start-Process -FilePath "$g\GameServer(x64).exe" -ArgumentList 'setting:"file://data/features.xml=Regular, China"' -WorkingDirectory $g -PassThru
"  gs pid=$($gs.Id)" | Out-File $log -Append -Encoding UTF8
for($k=1;$k -le 6;$k++){
  Start-Sleep 10
  $p=Get-Process -Id $gs.Id -ErrorAction SilentlyContinue
  if(-not $p){ "  第$($k*10)秒: 已退出" | Out-File $log -Append -Encoding UTF8; break }
  $listen=(Get-NetTCPConnection -State Listen -LocalPort 21020 -ErrorAction SilentlyContinue).Count
  "  第$($k*10)秒: cpu=$([math]::Round($p.CPU,1))s 线程=$($p.Threads.Count) mem=$([math]::Round($p.WorkingSet64/1MB,0))MB 21020监听=$listen" | Out-File $log -Append -Encoding UTF8
  if($listen -gt 0){ "  *** 21020 起来了 ***" | Out-File $log -Append -Encoding UTF8; break }
}
"=== 结束 $(Get-Date -Format 'HH:mm:ss') ===" | Out-File $log -Append -Encoding UTF8
