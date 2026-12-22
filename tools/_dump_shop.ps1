# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference='Stop'
$cn = New-Object System.Data.SqlClient.SqlConnection("Server=127.0.0.1;Database=g22_webshop;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True")
$cn.Open()
$cmd=$cn.CreateCommand(); $cmd.CommandText="SELECT * FROM product"
$r=$cmd.ExecuteReader()
$cols=@(); for($i=0;$i -lt $r.FieldCount;$i++){$cols+=$r.GetName($i)}
$rows=New-Object System.Collections.ArrayList
while($r.Read()){
  $o=[ordered]@{}
  for($i=0;$i -lt $r.FieldCount;$i++){ $v=$r.GetValue($i); if($v -is [byte[]]){$v='<bin>'} ; $o[$cols[$i]]=$v }
  [void]$rows.Add([pscustomobject]$o)
}
$r.Close(); $cn.Close()
"列: " + ($cols -join ', ')
"行数: " + $rows.Count
$rows | Export-Csv -Path 'D:\g22\_tools\_shop_products.csv' -NoTypeInformation -Encoding UTF8
$rows | Select-Object -First 5 | Format-List | Out-String -Width 200
$cn2 = New-Object System.Data.SqlClient.SqlConnection("Server=127.0.0.1;Database=g22_webshop;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True")
$cn2.Open()
$c=$cn2.CreateCommand(); $c.CommandText="SELECT COUNT(*) FROM [order]"; "订单数: " + $c.ExecuteScalar()
$c.CommandText="SELECT TOP 10 * FROM [order] ORDER BY 1 DESC"; "（order 表结构见下）"
$c2=$cn2.CreateCommand(); $c2.CommandText="SELECT COLUMN_NAME,DATA_TYPE FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME='order'"; $rr=$c2.ExecuteReader(); while($rr.Read()){ $rr.GetString(0)+" : "+$rr.GetString(1) }; $rr.Close()
$cn2.Close()