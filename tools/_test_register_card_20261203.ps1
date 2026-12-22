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
$id='zztest1801'
$body=@{ Id=$id; PassWord='abc12345'; Confirm='abc12345'; email='zz@test.com'; yqz='' }
try{
  $resp = Invoke-WebRequest -Uri 'http://rd.343499.xyz:18085/Register/Register.aspx' -Method POST -Body $body -UseBasicParsing -TimeoutSec 30
  Write-Output ("HTTP " + $resp.StatusCode)
  if($resp.Content -match '注册成功'){ Write-Output '页面: 注册成功' } elseif($resp.Content -match '注册失败'){ Write-Output ('页面: ' + ($resp.Content.Substring(0,[Math]::Min(600,$resp.Content.Length))) ) } else { Write-Output '页面: 未识别结果' }
}catch{ Write-Output ('请求失败: ' + $_.Exception.Message) }

Write-Output '--- 账号行 ---'
Q 'mabinogi' "select id,flag,authority,points,credits,blocking_duration,email from account where id='$id'" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- 卡 ---'
Q 'mabi_shop' "select cardid,tid,type,status,created from shop_charactercard where id='$id'" | Format-Table -AutoSize | Out-String -Width 200
Write-Output '--- 宠物 ---'
Q 'mabi_shop' "select count(*) cnt from shop_petcard where id='$id'" | Format-Table -AutoSize | Out-String -Width 120
Write-Output '--- 会员 ---'
Q 'mabi_shop' "select id,inventoryplus,premiumpack,vip,premiumvip,guildpack from Shop_premiumpack where id='$id'" | Format-Table -AutoSize | Out-String -Width 200
