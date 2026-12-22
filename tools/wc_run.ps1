$out='D:\g22\_tools\wc.log'
"=== 提权时间 $(Get-Date -Format 'HH:mm:ss') ===" | Out-File $out -Encoding UTF8
$p=Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue
if(-not $p){ "进程不存在" | Out-File $out -Append -Encoding UTF8; exit }
$pid_=$p.Id
"pid=$pid_ sessionId=$($p.SessionId) cpu=$([math]::Round($p.CPU,2))" | Out-File $out -Append -Encoding UTF8
python D:\g22\_tools\waitchain.py $pid_ *>> $out
"=== 线程起始地址 ===" | Out-File $out -Append -Encoding UTF8
$p.Threads | ForEach-Object { "  tid=$($_.Id) state=$($_.ThreadState) wait=$($_.WaitReason) start=0x$($_.StartAddress.ToString('X'))" } | Out-File $out -Append -Encoding UTF8
