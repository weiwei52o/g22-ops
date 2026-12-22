# -*- coding: utf-8 -*-
import io, os
p = r'D:\g20s2\docs\G20魔改知识档案.md'
txt = """

---

## TOOL-20261214-038 离线找 bug：服务端 itemdb 与客户端不一致（8 件自制物品）+ itemdb 非法注释

**手法**：把客户端 `pack20250523.pack1` 的 `db\\itemdb.xml` 导出（`D:\\G22_DIAG\\_pack1_db_itemdb.xml`，UTF-8，38,102 条）当"真值"，与服务端 `GameServer64_ch1\\data\\db\\itemdb.xml` 逐条比字段。

**发现 1（真 bug）：8 件自制物品的服务端定义还是"占位 Pawn"，与客户端不符**
| ID | 物品 | 关键错项 |
|---|---|---|
| 92392 | 伊维卡水晶球 | 1x1→2x2、Bundle 1000→100、Price 400 万→1 万、ActionFlag 1→2、图标 coin_phone1→item_crystalball_01 |
| 92393 | 冬之女王的水晶 | 1x1→2x2、Price 2000 万→1000 |
| 92394 | 卡拉杰克宝物箱 | 1x1→2x1、Bundle 500→100、Price 4000 万→1 万 |
| 92395 | 火焰之翼扭蛋券 | 1x1→2x2、Price 2 亿→1000 |
| 92396 | 翠光热时间水晶球 | 1x1→2x2、Price 1 亿→1000 |
| 93848 | 学生时代礼包(男) | house 侧仍 1x1、Bundle 1000→100、Price 400 万→1 万 |
| 50100950 | 1 万点券箱 | 1x1→2x2、Bundle 1000→10000、Category 少 script_keep_bundle、Price 1000 万→500 |
| 60010031 | 1000 点券箱 | 同上（house 侧也还是 1x1） |

共同错项：`Text_Name0="Pawn"`、`Text_Desc1=45102`（通用"Pawn"说明）、`File_FieldMesh=;item_coin_001...`（金币贴图）、`Price_Buy` 离谱、`Attr_ActionFlag=1`（正常可用箱是 2）、部分带 `destroytime_20min`（客户端没有）。

**为什么是 bug**：服务端格子尺寸决定背包占位（早前"背包占位错乱"就是这个），`Bundle_Max` 决定堆叠上限，`Category` 的 `destroytime_20min` 可能让箱子到点自毁，`Price_Buy` 影响商店/修理报价。93848/60010031 之前只改了 ch1，house 还是旧值 → 房屋服里这两件仍占 1 格。

**修法**：写 `D:\\g22\\_tools\\_fix_itemdb_sync.py`，以客户端条目为基准，只覆盖语义字段（Category / Text_Name0 / Text_Name1 / Text_Desc1 / Bundle_Max / Price_Buy / Attr_ActionFlag / File_FieldMesh / File_InvImage / Inv_XSize / Inv_YSize / App_Color2 / App_Color3 / App_UseC4Layer），不动其他属性、不新增属性，ch1 与 house 同步改。备份 `itemdb.xml.bak_20261214_2355_itemfix`（44,077,372 → 44,077,088 B，BOM 保留、CRLF 保留、条目数 40,402 不变）。

**发现 2：itemdb 里有 108 处非法 XML 注释 `<!------xxx------>`**（G22 前人加的章节注释），严格解析器直接报 `not well-formed`。已用 `_fix_xml_comment.py` 规范成 `<!-- xxx -->`，涉及 7 份 itemdb（ch1 / house / NpcClient ×3 / Coordinator / Auction），备份 `*.bak_20261215_commentfix`，修完全部可严格 parse。注意：官方 cutscene 等 100 多个文件也有同类写法，引擎容错，不用动。

**发现 3（排除）：商城商品全是好的**
- 线上商城读的是 **`webshop` 库**（957 个商品，61 条订单），不是 `g22_webshop`。
- type=3（宠物，428 个）的 classid 是宠物种族号、type=2（角色卡，34 个）是卡片号，都不进 itemdb；类型 1/4/6/7/8 全部能在 itemdb 找到 → **无坏商品**。
- `g22_webshop`（108 个商品）是废弃库：91 个 classid 在 itemdb 不存在，wwwroot 里也搜不到任何引用 → 别拿它当线上商城。

**发现 4（记录）：8597 个 .mint 引用了 58 个 itemdb 里没有的 id**，全是官方新版活动脚本（如 76460、94169、g22_wingheart_caravanjoe 的 76868-76884），本服 itemdb 版本旧、活动没开，属正常，不用管。

**顺带**：`ItemDB.china.txt` 里我之前改的 5 行（48647/48648/48786/48793/48794）用的是裸 LF，其余 98,338 行是 CRLF；客户端能正常解析（用户已验证显示正确），没动它以免多推一版启动器。
"""
with io.open(p, 'a', encoding='utf-8', newline='') as f:
    f.write(txt)
print('ok', os.path.getsize(p))