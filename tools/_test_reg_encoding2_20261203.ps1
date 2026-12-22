$ErrorActionPreference='Continue'
function PostReg([string]$id){
  $body=@{ Id=$id; PassWord='abc12345'; Confirm='abc12345'; email='zz@test.com'; yqz=''; token='g20launch' }
  $resp = Invoke-WebRequest -Uri 'http://rd.343499.xyz:18085/Register/Register.aspx' -Method POST -Body $body -UseBasicParsing -TimeoutSec 30
  $bytes = $resp.RawContentStream.ToArray()
  $utf8 = [System.Text.Encoding]::UTF8.GetString($bytes)
  $msg='?'
  if($utf8 -match 'class="g22-alert[^>]*>([^<]*)<'){ $msg=$matches[1] }
  Write-Output ("[$id] HTTP " + $resp.StatusCode + " | " + $resp.Headers['Content-Type'] + " | UTF8解码消息: " + $msg)
}
PostReg 'zztest1903'
PostReg 'zztest1903'
PostReg 'weiwei'
