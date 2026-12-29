# G22-459 TEST_BOUNDARY — 静态 / 离线 / 实机 验证边界

本文件把本轮所有结论按"能被什么手段证明"分层。**A、B 类结果一律不得冒充实机测试 PASS。**

## A 类：静态代码/数据可确认（本轮已实测，证据齐全）

| # | 断言 | 证据 | 状态 |
|---|---|---|---|
| A01 | itemdb 现役文件唯一，44,076,995 B，SHA256 `94B0E7FC…C021` | E01 | PASS |
| A02 | 85033 / 85034 / 85101 / 63027 各只有 1 个节点，无重复定义 | E02 | PASS |
| A03 | 四条节点 XML 字段完全相同：`onuse_client="prepareskill(50003)"` | E02 | PASS |
| A04 | 全库 `onuse=` 计数 0，`onuse_client=` 计数 1,049 | E02 | PASS |
| A05 | `SkillID=50003` 唯一定义 = `Hidden TownBack`，SkillCategory 51，IsHidden=True | E03 | PASS |
| A06 | 50003 中文名"回城隐藏技能"（SkillInfo.china.txt L46/L202） | E03 | PASS |
| A07 | `SkillLevelDescription.xml` 中无 50003 节点（0 命中） | E03 | PASS |
| A08 | `prepareskill(50003)` 全库出现 80 次，为第 4 高频参数 | E02 | PASS |
| A09 | `StandardD64.dll` 含宽串 `prepareskill` 与 `MC_CL_PREPARESKILL_REQUEST/COMMAND/REPORT` | E04/E07 | PASS |
| A10 | `StandardD64.dll` 含宽串 `WARP_SCROLL`/`BEESWAX_WINGS`/`DUNGEON_SELECT`/`WRITELOG_USE`/`NOTTRANSSERVER`/`EXPIRING` | E04 | PASS |
| A11 | `StandardD64.dll` 含 itemdb 路径令牌 `data/db/ItemDB.xml`、节点名 `Mabi_Item`/`items` | E04 | PASS |
| A12 | `StandardD64.dll` 含属性名字面量表（`Text_Name0`…`Attr_ActionFlag`…`Inv_XSize`），与 struct 字段名并列（`dwAttrActionFlag` 等） | E04 | PASS |
| A13 | 存在 symbol `CItemDescription::GetItemDescription(u32)` / `CheckFastStringID(...,SItemDBDesc::Value)` / `IsItemExist(u32)` | E05 | PASS |
| A14 | 存在 symbol `IStateMgr::IsWarpScrollEnabled()` | E05 | PASS |
| A15 | 存在 symbol `stdapi_OpenTravelerMemo(u64, const wstring&)` 与 `AUcharacter_opentravelermemo(2)` | E05 | PASS |
| A16 | 存在 symbol `OnWarpProcessRequestEx(CMessage&)`、`EWarpErrorCode` | E05 | PASS |
| A17 | 存在 symbol `IItem::IsExpired(u64)` / `SetExpireTime(u64)` / `CalcDailyExpire()` | E05 | PASS |
| A18 | itemdb 属性令牌表中**没有** Expire 类属性名；四件也均无 expire 字段 → 期限为运行时写入 | E02/E04 | PASS |
| A19 | 服务端本地化存在 townback 使用条件消息族（`msg.townback_cannot_expired`、`useitemtownbackuse.1..15`、`.invalid_region_group`、`msg.townbackuse_ask_partyback`） | E10 | PASS |
| A20 | 服务端脚本层（Event\Skill 2 件、Zhengzong\enternpc 10 件）对 50003 命中 0 | E09 | PASS |
| A21 | 85033/85034 在 `youyou.mint` L56/L57 以 `count:1000 price:100000` 售卖 | E09 | PASS |
| A22 | 客户端文本键 20464/20465/40312/18977 与描述 23131/23132/40316/21650 全文 | E06 | PASS |
| A23 | `Client.exe` 无任何相关可读字符串（ASCII 234,777 条命中 0；宽串 24 条） | E08 | PASS |
| A24 | Production 关键件哈希与采集时一致，无写入 | E01 + check.ps1 | PASS |

## B 类：可通过离线数据或模拟验证

| # | 断言 | 本轮状态 |
|---|---|---|
| B01 | 四件字段级差异表（含 Category 令牌集合） | **已做**（离线数据核对，见 ITEM_COMPARE.md），属 A 类证据整理 |
| B02 | 家族 19 ID 的令牌族一致性 | 复用 458 数据，未重新采集 → 记 `未重做` |
| B03 | 用离线模拟器复现"使用 85033 → 打开城市列表" | **NOT TESTED**（无模拟器、无隔离实例，本轮亦禁止启动任何实例） |
| B04 | 用离线脚本重算 `Bundle_Max` 与 `count` 的叠加结果 | **NOT TESTED**（不写生产、不做发放模拟） |

> 口径说明：B 类本轮**只完成了"离线数据核对"，未进行任何运行期模拟**。凡是需要程序运行才能得到的结论，一律归 C 类并记 NOT TESTED。

## C 类：必须实际运行服务器才能确认（本轮全部 NOT TESTED）

| # | 待验证项 | 状态 |
|---|---|---|
| C01 | 85033 使用后旅行手册只列"已到访城镇"，未到访不可选 | NOT TESTED |
| C02 | 85034 使用后只列"已到访地下城入口" | NOT TESTED |
| C03 | 85101 可列城镇+地下城，且未到访地点可选 | NOT TESTED |
| C04 | 63027 与 85101/85033 的实际列表差异 | NOT TESTED |
| C05 | 使用是否消耗物品（一次一件）、是否有次数/冷却 | NOT TESTED |
| C06 | `expire` 的实际单位（10080=7 天 / 43200=30 天的分钟口径）与生效方式 | NOT TESTED（静态已证 itemdb 无此字段，单位不可从文件推出） |
| C07 | 过期后使用是否被 `msg.townback_cannot_expired` 拦截 | NOT TESTED |
| C08 | 影子世界 / 农场 / 船上 / 飞行中 / 运输模式 / 美容室 / 商区 逐条禁用是否生效 | NOT TESTED |
| C09 | `notTransServer`（跨服限制）是否对 85033/85034/85101 生效、63027 是否真可跨服 | NOT TESTED |
| C10 | 组队同移（`msg.townbackuse_ask_partyback`）由哪件触发 | NOT TESTED |
| C11 | 图标/模型在游戏内显示是否正常（458 仅证资源文件存在） | NOT TESTED |
| C12 | 使用失败时提示文本与 `useitemtownbackuse.N` 的对应关系 | NOT TESTED |

## 本轮禁止且未做的动作（自查）

- 未启动/停止/重启任何服务器；未执行任何 BAT / CMD / 启动脚本。
- 未连接生产数据库写入；未改 itemdb / mint / 客户端资源 / 生产配置。
- 未购买/发放/使用蜜蜡翅膀；未改价格、数量、上架状态。
- 未触碰账号 1111 / 123123；未进游戏；未申请扩大授权；未进入 G22-460。
- 未对 `NGServer64.aes` / `NGServer.aes` 做任何解密或内存 dump 尝试（仅记录其存在与体积）。
