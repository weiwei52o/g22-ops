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
Write-Output '--- 今天新建的账号 ---'
Q 'mabinogi' "select id, blocking_date, points, credits from account where blocking_date >= '2026-12-03' order by blocking_date" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- 这些账号的卡数 ---'
Q 'mabi_shop' "select id, count(*) total, sum(case when status=0 then 1 else 0 end) free_ from shop_charactercard where created >= '2026-12-03' group by id order by id" | Format-Table -AutoSize | Out-String -Width 200
