$ErrorActionPreference='Continue'
$log='D:\NEWG22\sql_start.txt'
"=== start MSSQLSERVER ===" | Out-File -FilePath $log -Encoding utf8
Start-Service 'MSSQLSERVER' -ErrorAction SilentlyContinue
Start-Sleep -Seconds 8
$svc=Get-Service 'MSSQLSERVER' -ErrorAction SilentlyContinue
"MSSQLSERVER state: $($svc.Status)" | Out-File -FilePath $log -Append -Encoding utf8
$sqlcmd='C:\Program Files\Microsoft SQL Server\Client SDK\ODBC\180\Tools\Binn\SQLCMD.EXE'
& $sqlcmd -S 'localhost' -E -C -Q "SELECT @@VERSION" -W 2>&1 | Select-Object -First 4 | Out-File -FilePath $log -Append -Encoding utf8
"done" | Out-File -FilePath $log -Append -Encoding utf8
