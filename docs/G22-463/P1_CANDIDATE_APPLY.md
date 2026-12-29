# G22-463 P1_CANDIDATE_APPLY
## P1 候选修复包：部署 / 回滚步骤与验收清单（**本轮未执行**）

> 本文件是"给授权后用的操作手册"，不是执行记录。本轮**未部署、未启停、未进游戏**，生产文件哈希与取证时一致（见 `P1_CANDIDATE_MANIFEST.csv` 中 `RollbackEqualsProduction=True`）。

---

## 1. 部署范围（只有 4 个文件 = 2 个逻辑文件 × 2 个频道服）

| 目标服 | 目标路径（相对 `D:\G22_CENTER\01_Server\Production\`） | 候选件 |
|---|---|---|
| `GameServer64_ch1` | `data\script\dungeon2\comReward.mint` | `candidate\ch1\comReward.mint` |
| `GameServer64_ch1` | `data\script\Event\prop_event.mint` | `candidate\ch1\prop_event.mint` |
| `GameServer64_house` | `data\script\dungeon2\comReward.mint` | `candidate\house\comReward.mint` |
| `GameServer64_house` | `data\script\Event\prop_event.mint` | `candidate\house\prop_event.mint` |

**不覆盖**：`effecttool.mint`、`FieldQuestServer.xml`、`itemdb.xml`、`NPC.xml`/`Production.xml`/`ItemDropType.xml`、任何 `youyou.mint` / `shangdian.mint` / 商城文件、任何数据库。

## 2. 哈希基线

| 逻辑件 | 生产原件（Orig） | 候选（New） | 字节 |
|---|---|---|---|
| `comReward.mint` | `9DF69DEFCAC9051CC4E682EC63330679B91C82CB1639E37B7A62A935CEBD03AE` | `B587E702220DFDB4073ADF7BD6E20ECBBA115EEDEB61313988B8A159A6E11B45` | 40,581 → 41,487 |
| `prop_event.mint` | `AEB15E7EDE528C21761146CA224F4F02CAD1862F05F94973DF23BE7CB611C526` | `FE7F81EFA5921F105AEE47FEDE2F214060501FFBA8FCB2B2CEA025241A72C539` | 338,270 → 339,304 |

ch1 与 house 的源文件字节完全一致（见 `evidence/CANDIDATE_BUILD_STATS.csv`），两目录候选哈希相同。

## 3. 部署前置检查（任一不符 → 停）

1. 两频道服的 4 个目标文件 SHA256 必须**分别等于**上表 Orig 值；不等则说明生产已被改动，**停止**并回报。
2. 4 份回滚件（`rollback\ch1|house\*.mint`）哈希必须等于 Orig 值（已核 `True`）。
3. 确认候选件哈希等于 New 值（校验复制过程无损坏）。
4. 确认编码：`comReward` = UTF-8 with BOM + CRLF；`prop_event` = UTF-16LE BOM（`FF FE`）+ CRLF。**这两点必须保持，转码会直接报解析错误**。
5. 建议先做一次部署前快照（复制 4 个目标文件到带时间戳的目录并记哈希）。

## 4. 部署步骤

1. 停对应频道服（**属启停操作，必须由幽幽授权**）。
2. 用候选件覆盖 4 个目标文件（只覆盖这 4 个）。
3. 逐文件复核写入后 SHA256 = 上表 New 值。
4. 启动服务，观察启动日志是否出现 `.mint` 编译/加载错误（本轮修复是**行级改动**，`addItemEx`/`IsNull` 均为库内既有写法，理论上无编译风险）。
5. 执行 §5 的三项实机验收。

## 5. 实机验收（必须实机，不能用静态检查替代）

### V1 `comReward.mint` 分支①：已持有钥匙时再转换，背包满

| 项 | 内容 |
|---|---|
| 操作条件 | 角色已持有 1 把该钥匙；背包塞满（无空位）；再次触发钥匙转换 |
| 预期 | 提示"背包已满\n无法转换钥匙"；**旧钥匙被补回**（不加锁形态）；不残留"无钥匙"状态 |
| 失败判定 | 钥匙消失且无提示 / 提示后钥匙丢失 → 视为失败，按 §6 回滚 |

### V2 `comReward.mint` 分支②：铸造钥匙，背包满

| 项 | 内容 |
|---|---|
| 操作条件 | 背包无空位；持有足够材料（星辰矿石 40000041）触发铸造 |
| 预期 | 提示"背包已满\n无法铸造钥匙"；**材料一颗不扣** |
| 失败判定 | 材料被扣但无钥匙 → 失败，回滚 |

### V3 `prop_event.mint`：许愿签换礼，背包满

| 项 | 内容 |
|---|---|
| 操作条件 | 分别验证 30 张 / 15 张 / 30 张 / 50 张四个档位中的至少两档，背包无空位 |
| 预期 | 显示 `event.prop_event.299` / `event.prop_event.300` 对应提示；**许愿签一张不扣**；礼包不发放 |
| 成功路径 | 背包有空位时：礼包正常发放（带 `rewardview` 展示）、许愿签按档位扣除 |
| 失败判定 | 签被扣但无礼包 → 失败，回滚 |

> 四项"未证明语义"（U1–U4，见 `P1_API_EVIDENCE.md` §3）只能靠 V1–V3 实机判定；若 V1/V2/V3 全部通过，则 U1/U2 视为经验证；U3（`lock:chest` 产物是否与原 `AddItemWithEffect` 完全等价）需再单看一眼钥匙的锁标记。

## 6. 回滚步骤

1. 停对应频道服（需授权）。
2. 用 `rollback\<srv>\<file>.mint` 覆盖回去。
3. 复核 4 个文件 SHA256 回到 Orig 值。
4. 启动并确认日志无解析错误。
5. 在报告中写明"回滚完成 + 恢复后哈希"。

## 7. 已知行为变更（部署前必须知道）

| 变更 | 说明 | 玩家可感知 |
|---|---|---|
| 钥匙转换/铸造改为"先建后扣" | 成功时行为不变；失败时新增提示 | 是（新增失败提示） |
| 许愿签改为"先发奖后扣签" | 成功时行为不变（奖品仍带 `rewardview`） | 否（正常路径一致） |
| 分支④ 由 `RcvItemWithRewardView` 改为 `AddItemEx(... rewardview:true)` | 展示形态可能与原来略有差异 | 可能（见 U4） |

## 8. 本轮未做的事

- 未执行 §4 任何一步；未启停服务；未进游戏；生产 4 个目标文件的 SHA256 仍等于 Orig 值。
- 未生成部署脚本（本轮任务卡不含"部署准备"要求，仅要求出候选包与证据）。
