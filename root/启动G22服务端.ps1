<#
G22 服务端一键启动（手动执行，无守护/无看门狗）
作业树：D:\g22\_newshop\server（新商城原包，2026-11-26 实测可跑通）
启动顺序（实测有效）：XMLDB(13001) -> Messenger(8002) -> Authenticator(15001)
                       -> LoginServer(21000/12021) -> Coordinator(11110)
                       -> Auction(11700) -> GameServer ch1(21020/11022)
                       -> (可选) House -> NpcClient ch1
端口：13001 数据 / 8002 消息 / 15001 认证 / 21000 登录对外 / 12021 登录管理
      11110 协调 / 11700 拍卖 / 21020 频道主 / 11022 频道NPC / 8379 Redis
注意：
1) LoginServer 的 DATABASE_PORT=13001 指向 XMLDB，不是直连 SQL；XMLDB 没起就起登录服，
   会在 LoginSystem.cpp:762 断言 "can't connect to data base" 后退出。
2) GameServer 的 LAPacker/ItemDB/Script 缓存阶段需要 5~12 分钟，CPU 占满 1 核属正常，
   端口 21020 出现后还会继续加载数据，不要当成卡死。
3) 服务端启动后不装看门狗，掉线手动重跑本脚本。
#>
$ErrorActionPreference = 'Continue'
$server = 'D:\g22\_newshop\server'
$feat   = 'setting:"file://data/features.xml=Regular, China"'
$stamp  = Get-Date -Format 'yyyyMMdd_HHmmss'
$logDir = 'D:\g22\_logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$summary = Join-Path $logDir "g22_start_$stamp.log"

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

function Start-Svc($name, $dir, $exe, $exeArgs) {
  $full = Join-Path $server $dir
  $path = Join-Path $full $exe
  if (-not (Test-Path -LiteralPath $path)) { Say "跳过 $name：缺 $exe"; return $null }
  $out = Join-Path $logDir ("{0}_{1}.log" -f ($exe -replace '\.exe$','' -replace '[()]',''), $stamp)
  # 实测：XMLDB.exe 与 Authenticator_Console.exe 不能重定向 stdout/stderr，重定向会启动后立刻退出。
  # 这两个组件必须无重定向启动；其余组件保留原日志方式。
  $noRedirect = @('XMLDB.exe','Authenticator_Console.exe') -contains $exe
  if ($noRedirect) {
    Say "启动 $name（控制台进程，不重定向输出）"
    $sp = @{ FilePath = $path; WorkingDirectory = $full; WindowStyle = 'Hidden'; PassThru = $true }
  } else {
    Say "启动 $name（输出 -> $out）"
    $sp = @{ FilePath = $path; WorkingDirectory = $full; WindowStyle = 'Hidden'; PassThru = $true
             RedirectStandardOutput = $out; RedirectStandardError = ($out -replace '\.log$','.err.log') }
  }
  if ($exeArgs) { $sp.ArgumentList = $exeArgs }
  $p = Start-Process @sp
  return $p
}

Say "==== G22 服务端启动 $stamp ===="
Say "作业树: $server"
Say "（启动脚本只负责拉起进程；DNS/hosts 与客户端 IP 不在此脚本内）"

# 0) Redis 8379（商城/运营工具用，缺省不阻断主链路）
if (Test-Port 8379) { Say 'Redis 已在监听 8379，跳过' } else {
  $redisDir = Join-Path $server 'Redis-x64-3.2.100'
  if (Test-Path (Join-Path $redisDir 'redis-server.exe')) {
    Start-Process -FilePath (Join-Path $redisDir 'redis-server.exe') -ArgumentList 'redis.conf' -WorkingDirectory $redisDir -WindowStyle Hidden
    Wait-Port 8379 10 'Redis' | Out-Null
  } else { Say 'Redis 目录缺失，跳过' }
}

# 1) 数据服务器（必须最先，登录/频道都靠它）
Start-Svc '数据服务器 XMLDB' 'DB_XMLServer' 'XMLDB.exe' '' | Out-Null
Wait-Port 13001 90 'XMLDB' | Out-Null

# 2) 消息服务器
Start-Svc '消息服务器 Messenger' 'MessengerServer' 'MabiMessengerServer.exe' '' | Out-Null
Wait-Port 8002 60 'Messenger' | Out-Null

# 3) 认证服务器
Start-Svc '认证服务器 Authenticator' 'Authenticator' 'Authenticator_Console.exe' '' | Out-Null
Wait-Port 15001 90 'Authenticator' | Out-Null

# 4) 登录服务器（在 XMLDB 之后，必须）
#    实测：登录服要加载 ItemDB/Race/宠物/职业等，2026-11-26 曾用 63s 才开 21000，旧值 60s 会误判为失败
#    实测（2026-11-26 17:16）：偶发首次启动卡成单线程 Wait/Executive（CPU=0、WS≈8MB、不监听），
#    杀掉重开 6s 即正常，因此加"首次 150s 未监听就重启一次"的兜底。
$loginP = Start-Svc '登录服务器 LoginServer' 'LoginServer64' 'LoginServer2.exe' ($feat + ' sublocale:ServerGroup09')
if (-not (Wait-Port 21000 150 'LoginServer')) {
  Say '  [重试] 登录服 150s 未监听（疑似启动卡死），强制重启一次'
  if ($loginP) { Stop-Process -Id $loginP.Id -Force -ErrorAction SilentlyContinue }
  Start-Sleep -Seconds 3
  Start-Svc '登录服务器 LoginServer(重试)' 'LoginServer64' 'LoginServer2.exe' ($feat + ' sublocale:ServerGroup09') | Out-Null
  Wait-Port 21000 300 'LoginServer(重试)' | Out-Null
}
Wait-Port 12021 150 'LoginServer(manager)' | Out-Null

# 5) 协调服务器（登录服起来之后再起）
#    实测：协调服未就绪就拉频道服，GameServer 会打印 Connection Refused : Coordinator 后直接退出
Start-Svc '协调服务器 Coordinator' 'Coordinator64' 'Coordinator.exe' $feat | Out-Null
$coordOk = Wait-Port 11110 300 'Coordinator'

# 6) 拍卖服务器
Start-Svc '拍卖服务器 Auction' 'AuctionServer' 'Auction.exe' $feat | Out-Null
Wait-Port 11700 90 'Auction' | Out-Null

# 7) 频道服务器 ch1（LAPacker + ItemDB + 脚本缓存，5~15 分钟）
$chOk = $false
if ($coordOk) {
  Start-Svc '频道服务器 CH01' 'GameServer64_ch1' 'GameServer(x64).exe' $feat | Out-Null
  Say '  等待频道服开 21020（最长 20 分钟，期间 CPU 占满 1 核属正常）'
  $chOk = Wait-Port 21020 1200 'GameServer CH01'
  if ($chOk) { Wait-Port 11022 120 'GameServer CH01(NPC)' | Out-Null }
} else {
  Say '  [阻断] 协调服 :11110 未就绪，跳过频道服（否则频道服会 Connection Refused 后直接退出）'
}

# 8) NPC 客户端 ch1（登录服 21000）
if ($chOk) {
  Start-Svc 'NPC 客户端 CH01' 'NpcClient_ch1' 'ClientD.exe' ('code:1215 logip:127.0.0.1 logport:21000 ' + $feat + ' render:no') | Out-Null
} else {
  Say '  频道服未就绪，跳过 NPC 客户端启动'
}

Say '---- 端口检查 ----'
foreach ($p in 13001, 8002, 15001, 21000, 12021, 11110, 11700, 21020, 11022, 8379) {
  Say ("端口 {0}: {1}" -f $p, $(if (Test-Port $p) { '监听中' } else { '未监听' }))
}
Say "---- 启动流程结束，汇总: $summary ----"
Say '各进程输出在 D:\g22\_logs\ 下对应 <进程>_<时间戳>.log'
Say '房屋服 GameServer64_house 属可选项（11031/11033），需要时手动起。'
Say '本窗口保持打开以维持服务进程；关闭窗口会连带停止服务。按 Ctrl+C 结束。'
# 父进程常驻：部分环境下启动器退出会导致子进程被回收，保持窗口可避免。
try { while ($true) { Start-Sleep -Seconds 30 } } catch { Say '守护循环结束' }
