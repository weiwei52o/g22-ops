# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference='Stop'
$cn = New-Object System.Data.SqlClient.SqlConnection("Server=127.0.0.1;Database=master;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True")
$cn.Open()
$cmd=$cn.CreateCommand(); $cmd.CommandText="SELECT name FROM sys.databases ORDER BY name"
$r=$cmd.ExecuteReader(); while($r.Read()){ $r.GetString(0) }; $r.Close()
"--- g22_webshop 表 ---"
$cmd.CommandText="USE g22_webshop; SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES ORDER BY TABLE_NAME"
$r=$cmd.ExecuteReader(); while($r.Read()){ $r.GetString(0) }; $r.Close()
$cn.Close()