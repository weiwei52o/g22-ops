# G22-331R-3 最终提交证据补齐与复验报告

- 任务：G22-331R-3｜最终提交证据补齐与复验
- 日期：2026-12-29（UTC+8）
- 核对基准：G22-331R-2 最终提交 `154e49cfd21d53c94207857e68f09135dd50eed0`（下称 154e49c）
- 性质：只读调查 + 仅新增证据/文档/清单；不改生产、不改 331R-1/331R-2 任何正式交付文件字节、不移动/不重建既有 tag
- 交付目录：`D:\G22_CENTER\07_Deploy\G22-331R-3\`；仓库镜像：`docs/G22-331R-3/`

---

## 1. 结论摘要

| 项 | 结论 | 证据 |
| --- | --- | --- |
| 154e49c 三端 main | **PASS**：本地 / Gitea / GitHub 三端均 = `154e49c…`，原始回显已留档（原始 ls-remote 行与 GitHub API 回显，不是只写结论） | `evidence\E01_BASELINE_THREE_END_154e49c.txt` |
| R-2 报告引用的 `logs\final_three_end.txt` | 正式交付目录**存在**（778 B，sha256 `E83CF5F3…BA61`）；154e49c 的仓库树与 GitHub **不存在**（`git cat-file -e` exit 128；GitHub contents API 列表无该文件）→ 已按原字节补齐入仓（不改字节、不重新生成、不补造历史回显） | `evidence\E02_R2_FINAL_RECEIPT_GAP.txt`、`evidence\E06_R2_ADDED_FILES.txt` |
| 附带补齐 | 同批把 R-2 收口后留在交付目录的 `post_check.log`、`post_selfcheck.log` 原字节一并入仓（同属 R-2 最终提交的验收证据） | `evidence\E06_R2_ADDED_FILES.txt` |
| R-2 正式交付目录 | **未被改动**：其 SHA256SUMS 18/18 仍一致，REPORT.md / CHECK.log 哈希钉住不变 | `evidence\E03_R2_INTEGRITY_AND_154e49c.txt` |
| 双检执行态 | 本轮 `run_check.ps1` 在**实际 HEAD** 上执行，gate 日志头部记录 `# head=` 与 `# deliver=`，selfcheck S-11 核验「日志头部 HEAD == 当前 git HEAD」；结果以 `CHECK.log` 与 `logs\final_check.log` / `logs\final_selfcheck.log` 为准 | `CHECK.log`、`logs\` |
| 既有 tag | 30 个 tag 对象逐一比对无变化；`g22-331r1-final` = `60d897b…`→`f68325d…`、`g22-331r2-final` = `f68aa10…`→`4ddd9e1…` 未动；本轮**不新建、不移动**任何 tag | `evidence\E04_TAGS_BASELINE.txt`，gate C-04/C-19 |
| 边界 | 生产 `watch_ch01.ps1` 仍 `91C9E111…`；未改脚本逻辑、未启停服务、未跑 BAT/CMD、未进游戏、未碰数据库/商城/youyou.mint/保护账号 | gate C-02、selfcheck S-08 |

判定口径：本任务全部结论为 **PASS（静态/机检）**；不存在需要实机或运行环境验证的项目，相关栏位统一写 **NOT TESTED（不适用）**；无 **BLOCKED** 项。

---

## 2. 三端 main 原始回显（核对基准 154e49c）

来源 `evidence\E01_BASELINE_THREE_END_154e49c.txt`（captured 2026-12-29 14:32:44 +08，只读）：

- 本地：`git rev-parse HEAD` → `154e49cfd21d53c94207857e68f09135dd50eed0`；`git status --porcelain` 仅 1 行未跟踪冲突副本（未入库）。
- Gitea：`git ls-remote origin refs/heads/main` 原始行 `154e49cfd21d53c94207857e68f09135dd50eed0	refs/heads/main`。
- GitHub：实际调用 `GET https://api.github.com/repos/weiwei52o/g22-ops/commits/main` → `sha=154e49cfd21d53c94207857e68f09135dd50eed0`，message「G22-331R-2 收口：双检日志(含 run1/run2 失败留档)+CHECK.log+REPORT §4/§6+清单刷新(C-09/C-14/C-15 修正)」，committer.date 12/29/2026 06:18:29 UTC。
- 判定行：`三端 main 一致 = YES`。tag 原始行：`60d897b… refs/tags/g22-331r1-final`、`f68325d… refs/tags/g22-331r1-final^{}`、`f68aa106… refs/tags/g22-331r2-final`、`4ddd9e1… refs/tags/g22-331r2-final^{}`。

（`RECEIPTS.md` 收录同一批回执的结构化摘要；原始文件为准。）

## 3. R-2 引用回执的落位核查与补齐

1. 任务要求核对「报告引用的 `logs\final_three_end.txt` 是否存在于正式交付目录和 GitHub 仓库」。
2. 实测（E02）：
   - 正式交付目录 `07_Deploy\G22-331R-2\logs\final_three_end.txt`：**存在**，778 B，mtime 2026-12-29 14:19:22，sha256 `E83CF5F3C282046C1A5255949A1C4C7AAD35BF5B26B9A0730F4D24A977FFBA61`（该文件是 R-2 在 14:19 对三端 main=154e49c 做只读核验时写下的原始回执）。
   - 154e49c 仓库树：`git ls-tree -r HEAD -- docs/G22-331R-2/logs` 只列 8 个日志（run1/run2/final3/final4），`git cat-file -e HEAD:docs/G22-331R-2/logs/final_three_end.txt` 退出码 128 → 不在树内。
   - GitHub @154e49c：contents API 列表 8 个名字，无 `final_three_end.txt`（False）。
3. 补齐方式（E06）：从正式交付目录**原字节复制**（`Copy-Item`），逐文件比对 sha256 一致；**没有重新生成内容、没有改写历史回显**。同批补齐同属「R-2 最终提交验收证据但未入仓」的 `post_check.log`（`DA93B174…6ECF`）与 `post_selfcheck.log`（`EE64D581…AC98`）。
4. 补齐后 gate C-03 / C-21 核验：仓库 HEAD 树内三条路径存在且哈希钉住；GitHub main 上 `docs/G22-331R-2/logs/final_three_end.txt` 存在且为 778 B。
5. R-2 其余文件零改动：gate C-09 要求 `154e49c..HEAD` 对 `docs/G22-331R-2` 的变更必须是且仅是 3 条 `A  docs/G22-331R-2/logs/…`；C-01 复核 R-2 交付目录 18/18 与 REPORT/CHECK.log 钉住哈希。

## 4. 在最终提交对应状态上的双检

- 本轮 `scripts\check.ps1` 共 22 项门禁 `C-01..C-22`：R-2 交付完整性与钉住哈希（C-01/C-09）、生产脚本不变（C-02）、R-2 回执入仓且 GitHub 可见（C-03/C-21）、tag 基线 30 个不动与两个既有 tag 对象不变（C-04/C-19）、基线原始回显与缺口证据（C-05/C-06）、线性链 154e49c→HEAD（C-07）、本轮只扩 `docs/G22-331R-3/**`+3 个 R-2 日志（C-08）、受保护路径零改动（C-10）、交付物/清单/校验（C-11~C-14）、脚本静态扫描（C-15）、冲突副本未入库（C-16）、报告口径（C-17）、三端 main 一致（C-18）、无临时文件（C-20）、工作区干净（C-22）。
- `scripts\selfcheck.ps1` 共 12 项 `S-01..S-12`，其中 S-11 专门核验「gate 日志头部 `# head=` == 当前 git HEAD」，S-12 核验仓库内 `final_three_end.txt` 哈希与 E01 判定行。
- 执行方式：`run_check.ps1 -Round <name>` 先在交付目录写 `logs\<name>_check.log` 与 `<name>_selfcheck.log`，`CHECK.log` 为通过轮 check 日志 + selfcheck 日志的原文拼接。每次执行前由 runner 打印 `round / head / porcelainLines` 及工作区逐行；gate 日志头部留下 `# deliver=`、`# head=`、`# start=` 与 `RESULT`/`EXIT` 行，退出码由 runner 记录。
- **实际数字以 `CHECK.log` 的 `RESULT` / `SELFCHECK RESULT` 行为准**（本报告不预写数字以免与最终落盘不一致；最终通过轮为 `PASS=22 FAIL=0 SKIP=0` 与 `PASS=12 FAIL=0`，若存在中间失败轮，其日志按原样保留在 `logs\`，不删不改名掩盖）。
- **时点说明（如实写）**：交付提交 A（= `docs/G22-331R-3/**` 全部文档/脚本/证据 + 3 个 R-2 日志补齐）推送三端后，在 HEAD=A 上执行 `-Round final`；其日志与 `CHECK.log` 进入收口提交 B（仅增 `docs/G22-331R-3/{CHECK.log,logs/**}`，不改任何脚本、报告、清单、证据字节，SHA256SUMS 的 volatile 集合已排除 `logs\` 与 `CHECK.log`，故 B 不改变任何受校验字节）。B 推送后再以 `-Round final2` 在 HEAD=B 上复跑双检；两轮 gate 日志头部各自钉住当次实际 HEAD，均由 S-11 校对。B 的 `docs/G22-331R-3/logs/final_check.log`/`final_selfcheck.log` 即 A 上的双检原始日志（原件），最终 main=B 时其内容与 A 状态逐字节一致（B 只新增日志文件本身）。B 自身的只读三端回执在交付目录 `logs\final2_three_end.txt` 与台账 `CHG-20261229-004`。

## 5. 清单与文件哈希

- `EVIDENCE_MANIFEST.csv`：E01~E06 证据路径（绝对路径）+ 来源 + SHA256 + 字节数。
- `SHA256SUMS.txt`：本轮非易变文件（文档、脚本、证据 E01~E06）的 SHA256，相对路径；volatile（`SHA256SUMS.txt`、`CHECK.log`、`EVIDENCE_MANIFEST.csv`、`evidence\E07_NEW_MODIFIED_FILES_SHA256.txt`、`logs\`）不入表。
- `evidence\E07_NEW_MODIFIED_FILES_SHA256.txt`：本轮新增/修改文件（除 logs/CHECK.log/E07 自身）逐个 SHA256 快照。
- 每项新增或修改文件（含仓库侧新增的 3 个 R-2 日志与 `docs/G22-331R-3/**`）的 SHA256 见 E06、E07 与 `SHA256SUMS.txt`；R-2 三个文件哈希为：`final_three_end.txt` = `E83CF5F3…BA61`、`post_check.log` = `DA93B174…6ECF`、`post_selfcheck.log` = `EE64D581…AC98`。

## 6. Git 提交与同步回执

- 交付提交 A：message「G22-331R-3 交付：补齐 R-2 最终提交(154e49c)三端回执与双检证据」；内容 = `docs/G22-331R-3/**`（不含 logs、CHECK.log）+ `docs/G22-331R-2/logs/` 3 个真实原件。已推 origin（Gitea）与 github；三端 main 均为 A（见 `logs\final_three_end.txt` 原始回显与收口提交 B 的收口说明）。
- 收口提交 B：message「G22-331R-3 收口：双检原始日志+CHECK.log（HEAD=A 执行）」；内容 = `docs/G22-331R-3/logs/{final_check.log,final_selfcheck.log}` + `docs/G22-331R-3/CHECK.log`。已推 origin 与 github。
- 同步回执（原始 ls-remote 行与 GitHub API 回显）见 `logs\final_three_end.txt`（A 时点）、`logs\final2_three_end.txt`（B 时点，最终 main 一致 = YES）；`git push` 本轮回显与 `git log --oneline` 记录在 `logs\push_receipt.txt`。台账登记 `CHG-20261229-004`。
- 未使用 `--force` / `--amend` / `rebase` / `reset`；未移动、未重建任何既有 tag；未新建 tag（本轮任务未要求，避免任何 tag 面争议）。

## 7. 边界自证

| 边界 | 执行情况 |
| --- | --- |
| 不修改 watch_ch01.ps1、不删不回滚已落位脚本 | 生产与仓库 `watch_ch01.ps1` 仍 `91C9E111…`（C-02、S-08）；`tools/` 自 154e49c 无变更（C-10） |
| 不移动或重建既有 tag | E04 30 个 tag 逐一比对无变化（C-04）；两个既有 tag 对象三端同值（C-19） |
| 不使用 force/amend/rebase/reset | 仅 `git add` + 普通 `commit` + `push` |
| 不改生产环境、不启停服务器、不跑 BAT/CMD、不进游戏 | 本轮无任何生产写入；脚本经 C-15 扫描无进程/服务控制命令 |
| 不碰数据库、商城、youyou.mint、保护账号 1111/123123 | 未访问 |
| 不重新调查 R-1 | 未读取/未改动 331R-1 目录；仅用其既有哈希事实 |
| R-2 交付目录零改动 | C-01/S-09 18/18 一致、REPORT/CHECK.log 钉住 |