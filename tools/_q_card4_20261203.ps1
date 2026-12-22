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
Write-Output '--- 对象定位 ---'
Q 'mabi_shop' "select s.name schema_name,o.name,o.type_desc,case when m.definition is null then 'NULL/ENCRYPTED' else cast(len(m.definition) as varchar) end deflen from sys.objects o join sys.schemas s on s.schema_id=o.schema_id left join sys.sql_modules m on m.object_id=o.object_id where o.name in ('CreateCharacterCard','CreateDefaultCard','Gift_AcceptCharacterCard','up_SelectCardInfoList') order by o.name" | Format-Table -AutoSize | Out-String -Width 250
$row = Q 'mabi_shop' "select top 1 s.name schema_name,o.name from sys.objects o join sys.schemas s on s.schema_id=o.schema_id where o.name='CreateCharacterCard'"
if($row.Rows.Count -gt 0){
  $full = $row.Rows[0][0] + '.' + $row.Rows[0][1]
  Write-Output ("=== " + $full + " ===")
  $d = Q 'mabi_shop' "select definition from sys.sql_modules where object_id=object_id('$full')"
  if($d.Rows.Count -gt 0 -and $d.Rows[0][0] -ne [DBNull]::Value){ Write-Output $d.Rows[0][0] } else { Write-Output '(definition 为空/加密)' }
}
