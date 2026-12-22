$out='D:\g22\_logs\iis_probe.txt'
"=== appcmd sites ===" | Out-File $out -Encoding UTF8
& "$env:windir\system32\inetsrv\appcmd.exe" list site >> $out 2>&1
"=== app pools ===" | Out-File $out -Append -Encoding UTF8
& "$env:windir\system32\inetsrv\appcmd.exe" list apppool >> $out 2>&1
"=== web site config handlers ===" | Out-File $out -Append -Encoding UTF8
& "$env:windir\system32\inetsrv\appcmd.exe" list config "web" -section:system.webServer/handlers >> $out 2>&1
"=== web site basic ===" | Out-File $out -Append -Encoding UTF8
& "$env:windir\system32\inetsrv\appcmd.exe" list vdir "web/" >> $out 2>&1
