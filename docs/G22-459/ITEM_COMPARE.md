# G22-459 ITEM_COMPARE — 四件物品差异表

数据来源：`Production\GameServer64_ch1\data\db\itemdb.xml`（SHA256 `94B0E7FC…C021`），逐字段取自 `evidence/E02_itemdb_nodes.txt`；文本取自 `evidence/E06_client_text.txt`。
所有字段值均为 itemdb 原始值，未做任何改写。

## 1 主表（本轮四个目标 ID）

| 字段 | 85033 城市版 | 85034 地下城版 | 85101 优质版 | 63027 经典版 |
|---|---|---|---|---|
| Text_Name0 | Beeswax Wings | Dungeon Beeswax Wing | Premium Beeswax Wing | Beeswax Wings |
| Text_Name1 键 | 20464 蜜蜡翅膀 | 20465 地下城蜜蜡翅膀 | 40312 优质蜜蜡翅膀 | 18977 蜜蜡翅膀 |
| Text_Desc1 键 | 23131 | 23132 | 40316 | 21650 |
| 描述要点 | 城镇，只能去**已到访**城市，不可带组队 | 地下城入口，只能去**已到访**地下城，不可带组队 | 城镇**或**地下城，**未到访也可** | 城镇，只能去已到访城市，不可带组队 |
| Category | `/usable/warp_scroll/beeswax_wings/expiring/writelog_use/notTransServer/` | `/usable/no_hotkey/writelog_use/expiring/warp_scroll/dungeon_select/notTransServer/` | `/usable/warp_scroll/beeswax_wings/expiring/writelog_use/notTransServer/no_hotkey/dungeon_select/` | `/usable/warp_scroll/beeswax_wings/expiring/writelog_use/` |
| XML（客户端脚本） | `onuse_client="prepareskill(50003)"` | 同左 | 同左 | 同左 |
| 服务端 `onuse` | 无 | 无 | 无 | 无 |
| Attr_ActionFlag | **3** | **3** | **1** | **1** |
| Attr_Type | 1000 | 1000 | 1000 | 1000 |
| Price_Buy | 0 | 0 | **5000** | 0 |
| Price_Sell | 0 | 0 | 0 | 0 |
| Bundle_Type / Bundle_Max | 1 / **1000（可叠）** | 1 / **1000（可叠）** | 1 / 0（不可叠） | 0 / 0（不可叠） |
| Inv_XSize × YSize | 1×3 | 1×3 | **1×2** | 1×3 |
| File_InvImage | item_goddess_wing_2 | item_dungeon_wing | item_goddess_wing_2 | item_goddess_wing_2 |
| File_FieldMesh | item_goddess_wing | item_dungeon_wing_i | **item_dungeon_wing_i** | item_goddess_wing |
| App_Color1/2/3 | 12/0/0 | 12/12/12 | 41/41/41 | 12/0/0 |
| Food_* 字段 | 无 | **有**（BlockUseFlag=true, Type=13, Amount=1） | 无 | 无 |
| SmartSearchFlag | 无 | 无 | `china;` | 无 |
| AuctionSearchFlag | 无 | 无 | 无 | `korea;china;usa;taiwan;` |
| Locale 限定 | 无 | 无 | 无 | 无 |
| expire 字段 | **无** | **无** | **无** | **无** |

## 2 Category 令牌级对照（服务端可解析令牌，见 `evidence/E04_servers_category_tokens.txt`）

| 令牌 | 85033 | 85034 | 85101 | 63027 | 服务端令牌存在性 |
|---|---|---|---|---|---|
| WARP_SCROLL | 有 | 有 | 有 | 有 | 存在（宽串索引 9014） |
| BEESWAX_WINGS | 有 | — | 有 | 有 | 存在（6603） |
| EXPIRING | 有 | 有 | 有 | 有 | 存在 |
| WRITELOG_USE | 有 | 有 | 有 | 有 | 存在 |
| NOTTRANSSERVER | 有 | 有 | 有 | **—** | 存在 |
| DUNGEON_SELECT | — | 有 | 有 | — | 存在（6988） |
| no_hotkey | — | 有 | 有 | — | 未见同名宽串（`[BLOCKED]`，可能仅客户端使用） |

## 3 差异结论

1. **功能差异的唯一静态载体是 Category 与描述文本**：四件的 XML 脚本完全相同（`prepareskill(50003)`），服务端无 `onuse`。因此"城市/地下城/优质/经典"的差别**不可能写在服务端脚本里**。
2. **`notTransServer` 是 63027 与其余三件的结构性差异**（唯一不含该令牌者）。令牌在服务端存在，故"经典版可跨服/自由交易"有令牌层支撑；但行为未证 → `[推断]`。
3. **`dungeon_select` 是 85034/85101 的共有令牌**，85033/63027 不含。这是"是否提供地下城列表"的静态分界。
4. **85101 的差异化还体现在价格与图鉴**：`Price_Buy=5000`（四件中唯一非 0）、`SmartSearchFlag="china;"`（唯一）、`Bundle_Max=0`（不可叠）、`Inv 1×2`（更窄）。
5. **85033/85034 可叠 1000 是现网售卖配置的前提**：`youyou.mint` L56/L57 用 `count:1000`，与 `Bundle_Max=1000` 一致；85101/63027 若用同样写法会因不可叠而**一次只发 1 件**（`[推断]`，未实测）。
6. **`Attr_ActionFlag` 3 vs 1 的语义未证**：属性名已在 `StandardD64.dll` 属性表中确认（`Attr_ActionFlag` → struct 字段 `dwAttrActionFlag`），但**取值含义（3/1 分别代表什么）没有任何可读证据** → `[BLOCKED]`。不得写"ActionFlag=1 表示不可叠/一次使用"之类推断。
7. **85034 的 `Food_*` 字段**（`Food_BlockUseFlag=true`、`Food_Type=13`、`Food_Amount=1`）在其它三件均无。`Food_BlockUseFlag=true` 按命名意为"禁止食用"，但实际是否影响使用流程 → `[BLOCKED]`。
8. **`no_hotkey`** 只在 85034/85101 出现，疑似"不占快捷栏"，服务端未搜到同名宽串 → 更可能只被客户端读 → `[BLOCKED]`。

## 4 家族横向（458 已锁定，作对照用，未重新采集）

蜜蜡翅膀家族 19 ID：`63027 63038 63042 63072 63081 63294 63494 85025 85026 85033 85034 85101 85533 85534 85589 85597 85627 90600 95067`。
按 Category 族：含 `beeswax_wings` 11 个；含 `dungeon_select` 7 个 ID（8 节点，85534 双节点）；`95067` 圣域蜜蜡翅膀（quest_item/not_dropable）；`90600` 蜜蜡原料（食材，Price_Buy=500，可叠 100）。
→ 说明 `prepareskill(50003)` 这批 ID 是"同一动作 + 不同令牌/描述"的家族，85033/85034 并非特殊件。

## 5 不可写成结论的项（再次声明）

- 不能写「85033 已在游戏内实测只开城市列表」：属 C 类实机项，本轮 NOT TESTED。
- 不能写「85101 已在游戏内实测未到访也能去」：描述文本非行为证据，NOT TESTED。
- 不能写「63027 已在游戏内实测可跨服」：`notTransServer` 缺失只是令牌级差异，NOT TESTED。
- 不能写「ActionFlag=3 表示可叠」：`Bundle_Max` 才是叠加字段，`ActionFlag` 语义未证。
