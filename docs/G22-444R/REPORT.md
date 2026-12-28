# G22-444R 报告 · 代际发布恢复机制与编号完整事务补正

任务性质：方案补正 + 临时目录故障注入，**不是正式落地**。
执行环境：`DESKTOP-IAI62H7`（Windows，非管理员，user=`youyou`），pwsh 7.6.4。
交付根：`D:\G22_CENTER\07_Deploy\G22-444R\`；测试全部在 `...\sandbox\`。

## 1. 结论摘要

| 缺口（G22-444 复核提出） | 补正 | 证据 | 结论 |
|---|---|---|---|
| 代际发布只认 `.ok`，孤儿 `.new` 无法发现/分类/处置 | 三件套（`.wip/.new/.ok`）+ 11 态状态机 + 隔离区（只移不删）+ 两处 CSV 审计 + 回放 | `01`、`02`、`04`，T5/T2/T3/T6 | PASS |
| 代际文件自身没有误删防护 | 提交后 `.new/.ok` 置 `ReadOnly`；清理显式解除；门禁 + token + 只删旧已提交代 | `03`，`p0_gen_protection.csv` | PASS（分层，非 ACL 单点） |
| 清理可能先于恢复判断 | `Remove-GuardGeneration3` 入口强制新鲜扫描（≤10 s） | `04` T6 断言 `cleanup-requires-scan=True` | PASS |
| 只凭 `.ok` 存在就判已提交 | 提交标记 `schema_version/seq/sha256/bytes` 与 `.new` 逐项比对；读者读后重算哈希 | `01 §4`、`04` T4a/T4b | PASS |
| 编号锁只包取号，事件/台账在锁外 | 锁覆盖"取号→事件→台账→核验→DONE"全段 | `05`、`06` T1–T10 | PASS |
| "占号成功但事件/台账丢失，系统仍显示完成" | journal 逐状态 + `DONE` 语义 + 幂等修复 + 三方核对 | `05 §2`、`06` T4–T10 | PASS |

**没有做的事**：未改正式 `ledger_guard.ps1` / `ledger_write.ps1` / `mem.ps1`；未改正式台账/事件流/知识档案；未改 ACL、未 `-FsUnlock`；未动 8 个 `.guardtmp`；未部署、未启停服务、未附调试器、未做 DB 操作、未碰 1111/123123；未开 G22-445。

## 2. 测试结果

| 组 | 脚本 | 断言 | 两轮结果 |
|---|---|---|---|
| P0 代际发布恢复（8 场景） | `test_p0_recovery.ps1` | 37 | `P0-TOTAL=37 FAIL=0`，exit 0（连续两轮） |
| P0 代际误删防护矩阵 | `e_gen_protection.ps1` | 7 行矩阵 | exit 0，7 行数据入 CSV |
| P1 编号完整事务（10 场景） | `test_p1_txn.ps1` | 60 | `P1-TOTAL=60 FAIL=0`，exit 0（连续两轮） |

关键读数：30 事务并发（3 轮×10）零重号、事件 30 行、台账 30 段、一致性全 `OK`；10 个并发各 10 次两轮；崩溃三点（预留后/事件后/台账后）均可修复且事件不重复；Mutex 超时零写入。

## 3. 硬性验收条件对照

| 条件 | 判定 | 位置 |
|---|---|---|
| 未提交/损坏代不能被当成最新有效代 | PASS | T2/T3/T4 |
| 孤儿 `.new` 可发现、分类、审计，不静默遗失 | PASS | T5 |
| 发布失败不破坏已有已提交代 | PASS | T2/T3/T4/T7（live 哈希不变） |
| 编号不重复 | PASS | T1/T2/T3/T10 |
| 事件/台账/预留可相互核对 | PASS | `Test-TxnConsistency` |
| 中途崩溃可识别、可恢复、不静默成功 | PASS | T4/T5/T6/T9 |
| 未覆盖项标 BLOCKED | 已执行 | `04 §3`、`06 §4`、`07 §2` |

未达成/不能声称：生产形态未验证（未部署）；"专用写身份 + 目录 DENY 两全"因非管理员 **BLOCKED**；跨主机事务 **BLOCKED**；100+ 进程长压与 `AbandonedMutexException` 单独断言 **NOT TESTED**。

## 4. 零写入自证（本轮结束时实测）

| 对象 | 哈希 / 状态 |
|---|---|
| `03_Project_Memory\01_当前项目状态.md` | 751,193 B `8E1433EA…CAB547A0` |
| `D:\g20s2\docs\G20魔改知识档案.md` | 2,414,466 B `00179421…BAB789EF` |
| `_registry\events.jsonl` | 4,338,858 B `75C0E7DC…5ADF80FE` |
| `05_Tools\Scripts\_tools\ledger_guard.ps1` | 8,786 B `38AA6F43…AC57B39D` |
| `…\ledger_snapshot.ps1` | 9,122 B `2C1990F8…1C98D86` |
| `…\ledger_write.ps1` | 2,741 B `F0683B94…F2D74717` |
| ACL | 两目录仍 `youyou:(OI)(CI)(DENY)(D,DC)` |
| 8 个正式 `.guardtmp` | 8 件 / 7,774,745 B，未删未移 |
| 游戏进程 | `Auction/Coordinator/Mabi/CashShop/Login` 匹配数 = 0 |

## 5. 门禁

见 `check_result.txt` / `selfcheck_result.txt` / `mem_check_result.txt` / `mem_selfcheck_result.txt`；四项结果与退出码在 §7 回填。

## 6. 需幽幽拍板

1. 读者语义变更（`Read-GuardText3` 读最新已提交代）是否接受，及是否有脚本绕过它直读在世文件；
2. 代际保留数是否 `Keep = 3`；
3. 新增 `_registry\txn_journal.jsonl` 与 `id_reservations.jsonl` 是否随落地引入（预估年增长 < 1 MB）；
4. 隔离区（`_quarantine`）是否随落地引入，及人工盘点周期；
5. 8 个正式 `.guardtmp` 的 `-FsUnlock` 清理窗口是否与本方案落地窗口合并；
6. 是否开 G22-445 落地（本轮未安排）。

## 7. 门禁与提交回执

- `check.ps1`：TOTAL=27 PASS=27 FAIL=0，exit 0（`check_result.txt`）
- `selfcheck.ps1`：TOTAL=4 FAIL=0，exit 0（`selfcheck_result.txt`）
- `mem check`：PASS，exit 0（`mem_check_result.txt`）
- `mem selfcheck`：PASS，exit 0（`mem_selfcheck_result.txt`）
- 双端提交：见 `git_receipt.txt`（Gitea 与 GitHub 同 SHA）

## 8. 交付物清单

7 份专题文档（`01`–`07`）+ 本报告 + 2 个候选库（`guard_v3.ps1`、`txn_lib.ps1`）+ 4 个测试/取证脚本（`test_p0_recovery.ps1`、`test_p1_txn.ps1`、`child_gen.ps1`、`child_txn.ps1`、`e_gen_protection.ps1`）+ 3 份证据 CSV + `MANIFEST.csv` + `SHA256SUMS.txt` + 四项门禁结果文件。`sandbox\` 现场保留供复核（不含在 MANIFEST 内）。
