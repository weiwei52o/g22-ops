$out='D:\g22\_logs\iis_state.txt'
"=== whoami /groups (admin?) ===" | Out-File $out -Encoding UTF8
& whoami /groups | Select-String -Pattern 'S-1-5-32-544|S-1-16-12288|S-1-16-8192' | Out-File $out -Append -Encoding UTF8
"=== services ===" | Out-File $out -Append -Encoding UTF8
Get-Service W3SVC,WAS | Select-Object Name,Status | Out-File $out -Append -Encoding UTF8
"=== try start ===" | Out-File $out -Append -Encoding UTF8
try{ Start-Service W3SVC -ErrorAction Stop; "W3SVC started" | Out-File $out -Append -Encoding UTF8 }catch{ "start err: $($_.Exception.Message)" | Out-File $out -Append -Encoding UTF8 }
Get-Service W3SVC,WAS | Select-Object Name,Status | Out-File $out -Append -Encoding UTF8
