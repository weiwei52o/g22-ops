# G22-460 ITEM_COMPARISON — 三件商品与同类商品对照

口径说明：`[A]` = 静态数据/文件可确认；`[推断]` = 有线索但未闭环；`[BLOCKED]` = 无法静态确认；`NOT TESTED` = 需实机。

## 1 主表（七件 + 两件组队卷对照）

| 字段 | 85033 | 85034 | 85101 | 63027 | 85533 | 85534 | 63736 |
|---|---|---|---|---|---|---|---|
| 中文名（客户端文本表） | 蜜蜡翅膀 | 地下城蜜蜡翅膀 | 优质蜜蜡翅膀 | 蜜蜡翅膀 | 蜜蜡翅膀 | 地下城蜜蜡翅膀 | 蓝色女神翅膀(符文石) |
| 名称键 / 描述键 | 20464 / 23131 | 20465 / 23132 | 40312 / 40316 | 18977 / 21650 | 26622 / 26673 | 26623 / 26674 | 57002 / 57003 |
| Category（itemdb 原文） | `/usable/warp_scroll/beeswax_wings/expiring/writelog_use/notTransServer/` | `/usable/no_hotkey/writelog_use/expiring/warp_scroll/dungeon_select/notTransServer/` | `/usable/warp_scroll/beeswax_wings/expiring/writelog_use/notTransServer/no_hotkey/dungeon_select/` | `/usable/warp_scroll/beeswax_wings/expiring/writelog_use/` | 同 85033 | 同 85034 | `/usable/warp_scroll/party_enable/expiring/` |
| 是否含 `beeswax_wings` | 是 | 否 | **是** | 是 | 是 | 否 | 否 |
| 是否含 `dungeon_select` | 否 | 是 | **是** | 否 | 否 | 是 | 否 |
| 是否含 `notTransServer` | 是 | 是 | 是 | **否（唯一）** | 是 | 是 | 否 |
| 是否含 `party_enable` | 否 | 否 | 否 | 否 | 否 | 否 | **是** |
| Price_Buy | 0 | 0 | **5000** | 0 | 0 | 0 | 5000 |
| Price_Sell | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Bundle_Type / Bundle_Max | 1 / 1000 | 1 / 1000 | 1 / **0（不可叠）** | 0 / 0 | 1 / 1000 | 1 / 1000 | 1 / 10 |
| DB_StoreType | 2 | 2 | 2 | 2 | 1 | 1 | 2 |
| Attr_ActionFlag | 3 | 3 | 1 | 1 | 14 | 14 | 5 |
| Inv_XSize×YSize | 1×3 | 1×3 | 1×**2** | 1×3 | 1×3 | 1×3 | 1×3 |
| FieldMesh / InvImage | item_goddess_wing / item_goddess_wing_2 | item_dungeon_wing_i / item_dungeon_wing | item_dungeon_wing_i / item_goddess_wing_2 | item_goddess_wing / item_goddess_wing_2 | — | — | — |
| Color1/2/3 | 12/0/0 | 12/12/12 | 41/41/41 | 12/0/0 | — | — | — |
| 独有字段 | — | `Food_BlockUseFlag/Type/Amount` 等 `Food_*` 组 | `SmartSearchFlag="china;"` | `AuctionSearchFlag="korea;china;usa;taiwan;"` | — | — | — |
| 官方售卖证据 | pierrick **注释块** 6 张 2000；devilcat 免费 10 张 | 同左 | **无任何售卖记录（全服 0 引用）** | 活动赠送 `expire:10080`；日本测试服 0 金（注释） | devilcat 免费 10 张 | 同左 | DungeonLobbyRock count:1 / count:10（5000/张） |
| G22 现役售卖 | youyou L56 + shangdian L47（1000/10万） | youyou L57 + shangdian L48（1000/10万） | **未挂** | 未挂 | 未挂 | 未挂 | 未挂 |
| 静态功能归属[A] | 城市旅行手册传送 | 地下城入口传送 | 城市+地下城任选 | 城市（无跨服限制令牌） | 城市 | 地下城 | 组队传送 |
| 是否可跨服 | `[推断]` 受 `notTransServer` 限制 | 同左 | 同左 | `[推断]/[BLOCKED]` 无该令牌，可能可跨服 | 受限制 | 受限制 | 不适用 |

数据源：`evidence/E02_itemdb_nodes.txt`（85033/85034/85101/63027 原文）、`E05_price_matrix.txt`（85533/85534/63736/63001/91122/66023 标价）、`E07_client_text.txt`（文本键与中文）、`E04_shop_entries.txt`（现役挂载）、`E06_official_scripts.txt`（官方售卖/发放原文）。

## 2 四件核心商品的差异矩阵（只看静态可证项）

| 差异点 | 85033 vs 85034 | 85033 vs 85101 | 85033 vs 63027 |
|---|---|---|---|
| 令牌集合 | 85033 有 `beeswax_wings` 无 `dungeon_select`；85034 反之 | 85101 **两令牌都有**，另有 `no_hotkey` | 63027 与之相同，**但缺 `notTransServer`** |
| `Food_*` 字段 | 仅 85034 有（`Food_BlockUseFlag=true`、`Food_Type=13`、`Food_Amount=1`） | 无 | 无 |
| 可叠 | 1000 | **0（不可叠）** | 0 |
| 官方标价 | 0 / 0 | **5000** | 0 |
| 客户端描述 | 城市；不能去没去过的城市 | 城市+地下城；**未到访也可到** | 城市；不能去没去过的城市 |
| 结论 | 两件在服务端可区分的唯一静态差异是 **Category 令牌集合**（外加 `Food_*`） | 85101 在静态能力上**覆盖** 85033+85034 | 63027 与 85033 功能同族，唯一差异是跨服令牌 |

## 3 价格对照（每张折算）

| 参照 | 数值 | 来源 | 口径 |
|---|---|---|---|
| G22 现役 85033/85034 | 100000 / 1000 = **100 金/张** | youyou.mint L56/57 | 若货币为金币 |
| 官方历史（注释块） | 2000 / 6 = **约 333.33 / 张** | pierrick.mint L587–L588（整块在 `/* */` 内，未启用，属官方历史口径） | 官方价 |
| 官方 85101 | **5000 / 件** | itemdb `Price_Buy=5000` | 官方标价 |
| 官方 63736（10 张档） | 5000×10 = **50000** | DungeonLobbyRock count:10 | 官方价×数量 |
| 官方 63001/91122 | 5000 / 张 | itemdb Price_Buy | 主流档 |
| 本服全店 ratio 区间 | 0.38 ~ 2,000,000 | E05 校准表 | 说明本服定价自定义，官方价只能当锚点 |

## 4 可写入结论 / 不可写入结论

**可写**：
1. 85033 与 85034 的 itemdb 定义在三套基线中完全一致，不存在重复节点。
2. 85033/85034 在现役配置中被两家商店以完全相同参数售卖（youyou L56/57、shangdian L47/48）。
3. 85101 的 Category 同时含城市与地下城令牌，且客户端描述写明可到未到访地点。
4. 85101 在全服脚本中 0 引用，当前无任何投放渠道。
5. 1000 张 / 100000 的挂法来自原版 `data_2025原版` shangdian.mint L224/L225，不是本轮之前临时调价。
6. 40000019 是「技能 F 级激活币」，不是蜜蜡翅膀，注释误标在原版既有。

**不可写（本轮明确不写）**：
- ✗「已经在游戏内实测过城市/地下城分支」——未做任何实机测试，一律 NOT TESTED。
- ✗「100 金/张 就是金币」——货币单位未静态确证（BLK-01）。
- ✗「1000 张一定能一次买进包」——`count` 与 `Bundle_Max` 边界行为未实测（BLK-07）。
- ✗「63027 可以跨服」——仅有令牌层差异，行为未证（BLK-05）。
