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
Write-Output '--- 已被使用的卡按 type 分布 ---'
Q 'mabi_shop' "select type,count(*) cnt from shop_charactercard where status=2 group by type order by cnt desc" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- 最近 20 个新账号各自的卡（按账号创建时间）---'
Q 'mabinogi' "select top 20 id,blocking_date,points from account order by blocking_date desc" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- 最近注册账号 zoo/zh 开头一批的卡数 ---'
Q 'mabi_shop' "select top 10 id, count(*) total, sum(case when status=0 then 1 else 0 end) free_ from shop_charactercard where created > '2026-11-01' group by id order by total asc" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- 商城商品里 1021/1002/1011/3011/3016 ---'
Q 'mabi_shop' "select table_name from information_schema.tables where table_name like '%product%' or table_name like '%card%'" | Format-Table -AutoSize | Out-String -Width 200
