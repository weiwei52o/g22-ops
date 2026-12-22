$out='D:\g22\_logs\iis_modules_fix.txt'
$appcmd = "$env:windir\system32\inetsrv\appcmd.exe"
& $appcmd set config /section:system.webServer/modules "/-[name='ManagedEngine-v4.0_64']" >> $out 2>&1
& $appcmd set config /section:system.webServer/modules "/-[name='ManagedEngine-v4.0_32']" >> $out 2>&1
"=== 剩余 modules 中 Managed ===" | Out-File $out -Append -Encoding UTF8
& $appcmd list config -section:system.webServer/modules | Select-String -Pattern 'Managed' | Out-File $out -Append -Encoding UTF8
& "$env:windir\system32\net.exe" stop W3SVC /y >> $out 2>&1
Start-Sleep 3
& "$env:windir\system32\net.exe" start W3SVC >> $out 2>&1
Start-Sleep 8
foreach($u in 'http://127.0.0.1:18099/default.aspx','http://127.0.0.1:18085/zz_test.aspx','http://127.0.0.1:18085/'){
  try { $r=Invoke-WebRequest $u -UseBasicParsing -SkipHttpErrorCheck -TimeoutSec 25; "$u => $($r.StatusCode) $($r.RawContentLength)B" | Out-File $out -Append -Encoding UTF8 } catch { "$u ERR $($_.Exception.Message)" | Out-File $out -Append -Encoding UTF8 }
}
