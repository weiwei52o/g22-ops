# G22-357F 在线复核直达索引（GitHub main）

> G22-357F 是 G22-357D 的**脚本写入失败保护补强版**：只改 `apply.ps1` / `rollback.ps1` 两个脚本，不部署、不改 `.mint`、不重建 staged 包。
> 本索引所有链接都指向具体文件（非目录），可在 GitHub 页面直接打开；内容与 Gitea main 同源（Gitea Push Mirror 单向同步）。

## 1. 本次主报告
- [G22-357F_部署脚本写入失败保护补强报告.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/G22-357F_%E9%83%A8%E7%BD%B2%E8%84%9A%E6%9C%AC%E5%86%99%E5%85%A5%E5%A4%B1%E8%B4%A5%E4%BF%9D%E6%8A%A4%E8%A1%A5%E5%BC%BA%E6%8A%A5%E5%91%8A.md)

## 2. 两份脚本全文（带 .txt 后缀保持字节原样）
- [apply.ps1 全文（19,767B / 0F4D3BC9…）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/scripts/apply.ps1.txt)
- [rollback.ps1 全文（7,878B / 4A7913D5…）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/scripts/rollback.ps1.txt)

## 3. 相对 357D 版的完整 unified diff
- [DIFF-apply.ps1.unified.diff（+196/−36）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/DIFF-apply.ps1.unified.diff)
- [DIFF-rollback.ps1.unified.diff（+22/−1）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/DIFF-rollback.ps1.unified.diff)

## 4. 沙箱故障模拟脚本
- [simF.ps1（PF1/F1/F1b/F2/F3/F4/F5/F6/F7/R1/R2）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/scripts/simF.ps1.txt)
- [simFR.ps1（RB1–RB4 rollback 专项）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/scripts/simFR.ps1.txt)

## 5. 哈希与参数安全
- [SCRIPT-SHA256.csv（七文件字节数 + SHA256）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/SCRIPT-SHA256.csv)
- [PARAM-SAFETY.md（-BaseDir/-Root 定义、全部引用、误指定后果、三道防线）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/PARAM-SAFETY.md)
- [TEST-EVIDENCE-INDEX.md（逐份证据说明）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/TEST-EVIDENCE-INDEX.md)

## 6. 故障模拟与 DryRun 证据（逐份直达）
- [F-TREE-HASH-EQUALITY.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F-TREE-HASH-EQUALITY.csv)
- [RB-SUMMARY.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/RB-SUMMARY.csv)
- [PROD-SIX-HASH-BEFORE.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/PROD-SIX-HASH-BEFORE.txt)
- [PF1_path_guard.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/PF1_path_guard.txt)
- [SNAP-PF1_before.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/SNAP-PF1_before.txt)
- [SNAP-PF1_after.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/SNAP-PF1_after.txt)
- [F1_move_locked.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F1_move_locked.txt)
- [F1b_tmp_tampered.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F1b_tmp_tampered.txt)
- [F2_staged_changed.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F2_staged_changed.txt)
- [F3_live_changed.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F3_live_changed.txt)
- [F4_postwrite_tamper.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F4_postwrite_tamper.txt)
- [F5_prerename_change.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F5_prerename_change.txt)
- [F7_live_unreadable.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F7_live_unreadable.txt)
- [F6_normal_both.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F6_normal_both.txt)
- [F6_FILE-TRACE.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F6_FILE-TRACE.csv)
- [SNAP-F6_0_before.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/SNAP-F6_0_before.txt)
- [SNAP-F6_1_after_apply.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/SNAP-F6_1_after_apply.txt)
- [SNAP-F6_2_after_rollback.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/SNAP-F6_2_after_rollback.txt)
- [RB1_single_env.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/RB1_single_env.txt)
- [RB2_third_hash.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/RB2_third_hash.txt)
- [RB3_missing_backup.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/RB3_missing_backup.txt)
- [RB4_dryrun.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/RB4_dryrun.txt)
- [R1_staged_missing.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/R1_staged_missing.txt)
- [R2_scope_violation.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/R2_scope_violation.txt)
- [F0_apply_dryrun_both.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F0_apply_dryrun_both.txt)
- [F0_apply_dryrun_ch1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F0_apply_dryrun_ch1.txt)
- [F0_apply_dryrun_house.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F0_apply_dryrun_house.txt)
- [F0_rollback_dryrun_both.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F0_rollback_dryrun_both.txt)
- [F0_rollback_dryrun_ch1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F0_rollback_dryrun_ch1.txt)
- [F0_rollback_dryrun_house.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/test-evidence/F0_rollback_dryrun_house.txt)

## 7. 仓库内脚本本体（部署包目录，与 06_Documentation 内副本同源）
- [deploy/G22-357/apply.ps1](https://github.com/weiwei52o/g22-ops/blob/main/deploy/G22-357/apply.ps1)
- [deploy/G22-357/rollback.ps1](https://github.com/weiwei52o/g22-ops/blob/main/deploy/G22-357/rollback.ps1)

## 8. 相关旧材料（保留，未覆盖）
- [docs/G22-357D/REVIEW-INDEX.md（357D 复核索引）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/REVIEW-INDEX.md)
- [docs/G22-357A/README.md（357A 复核索引）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/README.md)
- [docs/README.md（总目录）](https://github.com/weiwei52o/g22-ops/blob/main/docs/README.md)

## 9. 复核要点提示
1. 先看 `DIFF-apply.ps1.unified.diff` 的 `3e-2` 段（替换前再校验临时件）——这是把「临时件被篡改」从「生产被写成第三种哈希」降级为「生产零替换」的关键。
2. 再看输出段 `$unkLabels` 过滤：已进「状态不明」的目标不会同时出现在「未写入」。
3. 对照 `F-TREE-HASH-EQUALITY.csv` 与各 `*.txt` 的 exit 码，逐项核对是否符合预期语义。
4. `rollback.ps1` 除路径保护外应当**无其他语义变化**，用 diff 核对只增加 22 行。
