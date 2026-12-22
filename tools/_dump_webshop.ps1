# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference='Stop'
$c=New-Object System.Data.SqlClient.SqlConnection("Server=127.0.0.1;Database=webshop;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True"); $c.Open()
$cmd=$c.CreateCommand(); $cmd.CommandText="SELECT * FROM product"
$r=$cmd.ExecuteReader()
$cols=@(); for($i=0;$i -lt $r.FieldCount;$i++){$cols+=$r.GetName($i)}
$rows=New-Object System.Collections.ArrayList
while($r.Read()){ $o=[ordered]@{}; for($i=0;$i -lt $r.FieldCount;$i++){ $v=$r.GetValue($i); if($v -is [byte[]]){$v='<bin>'}; $o[$cols[$i]]=$v }; [void]$rows.Add([pscustomobject]$o) }
$r.Close()
"列: " + ($cols -join ',')
"商品数: " + $rows.Count
$rows | Export-Csv 'D:\g22\_tools\_webshop_products.csv' -NoTypeInformation -Encoding UTF8
$rows | Select-Object -First 3 | Format-List | Out-String -Width 200
$c.Close()