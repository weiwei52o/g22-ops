# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$cs = "Server=127.0.0.1,1433;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True;Encrypt=False;Database=mabinogi"
function Q($sql){
  $c = New-Object System.Data.SqlClient.SqlConnection $cs
  $c.Open(); $cmd=$c.CreateCommand(); $cmd.CommandText=$sql; $cmd.CommandTimeout=90
  $dt = New-Object System.Data.DataTable
  $da = New-Object System.Data.SqlClient.SqlDataAdapter $cmd
  [void]$da.Fill($dt); $c.Close(); return ,$dt
}
"=== relic 表结构 ==="
(Q "SELECT COLUMN_NAME,DATA_TYPE,CHARACTER_MAXIMUM_LENGTH FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME='relic' ORDER BY ORDINAL_POSITION").Rows | ForEach-Object { "$($_.COLUMN_NAME) $($_.DATA_TYPE) $($_.CHARACTER_MAXIMUM_LENGTH)" }
"=== relic 行数 ==="
(Q "SELECT COUNT(*) c FROM relic").Rows[0]['c']
"=== relic 样本 5 行 ==="
$r = Q "SELECT TOP 5 * FROM relic"
$r.Columns | ForEach-Object { $_.ColumnName }
$r.Rows | ForEach-Object { ($_.ItemArray | ForEach-Object { "$_" }) -join ' | ' }
"=== ruin 表结构/行数 ==="
(Q "SELECT COLUMN_NAME,DATA_TYPE FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME='ruin'").Rows | ForEach-Object { "$($_.COLUMN_NAME) $($_.DATA_TYPE)" }
(Q "SELECT COUNT(*) c FROM ruin").Rows[0]['c']
"=== 角色探索等级分布 ==="
(Q "SELECT exploLevel,COUNT(*) c FROM Character GROUP BY exploLevel ORDER BY exploLevel").Rows | ForEach-Object { "exploLevel=$($_.exploLevel) 人数=$($_.c)" }
"=== 角色总数 / 最高探索 ==="
$r = Q "SELECT COUNT(*) total, MAX(exploLevel) mx, MAX(exploCumLevel) mxcum, SUM(CASE WHEN exploLevel>1 THEN 1 ELSE 0 END) gt1 FROM Character"
$r.Rows | ForEach-Object { "total=$($_.total) maxExploLevel=$($_.mx) maxExploCum=$($_.mxcum) 探索>1人数=$($_.gt1)" }
"=== 前 5 名探索角色 ==="
(Q "SELECT TOP 5 Name,exploLevel,exploCumLevel,exploMaxKeyLevel,level FROM Character ORDER BY exploLevel DESC, exploCumLevel DESC").Rows | ForEach-Object { "$($_.Name) L$($_.exploLevel) cum$($_.exploCumLevel) maxkey$($_.exploMaxKeyLevel) charL$($_.level)" }