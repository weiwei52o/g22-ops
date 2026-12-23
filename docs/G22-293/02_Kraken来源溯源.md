# 02 `2200001Kraken` 来源溯源

- 对象：`2200001Kraken`（模板 + 脚本 + 注册 + 入口 + 门票 + 任务链）
- 上一轮结论：G22-292 判 **D（来源不明）**，理由"模板字段异常 + 脚本被 nxd 骨架替换 + 无官方对照"
- 本轮结论：**B 类 —— 官服原版 Raid 模板（A）+ 脚本被私服统一骨架替换（B）**，**不隐藏，保留现状**

---

## 1. 证据一：模板字段是完整官方 Raid 格式

`D:\G22_CENTER\01_Server\Production\GameServer64_{ch1,house}\data\db\GameQuest\ShadowMission\2200001Kraken.xml`（5,716 B，`F8020550D46A1C72DD0C5B8C7166E4644B765F805A8111B4FE7F8E05D69880C8`，双端同）

```xml
<header name="_LT[xml.quest.401144]" desc="_LT[xml.quest.401145]"
        questtype="raidmission" processtype="process_completly" activeness="true"
        noquit="true" expiretime="30" onadd="" sheettype="70501" price="0"
        memberlevelmin="0" memberlevelmax="0" membercountmin="1" membercountmax="16"
        level="3" dungeonid="2200001" entry_x="120000" entry_y="120000" entry_radius="200"
        dungeoncapacity="100" dungeonfog="false" desc_info="" partyquest="true"
        useregister="false" boardid="" stonehenge="" proceed_on_timeout="false"
        hideui="false" hidequest="false" hidecompleteview="false" hidecompletemsg="false"
        ignoreuserlevel="true" iconid="12" categoryid="5" />
```

逐字段对照官服 Raid 特征：

| 字段 | 值 | 说明 |
|---|---|---|
| `questtype` | `raidmission` | **Raid 专用任务类型**。41 本私服副本全部是 `shadowmission`；只有本文件与官方 7xxxxx 段用 `raidmission` |
| `partyquest` | `true` | 团队任务。41 本私服副本全部 `false` |
| `membercountmax` | `16` | 16 人 Raid 编制。41 本最大 8 |
| `level` | `3` | Raid 档位（三档难度体系），而私服副本统一 `level="11"` |
| `ignoreuserlevel` | `true` | 官方 Raid 的"忽略角色等级"开关，私服副本无此字段 |
| `noquit` | `true` + `expiretime="30"` | 不可中途退出 + 30 分钟限时，Raid 标准 |
| `categoryid` / `iconid` | `5` / `12` | 官方分类与图标编号；私服副本用 `iconid="26"` 且无 `categoryid` |
| `entry_x/y` + `entry_radius` | 120000/120000 + 200 | 官方 Raid 的"半径入场"写法；私服副本是精确点坐标 |
| `activeness` | `true` | 启用中 |

> 结论：**这套字段组合不可能是手写的**——41 本私服副本作者使用的是另一套固定 header（中文名、`level="11"`、`iconid="26"`、无 `categoryid`/`partyquest`/`ignoreuserlevel`）。2200001 的 header 与私服 41 本，在**每一个关键字段上都不同**，且每一项都指向官方 Raid。

---

## 2. 证据二：名称与描述走官方多语言键，且客户端中文表命中

| 键 | 服务端模板 | 客户端 `quest.china.txt` |
|---|---|---|
| `xml.quest.401144` | `name=` | **「克拉肯」** |
| `xml.quest.401145` | `desc=` | **「探索未知的海域中，发现一种特殊的生物…渔民称它为：克拉肯。因此我们需要身为骑士的米莱西安前往整治…」** |

- 客户端语言表路径：`D:\G22_CENTER\02_Client\Client\data\local\xml\quest.china.txt`
- 对照：5 本中的其余 4 本 + 41 本私服副本，`name` 全是**中文直写**，在 `quest.china.txt` 中 **0 命中**（G22-292 与 G22-293 均复核）。
- 结论：**只有 2200001 拥有官方翻译条目**，说明它的名字/描述是官方本地化产物，私服作者没有（也无需）自己写。

---

## 3. 证据三：世界变体按官方命名规范，且位于官方区域

```
<dungeon_group regionid="5037" variation="region_variation_2200001.xml" spawnpoint="uladh_main" extradropitemtablename="1">
    <dungeon id="2200001" script="2200001Kraken.mint"/>
</dungeon_group>
```
- 变体文件实际存在：`data\world\mnn_main_field\region_variation_2200001.xml`（3,724 B）
- `mnn_main_field` = **Mann 海域主地图**（官方区域），变体命名 `region_variation_<副本ID>.xml` 是官方 Raid 的标准做法（私服副本用的是通用 `region_variation_1.xml`）。
- `extradropitemtablename="1"` 也是官方 Raid 的独立掉落表开关。

---

## 4. 证据四：专职门票道具是官方条目（最强证据）

`data\db\itemdb.xml` L38205：
```xml
<Mabi_Item ID="40000045" DB_StoreType="2" Category="/item/shadowmission_pass/expiring/"
  Text_Name0="Mission Pass" Text_Name1="_LT[xml.itemdb.sq02220]" Text_Desc1="_LT[xml.itemdb.sq02221]"
  Bundle_Type="0" Bundle_Max="0" Price_Buy="20000" Attr_ActionFlag="5" Attr_Type="1000" Attr_Grade="0"
  File_FieldMesh="item_c3_uroboros03_i" File_InvImage="item_uroboros_pass_03"
  Inv_XSize="1" Inv_YSize="2" App_WeaponActionType="0" App_WearType="ss" ...
  SmartSearchFlag="china;" AuctionSearchFlag="korea;china;usa;taiwan;" />
```

客户端 `ItemDB.china.txt` 命中：
```
sq02220  克拉肯通行证
sq02221  完成G19并且累计等级达到5000级后，进入克拉肯场所需要使用到的通行证
```

四个不可伪造的特征：
1. **`Category="/item/shadowmission_pass/expiring/"`** —— 官方"影子任务通行证 / 会过期"分类目录，私服作者造不出这种分类路径；
2. **`File_FieldMesh="item_c3_uroboros03_i"` / `File_InvImage="item_uroboros_pass_03"`** —— **`uroboros`（乌洛波洛斯/巨蛇）官方美术资源命名**，与 G19 使徒主题一致；
3. **`AuctionSearchFlag="korea;china;usa;taiwan;"`** —— 官方**四服通用**拍卖行标记；
4. **描述原文写明「完成 G19 并且累计等级达到 5000 级」** —— 这是官方对 G19 使徒线的运营门槛，私服不可能自造这个数字组合并整条翻译。

> 这一条把 2200001 钉死在"官方 G19 使徒之后的额外关卡（ExtraStage）"位置。

---

## 5. 证据五：真实任务链（完成即扣门票）

`data\script\Korea\NPC\EmainMacha\subNPC\KnightSymbol.mint`（16,920 B，`C8636A9F…12489773`；中文 6 行 / **韩文 41 行**——韩文占绝对多数，是官方脚本被轻度汉化的特征）：

```
L143 / L166 / L185:  if (_shadowMission == 2200001) ...  player.RemoveItemCls(40000045, 1);
```

- 三个分支（三个难度档位）各扣 1 张通行证 → **官方"一次性门票"设计**；
- 该脚本在 `Korea\NPC\` 目录下，属官方 NPC 脚本树（不是私服的 `Zhengzong\` 树）；
- 说明：2200001 有**官方任务前置 + 官方 NPC 交代 + 官方门票消耗**完整闭环。

---

## 6. 证据六：脚本是唯一私服痕迹（也是唯一 B 点）

`data\script\dungeon2\2200001Kraken.mint`（47,952 B，`8B20ED925D29400C1DE3D900E958A964E89284AB33FE2A6BE47008AEB3E510A6`，双端同）

- 前 12 行与 14 本私服副本、与 2309xxx 四本**完全同构**：`SetManual()` + `AddPuzzle("puzzle_nxd.mint", 0, 0)` + `OverrideFunction("OnSpawnMonster","CompleteMission")`；
- 中文 32 行 / 韩文 15 行（中文占多数）；
- 结论：**私服作者把官方脚本替换成了全服统一的 `puzzle_nxd` 骨架**。这与 G22-292 对 14 本的判定一致（"壳是私服的，素材是官方的"）。

---

## 7. 已排除的两个误判点

| 疑似私服引用 | 实情 |
|---|---|
| `dungeon2\780501_G22_TwinPillar.mint` 引用 2200001 | 仅 **L3 注释**：`// 骨架参照 2000001DesertDragon.mint…双柱独立回调参照 2006001Perish / 2200001Kraken` → **无任何代码依赖**，我方副本只是"参照写法" |
| `dungeon2\comLotter.mint` L52 的 `2200001=1` | 是**道具 ID → 数量**的抽奖池表项（不同域的同名数字），与副本 2200001 无关 |

---

## 8. 分类与处置

### 分类：**B**
- 模板 / 注册 / 变体 / 门票 / 任务链 = **A（官服原版）**
- 脚本 = **B（被私服替换）**

### 处置：**不隐藏，保留现状**
1. 它是官服 G19 使徒主线后的正规额外关卡，与 14 本"私服原创壳"性质不同；
2. 隐藏（`activeness=false`）会让拿着官方通行证 `40000045` 的玩家无法进入、且 `KnightSymbol.mint` 的门票扣除逻辑失去对应副本，属于**破坏官服内容**；
3. 脚本虽被替换，但**没有纯净官方基线可比**：`D:\RE_Tools\_out\g258_official` 已判不可用（G22-291），母本 rar 未解包（8.5 GB），2019 官服资料判 D 级 —— 因此**不擅自重建脚本**，保留现状并在台账登记为"待未来有可信基线时再重建"。

### 遗留与风险
- **V0 未验**：未实机确认当前 `puzzle_nxd` 版脚本能否跑通 2200001（G22-292 已记录同一问题）。若玩家反馈进本异常，应视为"脚本被替换"的后遗症，而非副本本身问题。
- **feature 字段**：模板带 `feature="gfG19DiscipleExtraStage"`。服务端 `features.xml.compiled`（72,599 B）为二进制/压缩格式，无法文本检索该键（与 `mabinogi-dump-features-compiled` 经验一致）。因此**不能断言该 feature 已启用或已关闭**；本轮不据此做任何处置。
- 门票 `40000045` 的**发放点**本轮未穷举（不在任务范围）；若后续要让玩家实际能打克拉肯，需另立任务核查"通行证从哪来"。
