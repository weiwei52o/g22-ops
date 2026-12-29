# G22-331R-3 三端回执与同步记录（RECEIPTS）

> 原始回显文件在 `evidence\E01_BASELINE_THREE_END_154e49c.txt`（基线 154e49c）与 `logs\final_three_end.txt` / `logs\final2_three_end.txt`（本轮提交 A / 收口提交 B 时点）与 `logs\push_receipt.txt`。本文件只是索引，遇不一致以原始文件为准。

## 1. 基线：G22-331R-2 最终提交 154e49c（只读，captured 14:32:44 +08）

| 端 | 取数命令 | 原始值 |
| --- | --- | --- |
| 本地 | `git -C repo rev-parse HEAD` | `154e49cfd21d53c94207857e68f09135dd50eed0` |
| Gitea origin | `git -C repo ls-remote origin refs/heads/main` | `154e49cfd21d53c94207857e68f09135dd50eed0	refs/heads/main` |
| GitHub | `GET api.github.com/repos/weiwei52o/g22-ops/commits/main` | `sha=154e49cfd21d53c94207857e68f09135dd50eed0`，committer.date `2026-12-29T06:18:29Z` |

判定行：`三端 main 一致 = YES`。

tag 原始行（同次 ls-remote）：

```
60d897b6af15c3127c7b00a39b1993edda015c33	refs/tags/g22-331r1-final
f68325d2329e6eeb42683fa555c20992c0a64a61	refs/tags/g22-331r1-final^{}
f68aa106413280d0df66f165e9f0e5c7adc6dbb2	refs/tags/g22-331r2-final
4ddd9e1660c0031b36756fe2107fdf5f999eea32	refs/tags/g22-331r2-final^{}
```

## 2. R-2 引用回执落位（E02 / E06）

| 位置 | 154e49c 时点 | 本轮处理后 |
| --- | --- | --- |
| 正式交付目录 `07_Deploy\G22-331R-2\logs\final_three_end.txt` | 存在（778 B / `E83CF5F3…BA61`） | 未改动 |
| 仓库树 `docs/G22-331R-2/logs/final_three_end.txt` | 不存在（`git cat-file -e` exit 128） | 原字节补齐入仓，同哈希，C-03 核验 |
| GitHub main 同路径 | 不存在（contents API 列表 8 项无它） | C-21 核验：存在，778 B |

同批补齐：`post_check.log` = `DA93B17498A257236749399CC0165E5733A83F138FCC785431877CFD84006ECF`，`post_selfcheck.log` = `EE64D58188FE5413160C771A85D957553BA4D3F279B44D8EFB821E95B1A9AC98`。

## 3. 本轮提交的三端同步

| 提交 | 内容 | origin/GitHub 推送 | 三端回执 |
| --- | --- | --- | --- |
| A（交付提交） | `docs/G22-331R-3/**`（不含 logs/CHECK.log）+ `docs/G22-331R-2/logs/` 3 件 | 见 `logs\push_receipt.txt` | `logs\final_three_end.txt`（原始 ls-remote 行 + GitHub API sha + `三端 main 一致 = YES`） |
| B（收口提交） | 仅增 `docs/G22-331R-3/logs/{final_check.log,final_selfcheck.log}` 与 `docs/G22-331R-3/CHECK.log` | 见 `logs\push_receipt.txt` | `logs\final2_three_end.txt`（最终 main 一致 = YES） |

- 提交哈希：A 与 B 的 40 位哈希分别见 `logs\push_receipt.txt`（push 回显 `旧..新 main -> main`）与 `logs\final_three_end.txt` / `logs\final2_three_end.txt` 的 `[local] HEAD` 行、以及台账 `CHG-20261229-004`。
- 既有 tag 未动：`g22-331r1-final`、`g22-331r2-final` 三端对象与 154e49c 时点相同（gate C-19）；其余 28 个 tag 对象逐一与 E04 基线一致（C-04）。
- 本轮未新建 tag。

## 4. 双检日志落位（A 时点 / B 时点严格分离）

> 注意：两轮日志的执行 HEAD 不同，**不得把 A 轮日志当作 B 提交的执行结果**；以每份日志头部 `# head=` 为准。

| 轮次 | 时点 | 执行 HEAD（日志头 `# head=`） | 日志文件 | 结论行 |
| --- | --- | --- | --- | --- |
| final | **A 时点**（交付提交 b68243c 当次 HEAD） | `b68243ccf1ac02f0b9149f41ba44b02a005298f3` | `logs\final_check.log`、`logs\final_selfcheck.log`（同日拼接为 `CHECK.log`，随提交 B 入仓） | `RESULT PASS=22 FAIL=0 SKIP=0`；`SELFCHECK RESULT PASS=12 FAIL=0` |
| final2 | **B 时点**（收口提交 902c5c5 当次 HEAD） | `902c5c55d60e764c162afbcfe7de040ee241716f` | `logs\final2_check.log`、`logs\final2_selfcheck.log`（R-4 起入仓，见 §5） | `RESULT PASS=22 FAIL=0 SKIP=0`；`SELFCHECK RESULT PASS=12 FAIL=0` |

每份 gate 日志头部携带 `# deliver=`、`# head=`、`# start=`，尾部携带 `RESULT PASS=.. FAIL=.. SKIP=..` 与 `EXIT=0`；selfcheck S-11 校对「日志头 HEAD == 当前 git HEAD」。`CHECK.log` 只由 **final 轮（A 时点）** 两份日志拼成，不代表 B 提交上的执行结果；B 时点结果仅以 `final2_*` 两份日志为准。

## 5. R-4 补正：B 时点原始证据入仓（2026-12-29 新增，追加说明）

R-3 交付时 `final2_*` 三件仅保存在正式交付目录，未入仓；R-4 原字节补入 `docs/G22-331R-3/logs/`（未重跑、未改动任何脚本）：

| 文件（交付目录原件 → 仓库同路径） | 字节数 | SHA256 | 时点 |
| --- | --- | --- | --- |
| `logs\final2_check.log` | 2401 B | `8A2D8B87A56E0093188714FC07785F74E7B830EE631EBEA160966BB5A581AC34` | B 时点（日志头 `# head=902c5c5…`） |
| `logs\final2_selfcheck.log` | 1130 B | `6FD446E319421FC44FC161722A506F06D8A4C8576B2025E07C5F35540C607887` | B 时点（校验对象 `final2_check.log`） |
| `logs\final2_three_end.txt` | 781 B | `60B2B40C9179C01D402378CB33329E14CF5EF26E7954B82990FDBD8930F09D81` | B 时点（captured 14:36:24 +08，三端 main=`902c5c55…`，`三端 main 一致 = YES`） |

- A 时点三件（`final_check.log` / `final_selfcheck.log` / `final_three_end.txt`）内容未动，仍与 B 提交时入仓字节一致。
- 本节追加仅修改本文件叙述与 `SHA256SUMS.txt` 中本文件对应哈希行（旧哈希 `8688200FFEEC60077C37AA8A5191378E525114B17594C9C42C995B2FA802BB7F` 记录于 R-4 的 CORRECTION_LOG）；其余证据文件、脚本、R-1/R-2 交付内容零改动。
- R-4 自身回执（push 回显、入仓后三端 main 核对）见 `D:\G22_CENTER\07_Deploy\G22-331R-4\`，并在仓库 `docs/G22-331R-3/r4_receipts/` 留存副本。