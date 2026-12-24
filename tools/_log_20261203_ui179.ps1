$ErrorActionPreference = 'Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'

# 1) 注册页 UI 重做 + 新号 2 万点券
& $mem log -Type change -TaskId 'T-20261203-UI01' `
  -Title '注册页整体重做为 G22 风格，新号由 DB 触发器自动发 20000 点券' `
  -Reason '用户要求注册 UI 不要 G20 那套观感、页面上不再提示送卡送宠，并把新号福利改成每人 2 万点券' `
  -Files 'D:\g22\_newshop\server\wwwroot\web\Register\Views\Home\Index.cshtml;D:\g22\_newshop\server\wwwroot\web\Register\Views\shared\_Layout.cshtml;D:\g22\_newshop\server\wwwroot\web\Register\Views\Home\ChangeP.cshtml;D:\g22\_tools\账号首注送20000点券_20261203.ps1' `
  -Method 'Index/_Layout/ChangeP 三个 Razor 视图整页重写为深色金调卡片样式（页脚 G22 幽幽服·洛奇私服），去掉验证码与邮箱校验码，字段保留 Id/PassWord/Confirm/email/yqz；发点券不能在编译好的 MVC 控制器里改，改在 dbo.account 加 AFTER INSERT 触发器 TR_G22_NewAccount_Points 把 points 置 20000；Razor 内 @ 需写 @@' `
  -BackupPath 'D:\_backups\20261203_register_ui' `
  -Rollback '用 D:\_backups\20261203_register_ui 四个原件覆盖回 Register\Views\；DROP TRIGGER dbo.TR_G22_NewAccount_Points' `
  -Test 'GET /Register 200 含 20000/立即注册；POST /Register/Home/Register 建号成功；新号 account.points=20000、credits=0；<受保护账号> points 仍 41543；测试号 zztest* 全部删除' `
  -Result '线上已生效' -Status '成功' `
  -Evidence 'http://rd.343499.xyz:18085/Register 200；库内 zztest1311 points=20000；account_character_ref/account_pet_ref 新号 0 行（注册不再发卡宠）'

# 2) 改密链路：新增可用的 ChangeP.aspx
& $mem log -Type bug -TaskId 'T-20261203-UI02' -RootCause '编译好的 mabiregister.dll 里 POST /Register/Home/changepassword 一律返回「未知错误」且库内密码不变（正确/错误原始密码都如此，疑似控制器内部异常），无法改控制器源码' `
  -Title '修好「修改密码」：新增 Register/ChangeP.aspx 直接改库，注册页链接改指新页' `
  -Reason '改密是玩家高频功能，原 MVC 改密实测不可用（未知错误），用户要求注册侧功能可用' `
  -Files 'D:\g22\_newshop\server\wwwroot\web\Register\ChangeP.aspx;D:\g22\_newshop\server\wwwroot\web\Register\Views\Home\Index.cshtml' `
  -Method '新增独立 ASPX 页 ChangeP.aspx（inline C#，连接串取 Web.config Account），校验账号/原始密码 MD5/新密码 6-20 位含字母数字/两次一致，UPDATE account SET password=@new WHERE id=@id AND password=@old；回发判断用 Request.HttpMethod 而非 IsPostBack；文件必须存 UTF-8 带 BOM，否则中文常量被按 GBK 读会 CS1010；Index 页「修改密码」链接改 /Register/ChangeP.aspx' `
  -BackupPath 'D:\_backups\20261203_register_ui' `
  -Rollback '删除 ChangeP.aspx 并把 Index 链接改回 ~/Home/ChangeP' `
  -Test 'GET /Register/ChangeP.aspx 200；建 zztest1340 用 abc123456 改 xyz654321 成功、库内哈希变为 DEFE12AA…；错误原始密码给「原始密码不对」；再用 xyz654321 改 123456ab 仍成功；测试号已删' `
  -Result '改密实测可用' -Status '成功' `
  -Evidence 'POST /Register/ChangeP.aspx 返回「密码已修改」，account.password 前后哈希不同'

# 3) 启动器 1.2.79
& $mem log -Type change -TaskId 'T-20261203-UI03' `
  -Title '启动器 1.2.79：注册弹窗去掉 MABINOGI G20 抬头与送卡送宠文案，改为 20000 点券' `
  -Reason '注册弹窗仍是 G20 观感且承诺「3 张角色卡 + 1 只踏雪」，与新政策不符' `
  -Files 'D:\g22\_launcher_src6\G20Launcher\MainForm.cs;D:\g22\_launcher_src6\Properties\AssemblyInfo.cs;D:\g22\_newshop\server\wwwroot\web\updates\G22Launcher.exe;D:\g22\_newshop\server\wwwroot\web\updates\root\G22Launcher.exe;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig' `
  -Method 'MainForm.cs 四处文案：抬头 G22 幽幽服、窗口名/标题 注册账号、副标题「注册成功即送 20000 点券，游戏商城里直接用」；AssemblyFileVersion 升 1.2.79.0；编译 4163072 后尾部 ASCII 填充到 4190001；覆盖 updates 两份 exe、改清单两行、写 version.txt、重签清单' `
  -BackupPath 'D:\_backups\20261203_launcher_128' `
  -Rollback '还原 D:\_backups\20261203_launcher_128 下 files.txt/files.txt.sig/version.txt/updates_G22Launcher.exe；源码回滚 MainForm.cs 与 AssemblyInfo' `
  -Test '编译 4 警告 0 错误；线上 version.txt=1.2.79；files.txt 179145B 双行哈希更新；/updates/G22Launcher.exe HEAD 4190001，下载 sha=7b7d366a…；files.txt.sig 344B 自验与启动器公钥双 True' `
  -Result '已发布' -Status '成功' `
  -Evidence 'http://rd.343499.xyz:18085/Launcher/version.txt=1.2.79；下载 exe sha=7b7d366a769d271749ab68d8e4efecf102e105455d26746dd4dec24d87313a0e'

# 4) 决策：手机绑定不做
& $mem log -Type decision -TaskId 'T-20261203-UI04' `
  -Title '注册不做手机号绑定，只保留账号+密码+邮箱' `
  -Reason '没有短信通道（要花钱、要资质），且会挡住海外/小号玩家、易被恶意注册刷号；改密已有独立入口' `
  -Result '按不做执行' -Status '成功' `
  -Evidence '用户口径「注册账号需要绑定手机和修改密码不」→ 结论：手机绑定不做，改密保留并已修好'

Write-Output '=== 日志已写入 ==='
