# G22-331R-2 331R-1 落位授权与 Git 证据链复核 — 交付报告

- 任务：G22-331R-2（只读复核；只补证据和文档，不扩大修改范围）
- 执行时点：2026-12-29 14:00–14:2x（本机 DESKTOP-IAI62H7，`D:\G22_CENTER`； PowerShell 7.6.4；云主机 vm 仅用于读取 R-1 任务卡原件）
- 交付目录：`D:\G22_CENTER\07_Deploy\G22-331R-2\`；仓库镜像 `docs/G22-331R-2/`
- 性质：**只读调查**。未改 `youyou.mint` / `shangdian.mint` / ItemDB / 数据库；未部署、未启停服务器；未跑 BAT/CMD；未进游戏；未碰 1111/123123；未 force/amend/rebase/reset；**未移动、未覆盖任何既有 tag**；未改 331R-1 任何文件。

---

## 1. 结论（先行）

| # | 核查事项 | 判定 | 依据（详见对应文档） |
| --- | --- | --- | --- |
| 1 | 把 `watch_ch01.ps1` 写入 `05_Tools\Scripts\_tools\` 是否有明确授权 | **动作级 PASS / 路径级 BLOCKED（待幽幽裁定）** | 任务卡 L10、L34-37 明确写「脚本落位」；但**未点名** `05_Tools\Scripts\_tools\`，与 L89「不部署到正式环境」、L111「不得自行部署」冲突；无独立审批记录 → 不得写“用户已批准” → **AUTH_CHECK.md** |
| 2 | 落位是否等于「部署启用」或「运行监视」 | **不等于；部署启用未执行（有证据）；运行监视 NOT TESTED** | 落位只新增 1 个只读采样脚本（目录 25→26）；启动链零改动；未运行监视程序 → AUTH_CHECK.md §2.4 |
| 3 | 提交 B `f68325d` / C `f0934c4` / tag `g22-331r1-final` 关系 | **PASS（无歧义）** | 线性 A→B→C；tag=annotated 对象 `60d897b…` → B `f68325d…`（tagger 13:44:24）；C 为 B 之后纯文档收口 → **GIT_CHAIN.md** |
| 4 | E08 时点与覆盖范围 | **PASS（带缺口声明）** | E08 生成 13:44:54，覆盖 B（当时三端 main = B），**不覆盖 C**；“三端 tag 一致”行无原始输出——由本轮 E05 补测 → **E08_SCOPE.md** |
| 5 | 提交 C 之后三端 main | **PASS** | 本地 = Gitea = GitHub = `f0934c47df17ac8fbc0bbcf64c4b1f82441df24c`（14:09–14:11 实测，`evidence\E05_THREE_END_VERIFY.txt`） |
| 6 | 三端 tag 是否一致 | **PASS** | 本地 / Gitea origin / GitHub API 均为对象 `60d897b6af15c3127c7b00a39b1993edda015c33` → `f68325d2…`（E05） |
| 7 | 既落位脚本、331R-1 文件、旧 tag 是否被动过 | **PASS（零改动）** | 331R-1 SHA256SUMS 23/23；生产脚本 `91c9e111…`；29 个 tag 对象逐一未变 → **BEFORE_AFTER.md** / E06 |

**一句话**：Git 证据链与三端状态都核清了、是干净的；唯一需要幽幽拍板的是「落位到底算不算『不部署到正式环境』」这条口径冲突 —— 该项标 **BLOCKED**，本轮不删、不回滚、不替幽幽下结论。

---

## 2. 对应任务卡要求的四项交付

| 任务卡要求 | 文件 | 说明 |
| --- | --- | --- |
| 授权依据核查表 | `AUTH_CHECK.md` | 任务卡原文条款逐行（含行号）+ 动作/路径/审批/部署 四层判定 |
| B/C/tag 关系说明 | `GIT_CHAIN.md` | 线性链、三提交明细、tag 对象、指向 B 的含义、为何不移 tag |
| 三端 main 最终一致性证据 | `evidence\E05_THREE_END_VERIFY.txt`（+ REPORT §5） | 本地 `rev-parse`、origin `ls-remote` 原始行、GitHub REST API 返回、tag 三端对象 |
| E08 证据时点与覆盖范围说明 | `E08_SCOPE.md`（+ `evidence\E04_E08_RECEIPT.txt`） | 时间轴 13:43:59→13:44:24→13:44:54→13:45:06；覆盖 B 不覆盖 C；缺口如实列 |
| 明确给出 PASS / BLOCKED / NOT TESTED | 本报告 §1 / §3 | — |
| 更新报告前后差异及 SHA256 | `BEFORE_AFTER.md` + `evidence\E09_NEW_FILES_SHA256.txt` + `SHA256SUMS.txt` | 既有文件前=后；本轮仅新增 |
| 回滚（逐文件，仅新增文档） | `ROLLBACK.md` | 只回滚 R-2 新增物；**不含**已落位脚本、不含 tag |

---

## 3. 全表判定（PASS / BLOCKED / NOT TESTED）

| 判定 | 条目 |
| --- | --- |
| **PASS** | ① 动作级授权依据（任务卡 L10/L34-37）；② 部署启用未执行（启动链零改动）；③ B/C/tag 链与对象（E03/E05）；④ E08 时点/覆盖核清（E04）；⑤ C 后三端 main = f0934c4（E05）；⑥ 三端 tag 同对象（E05）；⑦ 331R-1 文件 23/23 且生产脚本哈希不变（E06）；⑧ 29 tag 未动（E03/E08_TAGS_BEFORE）；⑨ 双检（见 §4） |
| **BLOCKED** | 落位到 `05_Tools\Scripts\_tools\` 的**路径级授权**（未点名 + 与「不部署到正式环境/不得自行部署」条款冲突 + 无独立审批）→ 等幽幽裁定；裁定前不删、不回滚 |
| **NOT TESTED** | 「运行监视」的实机行为（两轮均禁止在正式环境运行监视程序）；「部署启用」若按“接入启动链”理解则**未执行**（不是没测，是没做） |
| 不适用 | 本轮无生产回滚操作（见 ROLLBACK.md） |

---

## 4. 双检回执（真实数字，见 `CHECK.log` / `logs\final_check.log` / `logs\final_selfcheck.log`）

- `scripts\check.ps1`：22 项门禁 `C-01..C-22`，涵盖：331R-1 完整性与生产哈希（C-01~C-03）、tag 基线与旧 tag（C-04/C-20）、任务卡哈希（C-05）、提交链/文件数（C-06/C-08）、E08 原件（C-07）、本轮只扩 `docs/G22-331R-2/`（C-09）、受保护仓库路径零改动（C-10）、交付物与三张清单（C-11~C-14）、脚本静态扫描（C-15）、冲突副本未入库（C-16）、结论词（C-17）、三端 main（C-18）、R-2 tag 三端同对象（C-19）、临时文件（C-21）、工作区干净（C-22）。
- 结果：`check` `PASS=22 FAIL=0 SKIP=0`；`selfcheck` `PASS=11 FAIL=0`；`run_check.ps1 -Round final` → `BOTH PASS`（exit 0）。（具体数字以 `CHECK.log` 的 `RESULT` 行为准。）
- **执行时点（如实写，不把检查说成跑在最终提交上）**：`run_check -Round final` 在「本轮第一个提交（交付提交）已推送三端、tag 已打」之后执行；检查当时三端 main = 交付提交，C-18/C-19 即按该时点断言。其后只多一个**收口提交（仅增 logs/CHECK.log/§6 与刷新清单）**，不改任何脚本与证据；三端最终 main 见 §6 与台账。
- GitHub `git ls-remote` 直连在本轮 4 IP 轮试全部失败（见 E05 §[5]：前 3 个 IP `Recv failure: Connection was reset`，第 4 个 21 s 超时）；门禁 C-18/C-19 的 GitHub 侧改用 **REST API 只读端点**。门禁里对 GitHub API 失败会记 `github=none` 并 FAIL（不静默通过）。

---

## 5. 三端 main 最终一致性证据（摘）

来源：`evidence\E05_THREE_END_VERIFY.txt`（captured 2026-12-29 14:09:04 – 14:11:34 +08，只读）：

| 端 | `refs/heads/main` | 取数方式 |
| --- | --- | --- |
| 本地 HEAD | `f0934c47df17ac8fbc0bbcf64c4b1f82441df24c` | `git rev-parse HEAD` |
| Gitea origin | `f0934c47df17ac8fbc0bbcf64c4b1f82441df24c` | `git ls-remote origin refs/heads/main`（原样 RAW 行在 E05） |
| GitHub | `f0934c47df17ac8fbc0bbcf64c4b1f82441df24c` | API `/repos/weiwei52o/g22-ops/commits/main`（message = “G22-331R-1 收口证据：三端核验回执 E08 + 报告 §8”，13:45:06 +08） |

- tag `g22-331r1-final`：本地 / origin / GitHub API 三处均 `60d897b6af15c3127c7b00a39b1993edda015c33`（annotated），peel 均 `f68325d2329e6eeb42683fa555c20992c0a64a61`。
- E05 的判定行：`三端 main 一致 = YES`、`tag 对象三端一致 = YES`。

---

## 6. Git 收口（R-2 本轮提交）

（收口提交写入；见 `GIT_CHAIN.md` 末尾与台账 `CHG-20261229-003`）

---

## 7. 边界执行自证

| 边界 | 执行情况 |
| --- | --- |
| 只读调查 | 未写生产；未写 331R-1 目录；本轮只新增 `07_Deploy\G22-331R-2\` 与 `docs/G22-331R-2/`（C-09 门禁：f0934c4..HEAD 的所有变更路径都以 `docs/G22-331R-2/` 开头） |
| 不改 youyou.mint / shangdian.mint / ItemDB / 数据库 | 未读未写这些文件（本任务无需） |
| 不部署、不启停、不跑 BAT/CMD、不进游戏 | 未接触；R-2 脚本经 C-15 扫描无 `Start-Process/Stop-Process/taskkill/…` |
| 不碰 1111 / 123123 | 未访问 |
| 不改写 Git 历史、不使用 force/amend/rebase/reset | 仅 `git add` + 普通 `commit` + `push` + 新建 annotated tag；未 force |
| 不移动/重建既有 tag | 29 个 tag 对象逐一与 E08_TAGS_BEFORE 比对无变化（C-04） |
| 未改 331R-1 文件 | C-01：331R-1 SHA256SUMS 23/23 一致；C-10：`docs/G22-331R-1`、`tools/` 等在 f0934c4..HEAD 无变更 |
| 不扩大范围（不进 G22-461） | 未做任何商城/其他任务操作 |
| 新增修改 | 仅 R-2 目录 + 仓库 `docs/G22-331R-2/` + 台账追加（`events.jsonl`、每日日志、交接摘要） |