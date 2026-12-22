<#
  G22 开服自检（只读）—— 不启停任何服务、不改任何文件
  用法: powershell -ExecutionPolicy Bypass -File "D:\g22\_tools\开服自检.ps1"
        -SkipDb   跳过数据库连通性检查
  退出码 = FAIL 项数量
#>
param([switch]$SkipDb)

$ErrorActionPreference = 'SilentlyContinue'
$rows = New-Object System.Collections.ArrayList
$nOk = 0; $nFail = 0; $nWarn = 0

function Add-R([string]$cat,[string]$item,[string]$state,[string]$detail) {
  [void]$rows.Add([pscustomobject]@{ 类别=$cat; 项目=$item; 结果=$state; 详情=$detail })
  switch ($state) { 'OK' { $script:nOk++ } 'FAIL' { $script:nFail++ } default { $script:nWarn++ } }
}

$srv = 'D:\g22\_newshop\server'

# ---------- 0. 服务端是否在跑 ----------
$g22proc = @(Get-Process -Name 'GameServer64_ch1','GameServer64_house','LoginServer2','XMLDB','Coordinator','Auction','CashShopApp','Redis*' -ErrorAction SilentlyContinue)
$serverUp = $g22proc.Count -gt 0

# ---------- 1. 端口 ----------
$ports = @(
  @{P=13001;N='XMLDB'}, @{P=15001;N='Auth'}, @{P=8002;N='Messenger'}, @{P=11700;N='Auction'},
  @{P=11110;N='Coordinator'}, @{P=8379;N='Redis'}, @{P=7189;N='CashShop'}, @{P=21000;N='登录服'},
  @{P=21020;N='CH1游戏服'}, @{P=11022;N='CH1辅助'}, @{P=11031;N='House游戏服'}, @{P=11033;N='House辅助'},
  @{P=18085;N='更新站IIS'}
)
# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

foreach ($x in $ports) {
  $c = @(Get-NetTCPConnection -LocalPort $x.P -State Listen)
  if ($c.Count -gt 0) { Add-R '端口' "$($x.P) $($x.N)" 'OK' "pid=$($c[0].OwningProcess)" }
  else { Add-R '端口' "$($x.P) $($x.N)" 'FAIL' '未监听' }
}

# ---------- 2. 关键数据文件指纹 ----------
$expect = [ordered]@{
  "$srv\GameServer64_ch1\data\db\itemdb.xml"          = @('ch1/itemdb','94B0E7FCA750C887')
  "$srv\GameServer64_house\data\db\itemdb.xml"        = @('house/itemdb','94B0E7FCA750C887')
  "$srv\GameServer64_ch1\data\db\RandomItemSet.xml"   = @('ch1/RandomItemSet','E697C748570E16E2')
  "$srv\GameServer64_house\data\db\RandomItemSet.xml" = @('house/RandomItemSet','E697C748570E16E2')
}
foreach ($f in $expect.Keys) {
  $tag = $expect[$f][0]; $want = $expect[$f][1]
  if (-not (Test-Path -LiteralPath $f)) { Add-R '文件' $tag 'FAIL' '文件缺失'; continue }
  $h = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.Substring(0,16)
  if ($h -eq $want) { Add-R '文件' $tag 'OK' $h }
  else { Add-R '文件' $tag 'FAIL' "指纹 $h ≠ $want" }
}

$cm = "$srv\GameServer64_ch1\data\script\Puzzle\comDamage.mint"
if (Test-Path -LiteralPath $cm) {
  $sz = (Get-Item -LiteralPath $cm).Length
  if ($sz -eq 65264) { Add-R '文件' 'Puzzle/comDamage' 'OK' "$sz B" }
  else { Add-R '文件' 'Puzzle/comDamage' 'WARN' "大小 $sz B（预期 65264）" }
} else { Add-R '文件' 'Puzzle/comDamage' 'FAIL' '缺失' }

# ---------- 3. 日志新鲜度 ----------
$logDirs = @(
  @{N='CH1';   D="$srv\GameServer64_ch1\Log\Common"; P=21020},
  @{N='House'; D="$srv\GameServer64_house\Log\Common"; P=11031},
  @{N='Login'; D="$srv\LoginServer64\Log\Default";   P=21000}
)
foreach ($x in $logDirs) {
  if (-not (Test-Path -LiteralPath $x.D)) { Add-R '日志' "$($x.N) 目录" 'WARN' '目录不存在'; continue }
  $latest = Get-ChildItem -LiteralPath $x.D -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if (-not $latest) { Add-R '日志' "$($x.N) 日志" 'WARN' '无日志文件'; continue }
  $ageMin = [math]::Round(((Get-Date) - $latest.LastWriteTime).TotalMinutes, 1)
  $alive = (@(Get-NetTCPConnection -LocalPort $x.P -State Listen)).Count -gt 0
  if ($alive -and $ageMin -le 15) { Add-R '日志' "$($x.N) 最新日志" 'OK' "$($latest.Name) ${ageMin} 分钟前" }
  elseif ($alive) { Add-R '日志' "$($x.N) 最新日志" 'WARN' "端口在听但 ${ageMin} 分钟没写日志" }
  else { Add-R '日志' "$($x.N) 最新日志" 'WARN' "${ageMin} 分钟前（该服务未启动）" }
}

# ---------- 4. 近 6 小时错误日志 ----------
$win = (Get-Date).AddHours(-6)
$errDirs = @("$srv\GameServer64_ch1\Log\Error", "$srv\GameServer64_house\Log\Error", "$srv\LoginServer64\Log\Error", "$srv\LoginServer64")
$seen = @{}
foreach ($d in $errDirs) {
  if (-not (Test-Path -LiteralPath $d)) { continue }
  foreach ($f in (Get-ChildItem -LiteralPath $d -File | Where-Object { $_.LastWriteTime -gt $win })) {
    if ($seen.ContainsKey($f.Name)) { continue }
    $hit = Select-String -LiteralPath $f.FullName -Pattern "ASSERT|can't connect to data base|UnhandledException|crash_handler" | Select-Object -First 1
    if ($hit) {
      $seen[$f.Name] = 1
      $line = $hit.Line.Trim(); if ($line.Length -gt 80) { $line = $line.Substring(0,80) }
      Add-R '错误' $f.Name 'WARN' $line
    }
  }
}
if ($seen.Count -eq 0) { Add-R '错误' '近 6 小时' 'OK' '无 ASSERT/崩溃记录' }

# ---------- 5. 备份与磁盘 ----------
$bk = 'D:\g22\_backups\db'
if (Test-Path -LiteralPath $bk) {
  $last = Get-ChildItem -LiteralPath $bk -Directory | Where-Object { $_.Name -match '^\d{8}$' } | Sort-Object Name -Descending | Select-Object -First 1
  if ($last) {
    $d0 = [datetime]::ParseExact($last.Name,'yyyyMMdd',$null)
    $gap = ((Get-Date).Date - $d0.Date).Days
    if ($gap -le 1) { Add-R '备份' '数据库备份' 'OK' "$($last.Name)（$gap 天前）" }
    else { Add-R '备份' '数据库备份' 'FAIL' "$($last.Name)（$gap 天前，超期）" }
  } else { Add-R '备份' '数据库备份' 'WARN' '没有日期目录' }
  $arc = Get-ChildItem -LiteralPath $bk -File -Filter '*.7z' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if ($arc) { Add-R '备份' '最近归档' 'OK' "$($arc.Name) $([math]::Round($arc.Length/1MB,1))MB" }
} else { Add-R '备份' '备份目录' 'FAIL' "$bk 不存在" }

$dFree = [math]::Round((Get-PSDrive D).Free/1GB,1)
if ($dFree -ge 20) { Add-R '磁盘' 'D 盘剩余' 'OK' "$dFree GB" } else { Add-R '磁盘' 'D 盘剩余' 'WARN' "$dFree GB" }

# ---------- 6. 数据库连通 ----------
if (-not $SkipDb) {
  $sqlcmd = (Get-Command sqlcmd -ErrorAction SilentlyContinue).Source
  if (-not $sqlcmd) {
    foreach ($q in @('C:\Program Files\Microsoft SQL Server\Client SDK\ODBC\170\Tools\Binn\sqlcmd.exe','C:\Program Files\Microsoft SQL Server\Client SDK\ODBC\180\Tools\Binn\sqlcmd.exe')) {
      if (Test-Path $q) { $sqlcmd = $q; break }
    }
  }
  if ($sqlcmd) {
    $r = & $sqlcmd -S 127.0.0.1 -U sa -P $g22SqlPwd -C -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM mabinogi.dbo.CharItemSmall" 2>&1
    if ($LASTEXITCODE -eq 0) { Add-R '数据库' 'MSSQL mabinogi' 'OK' "CharItemSmall=$((@($r) -join '').Trim())" }
    else { Add-R '数据库' 'MSSQL mabinogi' 'FAIL' 'sqlcmd 连接失败' }
  } else { Add-R '数据库' 'MSSQL mabinogi' 'WARN' '找不到 sqlcmd，跳过' }
}

# ---------- 输出 ----------
Write-Host ''
Write-Host '================ G22 开服自检 ================' -ForegroundColor Cyan
if (-not $serverUp) { Write-Host '注意: 没检测到 G22 服务端进程，端口/日志项按"未启动"看待' -ForegroundColor Yellow }
$rows | Format-Table -AutoSize -Wrap
Write-Host ("通过 {0}   失败 {1}   警告 {2}     {3}" -f $nOk,$nFail,$nWarn,(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
if ($nFail -eq 0) { Write-Host '结论: 可以开服' -ForegroundColor Green }
elseif (-not $serverUp) { Write-Host '结论: 服务端未启动，静态项（文件/备份/数据库）见上' -ForegroundColor Yellow }
else { Write-Host '结论: 有 FAIL 项，先处理再收人' -ForegroundColor Red }
Write-Host ''
exit $nFail