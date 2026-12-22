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
Write-Output '--- 卡 type vs 角色 type（抽样 20）---'
Q 'mabinogi' "select top 20 c.type cardtype, ch.type charrace, ch.name, c.used from [mabi_shop].dbo.shop_charactercard c join character ch on ch.name=c.game_charactername where c.status=2 order by c.used desc" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- 各 type 的卡被用于哪个种族（全量统计）---'
Q 'mabinogi' "select c.type cardtype, ch.type charrace, count(*) cnt from [mabi_shop].dbo.shop_charactercard c join character ch on ch.name=c.game_charactername where c.status=2 group by c.type, ch.type order by c.type" | Format-Table -AutoSize | Out-String -Width 200
