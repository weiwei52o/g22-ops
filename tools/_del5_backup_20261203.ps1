# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference='Stop'
$ids = @('weiwei','weiwei1','weiyou','weiyou12','118487')
$stamp = (Get-Date).ToString('yyyyMMdd_HHmmss')
$dir = "D:\G22_PROJECT_MEMORY\_backups\$stamp"
New-Item -ItemType Directory -Path $dir -Force | Out-Null
function GetConn([string]$db){
  $c = New-Object System.Data.SqlClient.SqlConnection "Data Source=127.0.0.1,1433;Initial Catalog=$db;User ID=sa;Password=$g22SqlPwd;TrustServerCertificate=True"
  $c.Open(); return $c
}
function Dump([string]$db,[string]$sql,[string]$file){
  $c = GetConn $db
  $cmd = $c.CreateCommand(); $cmd.CommandText = $sql
  $da = New-Object System.Data.SqlClient.SqlDataAdapter $cmd
  $ds = New-Object System.Data.DataSet
  $da.Fill($ds) | Out-Null
  $ds.WriteXml($file)
  $c.Close()
  Write-Output ("  导出 " + $ds.Tables[0].Rows.Count + " 行 -> " + $file)
}
$inList = ($ids | ForEach-Object { "N'$_'" }) -join ','
Dump 'mabinogi' "select * from account where id in ($inList)" (Join-Path $dir 'account.xml')
Dump 'mabinogi' "select * from account_character_ref where id in ($inList)" (Join-Path $dir 'account_character_ref.xml')
Dump 'mabi_shop' "select * from shop_charactercard where id in ($inList)" (Join-Path $dir 'shop_charactercard.xml')
Dump 'mabi_shop' "select * from shop_petcard where id in ($inList)" (Join-Path $dir 'shop_petcard.xml')
Dump 'mabi_shop' "select * from Shop_premiumpack where id in ($inList)" (Join-Path $dir 'Shop_premiumpack.xml')
Write-Output ("备份目录: " + $dir)
