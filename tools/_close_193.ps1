$ErrorActionPreference='Stop'
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type bug -TaskId 'T-096' -Title '建角色板高度由引擎按内容算，XML 改 height 不生效：改用 6 列小格压缩行数' `
 -Reason '玩家实机 1.2.92 仍是 11 排色块压住试穿文字；像素比对确认色板从 y=25 一直画到 377，XML 里的 frame height=214 与 grid height=185 完全没有裁剪效果' `
 -Files 'D:\g22\_tools\_appearancechangeframe_new.xml;D:\MabinogiPotato\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_tools\补丁看板.txt' `
 -Method '改 ViewBox2：frameNumPerLine 4→6、frameWidth 25→20、frameHeightGap 7→3（44 色 ⇒ 行数 11→8，总高约 209）；试穿四行改到 y=218/240/262/284；整包重建 427012408B 并全量校验 8412 条通过，清单 pack 行改 29542a9a…，版本 1.2.93 重签' `
 -BackupPath 'D:\MabinogiPotato\package\470_SQ.pack.orig_20261203_211000' `
 -Rollback '包用 470_SQ.pack.orig_20261203_211000 覆盖母本与 updates，清单用 files.txt.bak_pack193_20261203_211000 还原，版本重签' `
 -Test 'py _validate_pack_any.py 8412/8412 正常；HTTP version=1.2.93、清单包行 427012408|29542a9a…；包内该条目 13812B、6 列参数已核对' `
 -Result '已上线；实机观感待验证' -Status '待验证' -Evidence 'pack sha 29542a9a056c25f3；manifest sha e3185e5f97e92d53' `
 -RootCause '该面板的色板容器（ViewBox2 SelectColorBox）由客户端按「列数×格宽×行距×内置色数」自行算高，且不做视图裁剪：XML 里把外框/网格 height 调小只是改了滚动条长度，色块照样整片画出来'
& $mem hash -Path 'D:\MabinogiPotato\package\470_SQ.pack'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
& $mem hash -Path 'D:\g22\_tools\补丁看板.txt'
& $mem hash -Path 'D:\g22\_tools\_appearancechangeframe_new.xml'
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\02_历史工作总账.md'
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\03_修改变更记录.md'
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\04_Bug及修复记录.md'
