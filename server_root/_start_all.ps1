# G22 一键启动（无窗口后台，日志写 D:\G22_CENTER\01_Server\Production\_logs）
# 用法：双击 00_一键启动全部.bat，或 powershell -File _start_all.ps1
$ErrorActionPreference = 'Continue'
$root = 'D:\G22_CENTER\01_Server\Production'
$log  = 'D:\G22_CENTER\01_Server\Production\_logs'
New-Item -ItemType Directory -Force -Path $log | Out-Null

function Test-Port([int]$p) {
    [bool](Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue)
}
function Wait-Port([int]$p, [int]$sec, [string]$name) {
    $t = 0
    while ($t -lt $sec) {
        if (Test-Port $p) { Write-Host ("[OK]   {0} 端口 {1} 已监听 (用时 {2}s)" -f $name, $p, $t); return $true }
        Start-Sleep -Seconds 2; $t += 2
    }
    Write-Host ("[警告] {0} 端口 {1} 在 {2}s 内未监听" -f $name, $p, $sec)
    return $false
}
function Start-Svc([string]$name, [string]$dir, [string]$exe, [string[]]$argList) {
    $wd = Join-Path $root $dir
    $out = Join-Path $log ($name + '.log')
    if (Test-Path $out) { Move-Item $out ($out + '.old') -Force -ErrorAction SilentlyContinue }
    if ($argList) {
        # [CHG-20261208-003] 必须拼成单串再传：PS5.1 用数组传参时会给每个元素再套引号，
        # 把 setting:"file://..." 拆坏，登录服会卡成 11MB 僵尸（进程在、21000 不开）
        $joined = ($argList -join ' ')
        Start-Process -FilePath (Join-Path $wd $exe) -ArgumentList $joined -WorkingDirectory $wd `
            -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError ($log + '\' + $name + '.err.log')
    } else {
        Start-Process -FilePath (Join-Path $wd $exe) -WorkingDirectory $wd `
            -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError ($log + '\' + $name + '.err.log')
    }
    Write-Host ("[启动] {0}  ({1})" -f $name, $exe)
}

Write-Host '========== G22 服务端启动 =========='
$feat = 'setting:"file://data/features.xml=Regular, China"'

# 1 数据服
Start-Svc 'XMLDB' 'DB_XMLServer' 'XMLDB.exe' @()
Wait-Port 13001 40 '数据服XMLDB' | Out-Null

# 1.5 登录服（紧接数据服启动；必须先于协调服：协调服启动时同步连 21000，连不上直接退出）
# [CHG-20261208-002] 顺序修正：登录服提前，避免协调服自杀导致 GameServer 连不上而退出
# [CHG-20261208-004] 登录服由独立 powershell 进程启动（_start_login.ps1），隔离句柄继承问题
for ($i = 1; $i -le 3; $i++) {
    & "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root '_start_login.ps1')
    if (Test-Port 21000) { Write-Host '[OK]   登录服 21000 就绪'; break }
    Write-Host ("[兜底] 登录服第 {0} 次启动失败，重试 ..." -f $i)
    Start-Sleep -Seconds 5
}

# 2 消息服
Start-Svc 'Messenger' 'MessengerServer' 'MabiMessengerServer.exe' @()
Wait-Port 8002 40 '消息服' | Out-Null

# 3 认证服
Start-Svc 'Authenticator' 'Authenticator' 'Authenticator_Console.exe' @()
Wait-Port 15001 40 '认证服' | Out-Null

# 3.5 拍卖行（必须先于协调服启动，协调服启动时会主动连 11700）
# [CHG-20261130-046]
Start-Svc 'Auction' 'AuctionServer' 'Auction.exe' @('setting:"file://data/features.xml=Regular, China"')
Wait-Port 11700 45 '拍卖服' | Out-Null

# 5 协调服
Start-Svc 'Coordinator' 'Coordinator64' 'Coordinator.exe' @($feat)
Wait-Port 11110 60 '协调服' | Out-Null

# 5 商城后台（Redis + CashShop）
Start-Svc 'Redis' 'Redis-x64-3.2.100' 'redis-server.exe' @('redis.conf')
Start-Sleep -Seconds 3
Start-Svc 'CashShop' 'publish' 'MabinogiCashShop.exe' @()
Wait-Port 7189 40 '商城' | Out-Null

# 6 主线 GameServer（冷启动 8-10 分钟，不等端口）
Start-Svc 'CH1' 'GameServer64_ch1' 'GameServer(x64).exe' @($feat)
# 7 房屋 GameServer
Start-Svc 'HOUSE' 'GameServer64_house' 'GameServer(x64).exe' @($feat)

# 8 登录服已提前启动（见步骤 4，顺序修正 CHG-20261208-002）
Start-Sleep -Seconds 3

# 9 等两个 GameServer 开端口后再起 NPC 客端
Write-Host '[等待] 主线服 21020 / 房屋服 11031 ...'
$max = 900; $t = 0
while ($t -lt $max -and -not ((Test-Port 21020) -and (Test-Port 11031))) { Start-Sleep -Seconds 5; $t += 5 }

# [CHG-20261206-031] NPC 客户端按账号三分，消除单进程 51 区域内存溢出：
#   ch1(npc001)=group1  ch2(npc002)=group2  ch3(npc003)=group3+group4+openerinnland
# 账号 npc001/npc002/npc003 均在 mabinogi.dbo.account（flag=-1, authority=6）
if (Test-Port 21020) {
    Start-Svc 'NpcClient_ch1' 'NpcClient_ch1' 'ClientD.exe' @('code:1215','logip:127.0.0.1','logport:21000',$feat,'render:no')
    Start-Sleep -Seconds 6
    Start-Svc 'NpcClient_ch2' 'NpcClient_ch2' 'ClientD.exe' @('code:1215','logip:127.0.0.1','logport:21000',$feat,'render:no')
    Start-Sleep -Seconds 6
    Start-Svc 'NpcClient_ch3' 'NpcClient_ch3' 'ClientD.exe' @('code:1215','logip:127.0.0.1','logport:21000',$feat,'render:no')
} else { Write-Host '[跳过] 主线服未开 21020，NPC 客端未启动' }
# [CHG-20261130-045] 房客端默认关闭：实测 3379 次 EnterRegion 全失败 0 成功，
# 房屋组 group1 LoadField="false" 不加载野外，房客端对房屋频道无任何贡献（仅占 1.7G + 1 核）。
# 如将来需在房屋刷怪/开副本（须同时把 ChannelInfo group1 改 LoadField="true"），把下面开关改 $true。
$ENABLE_HOUSE_NPC = $false
if ($ENABLE_HOUSE_NPC -and (Test-Port 11031)) {
    Start-Svc 'NpcClient_house' 'NpcClient_house' 'ClientD.exe' @('code:1215','logip:127.0.0.1','logport:21000',$feat,'render:no')
} else { Write-Host '[跳过] 房客端已关闭（房屋组 LoadField=false，无需 NPC 客端）' }

Start-Sleep -Seconds 8
Write-Host '[绑核] 按端口重新分配 CPU 核心 ...'
& (Join-Path $root '_bind_affinity.ps1')

Write-Host ''
Write-Host '========== 启动完成，端口总览 =========='
foreach ($p in 13001, 8002, 15001, 11110, 7189, 21000, 21020, 11022, 11031, 11033) {
    $c = Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue
    Write-Host ("{0,-6} {1}" -f $p, $(if ($c) { "LISTEN  PID=$($c[0].OwningProcess)" } else { "未监听" }))
}
