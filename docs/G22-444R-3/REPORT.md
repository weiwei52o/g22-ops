# G22-444R-3 交付报告 · 事务全量一致性、Mutex 释放与隔离崩溃窗口补正

- 任务卡：`G22-444R-3｜事务全量一致性、Mutex释放与隔离崩溃窗口补正`
- 性质：只读复核 + 临时目录候选代码补正 + 故障注入
- 基线：G22-444R-2（仓库 main `27e85a4`）
- 结论：三项缺口均已补正并有机制级证据；**未部署、未改正式文件/ACL/读者入口**；剩余 6 项 BLOCKED、8 项 NOT TESTED（见 `docs\08`）。
- 状态：候选态，等待幽幽独立复核。

## 1. 三项缺口 → 补正 → 证据

| # | 复核指出的缺口 | 补正 | 证据 |
|---|---|---|---|
| P1-1 | 盘点只以 journal 为起点，events/ledger/reservations 侧孤儿静默漏检 | 四源解析层 + `Test-TxnFullConsistency3` 四源归属、总量对账、17 类问题、四档结论（OK/ADVISORY/DEFECT/BLOCKED） | A01–A15，57 断言；`evidence\p1_consistency_v3_run1/2.csv`；`docs\01` |
| P1-2 | `RsReserved==0` 时无条件补 RESERVED（可在 DONE 后追加 RESERVED）；释放失败不可见 | `Repair-TxnJournal3` 按单元状态决策、只补缺失、BLOCKED 零写入；`Invoke-TxnLog3`/`Repair3` 单一出口，释放失败并入结果码；abandoned 沿 InnerException 链识别并先修复再决定 | A11/B07–B11，50 断言；`docs\02` 13 行释放矩阵 |
| P0-1 | 缺 `!srcOk && dstOk` 分支（移动后记录未落盘窗口） | `Move-GuardOrphanToQuarantine3` 计划→搬移→清单→审计逐件留证；`Repair-GuardQuarantine3` 四组合 + 长度/SHA 双校验三分类（补记/冲突/阻断）；旧入口改抛错桩 | C02–C14，76 断言；`docs\03` 状态机 |

## 2. 两轮复跑（固定事实）

| 组 | run1 | run2 |
|---|---|---|
| P1  | 107 断言 / FAIL 0 / exit 0 / `P1: PASS` | 107 / 0 / 0 / `P1: PASS` |
| P0  | 76 断言 / FAIL 0 / exit 0 / `P0: PASS` | 76 / 0 / 0 / `P0: PASS` |

## 3. 关键结论（复核口径）

1. **事务一致性**：四源任一侧出现孤儿、交叉孤儿、同 ID 不同 txn、DONE 缺 RESERVED、顺序倒退、重复、截断、不可解析，都会进入问题清单；每条源记录必进结果或 BLOCKED（`Reconciled` 对账）。
2. **修复方向单调**：不会在已有 DONE 之后追加 RESERVED；重复修复第二次起 `Actions=0`（`REPAIR-NONE`）。
3. **锁接管**：`AbandonedMutexException` 必须视为“已取得锁”的接管事件；接管后先盘点+修复，再决定继续/阻断；未核验前不分配新编号。
4. **释放可见**：任何释放失败都会让 `Ok=False` 且结果码追加 `+RELEASE-FAILED`，与 `DONE` 互斥。
5. **隔离崩溃窗口**：目标已存在、源已消失、记录未落盘时，按长度+SHA 判“补记/冲突”，异内容不覆盖不删除；真冲突不写清单与审计。
6. **ReadOnly 定级**：实测 `-Force` 删除、清属性删除、`Move -Force` 改名全部成功 → 只是防误操作；专用低权身份仍 BLOCKED，误删风险**未解决**。
7. **旧入口**：`Move-GuardOrphanToQuarantine` 现为抛错桩（签名保留），生产 17 个脚本 0 调用。

## 4. 生产零写入

6 个哈希钉（`01_当前项目状态.md`、`G20魔改知识档案.md`、`events.jsonl`、`ledger_guard.ps1`、`ledger_snapshot.ps1`、`ledger_write.ps1`）+ 8 个 `.guardtmp`（7,774,745 B）全部与 444R-2 一致；`check.ps1` 内固化该核验。

## 5. 门禁

| 门禁 | 结果 |
|---|---|
| `check.ps1` | 见 `check_result.txt`（FAIL=0） |
| `selfcheck.ps1` | 见 `selfcheck_result.txt`（PASS） |
| `mem check` | exit 0，`完整性检查：PASS` |
| `mem selfcheck` | exit 0，`selfcheck: PASS` |

## 6. 交付清单

| 文件 | 说明 |
|---|---|
| `txn_lib3.ps1`（24,872 B / 436 行 / `E29CEC83…78536`） | 事务候选库 v3.2.0-candidate |
| `guard_v5.ps1`（30,911 B / 466 行 / `6F7886E0…80914`） | 代际/隔离候选库 v5.0.0-candidate |
| `test_p1_v3.ps1`（107 断言）、`test_p0_v3.ps1`（76 断言） | 故障注入测试 |
| `child_txn3.ps1`、`child_quarantine3.ps1` | 强杀子进程夹具 |
| `scan_v3.ps1` | 只读盘点（读者 + 旧入口） |
| `docs\01`–`docs\08` | 盘点/锁/隔离/防护矩阵/读者/差异回滚/验收/BLOCKED |
| `evidence\` | 4 份断言 CSV、4 份复跑日志、2 份 diff、3 份盘点 CSV + 摘要、mem 两份门禁日志 |
| `gen_manifest.ps1`、`check.ps1`、`selfcheck.ps1`、`MANIFEST.csv`、`SHA256SUMS.txt` | 门禁三件套与清单 |
| `repo-sync\g22ops-444r3.bundle`、`PUSH_GUIDE.md` | 离线同步件 |

## 7. 未完成 / 阻断

- 6 项 BLOCKED（低权身份、正式 `_registry` 事务文件、读者迁移、`.guardtmp` 清理、`_quarantine` 周期、截断自动修复）；
- 8 项 NOT TESTED（真实释放失败、跨机会话、半写目标、正式目录 ACL 实测、磁盘满、5 个读者数据流、短事务号真实数据、3+ 写者）；
- 未部署、未安排 G22-445。

详细见 `docs\08_BLOCKED与未测试清单.md`。
