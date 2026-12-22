# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference='Stop'
$cn = New-Object System.Data.SqlClient.SqlConnection("Server=127.0.0.1;Database=master;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True")
$cn.Open()
function Q($sql){
  $cmd=$cn.CreateCommand(); $cmd.CommandText=$sql
  $r=$cmd.ExecuteReader()
  $cols=@(); for($i=0;$i -lt $r.FieldCount;$i++){$cols+=$r.GetName($i)}
  $rows=@()
  while($r.Read()){ $o=[ordered]@{}; for($i=0;$i -lt $r.FieldCount;$i++){ $v=$r.GetValue($i); if($v -is [byte[]]){$v='<bin>'}; $o[$cols[$i]]=$v }; $rows+=[pscustomobject]$o }
  $r.Close(); ,@($rows,$cols)
}
foreach($db in 'g22_shop','db_shop_sync','webshop','mabi_shop'){
  "===== $db ====="
  $t=Q "USE [$db]; SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES"
  ($t[0] | ForEach-Object { $_.TABLE_NAME }) -join ', '
}
$cn.Close()