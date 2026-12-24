# G22-317 apply：背包满先扣后发三处修复落盘（V-01 questnpc / V-02 invitation / V-03 effecttool）
# 前置：正式服务已按编号 bat 正常停服；本脚本自带进程与端口硬门禁，运行中一律拒绝
# 只做一件事：把 07_Deploy\G22-317\staged\{CH1,HOUSE} 下六个文件覆盖到生产对应路径
# 不启停服务、不改 itemdb、不改玩家数据；长度必然变化（新增判空与回滚逻辑），故不做等长断言
param(
  [string]$Root = 'D:\G22_CENTER'
)
$ErrorActionPreference = 'Stop'
$dep = "$Root\07_Deploy\G22-317"
$man = Import-Csv "$dep\MANIFEST.csv"

Write-Host '== [1/6] 停服硬门禁（进程 + 端口） =='
$proc = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|NpcClient|Auction|XMLDB|MabiMessenger|Authenticator|MabinogiCashShop|ClientD' }
if ($proc) {
  $proc | Select-Object ProcessName, Id | Format-Table -AutoSize | Out-String | Write-Host
  throw '检测到游戏服务进程仍在运行：请先用 09_停止全部服务端.bat 正常停服（本脚本拒绝热替换运行中的 mint 脚本）'
}
$listen = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 21020, 11022, 11031, 11033, 11110, 15001, 13001, 21000 }
if ($listen) {
  $listen | Select-Object LocalAddress, LocalPort, OwningProcess | Format-Table -AutoSize | Out-String | Write-Host
  throw '关键端口仍在监听：停服未彻底，中止部署'
}
Write-Host 'OK 无游戏进程、关键端口无监听'

Write-Host '== [2/6] 生产六个文件 == MANIFEST.改前SHA256 =='
foreach ($r in $man) {
  $h = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  if ($h -ne $r.改前SHA256) { throw "改前哈希不符：$($r.服) $($r.文件) 实际=$h 期望=$($r.改前SHA256)（不做任何写入）" }
}
Write-Host 'OK 六个文件改前哈希与 MANIFEST 一致'

Write-Host '== [3/6] 备份可用（存在 + 哈希 == 改前SHA256） =='
foreach ($r in $man) {
  if (-not (Test-Path -LiteralPath $r.备份路径)) { throw "备份缺失：$($r.备份路径)" }
  $hb = (Get-FileHash -LiteralPath $r.备份路径 -Algorithm SHA256).Hash
  if ($hb -ne $r.改前SHA256) { throw "备份哈希不符：$($r.备份路径)" }
}
Write-Host 'OK 六份备份齐全且哈希可验证（回滚可用）'

Write-Host '== [4/6] staged 可用（哈希 == 改后SHA256） =='
foreach ($r in $man) {
  $sp = Join-Path "$dep\staged\$($r.服)" $r.文件
  $hs = (Get-FileHash -LiteralPath $sp -Algorithm SHA256).Hash
  if ($hs -ne $r.改后SHA256) { throw "staged 哈希不符：$sp 实际=$hs" }
}
Write-Host 'OK staged 六个文件与 MANIFEST 改后值一致'

Write-Host '== [5/6] 落盘 =='
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$log = New-Object System.Collections.Generic.List[string]
$log.Add("# G22-317 apply $stamp")
foreach ($r in $man) {
  $src = Join-Path "$dep\staged\$($r.服)" $r.文件
  Copy-Item -LiteralPath $src -Destination $r.部署目标 -Force
  $log.Add(('{0} {1} {2} -> {3} ({4}->{5}B)' -f $r.服, $r.文件, $r.改前SHA256, $r.改后SHA256, $r.改前字节, $r.改后字节))
  Write-Host ('已写入 {0} {1}' -f $r.服, $r.文件)
}

Write-Host '== [6/6] 改后哈希复核 =='
$fail = @()
foreach ($r in $man) {
  $h = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  if ($h -ne $r.改后SHA256) { $fail += "哈希不符：$($r.服) $($r.文件) 实际=$h 期望=$($r.改后SHA256)" }
}
if ($fail.Count) { $fail | Write-Host; throw '改后哈希不符：立即执行 rollback.ps1 回滚，不要启动服务' }
$log | Add-Content -LiteralPath "$dep\apply_$stamp.log" -Encoding utf8
Write-Host 'apply 完成：六个文件哈希与 MANIFEST 改后值全部一致'
Write-Host "日志：$dep\apply_$stamp.log"
Write-Host '下一步：跑 verify.ps1 做部署核验，再按 00_一键启动全部.bat 启动服务'
