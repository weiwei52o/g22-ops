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
  $c.Open()
  $cmd = $c.CreateCommand(); $cmd.CommandText = $sql; $cmd.CommandTimeout = 60
  $dt = New-Object System.Data.DataTable
  $da = New-Object System.Data.SqlClient.SqlDataAdapter $cmd
  [void]$da.Fill($dt)
  $c.Close()
  return ,$dt
}
"=== 表名含 explor ==="
$t = Q "SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME LIKE '%xplor%' OR TABLE_NAME LIKE '%elic%' OR TABLE_NAME LIKE '%uin%'"
$t.Rows | ForEach-Object { $_.TABLE_NAME }
"=== mabinogi 表总数 ==="
(Q "SELECT COUNT(*) c FROM INFORMATION_SCHEMA.TABLES").Rows[0]['c']
"=== Character 表列（含 explor/level） ==="
(Q "SELECT COLUMN_NAME,DATA_TYPE FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME='Character' AND (COLUMN_NAME LIKE '%xplor%' OR COLUMN_NAME LIKE '%Level%')").Rows | ForEach-Object { "$($_.COLUMN_NAME) $($_.DATA_TYPE)" }