$out='D:\g22\_logs\iis_dedupe.txt'
$appcmd = "$env:windir\system32\inetsrv\appcmd.exe"
"=== 删除重复模块 ===" | Out-File $out -Encoding UTF8
& $appcmd set config /section:system.webServer/globalModules "/-[name='ManagedEngine-v4.0_64']" >> $out 2>&1
& $appcmd set config /section:system.webServer/globalModules "/-[name='ManagedEngine-v4.0_32']" >> $out 2>&1
"=== 当前 v4 模块 ===" | Out-File $out -Append -Encoding UTF8
& $appcmd list config -section:system.webServer/globalModules | Select-String -Pattern 'webengine4' | Out-File $out -Append -Encoding UTF8
"=== 重启 W3SVC ===" | Out-File $out -Append -Encoding UTF8
& "$env:windir\system32\net.exe" stop W3SVC /y >> $out 2>&1
Start-Sleep 3
& "$env:windir\system32\net.exe" start W3SVC >> $out 2>&1
Start-Sleep 6
try { $r=Invoke-WebRequest 'http://127.0.0.1:18099/default.aspx' -UseBasicParsing -SkipHttpErrorCheck -TimeoutSec 25; "g22test: $($r.StatusCode) $($r.RawContentLength)B" | Out-File $out -Append -Encoding UTF8 } catch { "g22test ERR $($_.Exception.Message)" | Out-File $out -Append -Encoding UTF8 }
try { $r=Invoke-WebRequest 'http://127.0.0.1:18085/zz_test.aspx' -UseBasicParsing -SkipHttpErrorCheck -TimeoutSec 25; "web: $($r.StatusCode) $($r.RawContentLength)B" | Out-File $out -Append -Encoding UTF8 } catch { "web ERR $($_.Exception.Message)" | Out-File $out -Append -Encoding UTF8 }
