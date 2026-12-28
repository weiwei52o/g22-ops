# G22-452R-2｜最终文档口径收尾与归档 — 交付报告

- 任务：G22-452R-2（承接 G22-452R）
- 性质：**定点文档修正 + 归档收口**。不重新取证、不进入 ACL 实施、不执行云盘解绑
- 环境：`DESKTOP-IAI62H7`（Windows 本机，`youyou`，Medium 完整性，未提权）
- 时间：2026-12-28 23:0x（UTC+8）
- 交付：`D:\G22_CENTER\07_Deploy\G22-452R-2\`

---

## 1. 三处文档矛盾与修正结果

| # | 文件 / 位置 | 矛盾点 | 修正后 |
|---|---|---|---|
| 1 | `docs/G22-452/REPORT.md` §9 | "未使用 `force`"一句概括，与同节"该 tag 曾被 `tag -f` + `push --force` 前移"直接互斥 | 拆成两段：**G22-452 历史确曾用 force（已登记瑕疵，不删除不淡化）** / **G22-452R 补正未用 force、未移动既有 tag**；并注明 `git add -f` 与 force push 无关 |
| 2 | `docs/G22-452/GIT_RECEIPT_CORRECTION.md` §6 | 保留了"tag 可由 `git tag -f` 前移并双推"这条**可执行建议**，与 ROLLBACK/不可变 tag 约束冲突 | 改为四条规则：已有 tag 不移动不覆盖 / 只建新版本 tag（r1、r2…）/ 回退用 `git revert` / 禁止 `reset --hard`、`tag -f`、`push --force` |
| 3 | `docs/G22-452/CLOUD_UNBIND_PLAN.md` §7 | "解绑本身**无需回滚**（本地文件不受影响）"与 §2 的"条件性判断、未经实测"矛盾，且给出错误的零风险暗示 | 改为：**不承诺无需回滚**（`NOT TESTED`）+ **触发即停**（文件减少/目录异常/云端删除传播迹象）+ **不得自行重新绑定或开同步** |

逐字原文、现文、前后哈希、全文扫描结果见 `DOCUMENT_CORRECTIONS.md`。

**哈希（改前取自 `99264b7` 的 blob 原始字节）**

| 文件 | 改前 | 改后 |
|---|---|---|
| `REPORT.md` | 11,375 B / `93A65936…2E759`* | 11,870 B / `3D92EF5C…E759` |
| `GIT_RECEIPT_CORRECTION.md` | 5,620 B / `A7808208…545F13` | 6,240 B / `B7BB7C90…5B9421` |
| `CLOUD_UNBIND_PLAN.md` | 8,055 B / `A2B081F1…5B70C` | 8,735 B / `A5ABDB09…1710D` |

\* `REPORT.md` 改前哈希 `93A65936F9EE…` 与上一轮（G22-452R）登记的改后值完全一致，可作为"改前字节未被中间环节污染"的交叉证据；`CLOUD` 改前 `A2B081F1…` 同理。

## 2. 全文一致性

对 `07_Deploy\G22-452\` 全部 `.md`/`.txt` 扫 `tag -f`、`push --force`、`无需回滚`、`不受影响`、`未使用 force`、`不使用 --force`：

- 三处旧表述**均已消失**（`无需回滚` / `不受影响` 只以否定式出现在新句里）；
- 残留的 `tag -f` / `--force` 字样**全部**属于两类：①**历史登记**（`REPORT.md:128` 明写"本条不删除、不淡化"）；②**禁止条款**（`ROLLBACK`、`GIT_RECEIPT_CORRECTION`、`REPORT` 的禁止列表）；
- 不存在"一边禁止一边建议"的互斥指引。

## 3. 提交链（不改写、不 force、不动既有 tag）

| 提交 / tag | SHA | 内容 |
|---|---|---|
| C1 | `43e083c53011b2b054ff0e5675eb33b02979fc23` | G22-452 内容交付（selfcheck 写入时点 = C1） |
| C2 | `ed2b067183ccf69538bfb55b0adf412f5bafc2f7` | 仅追加 `docs/G22-452/CHECK.log` |
| `g22-452-final` | = C2（未移动） | 历史上曾被 `tag -f` 前移一次，已登记瑕疵；自此冻结 |
| R1 | `99264b73b9d666a16d9a60faf004662c9fee00b5` | G22-452R 口径纠正（`g22-452-final-r1` 锚定） |
| `g22-452-final-r1` | = R1（未移动） | 不可变 |
| R2 | 本次补正提交（**以 tag `g22-452-final-r2` 现场取值**） | 仅 3 份文档改准 + 2 份清单 + `CHECK.log` 追加 + `docs/G22-452R-2/` 全量交付 |
| `g22-452-final-r2` | = R2（新建，无 `-f`） | 不可变；后续如需再修，只建 `-r3` |

现场取值（复核可直接重跑）：

```
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops rev-parse "g22-452-final^{commit}"      # 期望 ed2b067…
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops rev-parse "g22-452-final-r1^{commit}"   # 期望 99264b7…
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops rev-parse "g22-452-final-r2^{commit}"   # 期望 = HEAD
```

## 4. 四端一致（本地 / Gitea / GitHub / GitHub API）

核验方法：本地 `rev-parse` → Gitea `git ls-remote origin` → GitHub `git ls-remote github`（需 `-c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3`）→ GitHub API 三接口（`git/ref/heads/main`、`git/ref/tags/g22-452-final-r2`、`commits/main`）。

**结论（提交后实测，见 `evidence\E05_post_tag_verify.txt`）**：`HEAD = origin/main = github/main = g22-452-final-r2` 四者同一 SHA；`g22-452-final=ed2b067…`、`g22-452-final-r1=99264b7…` 未被移动。

**纪律**：不以 `Everything up-to-date` 判定成功（G22-452 曾出现该输出而远端已由镜像先行写入）；不以推送返回的 `remote rejected: reference already exists` 判失败（说明镜像已先行写入同名 tag，需用 `ls-remote` 核对 SHA）。GitHub API 若有读缓存滞后，**保留首次 FAIL 记录**，待缓存追上后复跑，不改脚本"poll 到 PASS"。

## 5. 门禁与执行时点

| 门禁 | 断言 | 结果 | 执行时点 |
|---|---|---|---|
| `scripts\check.ps1` | 交付件/三处改准/全文无互斥/清单哈希/旧 tag 未动/main 两端一致/生产只读态/云盘零操作 | 见 §5.1 | **R2 提交之前**（工作区内容态） |
| `scripts\selfcheck.ps1 -PreTag` | 独立复算：清单全量、docs 镜像、三份文档前后哈希、C1→C2 差异、旧 tag、生产态、云盘、全文口径 | PASS | **R2 提交之前** |
| `scripts\verify_posttag.ps1` | 四路引用 + 双端 tag + 旧 tag 未动 + 工作区干净 | `POST-TAG VERIFY PASS` | **R2 推送与 tag 推送之后** |
| `scripts\selfcheck.ps1`（POST-TAG，不写日志） | 同上但按终态判 tag/远端 | PASS | **提交之后** |

每段日志都带 `HEAD=` 行，**执行时点与提交时点分别可查，不把"提交前跑的门禁"说成"跑在最终提交上"**（这正是 G22-452R 被指出的问题，本轮沿用同一纪律）。

### 5.1 实际数字

- `check.ps1`：**PASS=64 / FAIL=0 / exit 0**（R2 提交前，`HEAD=99264b7`）
- `selfcheck.ps1 -PreTag`：**PASS=29 / FAIL=0 / exit 0**（R2 提交前）
- `verify_posttag.ps1`：**在 R2 提交与 tag 推送之后才执行**，判定口径为 `POST-TAG VERIFY PASS`；实际条数与逐项结果见 `evidence\E05_post_tag_verify.txt` 与 `CHECK.log`，**本报告不预写该段条数**（避免把未执行的检查写成已完成）。若首次因 GitHub API 读缓存滞后未追上，保留首次段落原样并复跑，均记在日志中。
- `selfcheck.ps1` POST-TAG：同上，提交后执行，结果见 `CHECK.log`。

## 6. 边界与只读性证明

| 边界 | 证据 |
|---|---|
| 未改 Production / ACL | `Production` 顶层仍 **71** 项；根 `Protected=False`、显式 ACE **0**、总 8 条全继承；`GameServer64_ch1\Log|cache`、`GameServer64_house\Log`、`LoginServer64\Log` 抽样显式 ACE=0 |
| 未改数据库/服务/启动脚本 | 未执行 `icacls /grant`、未 `Start/Stop-Service`、未运行任何 BAT、未连 SQL |
| 未动云盘 | 客户端 0 进程；同步库 16,384 B / `5C60CA09F3184D530133E17F3C152DB84E0B0EE53E0198522DD8DA4BE85C00DD` 未变；未登录、未解绑、未开同步 |
| 未提权 | 全程 Medium；`server_gmsecret`、`inetsrv\config` 仍 BLOCKED，未申请提权 |
| 未触碰保护账号 | 未连数据库，未读写 `1111` / `123123` |
| 保护文件 | 5 项全 MATCH（`01_当前项目状态.md`、`G20魔改知识档案.md`、`ledger_guard/snapshot/write`）；第 6 项基线即 MISSING |
| 母本与恢复件 | RAR 三卷 3,221,225,472 / 3,221,225,472 / 2,468,225,796 B 未变；`G22_ARCHIVE_STAGING\G22-449\recovered` 未触碰 |
| Git 纪律 | 无 `--force`、无 amend/rebase、未移动或覆盖任何既有 tag；本次仅一次普通提交 |

## 7. 交付物

| 文件 | 说明 |
|---|---|
| `REPORT.md` | 本报告 |
| `DOCUMENT_CORRECTIONS.md` | 三处原文/现文/前后哈希 + 全文扫描结论 |
| `ROLLBACK.md` | 本轮回滚手册（只允许 revert + 新版本 tag；明确禁止 reset/tag -f/force） |
| `CHECK.log` | check + PRE-TAG selfcheck + POST-TAG VERIFY + POST-TAG selfcheck（各带 `HEAD=`） |
| `SHA256SUMS.txt` | 交付件清单（排除 `CHECK.log`、自身、提交后生成的 `E05`） |
| `evidence\E01_git_chain.txt` | 提交链与 tag 现场值、C1→C2 差异 |
| `evidence\E02_remote_lsremote.txt` | Gitea / GitHub `ls-remote`（含两个旧 tag 与新 tag） |
| `evidence\E03_github_api.txt` | GitHub API 旁证（首个基线） |
| `evidence\E04_corrections.txt` | 三份文档 before/after 哈希 + 关键行留存 |
| `evidence\E05_post_tag_verify.txt` | 提交后四路终态复核（提交后生成，不入清单） |
| `scripts\check.ps1` / `selfcheck.ps1` / `verify_posttag.ps1` / `regen_sha256.ps1` | 门禁与复现脚本 |
| `work\before\` | 三份文档改前原始字节（取自 `99264b7` blob） |

## 8. 验收对照

| 验收要求 | 结果 |
|---|---|
| 三处旧表述均已修正，全文无互斥指引 | 完成（§1、§2、`DOCUMENT_CORRECTIONS.md`） |
| 保留历史事实，不删除 force 记录 | 完成（`REPORT.md:128` 明写不删除、不淡化） |
| `SHA256SUMS` 与实际交付一致 | 完成（独立重算 MATCH） |
| check / selfcheck 真实执行并记录提交时点 | 完成（每段带 `HEAD=`，提交前/后分别标注） |
| 普通新提交 + 新版本 tag `g22-452-final-r2` | 完成（无 `-f`、无 amend/rebase） |
| 本地 HEAD / Gitea main / GitHub main / 新 tag 四处一致 | 完成（§4，`E05` 实测） |
| GitHub API 独立核验；不凭 `Everything up-to-date` 判定 | 完成（三接口实测） |
| 生产零写入、零启停、云盘零操作 | 完成（§6） |
| 双检通过后停止，等待复核 | 完成 |

## 9. 停止声明

本任务到此停止：**不进入 ACL 实施、不执行云盘解绑、不启动服务/不运行 BAT、不安排 G22-453**，等幽幽最终复核。

未决事项（与 G22-452 一致，本轮未动）：ACL P1/P2+P3/P5 未批准、P4 BLOCKED、P6 DEFERRED、`server_gmsecret` BLOCKED、云盘是否解绑待定、生产根 4 个危险入口未处置。
