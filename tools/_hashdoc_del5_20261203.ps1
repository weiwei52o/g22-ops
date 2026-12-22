$ErrorActionPreference='Continue'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem hash -Path @('D:\G22_PROJECT_MEMORY\02_历史工作总账.md','D:\G22_PROJECT_MEMORY\03_修改变更记录.md','D:\G22_PROJECT_MEMORY\09_待办与后续计划.md') | Out-Null
& $mem check 2>&1 | Select-String -Pattern 'PASS|FAIL|不一致' | ForEach-Object { Write-Output ('  ' + $_) }
Write-Output ('  check 退出码 = ' + $LASTEXITCODE)
