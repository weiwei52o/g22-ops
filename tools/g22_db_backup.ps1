# G22 数据库每日备份（Express 版：不支持备份压缩，但实测单份仅约 200MB）
# 备份全部现役业务库（17 个，见下 $dbs），逐份 VERIFYONLY 校验，保留 14 天
# 不重启、不停服，纯 ONLINE 备份，实测全量约 3 秒

param(
    [string]$BackupDir = 'D:\g22\_backup\daily',
    [int]$KeepDays = 14
)
# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'


$ErrorActionPreference = 'Stop'
$connStr = "Server=127.0.0.1,1433;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True"
# 现役业务库全量（2026-12-10 CHG-20261210-002）：不含 *_ref / *_orig / *_chk / 中转库；ref 与 orig 底稿由人工保留为回滚点
$dbs = @(
    'mabinogi', 'mabi_shop', 'webshop', 'db_shop_sync',
    'AdminDB', 'dungenRank', 'g22_advertise', 'g22_shop', 'g22_webshop',
    'mabi_chronicle', 'mabi_guild', 'mabi_novel', 'mabinogi_auction',
    'Memo', 'messengerDB', 'shopAdvertise', 'web'
)
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$logFile = Join-Path (Split-Path $BackupDir -Parent) 'backup.log'

function Write-Log([string]$msg) {
    $line = '[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    Write-Output $line
    Add-Content -LiteralPath $logFile -Value $line -Encoding utf8
}

if (-not (Test-Path -LiteralPath $BackupDir)) {
    New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
}

Write-Log "===== 开始备份 ====="
$fail = 0
$cn = New-Object System.Data.SqlClient.SqlConnection($connStr)
try {
    $cn.Open()
    foreach ($db in $dbs) {
        $file = Join-Path $BackupDir ("{0}_{1}.bak" -f $db, $stamp)
        $sw = [Diagnostics.Stopwatch]::StartNew()
        try {
            $c = $cn.CreateCommand()
            $c.CommandTimeout = 900
            $c.CommandText = "BACKUP DATABASE [$db] TO DISK = N'$file' WITH INIT, CHECKSUM"
            $c.ExecuteNonQuery() | Out-Null

            $v = $cn.CreateCommand()
            $v.CommandTimeout = 900
            $v.CommandText = "RESTORE VERIFYONLY FROM DISK = N'$file' WITH CHECKSUM"
            $v.ExecuteNonQuery() | Out-Null

            $sw.Stop()
            $mb = [math]::Round((Get-Item -LiteralPath $file).Length / 1MB, 1)
            Write-Log ("  OK   {0,-14} {1,8} MB  {2}s  校验通过" -f $db, $mb, [math]::Round($sw.Elapsed.TotalSeconds, 1))
        }
        catch {
            $sw.Stop()
            $fail++
            Write-Log ("  FAIL {0,-14} {1}" -f $db, $_.Exception.Message)
            if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
        }
    }
}
finally {
    $cn.Close()
}

# ---------------------------------------------------------------
# 空间回收的关键：本机任何删除（含 .NET File.Delete）都会被重定向到回收站，
# 删完空间一点不释放。所以先 SetLength(0) 把数据块真释放，再删壳子；
# 回收站里留下的只是 0 字节空壳，不占空间。
# 日志文件干脆不删，只截断（服务端可能还开着句柄，删会失败且报 Access denied）。
# ---------------------------------------------------------------
function Truncate-File([string]$p) {
    try {
        $fs = [System.IO.File]::Open($p, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Write, [System.IO.FileShare]::ReadWrite)
        $fs.SetLength(0); $fs.Close(); return $true
    } catch { return $false }
}

# 清理过期备份：先截断再删，保证不占空间
$cut = (Get-Date).AddDays(-$KeepDays)
$old = Get-ChildItem -LiteralPath $BackupDir -Filter '*.bak' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt $cut }
if ($old) {
    $freed = 0
    foreach ($f in $old) {
        $sz = $f.Length
        if (Truncate-File $f.FullName) { $freed += $sz; try { [System.IO.File]::Delete($f.FullName) } catch {} }
    }
    Write-Log ("  清理过期备份 {0} 个（早于 {1}），实释放 {2} MB" -f $old.Count, $cut.ToString('yyyy-MM-dd'), [math]::Round($freed / 1MB, 1))
}

# 清理服务端日志：NPC 客户端的 .error 会按分钟级刷屏（unknown condition 之类），一天能刷到几百 MB
function Clear-OldLogs([string]$path, [int]$days, [int]$minMB) {
    if (-not (Test-Path -LiteralPath $path)) { return }
    $limit = (Get-Date).AddDays(-$days)
    $n = 0; $mb = 0
    foreach ($f in (Get-ChildItem -LiteralPath $path -Recurse -File -ErrorAction SilentlyContinue)) {
        $age = $f.LastWriteTime -lt $limit
        $big = ($minMB -gt 0) -and ($f.Length -gt $minMB * 1MB)
        if ($age -or $big) {
            if (Truncate-File $f.FullName) { $mb += [math]::Round($f.Length / 1MB, 1); $n++ }
        }
    }
    if ($n -gt 0) { Write-Log ("  截断日志 {0}：{1} 个文件，{2} MB" -f $path, $n, $mb) }
}
$srv = 'D:\g22\_newshop\server'
Clear-OldLogs (Join-Path $srv 'NpcClient_ch1\Log') 2 200
Clear-OldLogs (Join-Path $srv 'NpcClient_house\Log') 2 200
Clear-OldLogs (Join-Path $srv 'GameServer64_ch1\Log') 7 0
Clear-OldLogs (Join-Path $srv 'GameServer64_house\Log') 7 0
Clear-OldLogs (Join-Path $srv 'LoginServer64\Log') 7 0

if ($fail -eq 0) { Write-Log "===== 备份完成，全部通过 ====="; exit 0 }
else { Write-Log ("===== 备份结束，{0} 个库失败 =====" -f $fail); exit 1 }
