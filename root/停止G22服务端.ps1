<#
G22 服务端停止脚本（手动执行）
- 只杀本项目服务端进程，不碰 G20（D:\g20s2）相关进程。
#>
$names = @(
  'ClientD', 'GameServer(x64)', 'Auction', 'MabiMessengerServer', 'LoginServer2',
  'Coordinator', 'Authenticator_Console', 'XMLDB', 'MabiUserMonitorRC'
)
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$log = "D:\g22\_logs\g22_stop_$stamp.log"
foreach ($n in $names) {
  $ps = Get-Process -Name $n -ErrorAction SilentlyContinue
  foreach ($p in $ps) {
    try {
      Stop-Process -Id $p.Id -Force -ErrorAction Stop
      $m = "已停止 $n (PID $($p.Id))"
    } catch { $m = "停止 $n (PID $($p.Id)) 失败: $($_.Exception.Message)" }
    Write-Host $m
    Add-Content -LiteralPath $log -Value $m -Encoding utf8
  }
}
$m2 = '注意：Redis 默认不在此脚本内停止，需要时手动关闭 redis-server 进程。'
Write-Host $m2 -ForegroundColor Yellow
Add-Content -LiteralPath $log -Value $m2 -Encoding utf8
