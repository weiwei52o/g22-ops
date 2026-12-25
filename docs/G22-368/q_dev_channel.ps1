# G22-368 · dbo.g22_dl.dev_channel 只读调查（仅 SELECT，无任何写语句）
# 连接串从站点 secrets 直读，脚本不打印密码
$ErrorActionPreference = 'Stop'
$connCfg = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\secrets\connections.config'
[xml]$c = Get-Content -LiteralPath $connCfg -Raw
$cs = ($c.connectionStrings.add | Where-Object { $_.name -eq 'MabiDB' }).connectionString
if (-not $cs) { throw 'MabiDB 连接串未找到' }
if ($cs -notmatch 'Application Name') { $cs = $cs.TrimEnd(';') + ';Application Name=G22-368-RO;Connect Timeout=10' }

Add-Type -AssemblyName System.Data
$conn = New-Object System.Data.SqlClient.SqlConnection $cs
$conn.Open()

function Q([string]$title, [string]$sql) {
    "===== $title ====="
    "SQL: $sql"
    $cmd = $conn.CreateCommand()
    $cmd.CommandText = "SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED; " + $sql
    $cmd.CommandTimeout = 30
    $r = $cmd.ExecuteReader()
    $cols = @(); for ($i = 0; $i -lt $r.FieldCount; $i++) { $cols += $r.GetName($i) }
    ($cols -join " | ")
    $n = 0
    while ($r.Read()) {
        $vals = @(); for ($i = 0; $i -lt $r.FieldCount; $i++) { $vals += $(if ($r.IsDBNull($i)) { 'NULL' } else { [string]$r.GetValue($i) }) }
        ($vals -join " | "); $n++
    }
    $r.Close()
    "（行数: $n）`n"
}

Q 'DB 与会话身份' "SELECT DB_NAME() AS db, SUSER_SNAME() AS login_name, SERVERPROPERTY('ServerName') AS server_name, @@VERSION AS ver"
Q 'g22_dl 表结构' "SELECT c.column_id, c.name, t.name AS type_name, c.max_length, c.is_nullable FROM sys.columns c JOIN sys.types t ON t.user_type_id=c.user_type_id WHERE c.object_id=OBJECT_ID('dbo.g22_dl') ORDER BY c.column_id"
Q '总量与 dev_channel 分布' "SELECT COUNT(*) AS total, SUM(CASE WHEN enabled=1 THEN 1 ELSE 0 END) AS enabled_cnt, SUM(CASE WHEN dev_channel=1 THEN 1 ELSE 0 END) AS dev_cnt, SUM(CASE WHEN dev_channel IS NULL THEN 1 ELSE 0 END) AS dev_null_cnt FROM dbo.g22_dl"
Q 'dev_channel=1 的授权码明细（ip/fp 打码）' "SELECT code, enabled, bind_ip, CASE WHEN ip IS NULL OR ip='' THEN NULL ELSE 'HAS_IP' END AS ip_state, CASE WHEN fp IS NULL OR fp='' THEN NULL ELSE 'HAS_FP' END AS fp_state, fp_time, dev_channel FROM dbo.g22_dl WHERE dev_channel=1 ORDER BY code"
Q '已产生实际使用痕迹的行数（全表）' "SELECT COUNT(*) AS with_fp, SUM(CASE WHEN dev_channel=1 THEN 1 ELSE 0 END) AS dev_with_fp FROM dbo.g22_dl WHERE fp IS NOT NULL AND fp<>''"
Q '本库中与 g22 相关的表' "SELECT s.name+'.'+t.name AS tbl, p.rows FROM sys.tables t JOIN sys.schemas s ON s.schema_id=t.schema_id JOIN sys.partitions p ON p.object_id=t.object_id AND p.index_id IN (0,1) WHERE t.name LIKE '%g22%' ORDER BY t.name"
Q '近期是否有 dev 通道下载记录表（若存在）' "SELECT COUNT(*) AS tbl_cnt FROM sys.tables WHERE name LIKE '%dl%log%' OR name LIKE '%download%'"

$conn.Close()
'===== END（本次会话仅执行 SELECT / SET ISOLATION，未执行任何写语句）====='
