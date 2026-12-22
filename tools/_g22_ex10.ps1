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
"=== relic 按 ruinID 统计 ==="
(Q "SELECT ruinID, COUNT(*) c, MIN(position) mn, MAX(position) mx, SUM(CASE WHEN state<>1 THEN 1 ELSE 0 END) notState1 FROM relic GROUP BY ruinID ORDER BY ruinID").Rows | ForEach-Object { "ruinID=$($_.ruinID) 行数=$($_.c) pos $($_.mn)..$($_.mx) 非state1=$($_.notState1)" }
"=== relic state 分布 ==="
(Q "SELECT state,COUNT(*) c FROM relic GROUP BY state").Rows | ForEach-Object { "state=$($_.state) $($_.c)" }
"=== relic 有探索记录的 ==="
(Q "SELECT COUNT(*) c FROM relic WHERE exploCharID<>0").Rows[0]['c']
"=== ruin 表全量 ==="
(Q "SELECT ruinID,state,position,lastTime,exploCharID,exploCharName,exploTime FROM ruin").Rows | ForEach-Object { "$($_.ruinID) | $($_.state) | $($_.position) | $($_.lastTime) | $($_.exploCharID) | $($_.exploCharName) | $($_.exploTime)" }