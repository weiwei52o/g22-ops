$ErrorActionPreference = 'Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'

& $mem log -Type bug -TaskId 'T-20261203-NO01' -RootCause '注册用的编译版 MVC（mabiregister.dll）本身会给每个新号写 6 张角色卡 + 5 只宠物（读 Web.config 的 CharacterCard/PetCard），并调 mabi_shop.UpdateVip 把 premiumvip 写成 2099-12-31；与「新号默认啥都不送」冲突，而 DLL 无源码改不动' `
  -Title '查明新号注册实际被送了 6 张角色卡 + 5 只宠物 + 永久会员（2099）' `
  -Reason '用户要求注册默认什么都不送，全部改为手工发放，避免无限注册刷礼物' `
  -Files 'D:\g22\_newshop\server\wwwroot\web\Register\bin\mabiregister.dll;D:\g22\_newshop\server\wwwroot\web\Register\Web.config' `
  -Method '全库按测试号扫字符串定位写入点；读 mabi_shop 的 UpdateVip 定义确认 2099 写死；清掉历次测试号留下的 90 卡 / 75 宠 / 14 会员行' `
  -BackupPath 'D:\_backups\20261203_register_ui' `
  -Rollback '无（只查与清测试数据）' `
  -Test '新号 zztest1600 在 mabi_shop.shop_charactercard 6 行、shop_petcard 5 行、Shop_premiumpack premiumvip=2099；随后测试数据全部删除，账号总数回到 202' `
  -Result '已定位' -Status '成功' `
  -Evidence 'mabi_shop.shop_charactercard/shop_petcard/Shop_premiumpack 命中 zztest15/16；UpdateVip 定义中 declare @data datetime = ''2099-12-31 23:59:59'''

& $mem log -Type change -TaskId 'T-20261203-NO02' `
  -Title '取消新号一切自动赠送：删点券触发器，自建 Register.aspx 只建号' `
  -Reason '注册默认啥都不送，礼物由服主手工发，防无限注册刷礼物' `
  -Files 'D:\g22\_newshop\server\wwwroot\web\Register\Register.aspx;D:\g22\_newshop\server\wwwroot\web\Register\Views\Home\Index.cshtml' `
  -Method 'DROP TRIGGER dbo.TR_G22_NewAccount_Points；新增 Register/Register.aspx（inline C#）只用一条事务 INSERT account（id/密码MD5/name/serialnumber=111111-1111111/email/flag=-1/authority=0/points=0/credits=0/fulitime=20210101）并补一条空白 Shop_premiumpack 行，不写任何卡/宠/会员；注册页表单 action 改到该页' `
  -BackupPath 'D:\_backups\20261203_register_ui' `
  -Rollback '删 Register.aspx、Index 表单 action 改回 ~/Home/Register；如需恢复送点券再跑 D:\g22\_tools\账号首注送20000点券_20261203.ps1' `
  -Test 'POST /Register/Register.aspx 建号成功、重名提示正确；新号 points=0 credits=0，shop_charactercard=0、shop_petcard=0、Shop_premiumpack 无任何会员日期；测试号已删；GET /Register 200 且表单指向新页' `
  -Result '已生效' -Status '成功' `
  -Evidence 'zztest1700 注册成功后四张表核对全 0；/Register 200；账号总数 202'

& $mem log -Type change -TaskId 'T-20261203-NO03' `
  -Title '启动器 1.2.80/1.2.81：注册弹窗去掉点券承诺，注册改走自建 Register.aspx' `
  -Reason '弹窗「注册成功即送 20000 点券」与实际政策不符；MVC 接口会给新号发卡宠会员' `
  -Files 'D:\g22\_launcher_src6\G20Launcher\MainForm.cs;D:\g22\_launcher_src6\Properties\AssemblyInfo.cs;D:\g22\_newshop\server\wwwroot\web\updates\G22Launcher.exe;D:\g22\_newshop\server\wwwroot\web\updates\root\G22Launcher.exe;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig' `
  -Method '1.2.80 副标题改「注册完直接登录游戏」；1.2.81 把 REGISTER_API/本地备用/提交候选数组三处从 /Register/Home/Register 改成 /Register/Register.aspx；每次编译 4163072 后填充到 4190002 / 4190003；覆盖 updates 两份、改清单两行、写 version.txt、重签' `
  -BackupPath 'D:\_backups\20261203_launcher_128' `
  -Rollback '还原 D:\_backups\20261203_launcher_128 的 files.txt/sig/version.txt/updates_G22Launcher.exe，源码回滚 MainForm.cs/AssemblyInfo' `
  -Test '线上 version=1.2.81；下载 exe 4190003 sha=713e46a0…；exe 内为 /Register/Register.aspx（UTF16）且无 /Register/Home/Register；无「20000 点券」字样' `
  -Result '已发布' -Status '成功' `
  -Evidence 'http://rd.343499.xyz:18085/Launcher/version.txt=1.2.81；/updates/G22Launcher.exe 4190003 sha 713e46a02e72906e2ad186182ee56f6280af2d01e61b270287fd1d5194f6201f'

Write-Output '=== 三条记录已写入 ==='
