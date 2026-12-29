# G22-459 蜜蜡翅膀上架前静态验证 — REPORT

- 任务编号：G22-459
- 任务上游：G22-458（已交付并复核，基线 HEAD `c0a7a4c8500b34093766b118f98b7bf9f215eae3`，tag `g22-458-final`）
- 采集环境：Windows 本机 `client:582478:4316053213289242`（DESKTOP-IAI62H7，用户 youyou，非管理员，pwsh 7.6.4）
- 本轮性质：**只读静态调查**。零生产写入、零服务启停、零 BAT 执行、未进游戏。
- 采集时间：2026-12-29（本地时区 Asia/Shanghai）

## 1 范围与对象

本轮验证四个物品 ID 的实际功能链路：

| ID | 名称（客户端文本表） | 定位 |
|---|---|---|
| 85033 | 蜜蜡翅膀 | 城市版（旅行手册·城镇） |
| 85034 | 地下城蜜蜡翅膀 | 地下城版（旅行手册·地下城） |
| 85101 | 优质蜜蜡翅膀 | 优质版（城镇+地下城，未到访亦可） |
| 63027 | 蜜蜡翅膀 | 经典版（无 `notTransServer`，可跨服族对照） |

四个 ID 的 itemdb 节点原文见 `evidence/E02_itemdb_nodes.txt`，客户端名称与描述全文见 `evidence/E06_client_text.txt`。

## 2 结论摘要（严格三层，不互相冒认）

### A 静态代码/数据可确认（有文件、行号、字节级证据）

1. **itemdb 现役唯一来源与哈希**：`Production\GameServer64_ch1\data\db\itemdb.xml`，44,076,995 B，SHA256 `94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021`（E01）。
2. **四个 ID 各自只有一个节点**，不存在重复定义（E02）。四条节点的 XML 字段**完全一致**：
   `XML="<xml onuse_client="prepareskill(50003)" />"`。
3. **itemdb 中不存在服务端 `onuse` 字段**：全文 `onuse=` 出现 0 次，`onuse_client=` 出现 1,049 次（E02）。即这四个物品**没有服务端脚本入口**，只有客户端脚本入口。
4. **`prepareskill` 是动作名，`50003` 是隐藏技能 ID**：
   - 服务端 `StandardD64.dll` 宽字串中存在小写动作名 `prepareskill`，以及消息族 `MC_CL_PREPARESKILL_REQUEST` / `MC_CL_COMMAND_PREPARESKILL` / `MC_CL_PREPARESKILL_REPORT`（E04/E05）。
   - `data\db\Skill\SkillInfo.xml` 中 `SkillID="50003"` 唯一定义：`SkillEngName="Hidden TownBack"`、`SkillCategory="51"`、`IsHidden="True"`、`DescName="TownBack_hidden"`（E03）。
   - 本地化 `data\local\xml\SkillInfo.china.txt` L46 = `回城隐藏技能`，L202 = `使用回城卷轴回到城镇时使用的隐藏技能`（E03）。
   → 因此 `prepareskill(50003)` 的静态语义是"准备隐藏回城技能"，属**回城/旅行手册传送**类动作，而非战斗技能。
5. **itemdb 由 `StandardD64.dll` 的 `core::CItemDescription` 单例加载**，可证 read site（E04/E05）：
   - 宽串路径令牌 `data/db/ItemDB.xml`；节点名 `Mabi_Item`、`items`。
   - 属性名字面量表（宽串连续块 [15856]…[15849] 等）：`Text_Name0`、`Text_Name1`、`Text_Desc1`、`DB_StoreType`、`Bundle_Type`、`Bundle_Max`、`Price_Buy`、`Price_Sell`、`Attr_ActionFlag`、`Attr_Type`、`Attr_Grade`、`Attr_RaceFilter`、`File_FieldMesh`、`File_InvImage`、`Inv_XSize`、`Inv_YSize`、`App_*`、`Food_*`、`Taste_*`，以及对应 struct 字段名 `dwAttrActionFlag`、`dwBundleType`、`strXML`、`cXMLData`。
   - 符号：`?GetItemDescription@CItemDescription@core@@QEAAPEBUSItemDBDesc@@K@Z`（按 ID 取描述）、`?CheckFastStringID@CItemDescription@core@@QEAA_NKW4Value@ID@SItemDBDesc@@@Z`（按属性名取字段值）、`?IsItemExist@CItemDescription@core@@QEAA_NK@Z`。
   → 结论：**itemdb 的 `Attr_ActionFlag`、`Bundle_*`、`Price_*` 等属性在服务端是"按名字面量读入"的**，不是靠字段名猜功能，而是有真实读取符号。
6. **Category 路径分量在服务端被解析成令牌**：`StandardD64.dll` 宽串中存在 `WARP_SCROLL`(索引9014)、`BEESWAX_WINGS`(6603)、`DUNGEON_SELECT`(6988)、`WRITELOG_USE`、`NOTTRANSSERVER`、`EXPIRING`，且与其它 item Category 令牌（`WAND`、`VEST`、`DUNGEON_PASS` 等）同处一个按名索引的令牌表（E04）。
   → 85033 命中 `BEESWAX_WINGS` 但不含 `DUNGEON_SELECT`；85034 含 `DUNGEON_SELECT` 但不含 `BEESWAX_WINGS`；即**两件物品在服务端可区分的唯一静态差异是 Category 令牌集合**（外加 `Food_*` 字段仅 85034 有）。
7. **传送相关服务端符号确实存在**（E05）：
   - `?IsWarpScrollEnabled@IStateMgr@core@@UEAA_NXZ`（旅行手册/传送卷可用状态门）
   - `?stdapi_OpenTravelerMemo@core@@YAX_KAEBV...@@@Z` 与动作结构 `AUcharacter_opentravelermemo` / `AUcharacter_opentravelermemo2`（服务端下发"打开旅行手册"角色动作）
   - `?OnWarpProcessRequestEx@IDiscipleTransformComponent@core@@UEAAXAEAVCMessage@mint@@@Z`（传送请求处理入口，接收 mint CMessage）
   - `?CheckEnableDGCWarp@IMyKnightsComponent@core@@MEBA_NAEAW4EWarpErrorCode@MyKnights@@_N@Z`（带错误码枚举的传送启用检查；`EWarpErrorCode` 存在）
8. **期限相关符号存在，但期限值不在 itemdb**（E04/E05）：
   - `?IsExpired@IItem@core@@QEAA_N_K@Z` / `QEBA_N_K@Z`、`?SetExpireTime@IItem@core@@QEAAX_K@Z`、`?CalcDailyExpire@IItem@core@@QEAAXXZ`。
   - 属性令牌表中**不存在** `Expire`/`ExpireTime` 之类的 itemdb 属性名；四个 ID 的节点也确实没有 expire 字段（E02）。
   → 静态结论：**物品期限是运行时由服务端写入 IItem 的，不是从 itemdb 读的**。
9. **服务端存在完整的"回城类物品使用条件"校验消息族**（E10，`data\local\code\skill.china.txt`）：
   `msg.townback_cannot_expired`（"不能够使用过了有效期限的物品。"，L760）、`msg.townbackuse_ask_partyback`（组队同步移动询问，L761）、`msg.townbackuse_ask_use`（L762）、`useitemtownbackuse.1`～`.15` 与 `.invalid_region_group`（L1286–L1301），覆盖：指定区域限定、船上、飞行中、影子世界、商区/商店内、农场、运输模式、组员运输中、美容室、其他传送进行中、新手限定、该场所无法使用、无效区域组。
   → 证明服务端对 townback 类物品**有逐条使用条件校验与失败提示**，其中包括**过期拦截**。
10. **服务端脚本层不参与这四个物品的功能实现**：`data\script\Event\Skill`（2 文件）与 `data\script\Zhengzong\enternpc`（10 文件）中对 `50003` 命中 0 条（E09）；四个 ID 中只有 85033/85034 出现在商城脚本 `youyou.mint` L56/L57（`id:85033 count:1000 price:100000` / `id:85034 ...`），那是**售卖配置，不是功能实现**（E09）。

### B 离线数据/模拟可验证（本轮**仅做离线数据核对，未做任何运行期模拟**）

- 已完成：四件节点字段级对照、Category 令牌集合对照、文本键与描述全文对照、与 458 家族 19 个 ID 的路径族对照（全部为静态数据核对，属 A 类证据的整理形态）。
- 未做：无模拟器、无隔离实例、无离线跑分，故"离线复现使用→传送"**未执行**，一律按 NOT TESTED 记录（见 `TEST_BOUNDARY.md` C 类）。

### C 必须实机运行才能确认（本轮全部 NOT TESTED）

- 使用 85033 是否只列出"已到访城镇"、使用 85034 是否只列出"已到访地下城入口"、85101 是否额外放开"未到访地点"。
- 使用后是否扣减物品、是否 1 次即消耗、是否存在次数/冷却。
- 7 天/30 天期限的**实际单位与生效方式**（10080/43200 的分钟口径来自 458 的公开资料推断，本轮无法用任何本地文件证实）。
- 过期后使用是否被 `msg.townback_cannot_expired` 拦截。
- 影子世界/农场/船上/飞行中/运输模式等逐条禁用是否对这四个 ID 生效。
- 63027/63494 的"组队一起移动"是否真会触发 `msg.townbackuse_ask_partyback`。
- 跨服限制（`notTransServer`）是否符合描述。

## 3 与 G22-458 的继承关系

| 项 | 458 结论 | 459 变化 |
|---|---|---|
| 85033/85034 是"该用的 ID" | 已证（名称/描述/资源全部命中） | 不推翻，继续证明"链路是否走得通" |
| 四件 Category 路径 | 已记录 | 新增：Category 令牌在服务端 `StandardD64.dll` 有对应宽串令牌，属可解析项 |
| `prepareskill(50003)` | 458 未定位语义 | **本轮新增定位**：50003 = Hidden TownBack（回城隐藏技能），`prepareskill` 有对应 `MC_CL_PREPARESKILL_*` 消息族 |
| 服务端是否读 itemdb 字段 | 458 未取证 | **本轮新增**：`CItemDescription` 按属性名读取，符号级可证 |
| expire 单位 | 458 为公开资料推断 | 本轮明确：itemdb 无 expire 字段，期限为运行时写入 → 单位问题降级为 BLOCKED |
| 客户端资源 | 458 已证 5 个 gfx 文件存在 | 不变；客户端**行为**分支仍不可读（E08） |

## 4 生产零变更声明

本轮全部操作为读取：`[IO.File]::ReadAllBytes` / `Get-FileHash` / `Select-String` / `Get-ChildItem`。
未写入 Production、未改 itemdb / mint / 客户端资源 / 配置、未改 ACL、未写数据库、未启停任何服务、未执行 BAT、未触碰账号 1111 / 123123、未进入 G22-460。
Production 关键件哈希在 `check.ps1` 中作为基线复核（itemdb、`StandardD64.dll`、`GameSystemD64.dll`、`SkillD64.dll`、`SkillInfo.xml`）。

## 5 回滚

本轮零生产变更，**无需回滚生产**。若发现误写或误操作：立即停止、不自行恢复生产、保留现场与哈希、等待幽幽批准（按任务卡第七节）。
交付目录内文件可整体丢弃：`D:\G22_CENTER\07_Deploy\G22-459\` 与仓库 `docs\G22-459\`。

## 6 待幽幽决策（本轮不自行决定）

1. 上架 ID 组合：建议 85033（城市）+ 85034（地下城）+ 85101（优质，5000 金定价为 itemdb 原值）；63027 因无 `notTransServer` 且含 `AuctionSearchFlag`，跨服/拍卖语义与现网不一致，建议仅作备选。
2. 售价与叠售：现网 `youyou.mint` L56/L57 仍是 `count:1000 price:100000`；`Bundle_Max=1000` 允许叠加，但 `Price_Buy=0`。
3. 是否要求实机验收（C 类全项）后再上架。

## 7 提交回执

见 `CHECK.log` 末尾「提交回执」段（三端 SHA 与 tag 指向）。
