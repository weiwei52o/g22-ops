$ErrorActionPreference='Continue'
$log='D:\g22\_tools\argmatrix.log'
$g='D:\g22\_newshop\server\GameServer64_ch1'
"=== $(Get-Date -Format 'HH:mm:ss') ===" | Out-File $log -Encoding UTF8
$variants=@(
 @{n='带sublocale'; a='setting:"file://data/features.xml=Regular, China" sublocale:ServerGroup09'},
 @{n='Japan'; a='setting:"file://data/features.xml=Regular, Japan"'},
 @{n='无参数'; a=''},
 @{n='code_ver'; a='code:1622 ver:200 setting:"file://data/features.xml=Regular, China"'}
)
foreach($v in $variants){
  "--- $($v.n)" | Out-File $log -Append -Encoding UTF8
  if($v.a){
    $pr = Start-Process -FilePath "$g\GameServer(x64).exe" -ArgumentList $v.a -WorkingDirectory $g -PassThru
  } else {
    $pr = Start-Process -FilePath "$g\GameServer(x64).exe" -WorkingDirectory $g -PassThru
  }
  Start-Sleep 15
  $p = Get-Process -Id $pr.Id -ErrorAction SilentlyContinue
  if($p){
    $listen = (Get-NetTCPConnection -State Listen -LocalPort 21020 -ErrorAction SilentlyContinue).Count
    $line = "   cpu=" + [math]::Round($p.CPU,1) + "s 线程=" + $p.Threads.Count + " mem=" + [math]::Round($p.WorkingSet64/1MB,0) + "MB 21020=" + $listen
    $line | Out-File $log -Append -Encoding UTF8
    $names = @()
    foreach($m in $p.Modules){ $names += $m.ModuleName }
    "   模块数=" + $names.Count | Out-File $log -Append -Encoding UTF8
    "   模块: " + ($names -join ', ') | Out-File $log -Append -Encoding UTF8
  } else {
    "   进程已退出" | Out-File $log -Append -Encoding UTF8
  }
  Stop-Process -Id $pr.Id -Force -ErrorAction SilentlyContinue
  Start-Sleep 3
}
"=== end ===" | Out-File $log -Append -Encoding UTF8
