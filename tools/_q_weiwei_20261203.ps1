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
  $c.Open(); $cmd=$c.CreateCommand(); $cmd.CommandText=$sql
  $r=$cmd.ExecuteReader(); $t=New-Object System.Data.DataTable; $t.Load($r); $c.Close(); return $t
}
Write-Output '--- 含 wei 的账号 ---'
Q 'mabinogi' "select id, name, email, flag, authority, blocking_date, points from account where id like '%wei%' or name like '%wei%' order by id" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- account.id 列类型 ---'
Q 'mabinogi' "select column_name,data_type,character_maximum_length,colllation_name from information_schema.columns where table_name='account' and column_name in ('id','name','email','serialnumber')" | Format-Table -AutoSize | Out-String -Width 200