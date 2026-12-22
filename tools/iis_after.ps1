$out='D:\g22\_logs\iis_after_aspnet.txt'
$appcmd = "$env:windir\system32\inetsrv\appcmd.exe"
"=== 功能启用后 handlers(v4 是否存在) ===" | Out-File $out -Encoding UTF8
& $appcmd list config "web" -section:system.webServer/handlers | Select-String -Pattern 'v4.0|PageHandlerFactory|ManagedEngine|isapi' | Out-File $out -Append -Encoding UTF8
"=== 状态 ===" | Out-File $out -Append -Encoding UTF8
& $appcmd list apppool "G22Web" >> $out 2>&1
& $appcmd recycle apppool "G22Web" >> $out 2>&1
Start-Sleep 6
& $appcmd list wp >> $out 2>&1
