$ErrorActionPreference='Continue'
$ev='D:\G22_CENTER\07_Deploy\G22-463\evidence'
$out=New-Object System.Collections.Generic.List[string]
function W($s){ $script:out.Add($s); Write-Host $s }
$t0=[datetime]'2026-12-29 18:20:00'; $t1=[datetime]'2026-12-29 19:20:00'

W ('===== 查询窗口 ' + $t0.ToString('yyyy-MM-dd HH:mm:ss') + ' ~ ' + $t1.ToString('HH:mm:ss') + ' =====')
foreach($log in 'System','Application'){
  W ('--- ' + $log + ' ---')
  try{
    $e=Get-WinEvent -FilterHashtable @{LogName=$log;StartTime=$t0;EndTime=$t1} -ErrorAction Stop
    W ('  事件数=' + @($e).Count)
    $e | Sort-Object TimeCreated | Select-Object -First 60 | ForEach-Object { W ('  ' + $_.TimeCreated.ToString('HH:mm:ss') + '  id=' + $_.Id + '  ' + $_.ProviderName + '  ' + (($_.Message -replace '\s+',' ').Substring(0,[Math]::Min(140,($_.Message -replace '\s+',' ').Length)))) }
  }catch{ W ('  无事件或读取失败: ' + $_.Exception.Message) }
}
W ''
W '===== 关机/重启类事件（当日全天） ====='
try{
  $day=[datetime]'2026-12-29 00:00:00'
  $e=Get-WinEvent -FilterHashtable @{LogName='System';StartTime=$day;Id=@(41,1074,6005,6006,6008,42,109)} -ErrorAction Stop
  W ('  命中=' + @($e).Count)
  $e | Sort-Object TimeCreated | ForEach-Object { W ('  ' + $_.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss') + '  id=' + $_.Id + '  ' + $_.ProviderName) }
}catch{ W ('  无事件: ' + $_.Exception.Message) }
W ''
W '===== PowerShell 操作日志 4104 脚本块中是否含停止类命令（窗口内） ====='
try{
  $e=Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-PowerShell/Operational';StartTime=$t0;EndTime=$t1;Id=4104} -ErrorAction Stop
  W ('  4104 事件数=' + @($e).Count)
  foreach($x in $e){
    $m=$x.Message
    if($m -match 'Stop-Process|taskkill|09_停止|server_stop|停止全部'){
      W ('  HIT ' + $x.TimeCreated.ToString('HH:mm:ss') + ' : ' + (($m -replace '\s+',' ').Substring(0,[Math]::Min(300,($m -replace '\s+',' ').Length))))
    }
  }
}catch{ W ('  无 4104 事件: ' + $_.Exception.Message) }
W ''
W '===== 进程创建审计 4688（若开启） ====='
try{
  $e=Get-WinEvent -FilterHashtable @{LogName='Security';StartTime=$t0;EndTime=$t1;Id=4688} -ErrorAction Stop
  W ('  4688 事件数=' + @($e).Count)
}catch{ W ('  无 4688（未开启审计或无权限）: ' + $_.Exception.Message) }
W ''
W '===== 计划任务运行记录（窗口内） ====='
try{
  $e=Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-TaskScheduler/Operational';StartTime=$t0;EndTime=$t1} -ErrorAction Stop
  W ('  事件数=' + @($e).Count)
  $e | Sort-Object TimeCreated | Select-Object -First 30 | ForEach-Object { W ('  ' + $_.TimeCreated.ToString('HH:mm:ss') + ' id=' + $_.Id + ' ' + (($_.Message -replace '\s+',' ').Substring(0,[Math]::Min(120,($_.Message -replace '\s+',' ').Length)))) }
}catch{ W ('  无记录: ' + $_.Exception.Message) }
W ''
W '===== 当前进程（是否仍在运行） ====='
Get-Process | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|AuctionServer|NpcClient' } | ForEach-Object { W ('  ' + $_.ProcessName + ' pid=' + $_.Id + ' start=' + $_.StartTime.ToString('yyyy-MM-dd HH:mm:ss')) }
if(-not (Get-Process | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|AuctionServer|NpcClient' })){ W '  无相关进程在运行' }
W ''
W '===== 各服务端最后写入时间（关键日志） ====='
$prod='D:\G22_CENTER\01_Server\Production'
$pat='*.noti','*.log','*.txt','*.cri','blog.mabinogi.*'
$recent=Get-ChildItem -LiteralPath $prod -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $t0 -and $_.LastWriteTime -le $t1 } | Sort-Object LastWriteTime
W ('  窗口内被写文件数=' + @($recent).Count)
$recent | Select-Object -Last 25 | ForEach-Object { W ('  ' + $_.LastWriteTime.ToString('HH:mm:ss') + '  ' + $_.FullName.Replace($prod,'')) }
W ''
W '===== 启停脚本是否存在/是否留日志 ====='
Get-ChildItem -LiteralPath $prod -Filter '*.bat' -File -ErrorAction SilentlyContinue | ForEach-Object { W ('  ' + $_.Name + '  ' + $_.Length + '  mtime=' + $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')) }
Get-ChildItem -LiteralPath 'D:\G22_CENTER' -Recurse -Filter '09_*.bat' -File -ErrorAction SilentlyContinue | ForEach-Object { W ('  ' + $_.FullName + '  mtime=' + $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')) }
[IO.File]::WriteAllLines((Join-Path $ev 'SERVER_STOP_TIMELINE_RAW.txt'),$out,[Text.UTF8Encoding]::new($false))
Write-Host ('lines=' + $out.Count)
