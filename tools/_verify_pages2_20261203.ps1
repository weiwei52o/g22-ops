$ErrorActionPreference='Continue'
$base='http://rd.343499.xyz:18085'
$r = Invoke-WebRequest -Uri "$base/Register/ChangeP.aspx" -UseBasicParsing -TimeoutSec 30
Write-Output ('GET ChangeP: ' + $r.StatusCode + '  ' + $r.Headers['Content-Type'] + '  len=' + $r.Content.Length)
foreach($k in @('bgcolor="#0b0a08"','background-color: #0b0a08','修改密码','原始密码','确认修改')){
  Write-Output ("  含 " + $k + " : " + $r.Content.Contains($k))
}
# 提交一个不存在的账号，验证页面与提示正常、编码正常
$body = @{ Id='zztestnobody'; OrgPassWord='abc12345'; PassWord='abc123456'; Confirm='abc123456' }
$p = Invoke-WebRequest -Uri "$base/Register/ChangeP.aspx" -Method Post -Body $body -UseBasicParsing -TimeoutSec 30
Write-Output ('POST ChangeP: ' + $p.StatusCode + '  ' + $p.Headers['Content-Type'])
if($p.Content -match '账号不存在，或原始密码不对'){ Write-Output '  提示正常：账号不存在' } else { Write-Output '  提示异常，未见预期文案' }
$r2 = Invoke-WebRequest -Uri "$base/Register" -UseBasicParsing -TimeoutSec 30
Write-Output ('GET Register: ' + $r2.StatusCode + '  ' + $r2.Headers['Content-Type'] + '  len=' + $r2.Content.Length)
foreach($k in @('bgcolor="#0b0a08"','background-color: #0b0a08','注册账号','立即注册')){
  Write-Output ("  含 " + $k + " : " + $r2.Content.Contains($k))
}
