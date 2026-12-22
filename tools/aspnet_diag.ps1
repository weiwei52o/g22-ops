$out='D:\g22\_logs\aspnet_diag.txt'
$appcmd = "$env:windir\system32\inetsrv\appcmd.exe"
"=== globalModules 中的 .NET 相关 ===" | Out-File $out -Encoding UTF8
& $appcmd list config -section:system.webServer/globalModules | Select-String -Pattern 'ManagedEngine|IsapiModule|iisfcgi' | Out-File $out -Append -Encoding UTF8
"=== framework 文件 ===" | Out-File $out -Append -Encoding UTF8
Test-Path 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\System.Web.dll' | Out-File $out -Append -Encoding UTF8
Test-Path 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\aspnet_isapi.dll' | Out-File $out -Append -Encoding UTF8
"=== .NET 版本 ===" | Out-File $out -Append -Encoding UTF8
(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' -ErrorAction SilentlyContinue).Version | Out-File $out -Append -Encoding UTF8
"=== 应用池 config ===" | Out-File $out -Append -Encoding UTF8
& $appcmd list apppool "DefaultAppPool" >> $out 2>&1
"=== 事件 500 相关 ===" | Out-File $out -Append -Encoding UTF8
Get-WinEvent -LogName System -MaxEvents 20 | Where-Object { $_.Message -match 'w3wp|W3SVC|ASP' } | Select-Object -First 5 TimeCreated,Id,Message | Out-File $out -Append -Encoding UTF8
