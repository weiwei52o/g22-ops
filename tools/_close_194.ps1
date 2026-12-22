$ErrorActionPreference='Stop'
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type change -TaskId 'T-096' -Title '1.2.94：色板改 4 列窄版，异色瞳按钮移出屏幕解决右上角色块点不到' `
 -Reason '1.2.93 的 6 列色板已生效（玩家确认变矮、试穿在下方），但右上角一个色块无法选中：OddEyeColorButton 仍是 x=75 y=7 110×45 的透明热区，正好压住最上一排右侧色块；同时玩家希望色板更窄更竖' `
 -Files 'D:\g22\_tools\_appearancechangeframe_new.xml;D:\MabinogiPotato\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_tools\补丁看板.txt' `
 -Method 'SelectColorBox 改 frameNumPerLine=4、frameWidth=20、frameHeightGap=3、width=90（约 84 宽 6 排）；OddEyeColorButton 移到 x=1000 y=1000 1×1；试穿四行上移到 y=172/194/216/238；整包重建 427012495B、8412 条校验通过，版本 1.2.94 重签' `
 -BackupPath 'D:\MabinogiPotato\package\470_SQ.pack.orig_20261203_212130' `
 -Rollback '包用 470_SQ.pack.orig_20261203_212130 覆盖两边，清单用 files.txt.bak_pack194_20261203_212130 还原后重签' `
 -Test 'py _validate_pack_any.py 8412/8412；HTTP version=1.2.94、清单包行 427012495|b9810b2c…；包内条目 13876B' `
 -Result '已上线，待玩家实机确认色块可选中且版面更窄' -Status '待验证' -Evidence 'pack sha b9810b2c2a7cae63；manifest sha 6d84824f6832594d'
& $mem hash -Path 'D:\MabinogiPotato\package\470_SQ.pack'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
& $mem hash -Path 'D:\g22\_tools\补丁看板.txt'
& $mem hash -Path 'D:\g22\_tools\_appearancechangeframe_new.xml'
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\02_历史工作总账.md'
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\03_修改变更记录.md'
& $mem check 2>&1 | Select-Object -Last 1
