# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference='Continue'
function Q([string]$db,[string]$sql){
  $cs = "Data Source=127.0.0.1,1433;Initial Catalog=$db;User ID=sa;Password=$g22SqlPwd;TrustServerCertificate=True"
  $c = New-Object System.Data.SqlClient.SqlConnection $cs
  $c.Open(); $cmd=$c.CreateCommand(); $cmd.CommandText=$sql; $cmd.ExecuteNonQuery() | Out-Null; $c.Close()
}
Q 'mabi_shop' "delete from shop_charactercard where id like 'zztest%'"
Q 'mabi_shop' "delete from shop_petcard where id like 'zztest%'"
Q 'mabi_shop' "delete from Shop_premiumpack where id like 'zztest%'"
Q 'mabinogi' "delete from account where id like 'zztest%'"
Write-Output '清理完成'
Q 'mabinogi' "delete from account where id like 'zztest%'"
$cs="Data Source=127.0.0.1,1433;Initial Catalog=mabinogi;User ID=sa;Password=$g22SqlPwd;TrustServerCertificate=True"
$c=New-Object System.Data.SqlClient.SqlConnection $cs; $c.Open()
$cmd=$c.CreateCommand(); $cmd.CommandText="select count(*) from account"; Write-Output ("账号总数: " + $cmd.ExecuteScalar()); $c.Close()
