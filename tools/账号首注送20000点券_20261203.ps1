# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference = 'Stop'
$cs = "Data Source=127.0.0.1,1433;Initial Catalog=mabinogi;User ID=sa;Password=$g22SqlPwd;TrustServerCertificate=True;Connect Timeout=15"
$c = New-Object System.Data.SqlClient.SqlConnection $cs
$c.Open()
$cmd = $c.CreateCommand()
$sql = @'
IF EXISTS (SELECT 1 FROM sys.triggers WHERE name = 'TR_G22_NewAccount_Points')
    DROP TRIGGER dbo.TR_G22_NewAccount_Points;
GO
'@
# GO 不能用于 ADO.NET，拆分执行
$cmd.CommandText = "IF EXISTS (SELECT 1 FROM sys.triggers WHERE name = 'TR_G22_NewAccount_Points') DROP TRIGGER dbo.TR_G22_NewAccount_Points;"
$cmd.ExecuteNonQuery() | Out-Null

$cmd.CommandText = @"
CREATE TRIGGER dbo.TR_G22_NewAccount_Points
ON dbo.account
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE a
       SET a.points = 20000
      FROM dbo.account a
      INNER JOIN inserted i ON a.id = i.id
     WHERE a.points IS NULL OR a.points = 0;
END
"@
$cmd.ExecuteNonQuery() | Out-Null

$cmd.CommandText = "SELECT name, is_instead_of_trigger, is_disabled FROM sys.triggers WHERE parent_id = OBJECT_ID('dbo.account')"
$rd = $cmd.ExecuteReader()
while ($rd.Read()) {
    Write-Output ('  触发器: ' + $rd['name'] + ' instead_of=' + $rd['is_instead_of_trigger'] + ' disabled=' + $rd['is_disabled'])
}
$rd.Close()
$c.Close()
Write-Output '  已创建 TR_G22_NewAccount_Points（新账号 points 置 20000）'
