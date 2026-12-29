# G22-331R-4 更正记录（CORRECTION_LOG）

## 1. 本轮针对的缺口

- R-3 的 B 时点（提交 `902c5c5`）双检三件 `logs\final2_check.log`、`logs\final2_selfcheck.log`、`logs\final2_three_end.txt` 只存在于正式交付目录 `D:\G22_CENTER\07_Deploy\G22-331R-3\logs\`，未进入仓库与 GitHub。
- R-3 `RECEIPTS.md` §4 仅一句「交付目录保留，volatile 不入 SHA256SUMS」，未以「A 时点 / B 时点」两列对照呈现，容易被误读为 A 轮日志即 B 提交的执行结果。

## 2. 本轮改动清单与前后差异

| 文件 | 动作 | 前 SHA256（交付目录） | 后 SHA256 | 说明 |
| --- | --- | --- | --- | --- |
| `docs/G22-331R-3/logs/final2_check.log` | A（新增入仓） | 无 | `8A2D8B87A56E0093188714FC07785F74E7B830EE631EBEA160966BB5A581AC34`（2401 B） | 交付原件原字节复制，字节零改动 |
| `docs/G22-331R-3/logs/final2_selfcheck.log` | A（新增入仓） | 无 | `6FD446E319421FC44FC161722A506F06D8A4C8576B2025E07C5F35540C607887`（1130 B） | 同上 |
| `docs/G22-331R-3/logs/final2_three_end.txt` | A（新增入仓） | 无 | `60B2B40C9179C01D402378CB33329E14CF5EF26E7954B82990FDBD8930F09D81`（781 B） | 同上 |
| `RECEIPTS.md`（交付目录与仓库镜像同步） | M（按要求更新） | `8688200FFEEC60077C37AA8A5191378E525114B17594C9C42C995B2FA802BB7F`（3429 B） | `1D4CFD76C444C2BCDFCF5FF2484EB4C97050E4D44B24CBD37A55EBE09BE8BBAE` | §4 改为 A/B 两时点分离表；新增 §5 B 时点三件入仓哈希表。原 §1~§3 文字与原始回执未改 |
| `SHA256SUMS.txt`（交付目录与仓库镜像同步） | M（哈希登记自洽） | `EBAA6C427574EEF0D6ECE31B5A7EBBD565E7ED7E60C85D19A700F493095AD77C`（1113 B） | `627ABBEBAE1B394EEE4BC4715D1809A4095B5AAA8BCB5CB29EC478E39A49474C` | 仅 `RECEIPTS.md` 一行哈希由旧值改为新值，其余 11 行逐字节不变 |

- 旧 `RECEIPTS.md` 与旧 `SHA256SUMS.txt` 哈希与大小同时留档于 `evidence\E01_B_TIME_EVIDENCE_HASHES.txt`，并在提交 `902c5c5` 的仓库历史中可原样检出。
- 未改动：`logs\final_check.log`、`logs\final_selfcheck.log`、`logs\final_three_end.txt`、`CHECK.log`、`REPORT.md`、`ROLLBACK.md`、`EVIDENCE_MANIFEST.csv`、`scripts\*.ps1`、`evidence\E0*`。
- 未改动：`docs/G22-331R-1/**`、`docs/G22-331R-2/**`、`D:\G22_CENTER\07_Deploy\G22-331R-1\`、`D:\G22_CENTER\07_Deploy\G22-331R-2\`。

## 3. 提交链（仅追加，不改写历史）

- 基线：`902c5c55d60e764c162afbcfe7de040ee241716f`（R-3 收口 B）。
- 提交 C：`9ac1fd9831925cc64b44587d6cd5d575c7305f15`（3 个 A + 2 个 M，见 `evidence\E03_COMMIT_C_NAME_STATUS.txt`）。
- 提交 D：`docs/G22-331R-3/r4_receipts/**` 纯新增（本轮报告/更正/证据/回执）。
- 无 force / amend / rebase / reset；未创建或移动任何 tag。

## 4. 自检与回归

- 三方比对（交付原件 / 仓库 HEAD 树 / GitHub blob）：3/3 一致，见 `evidence\E02_GH_BLOB_COMPARE.txt`。
- R-3 只读门禁在 HEAD=C 复跑：`RESULT PASS=22 FAIL=0 SKIP=0  EXIT=0`，见 `evidence\E04_R3_GATE_AT_C.txt`。
- 台账：本轮登记于 G22 永久记忆（CHG-20261229-005）。
