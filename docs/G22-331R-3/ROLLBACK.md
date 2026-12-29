# G22-331R-3 ROLLBACK（回滚方案）

## 0. 结论

本任务**只读生产**，只新增：交付目录 `D:\G22_CENTER\07_Deploy\G22-331R-3\`、仓库目录 `docs/G22-331R-3/`、仓库 `docs/G22-331R-2/logs/` 下 3 个原字节文件、台账追加条目（`CHG-20261229-004`、每日日志、`19` 交接摘要）。**无生产回滚操作**；不删除、不回滚任何已落位脚本（`05_Tools\Scripts\_tools\watch_ch01.ps1` 未动，仍 `91C9E111…`）。

## 1. 逐文件回滚（仅限本轮新增物；均为可逆删除/Revert）

| # | 新增/修改物 | 回滚方式 | 回滚后核验 |
| --- | --- | --- | --- |
| P-01 | `D:\G22_CENTER\07_Deploy\G22-331R-3\`（整目录） | 仅当确认无需保留证据时整目录删除；否则保留 | 目录不存在；`07_Deploy\G22-331R-1`、`G22-331R-2` 未受影响 |
| P-02 | 仓库 `docs/G22-331R-3/`（提交 A+B） | 在仓库 `git revert <B> <A>`（生成反向提交，不改写历史）或保留；禁止 reset --hard | `git ls-tree HEAD docs/G22-331R-3` 为空 |
| P-03 | 仓库 `docs/G22-331R-2/logs/final_three_end.txt` | `git revert <A>` 只撤该文件；**注意**：R-2 报告引用该回执，撤回会使 R-2 回执继续缺仓（不推荐回滚） | `docs/G22-331R-2/logs` 回到 8 个文件；R-2 交付目录仍保留原文件 |
| P-04 | 仓库 `docs/G22-331R-2/logs/post_check.log` | 同 P-03 | 同上 |
| P-05 | 仓库 `docs/G22-331R-2/logs/post_selfcheck.log` | 同 P-03 | 同上 |
| P-06 | 台账 `03_Project_Memory\_registry\events.jsonl` 的 `CHG-20261229-004` 行 + `03/02/每日工作日志` 对应条目 | 不回删（台账只追加）；如判定误记，追加一条纠错条目（不改旧行） | 台账 check/selfcheck PASS |
| P-07 | 台账 `19_交接摘要.md` 顶部新增节 | 不回删，仅可追加更正说明 | 同一段时间两节并存、最新节为更正 |
| P-08 | 本轮后台/临时产物 | 无（`logs\` 内均为证据日志，按证据保留，不清理） | 无 `.tmp/.bak/.orig` 残留（gate C-20） |
| P-09 | 本轮由 `run_check.ps1` 生成的 `logs\*.log`、`CHECK.log` | 属证据，不删除；如需清理仅限副本，不得删除交付目录原件 | — |
| P-10 | `D:\G22_CENTER\07_Deploy\G22-331R-2\` 内任何文件 | **不适用**：本轮未修改 R-2 交付目录（C-01/S-09 18/18 一致） | R-2 目录字节与 154e49c 时点一致 |
| P-11 | 生产目录任何文件 | **不适用**：本轮未写生产 | `watch_ch01.ps1` 仍 `91C9E111…` |
| P-12 | 既有 Git tag（30 个） | **禁止操作**：本轮未移动/未重建，任何情况下不得 `tag -f` | E04 基线逐一比对一致 |

## 2. 不可回滚 / 禁止项

- 禁止 `git push --force`、`git reset --hard`、`git rebase`、`git commit --amend`、`git tag -f` 或删除远端 tag。
- 禁止删除 331R-1/331R-2 任何既有文件、日志与备份。
- 禁止删除 `05_Tools\Scripts\_tools\watch_ch01.ps1`。

## 3. 回滚后核验清单

1. `git -C D:\G22_CENTER\04_Repository\g22-ops status --short` 仅剩未跟踪冲突副本；
2. `git rev-parse HEAD` == `git ls-remote origin refs/heads/main` 首列 == GitHub API `commits/main.sha`；
3. `git show-ref --tags` 与 `evidence\E04_TAGS_BASELINE.txt` 30 行逐一一致；
4. `07_Deploy\G22-331R-2\SHA256SUMS.txt` 18/18 仍一致；
5. 台账 `mem.ps1 check` / `mem.ps1 selfcheck` 均 PASS。