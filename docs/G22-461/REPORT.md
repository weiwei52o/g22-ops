# G22-461｜第一轮游戏功能排查与实质修复 · 交付报告

- 任务：G22-461 第一轮游戏功能排查与实质修复
- 日期：2026-12-29
- 执行机：DESKTOP-IAI62H7（唯一服务端 `D:\G22_CENTER\01_Server\Production`，ch1 + house）
- 交付目录：`D:\G22_CENTER\07_Deploy\G22-461\`
- **总体状态：`CANDIDATE / NOT DEPLOYED`（生产零写入、未启停、未运行 BAT/CMD、未进游戏）**
- 运行期状态：全部修复项 **`NOT TESTED`（需幽幽授权部署并实机确认）**

---

## 一、结论摘要

1. 本轮按任务书范围（NPC / 任务 / 地下城 / 物品 / 技能 / 宠物 / 传送 / 活动）复核既有审计与台账，确认：**G22-419 全项目静态普查 P0/P1 = 0**；9 个 `failed to enter region 22` NPC 属台账已定性的 P3 待实机观察项（母本带入、禁止跨城盲迁），**不当作新缺陷重报**；卡图缺失 `VIP/Invalid IP` 等既有无害噪音按既有口径不修。
2. 从既有未闭环缺陷清单中取当前仍然存在的 **17 处 P1「背包满先扣后发」**逐函数核对现场：17 处全部仍然存在。本轮给出 **14 处**可静态验证的候选修复（涉及 6 个脚本，ch1/house 各 1 份，共 12 个目标文件），并同时修复 G419-05（`FieldQuestServer.xml` zone1/zone2 `Sequence` 尾分号，2 个目标文件）。**合计 15 个修复项、7 个候选文件 × 2 服 = 14 个生产目标文件**。
3. 其余 3 处 P1（`comReward.mint::RewardMessage`、`prop_event.mint::OnExchangeWishToGift`、`effecttool.mint::UpdateTool`）因依赖返回语义 UNKNOWN 的 API 或同 classid 删除风险，**明确不盲改**，已写明阻塞原因与下一步（见 `FIX_ITEMS.md` 第二节）。
4. 候选包自带：字节级原始备份（`rollback\`，14 份）、`apply.ps1`（默认 DryRun，改前/改后双哈希断言+运行进程拦截）、`rollback.ps1`（默认 DryRun）、`verify.ps1`（只读校验 54 项 PASS / 0 FAIL）、负向控制证明篡改候选件会被校验拦截（FAIL，退出码 1）。
5. 生产目录：本轮**零写入**；`verify.ps1` 逐项确认 ch1 现役哈希 = 改前基线。

---

## 二、范围排查结果（按任务书优先检查范围）

| 范围 | 既有结论（来源） | 本轮复核 | 本轮处置 |
|---|---|---|---|
| NPC：对话/交互/入口/商店 | G22-419 静态无 P0/P1；9 个 `failed to enter region 22` NPC 为台账既有 P3（TODO-20261224-010：两服一致、母本带入、需实机确认可见性） | 日志与台账口径复核，未见新故障 | 不重报、不盲迁；需实机观察 |
| 任务：接取/推进/完成/奖励/断点 | G22-419：G419-01（780320 G21 梦魇）无母本 BLOCKED；G22-432R 系列：730320 任务板可见性/奖励待实机；FieldQuest 奖励常量 G22-315 已修 | FieldQuestServer.xml 尾分号仍在（G419-05） | 给出 G419-05 候选修复（删 2 个分号） |
| 地下城：入口/房间/BOSS/通关/奖励 | G22-388：385R 两件 + 4switch 六件已于 2026-12-26 授权部署；G22-419：DungeonDB 缺 6 脚本（3 个 Test + 731015 + 780320 + G2_37）均无母本判 BLOCKED | 未重跑全量，沿用已核结论 | 不恢复无母本内容；本轮修复 `comTotem.mint` 开箱（副本奖励链） |
| 物品：定义/使用/效果 | G22-318 审计：P1 先扣后发 17 处；G22-317 已部署 3 处（questnpc/effecttool 另一函数/invitation） | 17 处逐一读现役源码确认仍在 | 14 处候选修复；3 处写阻塞；`peelspecial/effecttool/tailormgr` 属物品使用链 |
| 技能/宠物 | G22-318 的 `Skill50063.mint::BondingCharacter` 属技能链接；宠物无新增确证失效 | 读现役源码确认缺陷仍在 | 给出 Skill50063 候选修复；宠物本轮无确证可修项 |
| 传送/活动 | G419 无 P0/P1；`prop_event` 许愿签活动分支属活动 | 读现役源码，发奖 API 返回值 UNKNOWN | prop_event 暂不盲改（BLOCKED） |
| 显示/乱码（P2） | 已知项按台账（少量美术瑕疵可接受口径）；G22-432R-4 已部署记录书经验文本/萌新接待员名称链修复 | 未扩大范围 | 本轮不新增 |

> 说明：本轮不是重新做一遍全量普查（G22-419 已完成，静态 P0/P1=0）；重点是**把已确证的玩家可触达故障真正修出来**——即 P1 先扣后发批量候选包 + G419-05 配置候选，并把无法安全直改的 3 处写清楚。

---

## 三、修复项与验证

逐项根因 / 修改位置 / 影响范围 / 静态验证见 **`FIX_ITEMS.md`**（15 项）。摘要：

- P1 先扣后发（14 处）：统一改为 **先 `AddItemEx` → 判空 → 成功才 `RemoveItemCls`**；涉及 `peelspecial.mint`、`tailormgr.mint`、`jinjienpc.mint`(×2)、`comTotem.mint`、`Skill50063.mint`、`duanzaoshi.mint`(×8，含 `PlayerAddGem` 签名改 `int` 返回)。
- P3 配置（1 处）：`FieldQuestServer.xml` zone1/zone2 `Sequence` 去掉尾分号（与其余 19 条一致，对应真实脚本 `Raid_Fianna_seq1.mint`/`Raid_Gemini_seq1.mint` 已存在）。
- 额外附带修复：`tailormgr.mint` L349 原判断把 `_needitemid2` 误写成 `_needitemid1`（审计修复建议里点名），本轮一并改正。

### 3.1 验证分层

| 层级 | 内容 | 结果 |
|---|---|---|
| E1 静态—构建 | `tools\build_staged.ps1`：逐补丁旧行锚点断言、括号平衡断言、编码/BOM 保留、XML 解析 | PASS（`logs\build_staged.log`） |
| E1 静态—差异 | `logs\patch_diff.txt`：7 文件逐 hunk diff，全部为预期改动（无越界改动） | PASS（人工复核 + 锚点机检） |
| E1 静态—校验 | `tools\verify.ps1`：候选件哈希/大小/生产基线 + 每处修复点“创建→判空→扣减”顺序断言 + XML 21 zones + 括号平衡 | **54 PASS / 0 FAIL**（`logs\verify.log`） |
| E1 静态—负向控制 | 篡改临时副本 peelspecial 删掉判空守卫：①不更新清单 → hash/size/语义 3 FAIL；②同步刷新清单哈希 → 语义 1 FAIL，均退出码 1 | PASS（`logs\negative_control.txt`） |
| E2 机制—DryRun | `apply.ps1` 默认 DryRun：列出 14 个目标文件将更新（7 文件 × ch1/house），无写入；`rollback.ps1` DryRun：14 项 SKIP(already original) | PASS（`logs\apply_dryrun.log` / `logs\rollback_dryrun.log`） |
| E3 运行期 | 服务器加载脚本编译、游戏内满包实战、满包后不丢资源、正常扣材料成功发奖 | **NOT TESTED / BLOCKED（需授权部署 + 启服 + 实机）** |

### 3.2 未做/阻塞

- E3 全部未执行（任务书边界：不启停服务、不部署、不进游戏）。
- Mint 编译器/服务器脚本缓存是否接受本次改动（语法层面如 `bool`、`item.IsNull()`、`server int` 返回均已在本项目现役脚本中有同类先例，但仍需启服日志确认 `Caching script files done.` 且无脚本报错）。
- 3 处暂不修项见 `FIX_ITEMS.md` 第二节（comReward / prop_event / effecttool）。

---

## 四、候选包使用方式（仅授权后）

```powershell
# 1) 只读校验（任何时候可跑）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-461\tools\verify.ps1

# 2) 预演（不写）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-461\tools\apply.ps1

# 3) 正式部署（需幽幽授权、停服后执行；自动备份到 Production\_bak\G22-461_<ts>）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-461\tools\apply.ps1 -Apply

# 4) 回滚（需停服；默认 DryRun，加 -Apply 才写入；来源为本包 rollback\ 原件）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-461\tools\rollback.ps1 -Apply
```

- 部署后需启动器/服务器正常重载脚本与 `FieldQuestServer.xml`（按幽幽既有开服流程，走 `00_一键启动` 或编号 bat，本轮未执行、未改启动脚本）。
- 实机验收建议：满包（含只差 1 格、材料堆叠占格、附赠品同时发放）逐 NPC 验证：①资源未被扣；②提示背包已满；③腾格后正常成功；④正常不失败路径奖励一致。

---

## 五、交付物清单

| 文件 / 目录 | 说明 |
|---|---|
| `REPORT.md` | 本报告 |
| `FIX_ITEMS.md` | 15 个修复项逐项根因/位置/影响/验证 + 3 处不修原因 |
| `CORRECTION_LOG.md` | 与既有结论的勘误/口径记录（如 G22-317 已上线、G22-318 之后生产现状） |
| `EVIDENCE_MANIFEST.csv` | 全部交付文件 SHA256/大小/用途 |
| `CHECK.log` | `check.ps1` 全量检查输出 |
| `SHA256SUMS.txt` | 交付文件哈希清单 |
| `payload\` | 7 个候选文件（保持原相对路径）+ `BUILD_SUMMARY.csv` |
| `rollback\` | ch1/house 各 7 份字节级原始备份（14 份） |
| `tools\` | `build_staged.ps1` / `verify.ps1` / `apply.ps1` / `rollback.ps1` / `check.ps1` / `selfcheck.ps1` |
| `logs\` | `build_staged.log`、`patch_diff.txt`、`verify.log`、`apply_dryrun.log`、`rollback_dryrun.log`、`negative_control.txt`、`check.log`、`selfcheck.log` |
| `evidence\` | `PROD_BASELINE_SHA256.csv`（14 个生产目标文件改前实测哈希）、`fieldquest_before_after.txt` |

---

## 六、边界遵守声明

- 只读生产：全部读取；**未写入、未备份到生产 `_bak`、未部署**（apply/rollback 只跑了 DryRun；`verify.ps1` 断言生产哈希=改前基线）。
- 未修改 `youyou.mint`、`shangdian.mint`、`ItemDB`、数据库及任何生产文件。
- 未启停服务器、未运行任何 BAT/CMD、未进游戏、未使用测试服/隔离服、未碰保护账号 1111 / 123123。
- 未建测试服/隔离服副本进生产；负向控制只在 `%TEMP%` 临时副本执行并已删除。
- 未进入 G22-461 范围之外（未做 G22-462、未改商城配置、未裁定布罗尼 150000 目标值）。
- 未使用 force/amend/rebase/reset 改写历史；未移动/覆盖任何既有提交或 tag。

---

## 七、等待幽幽复核/授权事项

1. 是否批准 `apply.ps1 -Apply` 部署本候选包（需停服窗口；部署后按方案实机验收）。
2. 3 处不修 P1 是否立项做 API 语义取证（`AddItemWithEffect` / `DoStript` / `RcvItemWithRewardView` 返回值或替代写法），以及 `effecttool::UpdateTool` 的实机确认。
3. 其余 G419 批次二（G419-06 itemdb 四版本、G419-07 Auction 三表）不在本轮授权范围，未动。