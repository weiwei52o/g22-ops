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
  $c.Open()
  $cmd = $c.CreateCommand(); $cmd.CommandText = $sql
  $r = $cmd.ExecuteReader()
  $t = New-Object System.Data.DataTable
  $t.Load($r); $c.Close(); return $t
}
Write-Output '--- 引用 shop_charactercard 的存储过程/函数（mabi_shop + mabinogi + webshop）---'
foreach($db in 'mabi_shop','mabinogi','webshop'){
  Write-Output ("[db] " + $db)
  Q $db "select o.name, o.type_desc from sys.sql_modules m join sys.objects o on o.object_id=m.object_id where m.definition like '%shop_charactercard%'" | Format-Table -AutoSize | Out-String -Width 200
}
Write-Output '--- 各账号卡状态分布（前 15 个账号）---'
Q 'mabi_shop' "select top 15 id, count(*) total, sum(case when status=0 then 1 else 0 end) free, sum(case when status=2 then 1 else 0 end) used from shop_charactercard group by id order by total desc" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- cardid 与 type 对应（抽样 20）---'
Q 'mabi_shop' "select top 20 id,cardid,type,status,created from shop_charactercard where status=0 order by cardid desc" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- cardid 最大值 ---'
Q 'mabi_shop' "select max(cardid) maxcard, count(distinct cardid) uniq from shop_charactercard" | Format-Table -AutoSize | Out-String -Width 200
