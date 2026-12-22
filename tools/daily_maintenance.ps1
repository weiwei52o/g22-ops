<#
  幽幽洛奇 (G22) 每日维护：日志轮转 + 服务端体检
  用法: powershell -ExecutionPolicy Bypass -File D:\g22\_tools\daily_maintenance.ps1
  只读脚本：只删除过期日志文件、只读取日志生成报告；不启动、不停止服务端。
  日志保留: 服务端 Log 保留 14 天；D:\g22\_logs 保留 14 天；体检报告保留 60 天。
#>
param(
    [int]$KeepDays = 14,
    [int]$KeepHealthDays = 60
)

$ErrorActionPreference = 'Continue'
$Root       = 'D:\g22\_newshop\server'
$ExtraLogs  = 'D:\g22\_logs'
$HealthDir  = 'D:\g22\_tools\health'
$SelfLog    = 'D:\g22\_tools\health\maintenance.log'
if (-not (Test-Path $HealthDir)) { New-Item -ItemType Directory -Path $HealthDir | Out-Null }

function Write-Log([string]$msg) {
    $line = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    Add-Content -LiteralPath $SelfLog -Value $line -Encoding UTF8
    Write-Host $line
}

$cut = (Get-Date).AddDays(-$KeepDays)
$deleted = 0
$freedMB = 0

# 1) 服务端各 Log 目录
$logDirs = @()
if (Test-Path $Root) {
    $logDirs += Get-ChildItem $Root -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        Get-ChildItem $_.FullName -Recurse -Directory -Filter 'Log' -ErrorAction SilentlyContinue
    }
}
if (Test-Path $ExtraLogs) { $logDirs += Get-Item $ExtraLogs }

foreach ($d in $logDirs) {
    Get-ChildItem $d.FullName -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -lt $cut -and $_.Extension -match '^\.(txt|cri|error|log|xml|html?|dmp)$' } |
        ForEach-Object {
            $freedMB += $_.Length / 1MB
            $deleted++
            Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue
        }
}

# 2) 清理空的日期子目录
foreach ($d in $logDirs) {
    Get-ChildItem $d.FullName -Recurse -Directory -ErrorAction SilentlyContinue |
        Sort-Object { $_.FullName.Length } -Descending |
        Where-Object { (Get-ChildItem $_.FullName -Recurse -File -ErrorAction SilentlyContinue | Measure-Object).Count -eq 0 -and $_.LastWriteTime -lt $cut } |
        ForEach-Object { Remove-Item $_.FullName -Force -Recurse -ErrorAction SilentlyContinue }
}

Write-Log ("日志轮转: 删除 {0} 个过期文件，释放 {1:N1} MB（保留 {2} 天）" -f $deleted, $freedMB, $KeepDays)

# 3) 体检报告清理
Get-ChildItem $HealthDir -File -Filter 'health_*.txt' -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$KeepHealthDays) } |
    Remove-Item -Force -ErrorAction SilentlyContinue

# 4) 跑一次体检
$hs = Join-Path 'D:\g22\_tools' 'server_health.ps1'
if (Test-Path $hs) {
    try {
        $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $hs 2>&1 | Out-String
        $report = Join-Path $HealthDir ("health_{0}.txt" -f (Get-Date -Format 'yyyyMMdd'))
        if (Test-Path $report) {
            $raw = Get-Content -LiteralPath $report -Raw -Encoding UTF8
            $hit = ([regex]::Matches($raw, '(?m)^\s*\[问题\]')).Count
            Write-Log ("体检完成: {0}  报告内【问题】标记 {1} 条" -f $report, $hit)
        } else {
            Write-Log "体检完成但未找到报告文件，输出: $($out.Trim())"
        }
    } catch {
        Write-Log "体检执行失败: $($_.Exception.Message)"
    }
} else {
    Write-Log "未找到 server_health.ps1，跳过体检"
}

Write-Log ("D 盘可用 {0:N1} GB" -f ((Get-PSDrive D).Free / 1GB))