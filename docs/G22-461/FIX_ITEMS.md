# G22-461 修复项清单（候选，未部署）

状态口径：`CANDIDATE / NOT DEPLOYED`（生产零写入）；运行期效果 `NOT TESTED`（需部署+重启+实机）。
来源审计：`D:\G22_CENTER\06_Documentation\G22-318\G22-318_审计清单.csv`（17 处 P1），本轮逐函数核对生产现役代码（2026-12-29）均仍存在缺陷。

## 一、已给出候选修复（14 处 P1 + 1 处 P3 配置）

| # | 审计序号 | 文件（ch1/house 同哈希） | 函数 | 根因（玩家可见后果） | 修复方式 | 修改位置（staged 行） | 影响范围 | 静态验证 |
|---|---|---|---|---|---|---|---|---|
| 1 | 126 | `data\script\Zhengzong\itemnpc\peelspecial.mint` | `onPeelSpecial` | 先删 50002006，再 `AddItemEx(40101007)` 且直接 `SetExtraDesc`：满包时令牌消失且可能空对象异常 | 先建后判空，失败 EndTalk 且不扣令牌 | L103-105 → 105-108 | 武器特殊改造抽离 | verify PASS；括号平衡；diff 仅 1 hunk |
| 2 | 121 | `data\script\Zhengzong\castlenpc\tailormgr.mint` | `OnExchange` | 两种材料按倍数先扣，`AddItemEx` 不判空；且 L349 把 `_needitemid2` 误写成 `_needitemid1` | 先建后判空；L349 改为校验材料2 | L348-355 | 城堡裁缝制作 | 同上 |
| 3 | 118 | `data\script\Zhengzong\jinjienpc.mint` | `OnWeapon` | 硬币先扣；石/武器/附赠武器 `AddItemEx` 不判空，满包丢失硬币 | 先建后判空（含附赠品回收），成功后才扣硬币 | L540-556 | 骑士团武器兑换 | 同上 |
| 4 | 119 | `data\script\Zhengzong\jinjienpc.mint` | `OnRelic` | 硬币先扣，圣物 `AddItemEx` 不判空 | 先建后判空，成功后才扣硬币 | L647-648 | 骑士圣物兑换 | 同上 |
| 5 | 18 | `data\script\dungeon2\comTotem.mint` | `onOpenBox` / `onCreateTotem` | 先 `onCreateTotem` 后无条件删箱，内部不判空；满包箱没了图腾也没；溢出转水晶/重复转书两分支同样先加后删箱 | `onCreateTotem` 判空；三处添加先判空成功后再删箱；失败提示且不删箱 | L466-471, L494-504, L510 | 副本骑士箱开箱 | 同上 |
| 6 | 103 | `data\script\Event\Skill\Skill50063.mint` | `BondingCharacter` | 先删 52162；双方 `AddItemEx` 不判空即 `SetExtraDesc`：任一方满包令牌丢失或空对象异常 | 先建两枚吊坠并判空；成功才删 52162；绑定流程失败回收已建吊坠 | L65-88 | 经验链接技能（50063） | 同上 |
| 7 | 110 | `data\script\Zhengzong\duanzaoshi.mint` | `ComposeGem` + `PlayerAddGem` | 金币一次先扣；循环内宝石先删、产物不判空；`PlayerAddGem` 为 void 无失败反馈 | 逐次事务：先建产物并判空，成功才扣本次金币+双宝石；失败 break 保留剩余；`PlayerAddGem` 改为 int 返回并判空 | L219-236, L241-260 | 锻造师宝珠合成/强化 | 同上 |
| 8 | 111 | `duanzaoshi.mint` | `OnPomieLevel` | 强化石先扣，升级后新装备 `AddItemEx` 不判空即 `SetU32` | 先建后判空，成功才扣材料 | L780-786 | 破灭系列武器升级 | 同上 |
| 9 | 112 | `duanzaoshi.mint` | `OnDuoheLevel` | 三种材料先扣，新装备不判空 | 同上 | L916-928 | 多河武器升级 | 同上 |
| 10 | 113 | `duanzaoshi.mint` | `ForgeAccKnight` | 四种材料先扣，产物不判空 | 同上 | L1229-1236 | 神圣骑士套锻造 | 同上 |
| 11 | 114 | `duanzaoshi.mint` | `ForgeArmor51` | 三种材料先扣，产物不判空即 `TransferMetalware` | 先建后判空，成功才扣材料 | L1440-1456 | 防具锻造（带附加装备） | 同上 |
| 12 | 115 | `duanzaoshi.mint` | `ForgeArmor41` | 四种材料先扣，产物不判空 | 同上 | L1565-1570 | 神圣骑士套锻造（41 分支） | 同上 |
| 13 | 116 | `duanzaoshi.mint` | `CraftWeapon` | 材料先扣，产物不判空即 `SetString/SetU16` | 先建后判空，成功才扣材料 | L1611-1620 | 湮灭武器系列合成 | 同上 |
| 14 | 117 | `duanzaoshi.mint` | `OnWeaponForge` | 三种材料先扣，产物不判空即 `SetString` | 同上 | L1785-1800 | 武器锻造 | 同上 |
| 15 | G419-05 | `data\db\FieldQuestServer.xml`（ch1/house 同哈希 `B37DBC9E…`） | zone1/zone2 | `Sequence="Raid_Fianna_seq1.mint;"` / `Raid_Gemini_seq1.mint;` 尾部分号，与其余 19 条不一致，疑似导致野外首领开场序列脚本名匹配失败 | 删掉两个尾分号（仅 2 字节/文件） | L31-32 | 野外首领 深渊德鲁伊 / 双子座 | XML 解析 PASS，21 个 QuestZone，Sequence 全无尾分号 |

> 说明：所有 `duanzaoshi.mint` 与 `peelspecial.mint`、`Skill50063.mint` 为 UTF-16LE+BOM（保留）；`jinjienpc.mint`、`tailormgr.mint`、`comTotem.mint` 为 UTF-8+BOM（保留）；`FieldQuestServer.xml` 为 UTF-16LE+BOM + LF（保留）。CRLF 换行保持不变。

## 二、本轮明确不改（3 处 P1，原因可复核）

| 审计序号 | 文件::函数 | 为什么不动 | 下一步 |
|---|---|---|---|
| 17 | `dungeon2\comReward.mint::RewardMessage` | 发奖用 `AddItemWithEffect(...)`（全库 448 处均未接收返回值，返回类型/满包语义 UNKNOWN）；且 1091-1092 为“同 classid 先删钥匙再加带 lock 钥匙”，用 `RemoveItemCls` 无法区分新旧钥匙，直改可能误删新钥匙 | 需反汇编/运行期确认 `AddItemWithEffect` 返回值与 `lock:chest` 机制后再修（BLOCKED） |
| 21 | `Event\prop_event.mint::OnExchangeWishToGift` | 4 个分支发奖分别用 `DoStript("additemex(...)")` 与 `RcvItemWithRewardView(...)`，二者返回值语义均 UNKNOWN（全库无赋值用法），无法做可靠的先建后扣/回补 | 需 API 语义取证；另活动分支本身受 `IsCurrentEvent` 开关控制，当前是否开启未核（NOT TESTED） |
| 123 | `Zhengzong\itemnpc\effecttool.mint::UpdateTool` | 先 `RemoveItemCls(30000011)` 再 `AddItemEx("id:30000011", false)`：删除动作本身已释放 1 格，满包失败概率本就低；且新旧同 classid，先加后删会被 `RemoveItemCls` 误删新手册，旧书引用也无法安全取得 | 降级为“待实机/反汇编确认”，不盲改（NOT TESTED） |

## 三、设计取舍（统一说明）

- 统一采用“**先 AddItemEx → 判空 → 成功才扣材料**”。代价：当背包只差“扣材料后才会腾出的格子”时，玩家会先收到“背包已满”，腾格子后可重试；**不会发生资源丢失**。相比“先扣后发”，这是安全性优先的保守取舍。
- 失败提示统一使用简体中文 `"背包已满"`（`EndTalk` 或 `ShowTalkMessage`/`ShowCaptionEx`，与所在函数原用法一致）。韩服/美服提示分支未扩展。
- `duanzaoshi OnDuoheLevel` 删除了一处无害空行；其余上下文原样保留。
- 无新增外部依赖、无新脚本文件、无新增道具/配置项；不改任何数据库、商城、`youyou.mint`、`shangdian.mint`、保护账号。
