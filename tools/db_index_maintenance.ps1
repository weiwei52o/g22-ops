# =====================================================================
#  G22 数据库索引维护（碎片整理 + 统计信息更新）
#  用法：powershell -ExecutionPolicy Bypass -File db_index_maintenance.ps1
#  规则：碎片 >30% 重建（FILLFACTOR 90），15%~30% 重排，<15% 不动
#  范围：所有在线、可写用户库（跳过系统库 master/model/msdb/tempdb）
#  兼容：SQL Server Express（不支持 ONLINE 重建，重建期间表级短暂锁定）
# =====================================================================
param(
    [string]$Server   = '127.0.0.1',
    [string]$User     = 'sa',
    [string]$Password = '',
    [string]$LogDir   = 'D:\g22\_tools\health'
)
# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'
if ([string]::IsNullOrEmpty($Password)) { $Password = $g22SqlPwd }


$ErrorActionPreference = 'Stop'
if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }
$logFile = Join-Path $LogDir 'db_index_maintenance.log'

function Write-Log([string]$msg) {
    $line = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    Add-Content -LiteralPath $logFile -Value $line -Encoding UTF8
    Write-Host $line
}

$sqlFile = Join-Path $env:TEMP 'g22_idx_maint.sql'
$sql = @'
SET NOCOUNT ON;
DECLARE @db sysname;
DECLARE dcur CURSOR FOR
  SELECT name FROM sys.databases WHERE database_id>4 AND state_desc='ONLINE' AND is_read_only=0;
OPEN dcur; FETCH NEXT FROM dcur INTO @db;
WHILE @@FETCH_STATUS=0
BEGIN
  DECLARE @sql nvarchar(max) = N'USE ' + QUOTENAME(@db) + N';
  DECLARE @t sysname, @i sysname, @f float, @s nvarchar(400), @n int=0;
  DECLARE icur CURSOR FOR
    SELECT OBJECT_NAME(i.object_id), i.name, ps.avg_fragmentation_in_percent
    FROM sys.indexes i
    CROSS APPLY sys.dm_db_index_physical_stats(DB_ID(), i.object_id, i.index_id, NULL, ''LIMITED'') ps
    WHERE i.index_id > 0 AND i.type IN (1,2) AND ps.page_count > 200 AND ps.avg_fragmentation_in_percent > 15;
  OPEN icur; FETCH NEXT FROM icur INTO @t,@i,@f;
  WHILE @@FETCH_STATUS=0
  BEGIN
    BEGIN TRY
      IF @f > 30 SET @s = N''ALTER INDEX '' + QUOTENAME(@i) + N'' ON '' + QUOTENAME(@t) + N'' REBUILD WITH (FILLFACTOR=90)'';
      ELSE SET @s = N''ALTER INDEX '' + QUOTENAME(@i) + N'' ON '' + QUOTENAME(@t) + N'' REORGANIZE'';
      EXEC sp_executesql @s; SET @n = @n+1;
    END TRY BEGIN CATCH PRINT ''  skip '' + @i + '': '' + ERROR_MESSAGE(); END CATCH
    FETCH NEXT FROM icur INTO @t,@i,@f;
  END
  CLOSE icur; DEALLOCATE icur;
  EXEC sys.sp_updatestats;
  PRINT ''['' + DB_NAME() + ''] indexes processed: '' + CAST(@n AS varchar);';
  BEGIN TRY EXEC sp_executesql @sql; END TRY
  BEGIN CATCH PRINT 'DB failed ' + @db + ': ' + ERROR_MESSAGE(); END CATCH
  FETCH NEXT FROM dcur INTO @db;
END
CLOSE dcur; DEALLOCATE dcur;
PRINT 'ALL DONE';
'@
Set-Content -LiteralPath $sqlFile -Value $sql -Encoding UTF8

try {
    $free = [math]::Round((Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='D:'").FreeSpace / 1GB, 1)
    Write-Log "===== 开始索引维护  可用空间 ${free}GB ====="
    $out = & sqlcmd -S $Server -U $User -P $Password -C -f 65001 -W -i $sqlFile 2>&1 | Out-String
    foreach ($line in ($out -split "`r?`n")) {
        $t = $line.Trim()
        if ($t -and $t -notmatch '^\(\d+ rows affected\)$') { Write-Log "  $t" }
    }
    Write-Log "===== 索引维护结束 ====="
} catch {
    Write-Log "!! 维护失败: $($_.Exception.Message)"
    exit 1
} finally {
    Remove-Item -LiteralPath $sqlFile -Force -ErrorAction SilentlyContinue
}