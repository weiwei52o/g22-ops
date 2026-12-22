$ErrorActionPreference='Continue'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$paths = @(
  'D:\g22\_newshop\server\wwwroot\web\Register\Register.aspx',
  'D:\g22\_launcher_src6\G20Launcher\MainForm.cs',
  'D:\g22\_launcher_src6\Properties\AssemblyInfo.cs',
  'D:\g22\_launcher_src6\bin\Release\net40\G20Launcher.exe',
  'D:\g22\_newshop\server\wwwroot\web\updates\G22Launcher.exe',
  'D:\g22\_newshop\server\wwwroot\web\updates\root\G22Launcher.exe',
  'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt',
  'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig',
  'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt',
  'D:\G22_PROJECT_MEMORY\02_历史工作总账.md',
  'D:\G22_PROJECT_MEMORY\03_修改变更记录.md',
  'D:\G22_PROJECT_MEMORY\04_Bug及修复记录.md',
  'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'
)
& $mem hash -Path $paths | Out-Null
& $mem check 2>&1 | Select-String -Pattern 'PASS|FAIL|不一致' | ForEach-Object { Write-Output ('  ' + $_) }
Write-Output ('  check 退出码 = ' + $LASTEXITCODE)
