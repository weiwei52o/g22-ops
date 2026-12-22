$ErrorActionPreference='Continue'
$doc='D:\g20s2\docs\G20魔改知识档案.md'
$txt=@'

---

## 第 63 条：宠物新建列表（种族选择）的白格子与"不是宠物"问题

- 这个窗口读的是客户端散文件 `data\db\pet\PetRaceDesc.xml`（不是包内的 663 条版本；清单里一直有这一行，可通过启动器下发）。1.2.99 前是 561 条。
- 白格子的真正原因：条目 `Card_Icon` 指向的图标文件在客户端不存在。共 28 条：
  - 路径多打了一个 G（`GGUI_miniportrait_card_pet_490345.dds`）→ 490345/346/347 三条；
  - 指向根本没有的文件（`..._card_pet_4900xx.dds`、`..._card_partner_female/male.dds` 等）→ 其余。
  修法：把 `Card_Icon` 改成已存在的同族图标（企鹅/猫/羊/白马/熊/狐狸），伙伴两条新做了 32×32 DXT1 图标（640B）放 `data\gfx\image\gui_miniportrait_card_partner_female|male.dds` 并加进清单。
- 列表里的"不是宠物"分两类：
  1. 真宠物但为官方活动/期限/支援专用（1/2 人宝箱怪、魔毯、摩托车、拐杖、卡牌、30/90 天租用、던전 支援箱）→ 未拥有的一律下架；
  2. "男妖/小鬼"= 640101-640107 的 임프 活动宠，其中 640104 玩家手里有 33 只，**不能删**，删了这些宠物在宠物栏会异常。
- 1.2.99 实际动作：条目 561 → 530（下架 31 条，全部先核对 DB `Pet` 表的 `type` 字段确认无玩家拥有），18 条补图，2 张伙伴图标新增；版本 1.2.99，签名自检通过，看板 7/7。
- 铁律：以后动 PetRaceDesc 前，必须先 `select type,count(*) from Pet group by type` 查拥有情况，已拥有的种族一条都不能删；变身前/变身后的成对条目要一起留或一起删。
'@
Add-Content -LiteralPath $doc -Value $txt -Encoding UTF8

$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type change -TaskId 'T-097' -Title '宠物新建列表整理：下架 31 条道具/期限宠、补 20 张缺失图标（1.2.99）' `
 -Reason '玩家反馈种族选择里一堆空白格子和不是宠物的条目（魔毯/摩托/期限租用/伙伴）' `
 -Files 'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml;D:\g22\_newshop\server\wwwroot\web\updates\data\db\pet\PetRaceDesc.xml;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt;D:\g22\_tools\补丁看板.txt' `
 -Method '核对 DB Pet.type 拥有情况后，从 561 条删 31 条未拥有的道具/期限/支援/伙伴条目（保留所有已拥有种族含 640104 小鬼 33 只）；18 条 Card_Icon 改指已存在同类图标（含 GGUI_ 笔误修正）；新做 32x32 DXT1 伙伴图标 2 张入 data\gfx\image 并加入清单；版本 1.2.99 重签' `
 -BackupPath 'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml.bak_20261203_223244;D:\g22\_newshop\server\wwwroot\web\Launcher\files.bak_pet_20261203_223323' `
 -Rollback '把两个 PetRaceDesc 备份覆盖回原路径、删除 2 张伙伴图标、清单用 files.bak_pet_20261203_223323 还原后重签 1.2.98' `
 -Test 'XML 解析 530 条；HTTP version=1.2.99、PetRaceDesc 878538B、伙伴图标 640B 可下载；看板 7/7' `
 -Result '已上线，待实机确认无空白格、无道具类条目' -Status '待验证' -Evidence 'sha edc3a496…; 清单行 data/db/pet/PetRaceDesc.xml|878538|edc3a496'
& $mem hash -Path 'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\updates\data\db\pet\PetRaceDesc.xml'
& $mem hash -Path 'D:\MabinogiPotato\data\gfx\image\gui_miniportrait_card_partner_female.dds'
& $mem hash -Path 'D:\MabinogiPotato\data\gfx\image\gui_miniportrait_card_partner_male.dds'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
& $mem hash -Path 'D:\g22\_tools\补丁看板.txt'
& $mem hash -Path $doc
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\02_历史工作总账.md'
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\03_修改变更记录.md'
& $mem check 2>&1 | Select-Object -Last 1
