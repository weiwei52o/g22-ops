# G22-461 口径更正与过程记录（CORRECTION_LOG）

日期：2026-12-29；范围：G22-461 第一轮排查与候选修复；性质：只读生产 + 交付目录内产物。

## 1. 既有结论口径校正（复核时请注意）

| 项 | 旧口径 / 曾疑似未闭环 | 本轮实测（2026-12-29） |
|---|---|---|
| G22-317「背包满先扣后发」3 处补丁 | 部分旧文档写“staged 未上线” | `07_Deploy\G22-317\apply_20261224_144645.log` 已有部署回执；本轮不在 P1 清单内，不重做 |
| G22-318 P1=17 处 | 2026-12-23 审计结论 | 本轮逐一读取 6 个现役脚本：17 处缺陷代码**全部仍在**（生产哈希与审计时逐字节可比：duanzaoshi `FA6B0CF4…`、jinjienpc `8DF46965…`、tailormgr `90EA7F39…`、effecttool `0B19F77C…`、peelspecial `A068CD31…`、comReward `9DF69DEF…`、comTotem `5359E935…`、prop_event `AEB15E7E…`、Skill50063 `7C65B3D8…`；ch1/house 全同哈希） |
| 9 个 NPC `failed to enter region 22` | 曾疑似新缺陷 | 台账 TODO-20261224-010 / CHG-20261129-015 已定性 P3（两服一致、母本带入、需实机确认后定坐标），不重报、不盲迁 |
| G419-05 `FieldQuestServer.xml` 尾分号 | G22-419 列 P3、建议批次一，未修 | 本轮复核仍为 `Raid_Fianna_seq1.mint;` / `Raid_Gemini_seq1.mint;`（ch1+house 均 `B37DBC9E…`），已列出候选修复 |
| G22-432R-4 之后 | 萌新接待员名称与记录书经验文本已部署（2026-12-27） | `NpcInfo.xml` 7303 = `_LT[xml.npcinfo.469]`、`NpcInfo.xml` 1,078,254 B `15A6D393…`，本轮未触碰 |

## 2. 对 G22-318 修复建议的实施细化

1. **tailormgr.mint L349 字段笔误**：审计 `修复建议` 提到“同时修正 L349 判定字段”，本轮核实原代码为 `GetItemNoWithClassId(_needitemid1) < _usecount2`，已改为 `_needitemid2`。
2. **duanzaoshi.mint `ComposeGem` / `PlayerAddGem`**：审计笼统建议“先建后扣或失败回退”。本轮细化为：
   - 原实现一次性预扣 `_needcoin = _usetimes * _needcount` 且循环内先删双宝石；
   - 改为**逐次事务**：每次迭代先创建产物并判空，成功才扣该次 `_needcount` + 双宝石；失败 `break` 保留剩余金币/宝石；
   - `PlayerAddGem` 由 `server void` 改为 `server int`（唯一调用点即 `ComposeGem`，已全文件检索确认），失败返回 0、成功 1。**这是本轮唯一改签名的函数，复核请重点看。**
3. **jinjienpc.mint `OnWeapon`**：原“附赠武器（10020105/10020106）与主武器”顺序保留为“先附赠、后主武器”；新增 `_extraok` 标记，若主武器失败且附赠品已建，则 `RemoveItemCls(_extraid, 1)` 回补（原条件保证追加前持有数为 0，回补安全）。
4. **统一取舍**：所有修复均改为“先建→判空→成功才扣”。相比原逻辑，极端满包（仅靠扣材料腾格）时玩家会先被提示“背包已满”而保留资源，可腾格重试，不会丢资源。

## 3. 与 G22-318 审计的差异（定性修订）

| 审计序号 | 文件::函数 | 旧定性 | 本轮定性 | 原因 |
|---|---|---|---|---|
| 17 | `dungeon2\comReward.mint::RewardMessage` | P1，套同一范式 | **BLOCKED（暂不修）** | 发奖 API `AddItemWithEffect` 全库 448 处均未接收返回值，返回类型/满包行为 UNKNOWN；且 1091-1092 同 classid 删旧加新，`RemoveItemCls` 无法区分新旧钥匙 |
| 21 | `Event\prop_event.mint::OnExchangeWishToGift` | P1，DoStript 改 AddItemEx | **BLOCKED（暂不修）** | `DoStript("additemex(...)")` 与 `RcvItemWithRewardView` 返回值均 UNKNOWN（全库无赋值用法），无法可靠回补/判空 |
| 123 | `Zhengzong\itemnpc\effecttool.mint::UpdateTool` | P1，先建后判空 | **NOT TESTED（暂不修）** | 先删后加同 classid `30000011`，删除本身已释放 1 格；先加后删会被 `RemoveItemCls(30000011)` 误删新手册，旧引用无法安全取得 |

## 4. 边界与生产零写入证明

- 生产目标文件共 14 个（7 文件 × ch1/house），改前实测哈希见 `evidence\PROD_BASELINE_SHA256.csv`；
- `tools\verify.ps1` 运行结果：`54 PASS / 0 FAIL`，且 7 个 ch1 文件现役哈希 = 改前基线；
- `apply.ps1` / `rollback.ps1` 仅执行默认 DryRun（无 `-Apply`），日志见 `logs\apply_dryrun.log`、`logs\rollback_dryrun.log`；
- 未运行 BAT/CMD、未启停服务、未进游戏、未碰数据库/商城/youyou.mint/shangdian.mint/保护账号；
- 未移动/覆盖 G22-460、G22-460R-1 或任何既有提交与 tag；未使用 force/amend/rebase/reset。