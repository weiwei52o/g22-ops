# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference='Stop'
$ids = @('weiwei','weiwei1','weiyou','weiyou12','118487')
$inList = ($ids | ForEach-Object { "N'$_'" }) -join ','
function Q([string]$db,[string]$sql){
  $c = New-Object System.Data.SqlClient.SqlConnection "Data Source=127.0.0.1,1433;Initial Catalog=$db;User ID=sa;Password=$g22SqlPwd;TrustServerCertificate=True"
  $c.Open(); $cmd=$c.CreateCommand(); $cmd.CommandText=$sql
  $r=$cmd.ExecuteScalar(); $c.Close(); return $r
}
Write-Output ('删除前 shop_charactercard: ' + (Q 'mabi_shop' "select count(*) from shop_charactercard where id in ($inList)"))
Write-Output ('删除前 Shop_premiumpack: ' + (Q 'mabi_shop' "select count(*) from Shop_premiumpack where id in ($inList)"))
Write-Output ('删除前 account: ' + (Q 'mabinogi' "select count(*) from account where id in ($inList)"))

# 一个事务跨库删除（同实例）
$c = New-Object System.Data.SqlClient.SqlConnection "Data Source=127.0.0.1,1433;Initial Catalog=mabinogi;User ID=sa;Password=$g22SqlPwd;TrustServerCertificate=True"
$c.Open()
$tx = $c.BeginTransaction()
try{
  $cmd = $c.CreateCommand(); $cmd.Transaction=$tx
  $cmd.CommandText = "delete from [mabi_shop].dbo.shop_charactercard where id in ($inList); delete from [mabi_shop].dbo.shop_petcard where id in ($inList); delete from [mabi_shop].dbo.Shop_premiumpack where id in ($inList); delete from account where id in ($inList);"
  $cmd.ExecuteNonQuery() | Out-Null
  $tx.Commit()
  Write-Output '删除事务已提交'
}catch{
  try{ $tx.Rollback() }catch{}
  throw
}
$c.Close()
Write-Output ('删除后残留 card: ' + (Q 'mabi_shop' "select count(*) from shop_charactercard where id in ($inList)"))
Write-Output ('删除后残留 premiumpack: ' + (Q 'mabi_shop' "select count(*) from Shop_premiumpack where id in ($inList)"))
Write-Output ('删除后残留 account: ' + (Q 'mabinogi' "select count(*) from account where id in ($inList)"))
Write-Output ('账号总数: ' + (Q 'mabinogi' 'select count(*) from account'))
