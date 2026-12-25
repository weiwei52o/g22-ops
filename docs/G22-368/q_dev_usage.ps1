# G22-368 · g22_dl 使用痕迹补充只读调查（仅 SELECT）
$ErrorActionPreference = 'Stop'
$connCfg = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\secrets\connections.config'
[xml]$c = Get-Content -LiteralPath $connCfg -Raw
$cs = ($c.connectionStrings.add | Where-Object { $_.name -eq 'MabiDB' }).connectionString
$cs = $cs.TrimEnd(';') + ';Application Name=G22-368-RO2;Connect Timeout=10'
Add-Type -AssemblyName System.Data
$conn = New-Object System.Data.SqlClient.SqlConnection $cs
$conn.Open()
function Q([string]$title, [string]$sql) {
    "===== $title ====="
    "SQL: $sql"
    $cmd = $conn.CreateCommand(); $cmd.CommandText = "SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED; " + $sql; $cmd.CommandTimeout = 30
    $r = $cmd.ExecuteReader()
    $cols = @(); for ($i = 0; $i -lt $r.FieldCount; $i++) { $cols += $r.GetName($i) }
    ($cols -join " | "); $n = 0
    while ($r.Read()) {
        $vals = @(); for ($i = 0; $i -lt $r.FieldCount; $i++) { $vals += $(if ($r.IsDBNull($i)) { 'NULL' } else { [string]$r.GetValue($i) }) }
        ($vals -join " | "); $n++
    }
    $r.Close(); "（行数: $n）`n"
}
# code 打码：只留前 4 位 + 后 2 位
Q '全表 5 条授权码的活跃度（code 打码）' "SELECT LEFT(code,4)+'****'+RIGHT(code,2) AS code_masked, CASE WHEN enabled=1 THEN 'Y' ELSE 'N' END AS en, hits, bytes, last_time, last_ip_state = CASE WHEN last_ip IS NULL OR last_ip='' THEN NULL ELSE 'HAS_IP' END, created, dev_channel FROM dbo.g22_dl ORDER BY dev_channel DESC, last_time DESC"
Q 'dev 码的完整活跃字段（唯一 dev_channel=1）' "SELECT LEFT(code,4)+'****'+RIGHT(code,2) AS code_masked, name, hits, bytes, CONVERT(varchar(19),last_time,120) AS last_time, CASE WHEN last_ip IS NULL OR last_ip='' THEN NULL ELSE 'HAS_IP' END AS last_ip_state, CONVERT(varchar(19),fp_time,120) AS fp_time, CONVERT(varchar(19),created,120) AS created, CASE WHEN pending=1 THEN 'Y' ELSE 'N' END AS pending FROM dbo.g22_dl WHERE dev_channel=1"
Q '全表最近一次活动' "SELECT MAX(last_time) AS max_last_time, MAX(fp_time) AS max_fp_time, MIN(created) AS first_created FROM dbo.g22_dl"
Q '今日(2026-12-25)是否有任何授权码被下载调用' "SELECT COUNT(*) AS hits_today FROM dbo.g22_dl WHERE last_time >= '2026-12-25'"
$conn.Close()
'===== END（仅 SELECT）====='
