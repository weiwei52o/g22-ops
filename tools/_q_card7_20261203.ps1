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
foreach($p in 'CreateCharacterCard','CreateDefaultCard'){
Write-Output ("=== " + $p + " 参数 ===")
Q 'mabi_shop' "select p.parameter_id,p.name,t.name typename,p.max_length,p.is_output from sys.parameters p join sys.types t on t.user_type_id=p.user_type_id where p.object_id=object_id('dbo.$p') order by p.parameter_id" | Format-Table -AutoSize | Out-String -Width 200
}
Write-Output '--- sqlcmd 可用性 ---'
$sqlcmd = (Get-Command sqlcmd -ErrorAction SilentlyContinue)
Write-Output ($(if($sqlcmd){$sqlcmd.Source}else{'NOT FOUND'}))
