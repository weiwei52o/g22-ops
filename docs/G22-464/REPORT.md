# G22-464 交付报告：P1 交易原子性复核与后续修复立项取证

- 任务日期：2026-12-29
- 任务性质：只读审查 + 候选代码修正（**未部署、未启停服务器、未进入游戏**）
- 交付目录：`D:\G22_CENTER\07_Deploy\G22-464\`
- 上一轮基线：G22-463（4 个候选件、4 份回滚件、4 份 diff、16 份证据、11 份文档，三端 main 一致 `6ea7ae5`）

## 一、结论摘要（五节对应）

| 节 | 结论 | 一句话 |
| --- | --- | --- |
| ① P1 候选原子性复核 | **不成立严格原子**，仅达"可检测 + 可补偿" | 463 候选有 3 类 6 项残余缺陷，其中"矿石部分扣除被吞"是 463 未发现的实质缺陷 |
| ② 候选件修订 | **已出 R2 修订件**（另建目录，未覆盖 463 原件） | `comReward` 42,672 B `A413A33A…98D3CF`；`prop_event` 341,916 B `013217EC…0845ED`；ch1/house 逐字节相同 |
| ③ `effecttool::UpdateTool` | **有条件修复** | 两个前提已坐实（同尺寸原位替换、原状态可由 `SCORE` 重建），第三个前提（满包返空）未证，需实机 |
| ④ `ItemDropType.xml` | **不必要同步，也不建议同步** | 771 条差异只是一处 `50100950→60010031` 替换，GS 侧为现行件；同步方向反了 |
| ⑤ 停止事件 | **维持 UNKNOWN** | 未扩大调查、未开进程审计，不改写 463 结论 |

## 二、原子性复核的核心判定（含 463 六项缺陷）

1. 脚本层无事务、无实例级删除/回滚 API（`RemoveItem(`/`DeleteItem`/`SetItemCount`/`GetItemCount`/`GetItemID`/`GetInstanceID` 全库命中 **0**）。
2. `AddItemEx` 判空只能证明单件发放成败；`RemoveItemCls` 返回值只能证明扣了多少。**两者组合仍不等于原子**。
3. G22-463 候选的残余缺陷：

| 编号 | 所在 | 缺陷 |
| --- | --- | --- |
| D-1 | `comReward` v1 `1120-1125` | 矿石部分扣除时只回收钥匙，**已扣矿石被吞** |
| D-2 | `comReward` v1 `1124` | 回收钥匙用单参且不判返回，可能删掉玩家已转换的钥匙 |
| D-3 | `comReward` v1 `1093/1098` | 单参删旧钥匙；补回不判空 |
| D-4 | `prop_event` v1 四档 | 改成"先发后扣"却不检查扣减结果 → **免费/部分免费领奖** |
| D-5 | `prop_event` v1 四档 | 只判发放空、不判扣减，与 D-4 同路径 |
| D-6 | `prop_event` v1 四档 | 该路径不触发 `.299` 提示，玩家无感知 |

R2 的修法：`comReward` 分支① 改双参删 1 + 建失败补回并单独判空；分支② 保留"先建后扣"但增补"部分扣矿 → 回收新钥匙 → 按差额补矿"。`prop_event` 四档回归官方"先扣后发"，扣减核对 + 发放核对 + 双向下补偿。逐条状态转移见 `P1_TRANSACTION_ATOMICITY.md` 第 4 节。

## 三、修订候选件（R2）

| 系统 | 文件 | 字节 | SHA256 |
| --- | --- | --- | --- |
| ch1 | `candidate_r2\ch1\comReward.mint` | 42,672 | `A413A33A30E0CFD741993D4E6758025E22EFB4B8CBA1640D91AA2F316698D3CF` |
| house | `candidate_r2\house\comReward.mint` | 42,672 | 同上（逐字节相同） |
| ch1 | `candidate_r2\ch1\prop_event.mint` | 341,916 | `013217EC1BFC47E4847B4D7DE5D1F1EFCABE75280C7D6D9995EDED5AB60845ED` |
| house | `candidate_r2\house\prop_event.mint` | 341,916 | 同上（逐字节相同） |

保真证据：
- 编码/BOM/换行与生产原件一致（`comReward` UTF-8 BOM + 1,205 CRLF + 0 裸 LF；`prop_event` UTF-16LE BOM + 6,382 CRLF + 0 裸 LF）。
- 函数外字节：`comReward` 首偏移 38,706、前段全等、后段 754 B 全等（尾部 `CC6F7FF6…43738C`）；`prop_event` 首偏移 215,414、前段全等、后段 111,006 B 全等（尾部 `DF968A8C…D4EB6`）。
- 4 份 diff 已生成：生产→R2（76/135 行）、v1→R2（73/132 行）。
- G22-463 原始候选件与回滚件**未被覆盖、未被修改**（本轮只读）。

## 四、`effecttool::UpdateTool`

判定：**有条件修复**。要点：
- 现行 `:470` 单参删除、`:489` 建新不判空、`:491-493` 对可能为空的句柄直接调方法、调用点 `:34` 也不判空。
- 空间结论：30000011 为 2×2 不可堆叠 → 先删后建时删除自身释放的那块 2×2 就是原位，**不需要额外空位**；"先建后删"需额外 2×2，满包必失败，不可取。
- 原手册可恢复：描述由 `SCORE` 串经 `GetToolMied` 确定性生成，重建等价件在数据上完备。
- 未证前提：`AddItemEx` 满包是否返空（U1）、第二参数语义（U2）、单参删除数量（U3）。
- 本轮不生成候选件；修复条件与验证清单见 `EFFECTTOOL_FINAL_REVIEW.md` 第 5、6 节。

## 五、`ItemDropType.xml`

判定：**不必要同步**。
- 六实例三档（GS+NpcClient 849,460 / Coordinator+Auction 849,262 / Login 795,418），行数 1,216、字段集合完全相同。
- 771 条差异**全部且仅为** `(id:50100950)` → `(id:60010031)`；另有 686 条 `Drop3Rate` 数值差异（这是 198 B 长度差的来源，不是"多出内容"）。
- `Coordinator.exe` 对 `CItemDropMgr` 零引用；四进程 exe 对 `ItemDropType` 零硬编码；`GameSystemD64.dll` 只在 GS 目录存在。但 `StandardD64.dll` 也带 `StartUp@CItemDropMgr`，故**不能确证** Coordinator 运行期不加载，维持 UNKNOWN。
- 若"同步"，只会把 GS 的现行取物退回旧 ID，属主动回退，不可取。

## 六、需要幽幽拍板的三件事

1. **是否接受 R2 的补偿模型**：显式数量 + 返回值核对 + 同类补偿 + 3 条 BLOCKED 残余风险（不做无限重试，避免重复发放）。
2. **`effecttool::UpdateTool` 是否立项**：若批，需按"改双参 1 / 建失败重建 / 全程判空 / 调用方判空"四点出候选件，并安排满包实机验证。
3. **`ItemDropType.xml` 是否维持现状**：本轮建议维持不动。

## 七、边界遵守情况

| 红线 | 状态 |
| --- | --- |
| 不启停/重启正式服 | 未执行任何启停命令 |
| 不运行 BAT/CMD | 未运行 |
| 不修改生产文件/数据库/配置 | 生产目录 6 个目标文件哈希未变（见下） |
| 不部署/回滚/覆盖候选件 | 仅新建 `candidate_r2\`，463 目录只读 |
| 不建测试服/隔离服 | 未建 |
| 不碰 1111/123123 保护账号 | 未触碰 |
| 不改 `youyou.mint`/`shangdian.mint`/商城 | 未改 |
| Git 不用 force/reset/rebase/amend | 仅普通新增提交 |
| 不删 G419-05 尾分号 | 未改 `FieldQuestServer.xml` |
| 不同步 ItemDB / Auction 三表 | 未同步 |

生产侧未改动核验（与 463 基线比对）：`comReward` 40,581 B `9DF69DEF…BD03AE`、`prop_event` 338,270 B `AEB15E7E…11C526`、`effecttool` 43,816 B `0B19F77C…FF75084`，三者在 ch1/house 均与 463 登记值一致。

## 八、交付物索引

| 文件 | 内容 |
| --- | --- |
| `REPORT.md` | 本报告 |
| `P1_TRANSACTION_ATOMICITY.md` | 原子性逐条状态转移、API 能力边界、463 六项缺陷 |
| `P1_CANDIDATE_REVISION_MANIFEST.csv` | 生产/ v1 / R2 三态 × 两文件 × 两系统明细 |
| `P1_CANDIDATE_DIFFS.md` | 4 份 diff 说明、改动要点、复核步骤 |
| `EFFECTTOOL_FINAL_REVIEW.md` | UpdateTool 只读取证与三选一结论 |
| `ITEMDROPTYPE_REVIEW.md` | 单表评估与同步结论 |
| `BLOCKED_ITEMS.md` | 3 条 BLOCKED、1 条不等价、4 条未证前提、2 条 UNKNOWN、3 条挂起 |
| `EVIDENCE_MANIFEST.csv` | 9 份证据的字节/哈希/用途 |
| `SHA256SUMS.txt` | 目录内全量校验和（不含 `logs\` 与 `tools\_tmp\`） |
| `candidate_r2\{ch1,house}\` | 4 份修订候选件 |
| `diffs\` | 4 份 diff |
| `evidence\` | 9 份原始证据 |
| `tools\` | 可复跑脚本（build_r2 / verify_v2 / make_diffs / collect_itemdroptype / collect_misc / collect_effecttool / make_manifest / make_sums / check / selfcheck） |

仓库副本 `docs\G22-464\` 与 G22-463 保持同一口径：只收录文档、diff、证据、脚本与日志，**不收 `.mint` 二进制**；候选件本体只在交付目录 `07_Deploy\G22-464\candidate_r2\` 保存，哈希以 `SHA256SUMS.txt` 与 `P1_CANDIDATE_REVISION_MANIFEST.csv` 为准。

## 九、停止点

本任务到此停止，等待幽幽复核。**未获授权前不部署、不启停服务器、不做实机验收**；`FieldQuestServer.xml` 继续独立挂起。
