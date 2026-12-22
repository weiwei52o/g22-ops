<#
  幽幽洛奇(G22) 数据库自动备份
  用法: powershell -ExecutionPolicy Bypass -File D:\g22\_tools\backup_db.ps1
        加 -Weekly 表示连剧情库一起备（计划任务里周日带这个参数）
  备份位置: D:\g22\_backups\db\<日期>\<库名>_<HHmmss>.bak
  保留: 日备 7 份日期目录，周备 4 份；更早的自动删除
  说明: 纯 BACKUP DATABASE，不锁服、不停服、不碰任何数据内容。
#>
param(
    [switch]$Weekly
)
# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference = 'Stop'

$SqlCmd  = 'sqlcmd'
$Server  = '127.0.0.1'
$User    = 'sa'
$Pwd     = (Get-G22Secret -Name SqlSaPassword)
$Root    = 'D:\g22\_backups\db'
$KeepDaily  = 5
$KeepWeekly = 4

# 每日必备份（人物/物品/商店/公会/拍卖/消息等）
$DailyDb = @(
    'mabinogi','mabi_guild','mabi_shop','g22_shop','g22_webshop','webshop',
    'shopAdvertise','g22_advertise','db_shop_sync','mabinogi_auction',
    'messengerDB','Memo','dungenRank','web','AdminDB'
)
# 体积大、变动少的剧情库，只在周日备
$WeeklyDb = @('mabi_novel','mabi_chronicle')

# 周日自动带上剧情库（也可以手动 -Weekly 强制）
if ($Weekly -or (Get-Date).DayOfWeek -eq 'Sunday') { $Weekly = $true }
$dbs = @($DailyDb)
if ($Weekly) { $dbs += $WeeklyDb }

$stamp   = Get-Date -Format 'yyyyMMdd'
$dayDir  = Join-Path $Root $stamp
$logFile = Join-Path $Root 'backup.log'
if (-not (Test-Path $dayDir)) { New-Item -ItemType Directory -Path $dayDir | Out-Null }

function Write-Log([string]$msg) {
    $line = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    Add-Content -LiteralPath $logFile -Value $line -Encoding UTF8
    Write-Host $line
}

Write-Log "===== 开始备份 $($dbs.Count) 个库  weekly=$Weekly ====="

# 磁盘余量检查（低于 10GB 就只备核心库并报警）
$free = (Get-PSDrive D).Free / 1GB
if ($free -lt 10) {
    Write-Log "警告: D 盘可用仅 $([math]::Round($free,1))GB，只备份核心库 mabinogi"
    $dbs = @('mabinogi')
}

$fail = 0
foreach ($db in $dbs) {
    $file = Join-Path $dayDir ("{0}_{1}.bak" -f $db, (Get-Date -Format 'HHmmss'))
    $sql = "BACKUP DATABASE [$db] TO DISK = N'$file' WITH INIT, CHECKSUM;"
    $sqlFile = Join-Path $env:TEMP ("g22_bak_{0}.sql" -f $db)
    $sql | Set-Content -LiteralPath $sqlFile -Encoding UTF8

    $out = & $SqlCmd -S $Server -U $User -P $Pwd -C -f 65001 -b -i $sqlFile 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0 -or $out -match 'Msg \d+|错误|Error') {
        Write-Log "失败: $db  -> $($out.Trim())"
        $fail++
    } else {
        $mb = if (Test-Path $file) { [math]::Round((Get-Item $file).Length / 1MB, 1) } else { 0 }
        Write-Log "成功: $db  ${mb}MB"

        # 主库备份完立刻做一次可还原性校验（只读校验，不落库）
        if ($db -eq 'mabinogi') {
            $vsql = Join-Path $env:TEMP 'g22_bak_verify.sql'
            "RESTORE VERIFYONLY FROM DISK = N'$file' WITH CHECKSUM;" | Set-Content -LiteralPath $vsql -Encoding UTF8
            $vout = & $SqlCmd -S $Server -U $User -P $Pwd -C -f 65001 -b -i $vsql 2>&1 | Out-String
            if ($LASTEXITCODE -ne 0) { Write-Log "主库备份校验失败: $($vout.Trim())"; $fail++ }
            else { Write-Log "主库备份校验通过(VERIFYONLY)" }
            Remove-Item $vsql -Force -ErrorAction SilentlyContinue
        }
    }
    Remove-Item $sqlFile -Force -ErrorAction SilentlyContinue
}

# 归档：前天的及更早的日期目录压成 7z，原目录删除（今天与保留最近 2 天不压）
$SevenZip = 'D:\Tools\7-Zip\7z.exe'
$rawKeepDays = 2
$archKeepDays = 45
if (Test-Path $SevenZip) {
    $today = Get-Date
    $dirs = Get-ChildItem $Root -Directory | Where-Object { $_.Name -match '^\d{8}$' } | Sort-Object Name -Descending
    foreach ($d in $dirs) {
        $dDate = [datetime]::ParseExact($d.Name, 'yyyyMMdd', $null)
        if (($today - $dDate).Days -le $rawKeepDays) { continue }
        $arc = Join-Path $Root ("{0}.7z" -f $d.Name)
        if (Test-Path $arc) { continue }
        $baks = Get-ChildItem $d.FullName -File -Filter *.bak
        if (-not $baks) { continue }
        Write-Log "归档 $($d.Name) -> $(Split-Path $arc -Leaf)（$($baks.Count) 个文件）"
        & $SevenZip a -t7z -mx5 -bso0 -bsp0 $arc ($baks | ForEach-Object { $_.FullName }) | Out-Null
        $t = (& $SevenZip t $arc 2>&1 | Out-String)
        if ($LASTEXITCODE -eq 0 -and $t -match 'Everything is Ok') {
            $mb = [math]::Round((Get-Item $arc).Length / 1MB, 1)
            Remove-Item $d.FullName -Recurse -Force -ErrorAction SilentlyContinue
            Write-Log "归档完成 $($d.Name)  ${mb}MB（原目录已删）"
        } else {
            Write-Log "归档校验失败，保留原目录: $($d.Name)"
            Remove-Item $arc -Force -ErrorAction SilentlyContinue
        }
    }
    # .7z 归档过期清理
    Get-ChildItem $Root -File -Filter '*.7z' | Where-Object { ($today - $_.LastWriteTime).Days -gt $archKeepDays } | ForEach-Object {
        Write-Log "清理过期归档: $($_.Name)"
        Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue
    }
} else {
    Write-Log "警告: 未找到 7z，跳过归档；按日期目录保留 $KeepDaily 份"
}

# 清理过期（只针对未归档的日期目录）
$dirs = Get-ChildItem $Root -Directory | Where-Object { $_.Name -match '^\d{8}$' } | Sort-Object Name -Descending
if ($dirs.Count -gt $KeepDaily) {
    $dirs | Select-Object -Skip $KeepDaily | ForEach-Object {
        Write-Log "清理过期备份: $($_.Name)"
        Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
    }
}

$totalMB = [math]::Round(((Get-ChildItem $Root -Recurse -File -Filter *.bak | Measure-Object Length -Sum).Sum) / 1MB, 1)
Write-Log "===== 结束  失败 $fail 个   备份总占用 ${totalMB}MB   D盘可用 $([math]::Round((Get-PSDrive D).Free/1GB,1))GB ====="
if ($fail -gt 0) { exit 1 }

