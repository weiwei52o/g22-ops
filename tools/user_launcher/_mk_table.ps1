# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$cs = "Server=127.0.0.1,1433;Database=mabinogi;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=yes;Connect Timeout=10"
$sql = @"
IF OBJECT_ID('dbo.g22_dl','U') IS NULL
BEGIN
  CREATE TABLE dbo.g22_dl(
    code      varchar(32)  NOT NULL PRIMARY KEY,
    name      nvarchar(64) NULL,
    enabled   bit          NOT NULL DEFAULT(1),
    bind_ip   bit          NOT NULL DEFAULT(0),
    ip        varchar(64)  NULL,
    bytes     bigint       NOT NULL DEFAULT(0),
    hits      int          NOT NULL DEFAULT(0),
    last_time datetime     NULL,
    created   datetime     NOT NULL DEFAULT(getdate())
  );
END
"@
$conn = New-Object System.Data.SqlClient.SqlConnection $cs
$conn.Open()
$cmd = $conn.CreateCommand(); $cmd.CommandText = $sql; $cmd.ExecuteNonQuery() | Out-Null
$cmd.CommandText = "SELECT COUNT(*) FROM dbo.g22_dl"; $n = $cmd.ExecuteScalar()
"表已就绪，当前授权数: $n"
$cmd.CommandText = "SELECT name FROM sys.columns WHERE object_id=OBJECT_ID('dbo.g22_dl') ORDER BY column_id"
$r = $cmd.ExecuteReader(); $cols=@(); while($r.Read()){ $cols += $r.GetString(0) }; $r.Close()
"字段: " + ($cols -join ',')
$conn.Close()
