# G22-357D 测试证据索引（43 份）

所有证据由 `07_Deploy\G22-357D\sim.ps1`（T1–T11）与 `simE.ps1`（全树哈希快照）在沙箱内自动生成（`-BaseDir`/`-Root`/`-Source` 全指向 `_sim_*/`），真实生产目录只被 DryRun 只读访问。两份脚本已归档为 `scripts/sim.ps1.txt`、`scripts/simE.ps1.txt`。

| 文件 | 用例 | 期望 | 实测退出码 |
|---|---|---|---|
| `V1_apply_dryrun_both.txt` | 真实现役路径 apply both DryRun | 6 目标前置 PASS | 0 |
| `V1_apply_dryrun_ch1.txt` | 同上 ch1 | 3 目标 PASS | 0 |
| `V1_apply_dryrun_house.txt` | 同上 house | 3 目标 PASS | 0 |
| `V2_rollback_dryrun_both.txt` | 真实现役路径 rollback both DryRun | 6 个 SKIP（生产未打补丁） | 0 |
| `V2_rollback_dryrun_ch1.txt` | 同上 ch1 | 3 个 SKIP | 0 |
| `V2_rollback_dryrun_house.txt` | 同上 house | 3 个 SKIP | 0 |
| `T1_staged_missing.txt` | staged 缺失 | 前置失败、零写入、不建备份目录 | 1 |
| `T2_staged_hash_mismatch.txt` | staged 哈希不符 | 前置失败、零写入 | 1 |
| `T3_live_hash_mismatch.txt` | 现役哈希不符 | 前置失败、零写入、漂移文件不动 | 1 |
| `T4_partial_write_lock.txt` | 前置阶段文件被独占锁 | 归入失败项而非崩溃、零写入 | 1 |
| `T4b_inject_diff.txt` | T4b 注入说明 | 仅测试副本注入 | — |
| `T4b_partial_write_lock.txt` | 写入阶段第 2 目标被锁 | 停后续写入 + 三张清单 | 2 |
| `T5_inject_diff.txt` | T5 注入说明 | 仅测试副本注入 | — |
| `T5_postwrite_hash_mismatch.txt` | 写入后哈希不符 | 立即停止 + 三张清单 | 3 |
| `T6_rollback_env_ch1.txt` | 单服回滚 ch1（house 无备份） | 3 个 PASS，回滚后哈希 3/3 | 0 |
| `T6_rollback_env_both.txt` | 同场景 `-Env both` | 6 个 SKIP 不失败 | 0 |
| `T7_third_state_refused.txt` | 第三种哈希 | REFUSED 不覆盖 | 1 |
| `T8_bad_backup.txt` | 备份哈希≠改前 | REFUSED 不覆盖 | 1 |
| `T9_missing_backup.txt` | 单服已部署但备份为空 | NOBACKUP → PARTIAL | 1 |
| `T10_scope_violation.txt` | 登记表越界行 | 范围校验拒绝、零写入 | 4 |
| `T11a_apply_normal_both.txt` | 沙箱正常部署 both | 6/6 OK + 备份 6 文件 | 0 |
| `T11_normal_both.txt` | 沙箱正常回滚 both | 6/6 PASS，before-ok 6/6 | 0 |
| `TREE-HASH-EQUALITY.csv` | 5 个零写入用例 + T11 的全树哈希一致性 | `tree_equal=True`、`changed=0` | — |
| `T11_FILE-TRACE.csv` | 六目标哈希轨迹 | before → after → before | — |
| `SNAP-<case>_before.txt` / `_after.txt` / `_output.txt` | T1/T2/T3/T4/T10 全树快照与运行输出 | 两快照逐行相同 | — |
| `SNAP-T11_0_before.txt` / `SNAP-T11_1_after_apply.txt` / `SNAP-T11_2_after_rollback.txt` | T11 三阶段全树快照 | 0 与 2 逐行相同 | — |
| `SNAP-T11_output.txt` | T11 完整运行输出 | apply exit=0 → rollback exit=0 | 0 / 0 |

## 判读要点

1. 生产零写入的判定方式：对 `_sim_*/T*/prod` 全树做 SHA256 快照，跑前跑后逐文件比对（脚本内 `Snap` 函数），输出 `生产零写入判定：True`。
2. T4b/T5 需要写入阶段失败才触发，故对**测试副本**做故障注入（锁文件 / 写后篡改）。交付脚本 `apply.ps1` 与 `rollback.ps1` 未注入，T5 证据末尾同时记录交付脚本哈希 `311A0978…` 与注入副本哈希，便于区分。
3. T11 是端到端回归：沙箱内完成「部署 6 个 → 回滚 6 个」，证明改后的 apply/rollback 在正常路径下仍能闭环，且回滚后哈希逐项回到登记 `before_sha`。
