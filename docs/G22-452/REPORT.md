# G22-452｜ACL 加固实施准备与 G22-451 最终回执补正 · REPORT

- 任务号：G22-452
- 性质：**只做准备与证据核验**——未改 ACL、未执行 `icacls` 写操作、未启停服务、未执行 BAT、未解绑云盘、未恢复 ZIP、未改 `D:\` 根权限
- 执行时间：2026-12-28 21:58–22:1x（本机时间）
- 执行环境：`DESKTOP-IAI62H7`（非提升会话：`Administrators` 仅 deny-only、完整性 Medium）
- 交付位置：`D:\G22_CENTER\07_Deploy\G22-452\`

**结论一句话**：G22-451 的回执口径已按"追加不覆盖"改正并改挂 tag 锚点；ACL 加固已拆成 P1–P5 五段、35 个可执行对象的逐项命令/验证/回滚/失败停止条件（P6 按裁决暂缓）；云盘解绑路径与前后核验清单已备齐，**但未执行，等待单独批准**。

---

## 1. 裁决落地对照

| 裁决 | 落地情况 | 证据/产物 |
|---|---|---|
| ① ACL 只处理 `Production`，禁改 `D:\` 卷根 | 方案内 `P0-01` 明确标 `FORBIDDEN`，所有命令路径均在 `Production` 之下；`D:\` 根 SDDL 本轮未变 | `ACL_PHASE_MATRIX.csv`（P0 行）、`evidence\E04_acl_live.txt` |
| ② P6 暂缓，继续 `00_一键启动全部.bat` | 矩阵 `P6-01` 标 `DEFERRED`；未改任何启动脚本，23 个入口件指纹已基线化 | `ACL_PHASE_MATRIX.csv`、`evidence\E09_entries.txt` |
| ③ 云盘不再双向同步，只准备解绑 | 现状复核（绑定在、同步关、客户端 0 进程、无自启）+ 解绑步骤 + 前后核验 + 回滚；**未执行** | `CLOUD_UNBIND_PLAN.md`、`evidence\E03_cloud_state.txt` |
| ④ `server_gmsecret` 不提权，继续 BLOCKED | 未尝试读取；登记为 BLOCKED | 本文 §7 |

## 2. 第一项：Git 回执补正（详见 `GIT_RECEIPT_CORRECTION.md`）

- **问题**：G22-451 `REPORT §9` 与 `CHECK.log` 的 `GIT RECEIPT` 段把中间提交（`59fe840`/`b5b9f7d`）表述为"最终三端一致"。
- **处理**：只追加、不改原文——`REPORT.md` 追加 `勘误（G22-452）` 段（14,886 B，前 13,558 B 哈希与原值一致）；`CHECK.log` 追加 `RECEIPT CORRECTION (G22-452)` 段（前缀哈希一致）；`SHA256SUMS.txt` 重算为 21 条并写明原因。
- **口径分离**：`check PASS=49`/`selfcheck PASS=18` 均标注为**历史检查结果**（分别最后一次执行于 `59fe840`/`b5b9f7d`；`801ae2d` 上**未**重跑 selfcheck，如实登记）。
- **最终锚点**：改挂轻量 tag **`g22-452-final`**，报告不再写死自身 sha（写死必然追不上自身提交）。
- **三端现场核验**：T0 时 `HEAD = origin/main = github/main = 801ae2d`；GitHub 首次直连超时，改 `curloptResolve=140.82.114.3` 后取回一致值（失败尝试也记录）。

## 3. 第二项：ACL 最终实施准备（详见 `ACL_FINAL_PLAN.md` + `ACL_PHASE_MATRIX.csv`）

### 3.1 方案骨架

| 阶段 | 内容 | 对象数 | 窗口 |
|---|---|---|---|
| P1 | Everyone 显式弱授权清理 | 3 | 可在线 |
| P2 | `Production` 根断链 + 23 个入口件只许管理员改 | 2 | 停机（须与 P3 同窗口） |
| P3 | 日志/缓存/运行时数据独立授权 | 23 | 同 P2 |
| P4 | IIS 应用池（`publish`/`wwwroot`） | 2 | 可在线 |
| P5 | SQL 数据目录（`_db`/`_db\g22`/`_attach`） | 3 | 单独停机 |
| P6 | 专用账号 | — | **暂缓** |
| P0 | `D:\` 卷根 | — | **禁止** |

矩阵 35 行，每行含：`CurrentACL`（实测现状）、`TargetACL`、`Command`、`Verify`、`PreStartGuard`、`Rollback`、`FailStop`、`Status`。

### 3.2 与"不得统一 Modify"要求的对应

七类分别授权：入口（管理员全权、Users RX）、程序（Users RX）、日志/缓存/运行时配置（`youyou` 修改，含 `DELETE_CHILD` 以满足 `*.log → *.log.old`）、数据库（`MSSQL$SQLEXPRESS` 独占）、发布门户（apppool RX / 匿名 RX）、敏感目录（BLOCKED）、卷根（禁止）。**不给 `Authenticated Users` 任何写权限，不用 `Everyone` 兜底。**

### 3.3 现场复核得到的新事实

- `Everyone:FullControl` 的分布比 G22-451 的粗口径更集中：**全部落在 `GameServer64_ch1\data`（866 目录 / 24,918 文件）与 `_bak\script_junk_20261213\{Event - 副本, Event修改后}`（2 目录 / 532 文件）**，`E07` 复算与 `E04` 一致。
- `GameServer64_house\data` **没有** Everyone 显式 ACE（与 ch1 不对称），说明 ch1 的那次弱授权是单点操作遗留。
- P3 目标目录实测：`cache` 72,718 文件（ch1）/ 53,738（house），`BLOG` 8,861，`data\db` 12,185 / 12,173；多数日志目录仍为 `Protected=False` + 继承 `AU:Modify` + `AU:DELETE(OI/CI)`（可写可删）。
- 空目录 `NpcClient_house\Log`、`Coordinator64\log`、`AuctionServer\Log`、`DB_XMLServer\log`、`aura\log` 存在但无文件 → 仍纳入 P3 断链，避免以后恢复继承；`MessengerServer\Log`、`Authenticator\Log` 目录**不存在**，不新建（不扩大改造）。
- `MSSQL$SQLEXPRESS` 仍 Running（`NT Service\MSSQL$SQLEXPRESS`）；`netsh http show servicestate` 仍见 `G22Ranking`/`DefaultAppPool` 队列；`applicationHost.config` 读取仍被拒 → 应用池身份只能 ACL 旁证（BLOCKED）。

## 4. 第三项：云盘安全解绑准备（详见 `CLOUD_UNBIND_PLAN.md`）

- 现状：`repoId=3350448`、`repoName=G22_CENTER`、`localPath=D:/G22_CENTER`、`createTime=2026-12-23 13:51:30`、`status=1`、`syncStatus=0`、`switchStatus=0`、`lastTransId=-1`；客户端 **0 进程**、**无自启**、`cloudidsvc` Stopped。
- 判读：当前不会同步写入，但绑定关系仍在；只要误启客户端并开同步就会复活（G22-451 已证其曾写入生产树）。
- 方案：解绑**不删本地、不删云端**；对话框一律选"保留本地文件"，拒绝任何"删除云端/清空网盘"选项；给出前置 6 项、操作 8 步、后置 6 项核验、备选 A/B/C 与回滚。
- **未执行**，等单独批准。

## 5. 交付物

| 文件 | 说明 |
|---|---|
| `REPORT.md` | 本报告 |
| `GIT_RECEIPT_CORRECTION.md` | 回执勘误逐条对照、历史/最终口径、零改动证明、三端核验 |
| `ACL_FINAL_PLAN.md` | P1–P5 分阶段方案（含前置/命令/验证/开服前检查/回滚/失败停止） |
| `ACL_PHASE_MATRIX.csv` | 35 行逐对象矩阵（机器生成，可复算） |
| `CLOUD_UNBIND_PLAN.md` | 解绑步骤与前后核验清单 |
| `ROLLBACK.md` | 本轮回滚不适用声明 + 未来 ACL 回滚手册 |
| `CHECK.log` | `check.ps1` 逐项 + `selfcheck.ps1` 结果与退出码 |
| `SHA256SUMS.txt` | 交付件与证据哈希 |
| `evidence\E01–E09` | Git 三端、G22-451 文档扫描、云盘状态、ACL 现场、IIS/SQL、P3 目标、Everyone 范围、复现说明、入口件指纹 |
| `scripts\` | `gen_evidence.ps1`、`build_matrix.ps1`、`apply_451_erratum.ps1`、`regen_sha256.ps1`、`check.ps1`、`selfcheck.ps1` |
| `work\` | ecloud 只读副本与解析脚本、G22-451 勘误前后哈希记录 |

## 6. 只读性证明

1. 生产零写入：`Production` 顶层仍 71 项；全树未落任何交付文件（交付全部在 `07_Deploy\G22-452`）。
2. ACL 未变更：`Production` 根 `AreAccessRulesProtected=False`、SDDL 与 `E04` 采集值一致；无任何 `icacls` 写参数被执行。
3. 服务零启停：12 个游戏进程 0；`MSSQL$SQLEXPRESS` Running（未动）；`cloudidsvc` 仍 Stopped（未动）。
4. 云盘未动：未启动客户端、未改注册表；同步库原库哈希与本轮副本一致（`5C60CA09…`）。
5. 受保护文件 5 项哈希与基线一致（`01_当前项目状态.md` 751,193 / `G20魔改知识档案.md` 2,414,466 / `ledger_guard` 8,786 / `ledger_snapshot` 9,122 / `ledger_write` 2,741）。
6. G22-449 恢复区与 RAR 母本三卷未触碰。

## 7. 未决 / BLOCKED / NOT TESTED

| 项 | 状态 | 原因 |
|---|---|---|
| `server_gmsecret` ACL | **BLOCKED** | 非提升会话缺 `READ_CONTROL`；按裁决不提权 |
| 应用池身份（配置侧） | **BLOCKED** | `applicationHost.config` 读取被拒 |
| 游戏进程运行时令牌 | **NOT TESTED** | 12 个进程未运行 |
| 云端仓库内容/容量 | **BLOCKED** | 需登录云盘，按裁决不做 |
| `MessengerServer`/`Authenticator` 写入路径 | **NOT TESTED** | 无日志产物、目录不存在 |
| P6 专用账号 | **DEFERRED** | 裁决暂缓 |
| ACL 实际执行 | **未批准** | 本任务只准备，不代表批准修改 |

## 8. 验收对照

| 验收要求 | 结果 |
|---|---|
| 最终 Git 回执真实准确 | 完成（勘误 + tag 锚定 + 三端现场核验，见 §2） |
| 三端提交号一致 | `selfcheck.ps1` **写入日志的那次执行于 `43e083c`（C1）**；`ed2b067`（C2）上仅作不写日志的引用核验（PASS=35/exit 0），两者时点已在 §9 与 `CHECK.log` 的 `[INFO]` 段分别标明（G22-452R 补正） |
| ACL 方案逐目录可执行、可回滚 | 完成（35 行矩阵，每行含命令/验证/回滚/失败停止） |
| 云盘解绑不误删本地 | 完成论证（§4 + `CLOUD_UNBIND_PLAN.md §2`） |
| check、selfcheck 全部通过 | 见 `CHECK.log`（含退出码）。**时点分离**：`check PASS=66` 末次于 `ed2b067`（C2）执行；`selfcheck PASS=35` 写入日志于 `43e083c`（C1），`ed2b067` 上复跑（不写日志）同为 PASS=35/exit 0 |
| 生产零写入、零启停 | 完成（§6） |
| Gitea Private 与 GitHub 镜像同步 | 见 §9 |

## 9. 提交回执（G22-452R 补正后的准确口径）

- 仓库：`D:\G22_CENTER\04_Repository\g22-ops`（Gitea Private 权威 / GitHub Public 只读镜像）
- 提交链（两个普通提交，未改写任何历史）：

| 提交 | SHA | 内容 | 门禁状态 |
|---|---|---|---|
| C1 | `43e083c53011b2b054ff0e5675eb33b02979fc23` | `docs/G22-452/`（全部交付件）+ `docs/G22-451/`（勘误后 REPORT/CHECK.log/SHA256SUMS） | `check.ps1` PASS=66/exit 0；`selfcheck.ps1` **PASS=35/exit 0 并写入 `CHECK.log`（执行时点=C1）** |
| C2 | `ed2b067183ccf69538bfb55b0adf412f5bafc2f7` | **仅**追加 `CHECK.log` 的 selfcheck 段 + `[INFO]` 时点说明（该文件被 git 判为二进制：5,576→9,148 B） | `check.ps1` 复跑 PASS=66/exit 0；`selfcheck.ps1` 复跑（不写日志）PASS=35/exit 0 ——属**在 C2 上的引用核验**，不再产生写入 |

- **selfcheck 的真实执行提交是 C1=`43e083c`**，不是在 C2 上"重新实测并写日志"；C2 上的复跑只用于"最终提交上的引用核验"，不写日志、不改断言结果。
- `g22-452-final` 现状：指向 C2=`ed2b067`。**该 tag 曾在 C1→C2 之间被 `tag -f` + `push --force` 前移，属方法瑕疵，据实登记**（旧指向 C1 仍可由 reflog/历史追溯，历史提交未被改写）。按 G22-452R 要求，**该 tag 自此保持原样、不再移动**；本补正改用**新的不可变 tag** `g22-452-final-r1` 锚定补正后的最终提交，全程不使用 `--force`。
- 三端一致性核验方法：本地 `rev-parse` + `git ls-remote origin`（Gitea）+ `git ls-remote github`（GitHub，需 `http.curloptResolve` 逐 IP 重试）+ GitHub API/raw 独立旁证；**不以 `Everything up-to-date` 作为同步证据**。
- **force 使用情况必须分段表述（G22-452R-2 修正，勿合并成一句）**：
  - **G22-452 历史操作**：曾对 `g22-452-final` 使用 `git tag -f` + `git push --force` 把 tag 从 C1 前移到 C2，属**已登记的方法瑕疵**，本条不删除、不淡化。
  - **G22-452R 补正过程**：**未使用 `force`**、未改写提交历史（C1→C2 与 C2→R1 均为普通追加式提交）、未移动或覆盖任何既有 tag（`g22-452-final` 仍指 `ed2b067`），新 tag `g22-452-final-r1` 为新建不可变 tag。
- 其余 Git 纪律：`.log` 需 `git add -f`（与 force push 无关）；既存未跟踪冲突文件保持原样未提交。
- 最新回执见 `D:\G22_CENTER\07_Deploy\G22-452R\REPORT.md` 与 `GIT_RECEIPT_R1.md`。
