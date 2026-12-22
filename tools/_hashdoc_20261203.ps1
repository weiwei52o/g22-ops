$ErrorActionPreference = 'Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'

$paths = @(
  'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt',
  'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig',
  'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt',
  'D:\g22\_launcher_src6\bin\Release\net40\G20Launcher.exe',
  'D:\G22_PROJECT_MEMORY\02_历史工作总账.md',
  'D:\G22_PROJECT_MEMORY\03_修改变更记录.md',
  'D:\G22_PROJECT_MEMORY\04_Bug及修复记录.md',
  'D:\G22_PROJECT_MEMORY\06_技术决策记录.md'
)
& $mem hash -Path $paths

# 09 追加本轮待办
$todo = @'

## 2026-12-03 注册/启动器收尾待办

| 编号 | 优先级 | 事项 | 下一步动作 | 状态 |
| --- | --- | --- | --- | --- |
| TODO-20261203-005 | P1 | 客户端登录界面「修改密码」仍落到注册页 | 改 470_SQ.pack 内 `db\urls.xml` 的 `PasswordChangePage` 指向 `http://rd.343499.xyz:18085/Register/ChangeP.aspx`，同步 updates 侧与清单后发版 | 待做 |
| TODO-20261203-006 | P1 | 实机验证新号 2 万点券与首登是否还发卡宠 | 用测试号实机登录一次：看商城点券余额=20000、选角界面卡数、宠物栏 | 待验证 |
| TODO-20261203-007 | P2 | 老账号是否补 2 万点券 | 用户未要求，触发器只影响新插入行；需要时写一次性 UPDATE | 待用户决定 |
'@
$f9 = 'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'
$b9 = [System.IO.File]::ReadAllBytes($f9)
$null = [System.IO.File]::WriteAllBytes($f9, $b9 + [System.Text.Encoding]::UTF8.GetBytes($todo))
& $mem hash -Path @($f9)
Write-Output '=== 指纹与待办已更新 ==='
