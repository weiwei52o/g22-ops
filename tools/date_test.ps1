$ErrorActionPreference='Continue'
$log='D:\g22\_tools\date_test.log'
$out=''
function W($s){ $s | Out-File $log -Append -Encoding UTF8 }

"=== $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') 开始 ===" | Out-File $log -Encoding UTF8
$orig = Get-Date
W ("原系统时间: " + $orig.ToString('yyyy-MM-dd HH:mm:ss'))
try {
    Set-Date -Date ([datetime]'2023-10-27 15:50:00') -ErrorAction Stop
    W ("已设为 2023-10-27: " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
} catch {
    W ("设置时间失败: " + $_.Exception.Message)
}

$g='D:\g22\_newshop\server\GameServer64_ch1'
Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 2
$pr = Start-Process -FilePath "$g\GameServer(x64).exe" -ArgumentList 'setting:"file://data/features.xml=Regular, China"' -WorkingDirectory $g -PassThru
W ("gs pid=" + $pr.Id)
for($i=1;$i -le 5;$i++){
    Start-Sleep 6
    $p = Get-Process -Id $pr.Id -ErrorAction SilentlyContinue
    if(-not $p){ W ("第$($i*6)秒 退出"); break }
    $listen = (Get-NetTCPConnection -State Listen -LocalPort 21020 -ErrorAction SilentlyContinue).Count
    W ("第$($i*6)秒 cpu=" + [math]::Round($p.CPU,1) + " 线程=" + $p.Threads.Count + " 21020=" + $listen)
}
Stop-Process -Id $pr.Id -Force -ErrorAction SilentlyContinue

try {
    Set-Date -Date $orig -ErrorAction Stop
    W ("已还原系统时间: " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
} catch {
    W ("还原失败，请手动核对: " + $_.Exception.Message)
}
"=== 结束 ===" | Out-File $log -Append -Encoding UTF8
