$out='D:\g22\_logs\iis_isolate.txt'
$appcmd = "$env:windir\system32\inetsrv\appcmd.exe"
New-Item -ItemType Directory -Force -Path 'D:\g22\_testweb' | Out-Null
Set-Content 'D:\g22\_testweb\default.aspx' -Encoding UTF8 -Value '<%@ Page Language="C#" %><html><body><h1>TEST OK</h1></body></html>'
"=== 现有池状态 ===" | Out-File $out -Encoding UTF8
& $appcmd list apppool "G22Web" /state:full >> $out 2>&1
"=== 建测试站 18099 (DefaultAppPool) ===" | Out-File $out -Append -Encoding UTF8
& $appcmd delete site "g22test" >> $out 2>&1
& $appcmd add site /name:"g22test" /id:99 /physicalPath:"D:\g22\_testweb" /bindings:"http/*:18099:" >> $out 2>&1
& $appcmd set app "g22test/" /applicationPool:"DefaultAppPool" >> $out 2>&1
Start-Sleep 4
try { (Invoke-WebRequest 'http://127.0.0.1:18099/default.aspx' -UseBasicParsing -TimeoutSec 20 -SkipHttpErrorCheck).StatusCode | Out-File $out -Append -Encoding UTF8 } catch { "ERR $($_.Exception.Message)" | Out-File $out -Append -Encoding UTF8 }
