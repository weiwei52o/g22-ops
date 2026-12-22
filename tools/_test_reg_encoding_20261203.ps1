$ErrorActionPreference='Continue'
$url='http://rd.343499.xyz:18085/Register/Register.aspx'
$id='zztest1902'
$body=@{ Id=$id; PassWord='abc12345'; Confirm='abc12345'; email='zz@test.com'; yqz=''; token='g20launch' }
$resp = Invoke-WebRequest -Uri $url -Method POST -Body $body -UseBasicParsing -TimeoutSec 30
Write-Output ('HTTP ' + $resp.StatusCode)
Write-Output ('Content-Type: ' + $resp.Headers['Content-Type'])
$bytes = $resp.RawContentStream.ToArray()
Write-Output ('字节数: ' + $bytes.Length)
$utf8 = [System.Text.Encoding]::UTF8.GetString($bytes)
$gbk  = [System.Text.Encoding]::GetEncoding(936).GetString($bytes)
Write-Output ('UTF8 含注册成功: ' + $utf8.Contains('注册成功'))
Write-Output ('GBK  含注册成功: ' + $gbk.Contains('注册成功'))
Write-Output '--- UTF8 解码的 alert 片段 ---'
if($utf8 -match 'class="g22-alert[^>]*>([^<]*)<'){ Write-Output ('  ' + $matches[1]) }
Write-Output '--- GBK 解码的 alert 片段 ---'
if($gbk -match 'class="g22-alert[^>]*>([^<]*)<'){ Write-Output ('  ' + $matches[1]) }
Write-Output '--- 原始前 80 字节 hex ---'
Write-Output (($bytes[0..79] | ForEach-Object { $_.ToString('x2') }) -join ' ')
