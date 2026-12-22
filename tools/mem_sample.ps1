# =====================================================================
#  G22 内存/资源采样（只记录，不重启、不守护任何进程）
#  每 30 分钟由计划任务调用一次，写一行 CSV
#  输出: D:\g22\_tools\health\mem_sample.csv
#  说明: 观察 GameServer / ClientD(NpcClient) 是否持续增长（曾出现过内存溢出）；
#        超过阈值只写 mem_alert.log 提示，绝不自动重启服务端。
# =====================================================================
# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference = 'Continue'

$LogDir = 'D:\g22\_tools\health'
$Csv    = Join-Path $LogDir 'mem_sample.csv'
if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }

$pat = 'GameServer|LoginServer|Coordinator|XMLDB|Auction|ClientD|redis|CashShop|Messenger|Authenticator'
$procs = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match $pat }

function SumMem($namePattern) {
    $p = $procs | Where-Object { $_.ProcessName -match $namePattern }
    if (-not $p) { return 0 }
    return [math]::Round((($p | Measure-Object WorkingSet64 -Sum).Sum) / 1MB, 0)
}

$awr   = SumMem 'Auction'
$login = SumMem 'LoginServer'
$coord = SumMem 'Coordinator'
$xml   = SumMem 'XMLDB'
$redis = SumMem 'redis'
$npc   = SumMem 'ClientD'

# ch1 与 house 分开统计：GameServer 按内存降序取前两大
$gs = $procs | Where-Object { $_.ProcessName -match 'GameServer' } | Sort-Object WorkingSet64 -Descending
$gsCh1   = if ($gs.Count -ge 1) { [math]::Round($gs[0].WorkingSet64 / 1MB, 0) } else { 0 }
$gsHouse = if ($gs.Count -ge 2) { [math]::Round($gs[1].WorkingSet64 / 1MB, 0) } else { 0 }

# SQL 缓冲区缓存命中率（低于 99% 说明内存吃紧、开始读盘）
$hit = ''
try {
    $q = @"
SET NOCOUNT ON;
SELECT CAST(CAST(a.cntr_value*100.0/NULLIF(b.cntr_value,0) AS decimal(6,2)) AS varchar)
FROM sys.dm_os_performance_counters a
JOIN sys.dm_os_performance_counters b
  ON b.object_name=a.object_name AND b.counter_name='Buffer cache hit ratio base'
WHERE a.counter_name='Buffer cache hit ratio' AND a.object_name LIKE '%Buffer Manager%';
"@
    $qf = Join-Path $env:TEMP 'g22_hit.sql'
    $q | Set-Content -LiteralPath $qf -Encoding UTF8
    $hit = ((& sqlcmd -S 127.0.0.1 -U sa -P $g22SqlPwd -C -f 65001 -h -1 -W -i $qf 2>&1) | Where-Object { $_ -match '^\d' } | Select-Object -First 1)
    Remove-Item $qf -Force -ErrorAction SilentlyContinue
} catch { $hit = '' }

$row = [pscustomobject]@{
    时间                = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
    GameServer_ch1_MB   = $gsCh1
    GameServer_house_MB = $gsHouse
    NpcClient_MB        = $npc
    Auction_MB          = $awr
    LoginServer_MB      = $login
    Coordinator_MB      = $coord
    XMLDB_MB            = $xml
    Redis_MB            = $redis
    服务端进程数        = $procs.Count
    SQL缓存命中率       = $hit
}

if (Test-Path $Csv) {
    $row | Export-Csv -LiteralPath $Csv -NoTypeInformation -Encoding UTF8 -Append
} else {
    $row | Export-Csv -LiteralPath $Csv -NoTypeInformation -Encoding UTF8
}

# 阈值告警：单个 GameServer 超 6GB 只记日志（服务端由你手动重启，本脚本不动进程）
foreach ($g in $gs) {
    $mb = [math]::Round($g.WorkingSet64 / 1MB, 0)
    if ($mb -gt 6144) {
        $msg = "[{0}] 告警: GameServer PID {1} 内存 {2}MB 超过 6GB，需人工确认" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $g.Id, $mb
        Add-Content -LiteralPath (Join-Path $LogDir 'mem_alert.log') -Value $msg -Encoding UTF8
    }
}