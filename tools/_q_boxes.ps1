# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference='Stop'
$cn = New-Object System.Data.SqlClient.SqlConnection("Server=127.0.0.1;Database=mabinogi;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True")
$cn.Open()
function Q($sql){
  $cmd=$cn.CreateCommand(); $cmd.CommandText=$sql
  $r=$cmd.ExecuteReader()
  $rows=@()
  $cols=@(); for($i=0;$i -lt $r.FieldCount;$i++){$cols+=$r.GetName($i)}
  while($r.Read()){ $o=[ordered]@{}; for($i=0;$i -lt $r.FieldCount;$i++){ $o[$cols[$i]]=$r.GetValue($i) }; $rows+=[pscustomobject]$o }
  $r.Close()
  ,@($rows,$cols)
}
# 找出这几个 class 的物品在库情况
$sql = @'
SELECT 'CharItemSmall' src, class, COUNT(*) n FROM CharItemSmall WHERE class IN (92393,92394,92395,92396,93848,93849,60010031,50100950,50002010,50100040,50100039) GROUP BY class
UNION ALL SELECT 'CharItemLarge', class, COUNT(*) FROM CharItemLarge WHERE class IN (92393,92394,92395,92396,93848,93849,60010031,50100950,50002010,50100040,50100039) GROUP BY class
UNION ALL SELECT 'BankItemLarge', class, COUNT(*) FROM BankItemLarge WHERE class IN (92393,92394,92395,92396,93848,93849,60010031,50100950,50002010,50100040,50100039) GROUP BY class
'@
$res = Q $sql
$res[0] | Format-Table -AutoSize | Out-String -Width 80
"=== 邮箱中这些物品 ==="
$res2 = Q "SELECT itemID, class, bundle, postID FROM mailBoxItem WHERE class IN (92393,92394,92395,92396,93848,93849,60010031,50100950,50002010,50100040,50100039) ORDER BY itemID"
$res2[0] | Format-Table -AutoSize | Out-String -Width 80
$cn.Close()