$ErrorActionPreference='Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type bug -TaskId 'T-20261203-NO09' `
 -Title '建角发色调色板色块又压住标题：线上清单和 updates 文件被换回原版，启动器把修复覆盖掉了' `
 -RootCause '12-01 修好的 selectcolor.xml（ColorList y=25，sha 9050d8f4）只落在客户端母本和当时的发布里；12-02 有一次清单重建（Launcher 下最早的备份 files.txt.bak_regen_230110 已是原版哈希），把 updates 里两份文件换成了包内原版（sha 7df314f8、y=20），files.txt 两条也登记成原版哈希。启动器按清单逐条比对哈希，发现本机是修复版与清单不符，就把原版重新下回客户端，于是色块又压字。' `
 -Files 'D:\g22\_newshop\server\wwwroot\web\updates\data\db\layout\newcharacter\selectcolor.xml; D:\g22\_newshop\server\wwwroot\web\updates\data\db\layout2\newcharacter\selectcolor.xml; D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt; D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig; D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt' `
 -Method '① 把发布母本 D:\MabinogiPotato\data\db\layout(2)\newcharacter\selectcolor.xml（1098B / 9050d8f4 / y=25）重新拷进 updates 两个位置；② 复用 发布增量_发色调色板_20261201.ps1 -Write，按原规则重建 1637 条清单、两条改为 9050d8f4、版本 1.2.83→1.2.84、RSA 重签（self-verify=True + launcher-pubkey=True）；③ 线上实取核对。' `
 -BackupPath 'D:\G22_PROJECT_MEMORY\_backups\20261203_190703' `
 -Rollback '还原该备份目录里的 files.txt / files.txt.sig / version.txt 与两份 updates selectcolor.xml 即回到 1.2.83 原状（色块压字的旧状态）。' `
 -Test 'GET /Launcher/version.txt = 1.2.84；GET /Launcher/files.txt 两条 selectcolor 均 |1098|9050d8f4d5dc…；GET /updates/.../selectcolor.xml 两份均 1098B、sha 9050d8f4d5dc…、ColorList y=25；files.txt.sig 线上 344B。' `
 -Result '已重新推送，待用户端启动器同步到 1.2.84 后实机确认' -Status '已修复待验证' `
 -Evidence '线上实取结果：version 1.2.84 / 两文件 9050d8f4 / y=25 / sig 344B；签名脚本输出 self-verify=True、launcher-pubkey=True' `
 -Note '顺带发现：当前 files.txt 与发布母本 D:\MabinogiPotato 有 147 条不一致（含 100+ 宠物图标、urls.xml、PCCardDescription/Race 等），说明 12-02 的重建清单不只影响发色，可能把一批旧补丁一起回退了；这次只按用户诉求修发色，未做全量重推。' `
 2>&1 | Out-String -Width 220
