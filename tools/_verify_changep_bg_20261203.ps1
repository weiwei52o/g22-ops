$ErrorActionPreference='Stop'
$r = Invoke-WebRequest -Uri 'http://rd.343499.xyz:18085/Register/ChangeP.aspx' -UseBasicParsing -TimeoutSec 30
Write-Output ('Status: ' + $r.StatusCode)
Write-Output ('ContentType: ' + $r.Headers['Content-Type'])
$t = $r.Content
Write-Output ('长度: ' + $t.Length)
foreach($k in @('bgcolor="#0b0a08"','background-color: #0b0a08','background-image: radial-gradient','display: inline-block','X-UA-Compatible','修改密码','原始密码')){
  Write-Output ("含 " + $k + " : " + $t.Contains($k))
}
$r2 = Invoke-WebRequest -Uri 'http://rd.343499.xyz:18085/Register' -UseBasicParsing -TimeoutSec 30
Write-Output ('注册页 Status: ' + $r2.StatusCode + ' 长度 ' + $r2.Content.Length)
foreach($k in @('bgcolor="#0b0a08"','background-color: #0b0a08','注册账号')){
  Write-Output ("注册页含 " + $k + " : " + $r2.Content.Contains($k))
}
