$ErrorActionPreference='Stop'
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type change -TaskId 'T-096' -Title '1.2.95：试穿四行再下移 28px，让开色板最后一排' `
 -Reason '1.2.94 色板改 4 列后实际 6 排，色块画到 y≈166，试穿标题在 y=172 只差 6px，被最后一行色块盖住上半截（玩家截图 y≈335 处 试穿服装 被压）' `
 -Files 'D:\g22\_tools\_appearancechangeframe_new.xml;D:\MabinogiPotato\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_tools\补丁看板.txt' `
 -Method 'PreviewTitle/Button1-3 的 y 由 172/194/216/238 改为 200/222/244/266；整包重建 427012491B、8412 条校验通过；版本 1.2.95 重签' `
 -BackupPath 'D:\MabinogiPotato\package\470_SQ.pack.orig_20261203_213035' `
 -Rollback '包用 470_SQ.pack.orig_20261203_213035 覆盖两边，清单用 files.txt.bak_pack195_20261203_213035 还原后重签' `
 -Test 'py _validate_pack_any.py 8412/8412；HTTP version=1.2.95、清单包行 427012491|77f72d18…' `
 -Result '已上线，待玩家实机确认试穿标题不再被色块压住' -Status '待验证' -Evidence 'pack sha 77f72d18fa760a35；manifest sha 8eb4677143d8f853'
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
