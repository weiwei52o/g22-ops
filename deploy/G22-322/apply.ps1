# G22-322 apply：新手接待员三项修复落盘（名称 / 称号 / 外观 + 客户端名称表等长补丁）
# 前置：已获批准并处于维护窗口；正式服务已用编号 bat 正常停服
# 边界：只覆盖 MANIFEST 里的 4 个服务端文件 + 客户端 470_SQ.pack 的 21033 字节段 + 名称表 + 发布链
#       不改数据库、不改玩家数据、不启停服务、不追加包尾字节
param(
  [string]$Root = 'D:\G22_CENTER',
  [switch]$SkipSign,
  [switch]$BumpVersion
)
$ErrorActionPreference = 'Stop'
$dep = "$Root\07_Deploy\G22-322"
$man = Import-Csv "$dep\MANIFEST.csv" -Encoding UTF8
$py  = 'py'

Write-Host '== [1/8] 停服硬门禁（进程 + 端口） =='
$proc = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|NpcClient|Auction|XMLDB|MabiMessenger|Authenticator|MabinogiCashShop|ClientD' }
if ($proc) { $proc | Select-Object ProcessName, Id | Format-Table -AutoSize | Out-String | Write-Host; throw '仍有游戏进程在运行：请先用编号 bat 正常停服' }
$listen = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 21020,11022,11031,11033,11110,15001,13001,21000 }
if ($listen) { throw '关键端口仍在监听：停服未彻底，中止部署' }
Write-Host 'OK 无游戏进程、关键端口无监听'

Write-Host '== [2/8] 四个服务端文件改前哈希 == MANIFEST =='
foreach ($r in $man) {
  $h = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  if ($h -ne $r.改前SHA256) { throw "改前哈希不符：$($r.服)/$($r.文件) 实际=$h（不做任何写入）" }
}
Write-Host 'OK 四个文件改前哈希一致'

Write-Host '== [3/8] 备份可用 =='
foreach ($r in $man) {
  if (-not (Test-Path -LiteralPath $r.备份路径)) { throw "备份缺失：$($r.备份路径)" }
  if ((Get-FileHash -LiteralPath $r.备份路径 -Algorithm SHA256).Hash -ne $r.改前SHA256) { throw "备份哈希不符：$($r.备份路径)" }
}
if (-not (Test-Path "$Root\03_Project_Memory\_backups\20261224_G22-322\client\snapshot.json")) {
  throw '缺客户端快照：先执行 py client_patch.py snapshot'
}
Write-Host 'OK 服务端四份备份 + 客户端快照齐全'

Write-Host '== [4/8] staged 与补丁块可用 =='
foreach ($r in $man) {
  if ((Get-FileHash -LiteralPath $r.staged -Algorithm SHA256).Hash -ne $r.改后SHA256) { throw "staged 哈希不符：$($r.staged)" }
}
Write-Host 'OK staged 四个文件哈希 == 改后'

Write-Host '== [5/8] 客户端预检（只读） =='
& $py "$dep\client_patch.py" precheck
if ($LASTEXITCODE -ne 0) { throw '客户端预检未通过，中止' }

Write-Host '== [6/8] 覆盖服务端四文件 =='
foreach ($r in $man) {
  Copy-Item -LiteralPath $r.staged -Destination $r.部署目标 -Force
  $h = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  if ($h -ne $r.改后SHA256) { throw "写入后哈希不符：$($r.部署目标) 实际=$h" }
  Write-Host ("  OK {0}/{1} -> {2}" -f $r.服, $r.文件, $r.改后SHA256.Substring(0,12))
}

Write-Host '== [7/8] 客户端等长补丁 + 发布链 =='
& $py "$dep\client_patch.py" apply
if ($LASTEXITCODE -ne 0) { throw '客户端补丁失败，立即执行 rollback' }

if ($SkipSign) {
  Write-Host '已按 -SkipSign 跳过重签：玩家端不会拉取新块，只在本机生效'
} else {
  Write-Host '-- 重签清单 --'
  & "$dep\sign.ps1" -Root $Root -BumpVersion:$BumpVersion
  if ($LASTEXITCODE -ne 0) { throw '重签失败，立即执行 rollback' }
}

Write-Host '== [8/8] 收尾校验 =='
& "$dep\verify.ps1" -Root $Root
if ($LASTEXITCODE -ne 0) { throw 'verify 未通过，请执行 rollback.ps1' }
Write-Host 'APPLY DONE：服务端四文件 + 客户端名称表已落盘；按编号 bat 分阶段启动后做一次实机观察'
