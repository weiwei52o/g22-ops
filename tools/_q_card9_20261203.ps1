# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference = 'Continue'
function Q([string]$db,[string]$sql){
  $cs = "Data Source=127.0.0.1,1433;Initial Catalog=$db;User ID=sa;Password=$g22SqlPwd;TrustServerCertificate=True"
  $c = New-Object System.Data.SqlClient.SqlConnection $cs
  $c.Open(); $cmd=$c.CreateCommand(); $cmd.CommandText=$sql
  $r=$cmd.ExecuteReader(); $t=New-Object System.Data.DataTable; $t.Load($r); $c.Close(); return $t
}
Write-Output '--- product 中 classid 1021/1002/1011/3001/3011/3016 ---'
Q 'webshop' "select salecode,classid,[count],name,price,isLimit from product where classid in (1021,1002,1011,3001,3011,3016) order by classid" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- 所有名字含「角色卡」的商品 ---'
Q 'webshop' "select salecode,classid,[count],name,price from product where name like '%角色卡%' order by price" | Format-Table -AutoSize | Out-String -Width 200
