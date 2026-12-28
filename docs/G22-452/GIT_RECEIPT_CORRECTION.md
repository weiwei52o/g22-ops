# G22-452｜G22-451 Git 最终回执补正记录

- 任务号：G22-452（第 1 项：Git 回执补正）
- 性质：文档勘误（追加不覆盖）+ 三端现场核验
- 执行时间：2026-12-28 21:59–22:0x（本机时间）
- 关联证据：`evidence\E01_git_state.txt`、`evidence\E02_g22451_docs_scan.txt`、`work\g22451_erratum_hashes.csv`

---

## 1. 问题定性

G22-451 的 `REPORT.md §9` 与 `CHECK.log` 的 `GIT RECEIPT` 段把**当时**的三端指针（`59fe840` / `b5b9f7d`）表述为"三端一致"的**最终**结果。事实是：这两个提交之后还有 `801ae2d`（`CHECK.log` 追加 `GIT RECEIPT`），随后 G22-452 又追加勘误提交。

因此问题不是"数字写错"，而是**口径错误**：把中间态写成了最终态，且未区分"哪次检查跑在哪个提交上"。本轮不伪造任何检查结果，只做三件事：标注历史、给出最终锚点、重跑真实核验。

## 2. 三端现场核验（T0 = 勘误前）

| 通道 | 命令 | 结果（2026-12-28 21:59） |
|---|---|---|
| 本地 HEAD | `git rev-parse HEAD` | `801ae2d41dd984baabed720019f819c42afef5a5` |
| origin/main（Gitea Private） | `git ls-remote origin refs/heads/main` | `801ae2d…` |
| github/main（Public 镜像） | `git ls-remote github refs/heads/main` | 首次 `Failed to connect to github.com:443`（21 s 超时）；改 `http.curloptResolve=github.com:443:140.82.114.3` 后取回 `801ae2d…` |
| GitHub API 旁证 | `GET /repos/weiwei52o/g22-ops/git/refs/heads/main` | `801ae2d…` |
| 既有 tag | `git tag -l` | `g22-449-final`、`g22-450-final`（G22-451 当时**没有** tag，这正是回执必须追着自己 sha 跑的原因） |

结论：T0 时三端确实同指 `801ae2d`，但 `801ae2d` 不是 G22-451 的"最终提交"，因为它之后还有本轮提交。**纯靠写死 sha 的回执永远追不上自己**——本轮改用 tag 锚定（见 §6）。

## 3. 逐条勘误

| # | 文件:行 | 原文（摘要） | 问题 | 处理 |
|---|---|---|---|---|
| 1 | `REPORT.md:201` | 交付提交 `ed3ef71 → 59fe840` | 漏了后续 `b5b9f7d`/`801ae2d` | 追加勘误段，列全 4 段提交链；原行不改 |
| 2 | `REPORT.md:202` | GitHub 镜像"同步至 `59fe840`" | 中间态被写成最终态 | 追加勘误段，明确最终以 tag 为准；原行不改 |
| 3 | `REPORT.md:203` | "三端一致性（selfcheck 实测）：`= 59fe840`" | 未说明该 selfcheck 实际跑在 `b5b9f7d` | 追加勘误段，明确"历史检查结果"与"最终提交结果"分栏；原行不改 |
| 4 | `CHECK.log:217–220` | `GIT RECEIPT` 段"回执基准 `b5b9f7d` / 三端一致 `b5b9f7d`" | 同上，且该段自述"由 HEAD=origin=github 断言" | 追加 `RECEIPT CORRECTION (G22-452)` 段说明已被取代；原段不改 |
| 5 | `SHA256SUMS.txt` | 20 条（不含 `scripts\selfcheck.ps1`） | 勘误后 `REPORT.md`/`CHECK.log` 变化，旧清单失效 | 重算为 21 条（补齐 `scripts\selfcheck.ps1`），头部写明重算原因 |

**未做**：没有改写任何既有行、没有 `rebase`/`amend`/`force`、没有删除历史提交、没有把旧 sha 从文中抹掉（抹掉等于伪造历史）。

## 4. 历史结果 vs 最终结果（口径表）

| 口径 | 内容 | 依据 |
|---|---|---|
| **历史检查结果** | `check.ps1` PASS=49 分别执行于 `59fe840`、`b5b9f7d`、`801ae2d` 与勘误后（4 次，日志逐次可见）；`selfcheck.ps1` PASS=18 执行于 `59fe840` 与 `b5b9f7d` | `CHECK.log` 第 2/57/135/234 与 112/190 行段头 |
| **未执行** | `801ae2d` 上**没有**重跑 selfcheck（该提交只追加 `CHECK.log`） | 如实登记，不补写 PASS |
| **最终结果** | 以 tag `g22-452-final` 指向的提交为准；三端一致性由 G22-452 的 `selfcheck.ps1` 在最终提交上实测 | 见 `07_Deploy\G22-452\CHECK.log` |

## 5. 原文零改动证明（追加不覆盖）

方法：追加前记录字节数与 SHA256；追加后取**前 N 字节**（N = 追加前字节数）重算 SHA256，必须等于追加前值。

| 文件 | 追加前 | 追加后 |
|---|---|---|
| `REPORT.md` | 13,558 B / `E509E9D1…076B1F` | 14,886 B / `059CD70C…358B74`；前 13,558 B 哈希 **一致 = True** |
| `CHECK.log` | 16,943 B / `B92A9A2E…0B0774` | 先 17,886 B / `5F9060C6…F415`（勘误段），再 22,029 B / `9E76F617…CDFDE`（勘误后 `check.ps1` 复跑 PASS=49 追加）；两段前缀哈希均已比对 **一致** |

复现脚本：`scripts\apply_451_erratum.ps1`（幂等性提示：脚本追加固定文本，重复执行会重复追加，勿重复跑）。

## 6. 最终锚点：不再追自身 sha

- 打轻量 tag **`g22-452-final`** 指向本轮最终提交，`main` 与 tag 一并推 Gitea + GitHub。
- 报告与日志统一写"**最终提交以 tag `g22-452-final` 为准**，现场取值 `git rev-parse g22-452-final`"。
- 这样任何后续提交（含本文档本身）都不会让回执失效。**tag 处置规则（G22-452R-2 修正，替代原"可由 `git tag -f` 前移并双推"的说法）**：
  - **已有 tag 不移动、不覆盖**（`g22-452-final` 保持指向 `ed2b067`；其历史上曾被 `tag -f` 前移一次，属已登记的方法瑕疵，不得再重复）；
  - 后续补正**只创建新的版本 tag**（`g22-452-final-r1`、`-r2`、`-r3` …），每个 tag 一经推送即不可变；
  - 代码/文档回退使用**普通 `git revert <sha>`** 产生新提交，靠新提交表达回退，不靠改写既有引用；
  - **禁止 `git reset --hard`、`git tag -f`、`git push --force`**（对 `main` 与任何 tag 一律禁止）。

## 7. 残留引用说明（为何不归零）

勘误后 `59fe840` / `b5b9f7d` 在文中仍有残留（`REPORT.md`：59fe840×9、b5b9f7d×4；`CHECK.log`：59fe840×6、b5b9f7d×12）。这些**全部处于"历史链/历史检查结果"语境**，是应当保留的历史事实；任务卡禁止改写历史，因此不追求字面归零，只保证每处都有明确口径（勘误段 + `RECEIPT CORRECTION` 段 + 本文档）。

## 8. 未伪造声明

本轮未运行任何未真实执行过的检查；未在 `801ae2d` 上虚构 selfcheck；`PASS=49`/`PASS=18` 的数字均来自 `CHECK.log` 中可定位的实际段；GitHub 连接失败的尝试也如实记录在 §2。
