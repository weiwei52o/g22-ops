$out='D:\g22\_tools\rip.log'
"=== $(Get-Date -Format 'HH:mm:ss') ===" | Out-File $out -Encoding UTF8
$p=Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue
if($p){ & 'C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\fa694f517e5995233c80a9a8db5212c2\python\python.exe' D:\g22\_tools\ripscan.py $p.Id *>> $out } else { 'no process' | Out-File $out -Append -Encoding UTF8 }
