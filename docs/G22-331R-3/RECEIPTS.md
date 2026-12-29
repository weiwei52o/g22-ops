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

## 4. 双检日志落位

| 轮次 | 执行 HEAD | 日志 |
| --- | --- | --- |
| final | A | `logs\final_check.log`、`logs\final_selfcheck.log`（并作为 `CHECK.log` 入仓于 B） |
| final2 | B | `logs\final2_check.log`、`logs\final2_selfcheck.log`（交付目录保留，volatile 不入 SHA256SUMS） |

每份 gate 日志头部携带 `# deliver=`、`# head=`、`# start=`，尾部携带 `RESULT PASS=.. FAIL=.. SKIP=..` 与 `EXIT=0`；selfcheck S-11 校对「日志头 HEAD == 当前 git HEAD」。