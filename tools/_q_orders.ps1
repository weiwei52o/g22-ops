# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference='Stop'
function Conn($db){ $c=New-Object System.Data.SqlClient.SqlConnection("Server=127.0.0.1;Database=$db;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True"); $c.Open(); $c }
function Q($c,$sql){
  $cmd=$c.CreateCommand(); $cmd.CommandText=$sql
  $r=$cmd.ExecuteReader()
  $cols=@(); for($i=0;$i -lt $r.FieldCount;$i++){$cols+=$r.GetName($i)}
  $rows=@()
  while($r.Read()){ $o=[ordered]@{}; for($i=0;$i -lt $r.FieldCount;$i++){ $v=$r.GetValue($i); if($v -is [byte[]]){$v='<bin>'}; $o[$cols[$i]]=$v }; $rows+=[pscustomobject]$o }
  $r.Close(); ,@($rows,$cols)
}
$c1=Conn 'g22_webshop'
"=== g22_webshop.spend 最近5条 ==="
(Q $c1 "SELECT TOP 5 * FROM spend ORDER BY 1 DESC")[0] | Format-Table -AutoSize | Out-String -Width 250
"=== g22_webshop.[order] 计数 ==="
(Q $c1 "SELECT COUNT(*) n FROM [order]")[0] | Format-Table -AutoSize | Out-String -Width 40
$c1.Close()
$c2=Conn 'webshop'
"=== webshop.[order] 计数/最近 ==="
(Q $c2 "SELECT COUNT(*) n FROM [order]")[0] | Format-Table -AutoSize | Out-String -Width 40
(Q $c2 "SELECT TOP 5 * FROM [order] ORDER BY order_no DESC")[0] | Format-Table -AutoSize | Out-String -Width 250
$c2.Close()