# G22-357D 独立复核直达索引（REVIEW-INDEX）

本目录是 **G22-357A 的脚本补强版本**：`docs/G22-357A/` 里放的是最初 2,773B / 1,909B 的两份部署脚本与三项 `.mint` 修复材料（部署前专项复核），`docs/G22-357D/` 放的是针对复核意见 D1/D2 重写后的 **11,020B / 6,555B** 两脚本及其全部测试证据。357A 旧材料原样保留，未覆盖、未删除。

- 分支：`main`
- GitHub 仓库（公开只读镜像）：<https://github.com/weiwei52o/g22-ops>
- 所有链接均指向**具体文件**（`/blob/main/...`），不是目录；文件路径均已在本仓库 `main` 上实际存在，逐条 GET 校验过（见文末「链接校验」）。

## 1. 两脚本最新源码 + SHA256 + 字节数

| 项 | GitHub 直达 | 字节 | SHA256 |
|---|---|---|---|
| apply.ps1（现役版） | [deploy/G22-357/apply.ps1](https://github.com/weiwei52o/g22-ops/blob/main/deploy/G22-357/apply.ps1) | 11,020 | `311A09780FF5C04C5A62D655E295129FB713BA321BBA756AA4C085BE93E11961` |
| rollback.ps1（现役版） | [deploy/G22-357/rollback.ps1](https://github.com/weiwei52o/g22-ops/blob/main/deploy/G22-357/rollback.ps1) | 6,555 | `A44A57BE219FF234D7FA9BA8C1ACCF5FB4CF57EE92266F8DE953A35395F3E9C4` |
| 两脚本文本副本（便于网页阅读/复制） | [scripts/apply.ps1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/scripts/apply.ps1.txt) · [scripts/rollback.ps1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/scripts/rollback.ps1.txt) | 11,020 / 6,555 | 与上表一致（字节级同哈希） |
| 哈希对照清单（含未改动的 verify/build/登记表） | [SCRIPT-SHA256.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/SCRIPT-SHA256.csv) | 388 | — |
| 改前原件哈希清单 | [originals_sha256.csv（357A）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/originals_sha256.csv) | — | 改前 apply `4AF2874E…` / rollback `89573ED9…` |

## 2. 两脚本相对 357A 旧版的完整 diff

| 项 | GitHub 直达 | 规模 |
|---|---|---|
| apply.ps1 diff（旧 2,773B → 新 11,020B） | [DIFF-apply.unified.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/DIFF-apply.unified.diff) | 14,447B，+227 / −36，`-U3` |
| rollback.ps1 diff（旧 1,909B → 新 6,555B） | [DIFF-rollback.unified.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/DIFF-rollback.unified.diff) | 8,861B，+103 / −24，`-U3` |
| 357A 旧脚本本体（diff 的 a 侧） | [scripts/apply.ps1.txt（357A）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/scripts/apply.ps1.txt) · [scripts/rollback.ps1.txt（357A）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/scripts/rollback.ps1.txt) | 2,773 / 1,909 |

**等价性说明（重要）**：357D 改前备份（`_backups\20261225_G22-357D\*.before`）与 357A 归档副本逐字节同哈希，所以「357A → 357D 的 diff」就是这两份 diff，没有第二套口径。

## 3. 16 项故障模拟完整记录

| 项 | GitHub 直达 | 内容 |
|---|---|---|
| 16 项总记录（条件/命令/退出码/关键输出/结果） | [SIMULATION-LOG.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/SIMULATION-LOG.md) | 计数口径 + 总表 + 14 段原始输出摘录 + 测试中修掉的 3 个真实缺陷 |
| 22 份首轮原始证据索引 | [TEST-EVIDENCE-INDEX.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/TEST-EVIDENCE-INDEX.md) | 每份 txt 的判读要点 |
| 可复现测试脚本 | [scripts/sim.ps1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/scripts/sim.ps1.txt) · [scripts/simE.ps1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/scripts/simE.ps1.txt) | T1–T11 / 全树哈希快照 |
| 单份原始输出 | [test-evidence/ 目录](https://github.com/weiwei52o/g22-ops/tree/main/docs/G22-357D/test-evidence) | `T1_staged_missing.txt` … `T11_normal_both.txt`、`T4b_inject_diff.txt`、`T5_inject_diff.txt` |

单份直链（逐份可点）：

- [T1_staged_missing.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T1_staged_missing.txt) — staged 缺失，exit 1，零写入，备份目录未创建
- [T2_staged_hash_mismatch.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T2_staged_hash_mismatch.txt) — staged 哈希不符，exit 1
- [T3_live_hash_mismatch.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T3_live_hash_mismatch.txt) — 现役哈希不符，漂移文件不动
- [T4_partial_write_lock.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T4_partial_write_lock.txt) — 前置阶段独占锁，归入错误项非崩溃
- [T4b_partial_write_lock.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T4b_partial_write_lock.txt) · [T4b_inject_diff.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T4b_inject_diff.txt) — 写入阶段第 2 目标被锁，exit 2 三张清单
- [T5_postwrite_hash_mismatch.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T5_postwrite_hash_mismatch.txt) · [T5_inject_diff.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T5_inject_diff.txt) — 写后哈希不符，exit 3
- [T6_rollback_env_ch1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T6_rollback_env_ch1.txt) — 单服回滚，house 无备份仍 PASS
- [T6_rollback_env_both.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T6_rollback_env_both.txt) — both 全 SKIP
- [T7_third_state_refused.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T7_third_state_refused.txt) — 第三种哈希 REFUSED
- [T8_bad_backup.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T8_bad_backup.txt) — 可疑备份 REFUSED
- [T9_missing_backup.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T9_missing_backup.txt) — NOBACKUP / PARTIAL
- [T10_scope_violation.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T10_scope_violation.txt) — 登记表越界（duanzaoshi）exit 4
- [T11a_apply_normal_both.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T11a_apply_normal_both.txt) — 沙箱 both 部署 6/6 OK
- [T11_normal_both.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T11_normal_both.txt) — 沙箱 both 回滚 6/6 PASS

## 4. 六种 DryRun 完整输出

| 项 | GitHub 直达 |
|---|---|
| 六种 DryRun 汇总（含结论与判读要点） | [DRYRUN-6.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/DRYRUN-6.md) |
| apply both / ch1 / house | [V1_apply_dryrun_both.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/V1_apply_dryrun_both.txt) · [V1_apply_dryrun_ch1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/V1_apply_dryrun_ch1.txt) · [V1_apply_dryrun_house.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/V1_apply_dryrun_house.txt) |
| rollback both / ch1 / house | [V2_rollback_dryrun_both.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/V2_rollback_dryrun_both.txt) · [V2_rollback_dryrun_ch1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/V2_rollback_dryrun_ch1.txt) · [V2_rollback_dryrun_house.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/V2_rollback_dryrun_house.txt) |

## 5. T11 沙箱部署/回滚与全树哈希一致证据

| 项 | GitHub 直达 | 说明 |
|---|---|---|
| 全树哈希证据说明 | [TREE-HASH-EVIDENCE.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/TREE-HASH-EVIDENCE.md) | 方法、5 个零写入用例、T11 闭环 |
| 一致性汇总表 | [TREE-HASH-EQUALITY.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/TREE-HASH-EQUALITY.csv) | 5×`tree_equal=True changed=0`；T11 `True/0` |
| 六目标哈希轨迹 | [T11_FILE-TRACE.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/T11_FILE-TRACE.csv) | before → after → before |
| T11 三快照 | [SNAP-T11_0_before.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/SNAP-T11_0_before.txt) · [SNAP-T11_1_after_apply.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/SNAP-T11_1_after_apply.txt) · [SNAP-T11_2_after_rollback.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/SNAP-T11_2_after_rollback.txt) | 0 与 2 逐行相同 |
| T11 运行输出 | [SNAP-T11_output.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/SNAP-T11_output.txt) | apply exit=0 → rollback exit=0 |
| 零写入用例前后快照 | [SNAP-T1_before.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/SNAP-T1_before.txt) · [SNAP-T1_after.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/test-evidence/SNAP-T1_after.txt)（T2/T3/T4/T10 同规则，`SNAP-<case>_before/_after/_output`） | 逐行相同 |

## 6. `-BaseDir` / `-Root` 参数与路径安全

| 项 | GitHub 直达 | 内容 |
|---|---|---|
| 参数定义、默认值、全部引用行号、路径安全分析 | [PARAM-SAFETY.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/PARAM-SAFETY.md) | apply 8 处、rollback 14 处引用；已封堵 7 类越界；`-BaseDir/-Root` 可覆盖属**有意保留**的沙箱能力，附风险与建议 |

## 7. 完整报告与范围/敏感检查

| 项 | GitHub 直达 |
|---|---|
| G22-357D 完整报告 | [G22-357D_部署与回滚脚本安全补强报告.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/G22-357D_部署与回滚脚本安全补强报告.md) |
| 目录说明 | [README.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/README.md) |
| 敏感信息自检 | [SENSITIVE-CHECK.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/SENSITIVE-CHECK.txt) |

## 8. 部署对象与本任务边界（复核时请一并看）

| 项 | GitHub 直达 | 说明 |
|---|---|---|
| apply 目标清单与执行顺序（六行登记表） | [staged_sha256.csv（357A）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/staged_sha256.csv) | 顺序：tailormgr → effecttool → xinshou，环境 ch1 先于 house；本脚本按登记表行序执行 |
| 部署范围清单 | [APPLY-SCOPE.csv（357A）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/APPLY-SCOPE.csv) | 六个目标文件与写入路径 |
| 失败路径分析（357A 版，仍适用） | [G22-357A_FAILURE-PATHS.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/G22-357A_FAILURE-PATHS.md) | 357D 在其基础上补了 staged 校验与单服边界 |
| 静态检查（357A 版） | [STATIC-CHECK.txt（357A）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/STATIC-CHECK.txt) | 357D 两脚本静态检查见报告「静态验证」节：AST 0 错、UTF-8 无 BOM、纯 LF |

## 9. 三项 `.mint` 修改前后代码与 diff（357A 材料，357D 未改动）

| 项 | 修改前/后代码 | unified diff |
|---|---|---|
| A tailormgr（L349 校验字段、L354 发成品） | [A_tailormgr_code.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/code/A_tailormgr_code.md) | [A_tailormgr.unified.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/diff/A_tailormgr.unified.diff) |
| B effecttool（UpdateTool 安全置换） | [B_effecttool_code.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/code/B_effecttool_code.md) | [B_effecttool.unified.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/diff/B_effecttool.unified.diff) |
| C xinshou（圣杯补发失败分支） | [C_xinshou_code.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/code/C_xinshou_code.md) | [C_xinshou.unified.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/diff/C_xinshou.unified.diff) |

357D 只改这两个 `.ps1`，三项 `.mint` 的 staged 内容与生产现状均未变动（见 `SIMULATION-LOG.md` §4 与报告「禁止项」表）。

## 10. 链接校验

本索引全部链接已按 GitHub Contents API（`?ref=<main sha>`）逐条确认文件存在，并用 `size` 与本地字节数对照一致；未使用任何推测文件名。校验记录见文末提交说明与 `G22-357E` 交付汇报。

---

**当前状态**：材料齐备，等待幽幽独立复核。**本目录不含任何部署授权**；`apply.ps1` / `rollback.ps1` 均未被对生产执行过（生产六目标仍为改前哈希，`rollback -DryRun` 六目标全 `SKIP 已是改前状态` 可反证）。
