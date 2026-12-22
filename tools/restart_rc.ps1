$ErrorActionPreference='Continue'
sc.exe stop RCClient | Out-Null
Start-Sleep 4
sc.exe start RCClient | Out-Null
Start-Sleep 4
Get-Service RCClient | Select-Object Name,Status | Format-Table -AutoSize
Get-NetTCPConnection -State Listen -LocalPort 18002 -ErrorAction SilentlyContinue | ForEach-Object { "18002 -> pid=$($_.OwningProcess) " + (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName }
Get-Content 'D:\g22\_tools\restart_rc.log' -ErrorAction SilentlyContinue
