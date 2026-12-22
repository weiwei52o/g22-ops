$ErrorActionPreference='Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type bug -TaskId 'T-20261203-NO05' `
 -Title '启动器注册弹窗在高 DPI 下文字重叠被截断' `
 -Reason '用户实机反馈注册界面太小、标签与输入框互相挡字' `
 -Files 'D:\g22\_launcher_src6\G20Launcher\MainForm.cs;D:\g22\_launcher_src6\Properties\AssemblyInfo.cs;D:\g22\_newshop\server\wwwroot\web\updates\G22Launcher.exe;D:\g22\_newshop\server\wwwroot\web\updates\root\G22Launcher.exe;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig' `
 -Before '31a520f3581480af23a2f9845ae0b92458d60ffdbd51756b96d03d92d207e8ec' `
 -Method 'OpenRegisterDialog 所有控件原本用固定像素 SetBounds，字号随 DPI 放大但坐标不变；改为 dlg.AutoScaleMode=None 并按 g.DpiX/96 等比缩放（Sc/SB 两个委托包裹全部 SetBounds），上限 2.2 倍，ClientSize 380x474 同步缩放' `
 -BackupPath 'D:\G22_PROJECT_MEMORY\_backups\20261203_184857' `
 -Rollback '用备份的 MainForm.cs 覆盖回去，版本退回 1.2.81；或还原 Launcher 目录下 files.txt.bak_regdlg_* / version.txt.bak_regdlg_*' `
 -RootCause '注册弹窗为纯代码布局，坐标写死 380x474 固定像素；系统缩放 125%/150%/200% 时字体按点数放大而控件框不放大，导致标签压住输入框、提示文字被裁掉' `
 -Test '编译 4 警告 0 错误；产物 4163584 填充到 4190004；线上 version.txt=1.2.82，files.txt 两行 4190004/sha d61d25ee…，下载 exe 实测同体积同 sha，签名 self-verify=True' `
 -Result '已发布 1.2.82，待用户实机看界面' -Status '成功' `
 -Evidence 'http://rd.343499.xyz:18085/Launcher/version.txt=1.2.82；/updates/G22Launcher.exe 4190004 sha d61d25ee1b6c531dee95acd577393272dfed22be543ea4182786864f3a4a5a02' `
 2>&1 | Out-String -Width 200

& $mem log -Type todo -TaskId 'T-20261203-NO05' `
 -Title '实机确认注册弹窗缩放后是否不重叠（1.2.82）' `
 -Reason '本机无桌面会话，无法截图验证弹窗渲染' `
 -Files 'D:\g22\_launcher_src6\G20Launcher\MainForm.cs' `
 -Before '' -Method '用 1.2.82 启动器开注册弹窗，看账号/密码/确认密码三行与按钮是否不再挡字；再在 100% 缩放机器上看一次' `
 -BackupPath '' -Rollback '若仍重叠，把 dpiScale 上限调小或把行距 array3 拉开' `
 -Test '待验证' -Result '待验证' -Status '待验证' -Evidence '仅编译与发布通过，未见渲染' `
 2>&1 | Out-String -Width 200
