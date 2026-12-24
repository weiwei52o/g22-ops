# G22-317 rollback：把六个文件还原为部署前字节（停服状态下执行）
# 判据：还原后哈希必须等于 MANIFEST.改前SHA256；任一不符即报错并停止启动
param(
  [string]$Root = 'D:\G22_CENTER'
)
$ErrorActionPreference = 'Stop'
$dep = "$Root\07_Deploy\G22-317"
$man = Import-Csv "$dep\MANIFEST.csv"

Write-Host '== [1/4] 停服硬门禁 =='
$proc = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|NpcClient|Auction|XMLDB|MabiMessenger|Authenticator|MabinogiCashShop|ClientD' }
if ($proc) { $proc | Select-Object ProcessName, Id | Format-Table -AutoSize | Out-String | Write-Host; throw '回滚必须停服：检测到游戏服务进程仍在运行' }
Write-Host 'OK 无游戏服务进程'

Write-Host '== [2/4] 备份可用性 =='
foreach ($r in $man) {
  if (-not (Test-Path -LiteralPath $r.备份路径)) { throw "备份缺失：$($r.备份路径)" }
  $hb = (Get-FileHash -LiteralPath $r.备份路径 -Algorithm SHA256).Hash
  if ($hb -ne $r.改前SHA256) { throw "备份哈希不符：$($r.备份路径)（备份已损坏，禁止回滚）" }
}
Write-Host 'OK 六份备份哈希 == 改前SHA256'

Write-Host '== [3/4] 还原 =='
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$log = New-Object System.Collections.Generic.List[string]
$log.Add("# G22-317 rollback $stamp")
foreach ($r in $man) {
  $now = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  Copy-Item -LiteralPath $r.备份路径 -Destination $r.部署目标 -Force
  $h = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  if ($h -ne $r.改前SHA256) { throw "还原失败：$($r.服) $($r.文件) 实际=$h" }
  $log.Add(('{0} {1} {2} -> {3}' -f $r.服, $r.文件, $now, $h))
  Write-Host ('已还原 {0} {1}' -f $r.服, $r.文件)
}

Write-Host '== [4/4] 复核 =='
foreach ($r in $man) {
  $h = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  if ($h -ne $r.改前SHA256) { throw "复核失败：$($r.服) $($r.文件)" }
}
$log | Add-Content -LiteralPath "$dep\rollback_$stamp.log" -Encoding utf8
Write-Host 'rollback 完成：六个文件已恢复为部署前字节'
Write-Host "日志：$dep\rollback_$stamp.log"
Write-Host '下一步：按 00_一键启动全部.bat 启动服务，并按 G22-316 原状观察'
