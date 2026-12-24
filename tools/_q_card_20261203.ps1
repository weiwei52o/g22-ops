# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference = 'Continue'
$cs = "Data Source=127.0.0.1,1433;Initial Catalog=mabi_shop;User ID=sa;Password=$g22SqlPwd;TrustServerCertificate=True"
function Q([string]$sql){
  $c = New-Object System.Data.SqlClient.SqlConnection $cs
  $c.Open()
  $cmd = $c.CreateCommand(); $cmd.CommandText = $sql
  $r = $cmd.ExecuteReader()
  $t = New-Object System.Data.DataTable
  $t.Load($r)
  $c.Close()
  return $t
}
Write-Output '--- 列结构 shop_charactercard ---'
Q "select column_name,data_type,is_nullable,column_default from information_schema.columns where table_name='shop_charactercard' order by ordinal_position" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- 行数/按 type 分布 ---'
Q "select type,count(*) cnt,min(status) mins,max(status) maxs from shop_charactercard group by type" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- 最近 8 行样例 ---'
Q "select top 8 * from shop_charactercard order by id desc" | Format-Table -AutoSize | Out-String -Width 250
Write-Output '--- <受保护账号> 名下卡 ---'
Q "select * from shop_charactercard where id='<受保护账号>'" | Format-Table -AutoSize | Out-String -Width 250
Write-Output '--- 建表语句 ---'
Q "select definition from sys.sql_modules where object_id=object_id('shop_charactercard')" | Format-List | Out-String -Width 300
