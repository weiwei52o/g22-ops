$ErrorActionPreference='Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type bug -TaskId 'T-20261203-NO06' `
 -Title '启动器注册误报「被拒绝」：服务端返回 gb2312，启动器按 UTF-8 解码' `
 -Reason '用户注册 weiwei 时提示注册不了，但库里账号其实建成功了' `
 -Files 'D:\g22\_newshop\server\wwwroot\web\Register\Register.aspx;D:\g22\_launcher_src6\G20Launcher\MainForm.cs;D:\g22\_newshop\server\wwwroot\web\updates\G22Launcher.exe;D:\g22\_newshop\server\wwwroot\web\updates\root\G22Launcher.exe;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig' `
 -Before '3dbc41496530ad359712a122a26816e0b6d12a8d26e390180eb3fd18b45192ea' `
 -Method '站点根 web.config 是 requestEncoding/responseEncoding/fileEncoding=gb2312，Register 子应用未覆盖；Register.aspx 在 Page_Load 开头强制 Response.ContentEncoding=UTF8 + Charset=utf-8；启动器注册响应增加兜底：UTF-8 解不出「注册成功/用户名已存在」时改用 Encoding.GetEncoding(936) 再解一次；版本 1.2.83 发布' `
 -BackupPath 'D:\G22_PROJECT_MEMORY\_backups\20261203_185255' `
 -Rollback '还原备份的 Register.aspx/MainForm.cs；清单回滚用 web\Launcher\files.txt.bak_regenc_*、version.txt.bak_regenc_*' `
 -RootCause 'IIS 按 web.config globalization responseEncoding=gb2312 输出 HTML；启动器 WebClient.Encoding=UTF8 解码得到乱码，IndexOf("注册成功") 失败，落到「注册被拒绝」分支；实际 account 行已插入' `
 -Test '改后 POST /Register/Register.aspx：响应头 text/html; charset=utf-8，UTF-8 解码可得「注册成功，账号 zztest1903…」；重复同名返回「用户名已存在，换一个吧」；weiwei 返回「用户名已存在」；线上 version.txt=1.2.83、exe 4190005 sha bc111c63…' `
 -Result '已修好并发布 1.2.83' -Status '成功' `
 -Evidence '改前 zztest1902 响应头 charset=gb2312，UTF8 解码含注册成功=False、GBK 解码=True；改后 charset=utf-8 且 UTF8 解码=True' `
 2>&1 | Out-String -Width 200

& $mem log -Type change -TaskId 'T-20261203-NO06' `
 -Title '确认用户试的 5 个注册号均已建成功，各带 1 张角色卡' `
 -Reason '定位「注册不了」时发现库里已有对应账号，避免误删用户数据' `
 -Files 'D:\g22\_newshop\server\wwwroot\web\Register\Register.aspx' `
 -Before '' -Method '按 blocking_date>=2026-12-03 列出新账号并统计卡数；仅删除 zztest 前缀测试号' `
 -BackupPath '' -Rollback '无需回滚；用户如要删多余号再按其指示删' `
 -Test 'weiwei/weiwei1/weiyou/weiyou12/118487 五个账号均存在，points=credits=0，各自 shop_charactercard 恰 1 行 status=0' `
 -Result '已确认：注册接口一直正常，是启动器误报；账号总数 202→207' -Status '成功' `
 -Evidence 'weiwei 18:48:22、weiwei1 18:48:30、weiyou 18:48:45、weiyou12 18:48:49、118487 18:48:57；卡数各 1' `
 2>&1 | Out-String -Width 200
