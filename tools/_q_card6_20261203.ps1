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
foreach($p in 'CreateCharacterCard','CreateDefaultCard','Gift_AcceptCharacterCard'){
  Write-Output ("=== " + $p + " ===")
  $d = Q 'mabi_shop' "select m.definition from sys.sql_modules m join sys.objects o on o.object_id=m.object_id where o.name='$p'"
  foreach($r in $d.Rows){ Write-Output ([string]$r[0]) }
  Write-Output ''
}
Write-Output '--- OBJECT_DEFINITION 直取 ---'
$s = (Q 'mabi_shop' "select object_definition(object_id('dbo.CreateCharacterCard')) v").Rows[0][0]
Write-Output ([string]$s)
