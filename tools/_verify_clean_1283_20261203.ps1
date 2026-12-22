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
Write-Output '--- 线上复核 ---'
$v=(Invoke-WebRequest 'http://rd.343499.xyz:18085/Launcher/version.txt' -UseBasicParsing -TimeoutSec 20).Content.Trim()
Write-Output ('version = ' + $v)
$m=(Invoke-WebRequest 'http://rd.343499.xyz:18085/Launcher/files.txt' -UseBasicParsing -TimeoutSec 30).Content
($m -split "`n") | Where-Object { $_ -like '*G22Launcher.exe|*' } | ForEach-Object { Write-Output ('  ' + $_.Trim()) }
$tmp='D:\g22\_tools\_dl1283.exe'
Invoke-WebRequest 'http://rd.343499.xyz:18085/updates/G22Launcher.exe' -OutFile $tmp -UseBasicParsing -TimeoutSec 60
Write-Output ('下载: ' + (Get-Item $tmp).Length + ' sha=' + (Get-FileHash $tmp -Algorithm SHA256).Hash.ToLower())
Remove-Item $tmp -Force

Write-Output '--- 清理测试号 ---'
Q 'mabi_shop' "delete from shop_charactercard where id like 'zztest%'"
Q 'mabi_shop' "delete from shop_petcard where id like 'zztest%'"
Q 'mabi_shop' "delete from Shop_premiumpack where id like 'zztest%'"
Q 'mabinogi' "delete from account where id like 'zztest%'"
$cs="Data Source=127.0.0.1,1433;Initial Catalog=mabinogi;User ID=sa;Password=$g22SqlPwd;TrustServerCertificate=True"
$c=New-Object System.Data.SqlClient.SqlConnection $cs; $c.Open(); $cmd=$c.CreateCommand(); $cmd.CommandText="select count(*) from account"; Write-Output ('账号总数: ' + $cmd.ExecuteScalar()); $c.Close()
Write-Output '--- 用户试的几个号现状 ---'
$cmd2=New-Object System.Data.SqlClient.SqlCommand
$c2=New-Object System.Data.SqlClient.SqlConnection $cs; $c2.Open(); $cmd2.Connection=$c2
$cmd2.CommandText="select id, blocking_date, points from account where id in ('weiwei','weiwei1','weiyou','weiyou12') order by id"
$r=$cmd2.ExecuteReader(); $t=New-Object System.Data.DataTable; $t.Load($r); $c2.Close()
$t | Format-Table -AutoSize | Out-String -Width 120
