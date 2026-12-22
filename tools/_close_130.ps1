$ErrorActionPreference='Continue'
$doc='D:\g20s2\docs\G20魔改知识档案.md'
$txt=@'

---

## 第 64 条：宠物列表真正的数据源是包内 `db\pet\petracedesc.xml`，不是客户端散文件

- 1.2.99 只改了散文件 `data\db\pet\PetRaceDesc.xml`（561→530），玩家实机看**完全没变化**，截图里仍是整片白格 —— 决定性证据。
- 结论：客户端读的是 **包内 663 条版本**，散文件被忽略（与"两份布局叠画"那次的结论相反，宠物表只有包内那份生效）。
- 663 条里有 **109 条没有 `Card_Icon` 字段**，其中 **33000-33101 共 102 条是空壳宠物**（`gfPetLeadingJob 피니 펫`，此前就从散文件里删过、没崩），它们没有图标，画出来就是白格 → 玩家看到"好多白色头像"。
- 1.3.0 做法：把清理后的 530 条（= 663 − 102 空壳 − 31 条道具/期限/伙伴 + 18 处图标修正）写进包的 `db\pet\petracedesc.xml`，同时散文件保持一致；包 427003545B、8412 条校验通过、`0a322e8d…`，版本 1.3.0 已签。
- 教训：凡是"客户端数据表"类改动，**先确认生效源是包内还是散文件**。判据：改完散文件后玩家截图有无变化；或对比包内条目数（这里 663 vs 561 差了 102，白格数量刚好对上）。两次"改了没反应"都栽在这个坑上，以后照此排查。
'@
Add-Content -LiteralPath $doc -Value $txt -Encoding UTF8
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type bug -TaskId 'T-097' -Title '宠物列表白格仍在：真正数据源是包内 petracedesc.xml（1.3.0 修复）' `
 -Reason '1.2.99 只改散文件未生效，玩家截图证明客户端读包内 663 条版本' -RootCause '客户端加载包内 db\pet\petracedesc.xml；该表含 102 条 33000-33101 无图标的空壳宠物 + 7 条缺图标条目，全部画成白格' `
 -Files 'D:\MabinogiPotato\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt' `
 -Method '把清理后的 530 条宠物表写进包内 db\pet\petracedesc.xml（同时散文件同步一致），重建包 427003545B，8412 条全量校验通过，版本 1.3.0 重签' `
 -BackupPath 'D:\MabinogiPotato\package\470_SQ.pack.orig_20261203_224241;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.bak_pack199_20261203_224241' `
 -Rollback '包用 470_SQ.pack.orig_20261203_224241 覆盖母本与线上，清单 pack 行改回 427012498|b7199527…、版本回 1.2.98 后重签' `
 -Test '_validate_pack_any 8412/8412；包内条目解析 530 条；HTTP version=1.3.0、PetRaceDesc 878538B；看板 7/7' `
 -Result '已上线' -Status '待验证' -Evidence 'pack sha 0a322e8d…; 待玩家确认无白格'
& $mem hash -Path 'D:\MabinogiPotato\package\470_SQ.pack'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
& $mem hash -Path 'D:\g22\_tools\补丁看板.txt'
& $mem hash -Path $doc
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\02_历史工作总账.md'
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\04_Bug及修复记录.md'
& $mem check 2>&1 | Select-Object -Last 1
