# G22-459 CALL_CHAIN — 蜜蜡翅膀使用调用链与代码位置

本文件只写**有证据支撑的部分**，并把"证据到什么层级"逐段标注：
`[A]` 静态数据/符号可确认　`[推断]` 由多个 A 级事实间接推出　`[BLOCKED]` 关键环节无证据，不得当结论用。

环境事实：G22 服务端**没有源码**（`GameServer(x64).exe` 1,667,584 B + `StandardD64.dll` 21,319,168 B + `GameSystemD64.dll` 23,561,216 B + `SkillD64.dll` 18,066,944 B，均为 PE，无 `.pdb`）。因此"某字段在第几行被读取"无法给出，只能给到**符号名 + 字面量 + 模块 + 证据文件**这一层。

## 1 链路总览

```
客户端 itemdb 脚本字段 (XML 字段)
   XML="<xml onuse_client="prepareskill(50003)" />"        [A] E02
        │  客户端解析该字段并执行动作 prepareskill
        ▼
prepareskill(50003)  ── 50003 = SkillID "Hidden TownBack"（隐藏回城技能）   [A] E03
        │  客户端→服务端：MC_CL_PREPARESKILL_REQUEST                    [A] E04
        ▼
服务端技能准备：ISkillMgr::GetActionToPrepareSkill(EActionToPrepareSkill, u16, CMessage&)
                                                   [A] 符号存在 / [BLOCKED] 参数与分支未证 E05
        ▼
旅行手册打开：stdapi_OpenTravelerMemo(u64, const wstring&) + 角色动作
   AUcharacter_opentravelermemo / AUcharacter_opentravelermemo2          [A] 符号 / [推断] 与本链路相关 E05
        ▼
玩家在地图上选点（城镇 / 地下城入口，取决于物品 Category 令牌）
        │  可用性门：IStateMgr::IsWarpScrollEnabled()                    [A] 符号 E05
        │  [BLOCKED] 客户端如何按 BEESWAX_WINGS / DUNGEON_SELECT 过滤列表  E08
        ▼
传送请求处理：IDiscipleTransformComponent::OnWarpProcessRequestEx(CMessage&)   [A] 符号 / [推断] 为传送入口 E05
        │  失败码枚举 EWarpErrorCode 存在；CheckEnableDGCWarp(..., EWarpErrorCode&, bool)  [A] 符号 / [BLOCKED] 与该物品的关系
        ▼
结果落地：扣除/消耗物品、写使用日志（Category 令牌 WRITELOG_USE）        [A] 令牌存在 / [BLOCKED] 消耗实现
   过期拦截提示 msg.townback_cannot_expired（"不能够使用过了有效期限的物品。"）  [A] E10
   使用条件拦截 useitemtownbackuse.1..15 / invalid_region_group               [A] E10
```

## 2 逐段证据

### 2.1 入口：itemdb 的 XML 字段是客户端脚本，服务端无对应字段

- 四条节点均只有 `onuse_client`，全库 `onuse=` 计数 **0**、`onuse_client=` 计数 **1049**。
  证据：`evidence/E02_itemdb_nodes.txt`
- 含义：这四个物品**没有服务端 onuse 脚本**；"使用"的第一跳发生在客户端。
- `[A]`

### 2.2 动作名 `prepareskill` 与消息族

- `StandardD64.dll` 宽串（UTF-16LE）中存在：`prepareskill`（小写，与 itemdb 字段里写作的动词一致）、`MC_CL_PREPARESKILL_REQUEST`、`MC_CL_COMMAND_PREPARESKILL`、`MC_CL_PREPARESKILL_REPORT`。
  证据：`evidence/E04_servers_category_tokens.txt`、`evidence/E07_ascii_negative.txt`
- 同一模块 ASCII RTTI 串中存在 `?GetActionToPrepareSkill@ISkillMgr@core@@UEAA?AW4EActionToPrepareSkill@2@GVCMessage@mint@@@Z`、`?GetActionToPrepareSkill@ISkillHandler@core@@UEBA...`、`?GetLockTypePrepareSkill@CStateDescMgr@core@@...`、`?stdapi_GetPrepareSkillLockType@core@@YA...`。
  证据：`evidence/E05_server_symbols.txt`
- `[A]`：动作名、消息族、处理符号三者同名同域，itemdb 里写的 `prepareskill` 不是自造词，而是该引擎的既有动作。
- `[BLOCKED]`：`prepareskill` 的**具体实现在哪个函数体、如何路由到传送**，无源码/无 PDB 无法证明。凡"点开就是旅行手册"的说法属 `[推断]`。

### 2.3 50003 的身份（本轮最关键的新增定位）

- `data\db\Skill\SkillInfo.xml`：`SkillID="50003"` 唯一定义，`SkillEngName="Hidden TownBack"`、`SkillCategory="51"`、`IsHidden="True"`、`DescName="TownBack_hidden"`、`ImageFile="data/gfx/image/gui_icon_skill_000.dds"`。
  证据：`evidence/E03_skill50003.txt`
- 本地化：`SkillInfo.china.txt` L46 `回城隐藏技能`；L202 `使用回城卷轴回到城镇时使用的隐藏技能`。
- `SkillLevelDescription.xml` 中无 50003 节点（命中 0）→ 该技能**无等级/数值描述**，符合"隐藏动作技能"特征。
- itemdb 全库 `prepareskill(50003)` 出现 **80 次**，是第三高频参数（前列：`10004`=370、`50001`=105、`50010`=93、`50003`=80、`50002`=41），说明 50003 是"回城/传送类物品"共用动作，与 85033/85034/85101/63027 同族的大量翅膀/卷轴共用。
  证据：`evidence/E02_itemdb_nodes.txt`（Top20 分布）
- `[A]`

### 2.4 传送相关服务端符号

| 符号（ASCII 装饰名） | 出现模块 | 语义（按名字可读部分） | 层级 |
|---|---|---|---|
| `?IsWarpScrollEnabled@IStateMgr@core@@UEAA_NXZ` | StandardD64、GameSystemD64 | 状态机判定"传送卷是否可用" | A（符号存在）；语义推断 |
| `?stdapi_OpenTravelerMemo@core@@YAX_KAEBV...@@@Z` | StandardD64、GameSystemD64 | 服务端下发"打开旅行手册" | A |
| `AUcharacter_opentravelermemo` / `...2` | StandardD64 | 角色动作结构（下发到客户端播动作） | A |
| `?OnWarpProcessRequestEx@IDiscipleTransformComponent@core@@UEAAXAEAVCMessage@mint@@@Z` | StandardD64、GameSystemD64 | 传送请求处理（接收 mint CMessage） | A（符号）；与本物品关系推断 |
| `?CheckEnableDGCWarp@IMyKnightsComponent@core@@MEBA_NAEAW4EWarpErrorCode@MyKnights@@_N@Z` | StandardD64、GameSystemD64 | 带错误码的传送启用检查（MyKnights 组件） | A（符号）；`[BLOCKED]` 与本物品无关性未证 |
| `?SetExpireTime@IItem@core@@QEAAX_K@Z` / `?CalcDailyExpire@IItem@core@@QEAAXXZ` / `?IsExpired@IItem@core@@..._K@Z` | StandardD64、GameSystemD64、SkillD64 | 物品期限写入/每日结算/过期判定 | A |

证据：`evidence/E05_server_symbols.txt`

### 2.5 失败处理与限制（有本地化消息为证）

`data\local\code\skill.china.txt`（SHA256 `C8C8907A…4F4A`）：

| 行 | 键 | 文本（节选） | 说明 |
|---|---|---|---|
| L760 | `msg.townback_cannot_expired` | 不能够使用过了有效期限的物品。 | **过期拦截存在** |
| L761 | `msg.townbackuse_ask_partyback` | 要与周围的组队成员一起移动吗？ | 组队同移分支存在 |
| L762 | `msg.townbackuse_ask_use` | 真的要移动吗？ | 二次确认存在 |
| L1286 | `useitemtownbackuse.1` | 这个翅膀在指定的区域才能使用。 | 区域限定 |
| L1287–L1297 | `.2`–`.12` | 船上 / 未挖掘遗迹 / 飞行中 / 商区 / 影子世界 / 现在无法使用 / 农场 / 运输模式 / 组员运输中 / 美容室 / 其他传送进行中 | 逐条禁用 |
| L1299–L1300 | `.14` `.15` | 只有新手才可使用。 / 该场所中无法使用。 | 新手限定、场所限定 |
| L1301 | `.invalid_region_group` | 해당 지역으로는 이동할 수 없습니다. | 无效区域组 |

证据：`evidence/E10_townback_msgs.txt`
- `[A]`：这些消息键存在，说明服务端对 townback 类使用有完整失败分支与提示。
- `[BLOCKED]`：**哪个分支对应 85033/85034/85101/63027 中的哪一件、触发顺序如何**，无法从字符串证明。不得把"存在提示"写成"该物品已按此校验"。

### 2.6 服务端脚本层不参与

- `data\script\Event\Skill`（2 文件）与 `data\script\Zhengzong\enternpc`（10 文件）中 `50003` 命中 0 条。
- 85033/85034 仅在商城脚本 `youyou.mint` L56/L57 出现（`AddItemEx`，售价 100000、数量 1000），属售卖配置。
  证据：`evidence/E09_script_refs.txt`
- `[A]`：功能不在 mint 脚本层实现，改脚本无法改变使用行为；上架只影响"能否买到"。

### 2.7 客户端侧（链路的第一跳与 UI 过滤）

- 客户端文本表 `ItemDB.china.txt`（8,593,132 B，SHA256 `7446FC66…E926`）：
  名称 L16786 `20464 蜜蜡翅膀`、L16787 `20465 地下城蜜蜡翅膀`、L31364 `40312 优质蜜蜡翅膀`、L15304 `18977 蜜蜡翅膀`；
  描述 L19445（23131 城市版）、L19446（23132 地下城版）、L31368（40316 优质版"就算一次都未曾去过的地方也可到达"）、L17967（21650 经典版）。
  证据：`evidence/E06_client_text.txt`
- 图标/模型资源：458 已证 `gfx1_SQ.pack` 内 `gfx\char\item\mesh\item_goddess_wing.pmg`、`item_dungeon_wing_i.pmg`；`gfx2_SQ.pack` 内 `gfx\image\item_goddess_wing.dds`、`item_goddess_wing_2.dds`、`item_dungeon_wing.dds`（G22-458 E06）。本轮不重复解包。
- **客户端行为不可读**：`Client.exe` 19,628,592 B，SHA256 `188BFB0C…ED70`，ASCII 可读串 234,777 条但全部与关键字无关（`warp_scroll`/`beeswax`/`dungeon_select`/`prepareskill`/`TownBack`/`Traveler` 命中均 0），UTF-16 宽串仅 24 条。
  证据：`evidence/E08_client_binary.txt`
- `[BLOCKED]`：客户端如何按 `BEESWAX_WINGS` / `DUNGEON_SELECT` 决定旅行手册列表内容（城镇 vs 地下城 vs 全部），无法静态证明。这是 **85033 与 85034 行为差异的唯一候选解释**，但只是候选。

## 3 85033 与 85034 是否进入不同分支：结论

- **数据层**：两者 XML 完全相同（同一个 `prepareskill(50003)`），差异只有 Category 令牌集合（85033=`WARP_SCROLL+BEESWAX_WINGS`；85034=`DUNGEON_SELECT`）与 `Food_*` 字段（仅 85034 有 `Food_BlockUseFlag=true/Food_Type=13/Food_Amount=1`）。
- **服务端**：`BEESWAX_WINGS` 与 `DUNGEON_SELECT` 两个令牌都存在于 `StandardD64.dll` 的令牌表，说明服务端**有能力**区分；但没有任何证据表明哪段代码按这两个令牌分流。
- 判定：
  - `[A]` 两者可被服务端区分（令牌存在）。
  - `[推断]` 分支几乎只能发生在客户端 UI（因为服务端唯一入口 `prepareskill` 的参数相同）。
  - `[BLOCKED]` 具体哪一端过滤、过滤规则如何，未证。
- **不得写成的结论**：不得写"已验证 85033 只开城市、85034 只开地下城"。

## 4 与 85101 / 63027 的链路差异（静态）

- 85101：Category 同时含 `BEESWAX_WINGS` 与 `DUNGEON_SELECT`（令牌全集最宽）+ `Price_Buy=5000` + `SmartSearchFlag="china;"` + `Bundle_Max=0`（不可叠）。若客户端按令牌过滤，则理论上"城镇+地下城都放开"；但"未到访也可到达"这一条只能由目的地图鉴数据/服务端判定，**无静态证据** → `[BLOCKED]`。
- 63027：Category **不含 `notTransServer`**（全库四件中唯一），另含 `AuctionSearchFlag="korea;china;usa;taiwan;"`。`NOTTRANSSERVER` 令牌在 `StandardD64.dll` 存在 → "可跨服"差异有令牌层支撑；但**具体跨服行为未证** → `[推断]/[BLOCKED]`。
- 63027/63494 描述里"与组队成员一起移动"对应 `msg.townbackuse_ask_partyback`；触发条件（是否需要队伍、是否同地图）**无静态证据** → `[BLOCKED]`。
