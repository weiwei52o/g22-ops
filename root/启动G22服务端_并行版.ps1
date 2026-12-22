<#
G22 服务端一键启动（并行版，手动执行，无守护/无看门狗）
2026-11-28 修正一：原并行版把协调服排在登录服之前，实测协调服会打印
"Can't connect to login server." 且 11110 不出来，频道服随之 Connection Refused 退出。
依赖链是硬性的：XMLDB -> Messenger/Auth -> 登录服 -> 协调服 -> 频道服(屋)。
所以"并行"只能体现在：频道服自检期间并行起拍卖服，其余必须按序。

2026-11-28 修正二（耐心模式）：
实测频道服（GameServer(x64).exe）的保护壳自检是 RDTSC 忙等，耗时波动很大：
快时 3 分钟，慢时 6~8 分钟，期间内存长期停在 44MB 或 314MB、满 1 个核、零 IO、零控制台输出。
以前按"300 秒没反应"就手动杀掉，等于每次都杀在自检中途，所以总觉得"卡死"。
本版规则：
  1. 频道服等 21020 / 11031 最长 1200 秒，中途绝不按单 PID 硬杀；
  2. 只有超时才算失败，失败时按进程名把该频道所有 GameServer(x64) 一次清干净
     （外壳会派生真正干活的子进程，单杀外壳会留下孤儿占住频道槽位），再重试一次；
  3. 频道服日志不在控制台，而在各自目录的 Log\ 下（Common/Error/Network/PacketCnt...），
     脚本结束时会打印两个频道的日志路径和最新几行。
参数：
  -ShowConsole  频道服保留可见控制台窗口（可直接看输出，也才能用控制台命令；
                不传则隐藏窗口，日志只走 Log\ 目录）
  -SkipHouse    不起房屋服
  -SkipNpc      不起 NPC 客户端
  -WithAuction  起拍卖服；默认不起。实测它不稳：连上 XMLDB 时能听 11700 干活，
                连不上就直接崩（ExitCode -1073741819 = 0xC0000005 访问冲突），
                偶尔还会对带 811 号特性的物品无限弹 "unknown feature type : 811"
                （详见 BUG-20261128-002 / BUG-20261128-004）
  -NoHouseNpc   跳过房屋 NPC 客端；默认会起。2026-12-04 已修好：npchouse 账号
                密码哈希对齐 + NPCAccount.xml 由 npc003 改为 npchouse，实测
                Request Enter World -> loaded region: 589，稳定在线（CHG-20261204-029）
  -WithHouseNpc 兼容旧参数，无作用（房屋 NPC 现在默认起）
#>
param(
  [switch]$ShowConsole,
  [switch]$SkipHouse,
  [switch]$SkipNpc,
  [switch]$WithAuction,
  [switch]$WithHouseNpc,
  [switch]$NoHouseNpc
)

$ErrorActionPreference = 'Continue'
$server = 'D:\g22\_newshop\server'
$feat   = 'setting:"file://data/features.xml=Regular, China"'
$stamp  = Get-Date -Format 'yyyyMMdd_HHmmss'
$logDir = 'D:\g22\_logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$summary = Join-Path $logDir "g22_start_parallel_$stamp.log"

function Say($m) {
  $t = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m
  Write-Host $t
  Add-Content -LiteralPath $summary -Value $t -Encoding utf8
}
function Test-Port($port) {
  $line = (& "$env:SystemRoot\System32\netstat.exe" -ano) | Where-Object { $_ -match (':' + $port + '\s') -and $_ -match 'LISTENING' } | Select-Object -First 1
  if ($line) { return $true } else { return $false }
}
function Wait-Port($port, $sec, $name) {
  for ($i = 0; $i -lt $sec; $i++) {
    if (Test-Port $port) { Say ("  [ok] {0} :{1} 已监听（{2}s）" -f $name, $port, ($i+1)); return $true }
    Start-Sleep -Seconds 1
  }
  Say ("  [WARN] {0} :{1} {2}s 内未监听" -f $name, $port, $sec)
  return $false
}
function Start-Svc($name, $dir, $exe, $exeArgs, [switch]$Visible) {
  $full = Join-Path $server $dir
  $path = Join-Path $full $exe
  if (-not (Test-Path -LiteralPath $path)) { Say "跳过 $name：缺 $exe"; return $null }
  $out = Join-Path $logDir ("{0}_{1}.log" -f ($exe -replace '\.exe$','' -replace '[()]',''), $stamp)
  # 实测：XMLDB.exe 与 Authenticator_Console.exe 不能重定向 stdout/stderr，重定向会启动后立刻退出。
  $noRedirect = @('XMLDB.exe','Authenticator_Console.exe') -contains $exe
  if ($noRedirect) {
    Say "启动 $name（控制台进程，不重定向输出）"
    $sp = @{ FilePath = $path; WorkingDirectory = $full; WindowStyle = 'Hidden'; PassThru = $true }
  } elseif ($Visible) {
    Say "启动 $name（可见控制台，不重定向输出）"
    $sp = @{ FilePath = $path; WorkingDirectory = $full; WindowStyle = 'Normal'; PassThru = $true }
  } else {
    Say "启动 $name（输出 -> $out）"
    $sp = @{ FilePath = $path; WorkingDirectory = $full; WindowStyle = 'Hidden'; PassThru = $true
             RedirectStandardOutput = $out; RedirectStandardError = ($out -replace '\.log$','.err.log') }
  }
  if ($exeArgs) { $sp.ArgumentList = $exeArgs }
  return (Start-Process @sp)
}

# 频道服专用：耐心启动 + 超时才全清重试（禁止单 PID 硬杀）
function Start-Channel($name, $dir, $port, $npcPort, $timeoutSec) {
  Say "启动 $name（耐心模式，端口 :$port 最多等 $timeoutSec 秒；自检期 CPU 满核/零IO 属正常）"
  Start-Svc $name $dir 'GameServer(x64).exe' $feat -Visible:$ShowConsole | Out-Null

  $ok = Wait-Port $port $timeoutSec "$name 主端口"
  if ($ok) {
    if ($npcPort) { Wait-Port $npcPort 180 "$name NPC端口" | Out-Null }
    return $true
  }

  Say "  [重试] $name 超时，按进程名清空该频道全部 GameServer(x64)（含子进程孤儿）"
  Get-CimInstance Win32_Process -Filter "Name='GameServer(x64).exe'" |
    Where-Object { $_.CommandLine -like ('*' + $dir + '*') } |
    ForEach-Object { Say ("    终止 PID={0}" -f $_.ProcessId); Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
  Start-Sleep -Seconds 10
  Start-Svc "$name(重试)" $dir 'GameServer(x64).exe' $feat -Visible:$ShowConsole | Out-Null
  $ok = Wait-Port $port $timeoutSec "$name(重试) 主端口"
  if ($ok -and $npcPort) { Wait-Port $npcPort 180 "$name(重试) NPC端口" | Out-Null }
  return $ok
}

function Show-ChannelLog($name, $dir) {
  $ld = Join-Path (Join-Path $server $dir) 'Log'
  if (-not (Test-Path $ld)) { Say "  $name 无 Log 目录"; return }
  $noti = Get-ChildItem (Join-Path $ld 'Common') -Filter ('Log' + (Get-Date -Format 'yyyyMMdd') + '.noti') -ErrorAction SilentlyContinue | Select-Object -First 1
  Say "  $name 日志目录: $ld"
  if ($noti) {
    Say "  最新通知日志: $($noti.FullName)（$([int]($noti.Length/1KB))KB）"
    Get-Content $noti.FullName -Tail 3 -ErrorAction SilentlyContinue | ForEach-Object { Say ('    ' + $_) }
  }
}

Say "==== G22 服务端启动（并行版·依赖链+耐心模式）$stamp ===="
Say "作业树: $server"

# 0) Redis
if (-not (Test-Port 8379)) {
  $redisDir = Join-Path $server 'Redis-x64-3.2.100'
  if (Test-Path (Join-Path $redisDir 'redis-server.exe')) {
    Start-Process -FilePath (Join-Path $redisDir 'redis-server.exe') -ArgumentList 'redis.conf' -WorkingDirectory $redisDir -WindowStyle Hidden
    Wait-Port 8379 10 'Redis' | Out-Null
  }
}

# 1) XMLDB
Start-Svc '数据服务器 XMLDB' 'DB_XMLServer' 'XMLDB.exe' '' | Out-Null
Wait-Port 13001 90 'XMLDB' | Out-Null

# 2) Messenger
Start-Svc '消息服务器 Messenger' 'MessengerServer' 'MabiMessengerServer.exe' '' | Out-Null
Wait-Port 8002 60 'Messenger' | Out-Null

# 3) Authenticator
Start-Svc '认证服务器 Authenticator' 'Authenticator' 'Authenticator_Console.exe' '' | Out-Null
Wait-Port 15001 90 'Authenticator' | Out-Null

# 4) 登录服（必须在协调服之前）
$loginP = Start-Svc '登录服务器 LoginServer' 'LoginServer64' 'LoginServer2.exe' ($feat + ' sublocale:ServerGroup09')
if (-not (Wait-Port 21000 150 'LoginServer')) {
  Say '  [重试] 登录服 150s 未监听（疑似启动卡死），强制重启一次'
  if ($loginP) { Stop-Process -Id $loginP.Id -Force -ErrorAction SilentlyContinue }
  Start-Sleep -Seconds 3
  Start-Svc '登录服务器 LoginServer(重试)' 'LoginServer64' 'LoginServer2.exe' ($feat + ' sublocale:ServerGroup09') | Out-Null
  Wait-Port 21000 300 'LoginServer(重试)' | Out-Null
}
Wait-Port 12021 150 'LoginServer(manager)' | Out-Null

# 5) 协调服
Start-Svc '协调服务器 Coordinator' 'Coordinator64' 'Coordinator.exe' $feat | Out-Null
$coordOk = Wait-Port 11110 300 'Coordinator'

# 5b) 商城（Redis 8379 + CashShop 7189）：发货引擎，协调服起来后再起
if ($coordOk) {
  $redisDir = Join-Path $server 'Redis-x64-3.2.100'
  if (Test-Port 8379) {
    Say '  [SKIP] Redis 8379 已在监听'
  } else {
    Start-Process -FilePath (Join-Path $redisDir 'redis-server.exe') -ArgumentList 'redis.conf' -WorkingDirectory $redisDir -WindowStyle Hidden | Out-Null
    Say '  Redis(8379) 启动中 ...'
  }
  if (Wait-Port 8379 20 'Redis') {
    $shopDir = Join-Path $server 'publish'
    if (Test-Port 7189) {
      Say '  [SKIP] CashShop 7189 已在监听'
    } else {
      Start-Process -FilePath (Join-Path $shopDir 'MabinogiCashShop.exe') -WorkingDirectory $shopDir -WindowStyle Hidden | Out-Null
      Say '  CashShop(7189) 启动中 ...'
    }
    Wait-Port 7189 30 'CashShop' | Out-Null
  } else {
    Say '  [警告] Redis 未就绪，商城跳过（玩家买东西会不到账）'
  }
} else {
  Say '  [跳过] 协调服未就绪，商城不起'
}

# 6) 拍卖服
if ($WithAuction) {
  Start-Svc '拍卖服务器 Auction' 'AuctionServer' 'Auction.exe' $feat | Out-Null
  Wait-Port 11700 90 'Auction' | Out-Null
} else {
  Say '  跳过拍卖服（默认不起，需时加 -WithAuction）'
}

# 7) 频道服 ch1
$chOk = $false
if ($coordOk) {
  $chOk = Start-Channel '频道服务器 CH01' 'GameServer64_ch1' 21020 11022 1200
} else {
  Say '  [阻断] 协调服 :11110 未就绪，跳过频道服'
}

# 8) 房屋服
$houseOk = $false
if ($coordOk -and -not $SkipHouse) {
  $houseOk = Start-Channel '房屋服务器 HOUSE' 'GameServer64_house' 11031 11033 1200
}

# 9) NPC 客户端
if (-not $SkipNpc) {
  if ($chOk) {
    Start-Svc 'NPC 客户端 CH01' 'NpcClient_ch1' 'ClientD.exe' ('code:1215 logip:127.0.0.1 logport:21000 ' + $feat + ' render:no') | Out-Null
  } else { Say '  频道服未就绪，跳过 NPC 客户端 CH01' }
  if ($houseOk -and -not $NoHouseNpc) {
    Start-Svc 'NPC 客户端 HOUSE' 'NpcClient_house' 'ClientD.exe' ('code:1215 logip:127.0.0.1 logport:21000 ' + $feat + ' render:no') | Out-Null
  } elseif ($houseOk) {
    Say '  按 -NoHouseNpc 跳过房屋 NPC 客端'
  } else { Say '  房屋服未就绪，跳过 NPC 客户端 HOUSE' }
}

Say '---- 端口检查 ----'
$ports = 13001, 8002, 15001, 21000, 12021, 11110, 21020, 11022, 11031, 11033, 8379, 11200, 18085
if ($WithAuction) { $ports = $ports + 11700 }
foreach ($p in $ports) {
  Say ("端口 {0}: {1}" -f $p, $(if (Test-Port $p) { '监听中' } else { '未监听' }))
}
Say '---- 频道日志 ----'
Show-ChannelLog 'CH01' 'GameServer64_ch1'
if (-not $SkipHouse) { Show-ChannelLog 'HOUSE' 'GameServer64_house' }
Say "---- 启动流程结束，汇总: $summary ----"
Say '关闭窗口会连带停止服务；需要停服请用 停止G22服务端.ps1 或手动结束进程。'
