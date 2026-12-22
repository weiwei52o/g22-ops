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
Write-Output '--- cardid 是否 identity ---'
Q 'mabi_shop' "select c.name,t.name typename,c.is_identity,c.is_nullable from sys.columns c join sys.types t on t.user_type_id=c.user_type_id where c.object_id=object_id('shop_charactercard') and c.name in ('cardid','tid','id')" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- 已用卡 type 与角色种族对照（抽样 10）---'
Q 'mabinogi' "select top 10 c.type, ch.name, ch.race from [mabi_shop].dbo.shop_charactercard c join character ch on ch.characterid=c.game_characterid where c.status=2 order by c.used desc" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- character 表列名 ---'
Q 'mabinogi' "select top 5 column_name from information_schema.columns where table_name='character' order by ordinal_position" | Format-Table -AutoSize | Out-String -Width 100
