# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$cs = "Server=127.0.0.1,1433;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True;Encrypt=False;Database=mabinogi"
function Q($sql){
  $c = New-Object System.Data.SqlClient.SqlConnection $cs
  $c.Open(); $cmd=$c.CreateCommand(); $cmd.CommandText=$sql; $cmd.CommandTimeout=90
  $dt = New-Object System.Data.DataTable
  $da = New-Object System.Data.SqlClient.SqlDataAdapter $cmd
  [void]$da.Fill($dt); $c.Close(); return ,$dt
}
"=== CharacterQuest 列 ==="
(Q "SELECT COLUMN_NAME,DATA_TYPE FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME='CharacterQuest' ORDER BY ORDINAL_POSITION").Rows | ForEach-Object { "$($_.COLUMN_NAME) $($_.DATA_TYPE)" }
"=== 探险公会日常任务(1339-1359)的角色任务记录 ==="
(Q "SELECT TOP 50 * FROM CharacterQuest WHERE questID BETWEEN 1339 AND 1359").Rows | ForEach-Object { ($_.ItemArray | ForEach-Object { "$_" }) -join ' | ' }
"=== 探索任务板任务(30xxxx/31xxxx)记录数 ==="
(Q "SELECT COUNT(*) c FROM CharacterQuest WHERE questID BETWEEN 301000 AND 319999").Rows[0]['c']
"=== 该范围 TOP 10 ==="
(Q "SELECT TOP 10 * FROM CharacterQuest WHERE questID BETWEEN 301000 AND 319999").Rows | ForEach-Object { ($_.ItemArray | ForEach-Object { "$_" }) -join ' | ' }