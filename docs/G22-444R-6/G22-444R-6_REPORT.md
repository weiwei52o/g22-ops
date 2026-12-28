# G22-444R-6｜R5 证据归档、双端同步与独立复核准备

- 任务卡：G22-444R-6
- 执行时间：2026-12-28 15:5x–16:0x（UTC+8）
- 执行环境：本地 Windows `DESKTOP-IAI62H7`（账户 `youyou`，非管理员）
- 仓库：`D:\G22_CENTER\04_Repository\g22-ops`
- 本轮性质：**证据归档 + 双端同步 + 索引件生成**。不含部署、不含生产修复、不含 ACL/台账/`.guardtmp` 变更。

---

## 0. 结论摘要

| 项 | 结论 | 状态 |
|---|---|---|
| R-5 材料完整性（37 件：5 交付件 + 26 快照 + 6 脚本） | 源目录 ↔ 仓库副本逐件 SHA256 全等 | **CONFIRMED** |
| 清单 ↔ 实物对应 | `EVIDENCE_MANIFEST.csv` 34 行全部命中实际文件（缺失 0） | **CONFIRMED** |
| Gitea 归档 | 提交 `2653cb1`，父 `43f0c6e`，37 文件，push 成功 | **CONFIRMED** |
| GitHub 公开镜像 | 镜像已同步至 `2653cb1`，`docs/G22-444R-5` 树 37/37、diff 0 | **CONFIRMED** |
| 三点 HEAD 一致（local / Gitea / GitHub） | 三者同为 `2653cb10492f5e0adec545372d67f62cd62128d9` | **CONFIRMED** |
| 公开前安全扫描（37 文件 × 22 类模式） | 无任何真实凭据值；标识类信息 1 项新增具体值，风险 LOW，不阻断 | **CONFIRMED（附 1 项 LOW 登记）** |
| 生产保护不变量（6 文件 + 8 `.guardtmp`） | 与 R-5 结束值逐项全等，零变动 | **CONFIRMED** |
| R-5 的 13 项验收结论 | 未因归档而改变：7 BLOCKED / 6 NOT TESTED，新增 PASS = 0 | **NOT TESTED（保持）** |

**一句话**：R-5 只读取证材料已完整、可复核地进入内网权威仓并同步至公开只读镜像，双端内容逐件哈希一致；本轮没有、也不能把任何 BLOCKED/NOT TESTED 项升级为 PASS。

---

## 1. 归档范围与完整性核查

### 1.1 范围（37 件 / 合计见 §1.3）

| 类别 | 件数 | 位置 |
|---|---|---|
| 交付件 | 5 | `docs/G22-444R-5/` 根 |
| 只读快照（evidence） | 26 | `docs/G22-444R-5/evidence/` |
| 只读取证/自检脚本 | 6 | `docs/G22-444R-5/scripts/` |

交付件：`G22-444R-5_REPORT.md`、`G22-444R-5_BLOCKER_MATRIX.csv`、`G22-444R-5_EVIDENCE_MANIFEST.csv`、`G22-444R-5_ROLLBACK.md`、`G22-444R-5_CHECK.log`。

脚本：`R5_acl_guardtmp.ps1`、`R5_b03_analyze.ps1`、`R5_check.ps1`、`R5_finalize_evidence.ps1`、`R5_gen_matrix.ps1`、`scan_r5.ps1`。

### 1.2 逐件哈希核对方式

对 37 件分别计算源文件（`D:\G22_CENTER\07_Deploy\G22-444R-5\`）与仓库副本（`D:\G22_CENTER\04_Repository\g22-ops\docs\G22-444R-5\`）的 SHA256 与字节数，逐件比对，结果写入 `G22-444R-6_SHA256.csv`（8 列：Kind / Name / RelPath / SrcBytes / SrcSha256 / RepoBytes / RepoSha256 / Match）。

- `SHA_ROWS=37`、`MISMATCH=0`（37/37 MATCH，含字节数与 SHA256 双条件）。

> 说明：初次复制时 `Copy-Item -LiteralPath "...\evidence\*"` 因 `-LiteralPath` 不展开通配符而失败（报 "Cannot find path"），已改用 `-Path` 重做并重新全量校验；失败中间态未产生任何写入生产或台账的行为，仓库侧也未被提交（详见 §3.1 提交唯一性）。

### 1.3 快照完整性

- evidence 实际件数 26，与 R-5 交付时一致。
- 26 = 清单登记 25 + `_EVIDENCE_SHA256.csv`（自身哈希表）；清单**有意排除**自身表以避免自指，故 26 与 25 的差额不构成缺失。
- `_EVIDENCE_SHA256.csv` 共 26 行，其中 25 行与实测 SHA256 一致；第 26 行为其**自身行**，记录的是自身追加该行之前的 2,463 B / `ABFFCD5C…FE6AA7`，而文件终态为 2,562 B / `0332926A…C533`。属哈希表自指的固有现象，**不作为校验失败**，在此显式登记。
- 清单 ↔ 实物：`G22-444R-5_EVIDENCE_MANIFEST.csv` 34 行（deliverable 3 / evidence 25 / script 6），逐行核对文件名，`MANIFEST_MISSING=0`。

### 1.4 报告结论 ↔ 原始证据 可追溯性抽查

| R-5 结论 | 承载证据（已入仓） | 可追溯 |
|---|---|---|
| F1 生产台账根原子替换 0/14 成功，全部退化为 `inplace-truncate` | `E_G_guardlog_writes.csv`、`E_G_guardlog_writes_summary.csv` | 是 |
| F2 `mem.ps1` 无锁无原子（23 读行 / 7 写行 / Guard 命中 0） | `B03_reader_context.txt`、`readers_inventory_v4.csv` | 是 |
| F3 DENY 覆盖 1358/1366，8 个目录不带 DENY，只挡删除/改名不挡覆盖 | `E_C5_deny_coverage.csv`、`E_C6_acl_flat.csv`、`E_C3_icacls.txt` | 是 |
| F4 `_quarantine` 依赖 `Move-Item`（需 DELETE），与现役 ACL 结构性冲突 | `E_E_formal_paths.txt`（`_quarantine EXISTS=False`）、`E_C5_deny_coverage.csv` | 是 |
| F5 R-4 注入覆盖 5 处空洞 | `B05_txn_record_schema.csv` + R-4 测试脚本 | 是 |
| B-06 8 件 guardtmp / 7,774,745 B / 与在世目标同哈希 | `E_D_guardtmp.csv` | 是 |
| 生产保护 6 文件前后全等 | `E01_pins_before.txt`、`E_F_pins_after.txt` | 是 |
| B-03 读者入口 66 条调用者 | `B03_callers.csv`、`B03_files_fingerprint.csv`、`B03_migration_status.csv` | 是 |

抽查结论：报告中的关键数字均能在已入仓快照中找到对应原始记录，不存在"结论无证据"的情形。

---

## 2. Git 归档与双端同步

### 2.1 归档提交（材料提交）

| 字段 | 值 |
|---|---|
| MATERIALS_COMMIT | `2653cb10492f5e0adec545372d67f62cd62128d9` |
| 父提交 | `43f0c6e2762f8f025e67a72b2a65f858d76643d0`（G22-444R-4 最终交付点） |
| 提交时间 | 2026-12-28T15:53:49+08:00 |
| 提交说明 | `G22-444R-5：剩余验收缺口核查与阻断项收敛（只读取证归档：5 交付件 + 26 快照 + 6 只读脚本）` |
| 作者 | `wenwen <wenwen@local>`（仓库既有提交身份约定） |
| 变更 | 37 个新增文件（`create mode 100644` × 37），无删除、无修改既有文件 |
| 特殊处理 | `G22-444R-5_CHECK.log` 被 `.gitignore:61 (*.log)` 拦，按需 `git add -f` 单件强加；未改 `.gitignore` |

**提交唯一性**：`git status --porcelain` 在本轮开始时有 1 个既存未跟踪文件 `tools/watch_ch01 的冲突文件 2026-12-27 19：37：14.557948.ps1`（历史冲突副本，非本轮产出），本轮**未删除、未提交、未修改**。除 `docs/G22-444R-5/` 外无其它路径进入本次提交。

### 2.2 三个端点

| 端点 | 引用 | 值 |
|---|---|---|
| 本地 `main` | `refs/heads/main` | `2653cb10492f5e0adec545372d67f62cd62128d9` |
| Gitea（origin，Private） | `refs/heads/main` | `2653cb10492f5e0adec545372d67f62cd62128d9` |
| GitHub（github，Public 只读镜像） | `refs/heads/main` | `2653cb10492f5e0adec545372d67f62cd62128d9` |

- Gitea push：`43f0c6e..2653cb1  main -> main`（成功）。
- GitHub 同步：镜像路径已生效，`git fetch github main` 输出 `803399e..2653cb1  main -> github/main`；`ls-remote github` 与 fetch 结果一致。
- **三点 HEAD 一致 = True**。
- 本机 DNS 污染导致 github.com 解析不可用，实际走 `http.curloptResolve` 指定 IP 轮试（本轮生效 IP：`140.82.112.3`，上一阶段为 `140.82.114.3`）；IP 可用性不稳定，不影响服务端结果判定（以 `ls-remote` / `fetch` 为准）。

### 2.3 双端目录内容一致性

| 检查 | 结果 |
|---|---|
| `ls-tree -r` 条目数 | local 37 / GitHub 37 |
| 条目（mode + type + blob + path）逐条比对 | `DIFF_ROWS=0` |
| 工作区副本 ↔ 源目录 SHA256 | 37/37 MATCH（`G22-444R-6_SHA256.csv`） |

即：Gitea 与 GitHub 两端 `docs/G22-444R-5` 的 blob 完全相同，且与本地源材料字节级一致。

---

## 3. 公开同步安全检查（37 文件 × 22 类模式）

### 3.1 扫描方法

- 对象：入仓后的 37 个文件（`SCAN_FILES=37`）。
- 模式（22 类）：`password`、`passwd`、`token`、`secret`、`api_key/api-key`、`PRIVATE KEY`、`ghp_`、`S-1-5-21-*`、`192.168.*`、`wenwen`、`youyou`、`Administrator`、`Bearer `、`Authorization`、`cookie/Cookie`、`session_id`、`ssh-rsa`、`.pfx`、`.pem`、`id_rsa`。
- 基线对照：对父提交 `43f0c6e`（R-5 入库前）执行 `git grep -l` 统计同类命中文件数，用于区分"本轮新增暴露"与"公开面既有"。

### 3.2 命中结果与判定

| 模式 | 命中文件数 | 判定 | 依据 |
|---|---|---|---|
| password / passwd | 0 / 0 | 通过 | 无 |
| `ghp_` / `AKIA…` / `BEGIN PRIVATE KEY` 实值 | 0 / 0 / 0 | 通过 | 无真实密钥体（`PRIVATE KEY` 仅作为模式名出现在脚本词表） |
| api_key 实值 | 0 | 通过 | — |
| Bearer / Authorization / cookie / session_id / ssh-rsa / .pfx / .pem / id_rsa | 0（全部） | 通过 | 无会话凭据、无私钥、无证书文件 |
| token | 1（`G22-444R-5_REPORT.md`） | 通过（非凭据） | 命中的是 `-ConfirmToken QUARANTINE/DELETE/FsUnlock` **令牌参数名**，非令牌值 |
| secret | 11 | 通过（非凭据） | 命中为脚本名 `g22_secrets.ps1` / `g22_secrets_admin.ps1`、函数名 `Read-SecretFile`/`Write-SecretFile`、凭据库**路径** |
| youyou | 22 | 通过（既有公开） | 基线 `43f0c6e` 已 99 个文件命中（`docs/CREDENTIALS.md`、`tools/g22_secrets_admin.ps1` 等），本轮 +12 |
| Administrator | 8 | 通过（既有公开） | 基线已 32 个文件命中 |
| wenwen | 0 | 通过 | 本轮文件未出现该账号名（基线已 45 文件命中，属既有） |
| 192.168.* | 0 | 通过 | 本轮文件未出现内网 IP（基线已 35 文件命中，属既有） |
| `S-1-5-21-*` | 4 | **通过，但登记 1 项 LOW** | 见 §3.3 |

### 3.3 唯一新增暴露项（LOW）

- 事实：本轮文件含**完整机器 SID 具体值** `S-1-5-21-4026416004-1066610474-2432803874-1002`，出现 18 次，分布于 `G22-444R-5_REPORT.md`、`evidence/E_B_localusers.csv`、`evidence/E_C_acl.csv` 等 4 个文件。
- 基线对照：父提交 `43f0c6e` 中 `S-1-5-21` 仅 1 处，且为**掩码形态** `S-1-5-21-...-1002`（`docs/G22-303/G22-303B_REPORT.md:20`），未含机器/域段的完整数值。
- 性质判定：机器 SID 是主机标识，**不是凭据**（不能用于认证/提权）；同宿主标识（机器名 `DESKTOP-IAI62H7`、账户名 `youyou`）在公开面早已存在（基线分别 60 / 99 文件）。
- 风险等级：**LOW**。不构成归档阻断（不满足"安全扫描失败"的阻断条件：无凭据外泄）。
- 已采取措施：本轮**未**做历史改写、未 force push（任务卡禁止）；如需收敛，建议另立任务，采用"新增一次脱敏提交 + 显式登记历史仍含完整值"的方式，需额外授权。

### 3.4 公开面口径声明

GitHub `weiwei52o/g22-ops` 为 Public 只读镜像，其既有公开面已包含内网 IP、Gitea 账号名、机器名、本地账户名等运维标识（基线数字见 §3.2）。本轮**未新增**该类信息的具体值（除 §3.3 的 SID 完整值）；内部台账、`g22-memory`、知识档案正文等**均未**随本轮进入镜像。

---

## 4. 生产保护不变量复核（前后全等）

R-5 结束时（`E_F_pins_after.txt`，2026-12-28 15:37:03）与本轮结束时（2026-12-28 16:03:42）逐项对照：

| 对象 | 字节 | SHA256 | R-6 复核 |
|---|---|---|---|
| `D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md` | 751,193 | `8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0` | MATCH |
| `D:\g20s2\docs\G20魔改知识档案.md` | 2,414,466 | `00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF` | MATCH |
| `D:\G22_CENTER\03_Project_Memory\_registry\events.jsonl` | 4,338,858 | `75C0E7DC1F2C3ABEEE991018BA603E8D2F8FB45C80885360171B586E5ADF80FE` | MATCH |
| `D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1` | 8,786 | `38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D` | MATCH |
| `D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1` | 9,122 | `2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86` | MATCH |
| `D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1` | 2,741 | `F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717` | MATCH |

- `.guardtmp`：COUNT=**8**、BYTES=**7,774,745**，与 R-5 记录一致；本轮**未删除、未移动、未清理、未改属性**。
- mtime 亦未变化（`10:43:24` / `10:43:53` / `10:40:41` / `10:38:05` / `10:38:11` / `10:39:35`），可佐证期间无写入。
- `03_Project_Memory\_quarantine` 仍 `EXISTS=False`；`_registry\txn_journal.jsonl`、`id_reservations.jsonl` 仍不存在（与 R-5 现状一致，属候选代码未部署的正常表现）。

---

## 5. 证据缺失与异常登记

| # | 项 | 性质 | 处置 |
|---|---|---|---|
| A-1 | `evidence/E_C_acl.csv` 的 ACE 明细列空白（R-5 轮 `Export-Csv` 异形对象导出缺陷） | 已知缺陷的**原始证据** | **原样保留、未修改**（原始证据不得改），明细以 `E_C6_acl_flat.csv` 替代；R-5 报告已说明，本轮再次登记 |
| A-2 | `evidence/legacy_calls_v4.csv` 0 字节（SHA256 = 空文件值 `E3B0C442…B855`） | 空结果集，非文件丢失 | 保留原样并登记 |
| A-3 | `_EVIDENCE_SHA256.csv` 自身行记录的是追加前哈希（2,463 B / `ABFFCD5C…`），与终态 2,562 B 不符 | 哈希表自指固有现象 | 显式登记，不作为校验失败 |
| A-4 | 完整机器 SID 具体值进入公开面（§3.3） | 新增暴露，LOW | 登记；收敛需另行授权 |
| A-5 | 仓库存在既存未跟踪文件 `tools/watch_ch01 的冲突文件 2026-12-27 19：37：14.557948.ps1` | 历史遗留 | 本轮不删不提交，保持原状 |
| A-6 | 8 个 `.guardtmp` 仍残留（7,774,745 B） | 待清理（B-06 BLOCKED） | 本轮未清理，等授权 |
| A-7 | `docs/G22-444R-5/` 未附目录级 README 索引 | 可选改进 | 不影响完整性；索引功能由 `G22-444R-6_SHA256.csv` 承担 |
| A-8 | R-5 13 项验收结论中新增 PASS = 0（7 BLOCKED / 6 NOT TESTED） | 事实 | 归档不改变结论，本轮亦不升级 |

**缺失证据**：无（37 件齐、清单 0 缺、双端 37/37）。**证据完整性判定：完整。**

---

## 6. 状态判定口径（本轮严格遵守）

- **PASS**：仅当存在实机/实测直接证据。本轮无任何实测，故 R-5 各项**未获 PASS**。
- **CONFIRMED**：仅用于"归档与一致性"这类可完整取证的事实（哈希全等、提交与镜像状态、扫描结果）。本轮 6 项 CONFIRMED 仅指归档事实，**不等于** B-01～B-07、N-01～N-06 的验收通过。
- **BLOCKED**：需要授权或受结构性条件阻断（本轮未新增）。
- **NOT TESTED**：定义存在但本轮未实测（如 ACL DENY 实测、专用低权身份、`_quarantine` 部署验证）。
- 本轮未使用 `check.ps1` / `selfcheck.ps1` / `mem` 门禁的 PASS 输出替代任何机制级证据；本轮自身亦未跑这些门禁（卡片未要求，且其结论只覆盖脚本自身断言）。

### R-5 十三项状态（归档前后不变）

| 编号 | 事项 | 状态 |
|---|---|---|
| B-01 | 专用低权身份 | NOT TESTED |
| B-02 | ACL DENY 实测 | NOT TESTED |
| B-03 | 读者入口迁移 | BLOCKED |
| B-04 | 正式 `_quarantine` | BLOCKED |
| B-05 | `_registry` 两 JSONL | BLOCKED |
| B-06 | `.guardtmp` 清理 | BLOCKED（未获授权） |
| B-07 | 截断 journal 自动修复 | NOT TESTED |
| N-01～N-06 | 六项非阻断观察 | 依 R-5 逐项结论（未降级） |

（逐项原文、证据位置、验收条件、尚缺证据见 `G22-444R-5_BLOCKER_MATRIX.csv`，本轮未改动该文件。）

---

## 7. 边界与禁止事项执行声明

| 禁止项 | 执行情况 |
|---|---|
| 在正式目录只读取证以外的操作 | 仅读取 + 向仓库复制 + `git add/commit/push`（归档授权范围内） |
| 不启动测试服务器、不建隔离环境 | 未做 |
| 不改正式 `ledger_*` / `mem.ps1` / ACL | 未做（6 文件哈希全等，见 §4） |
| 不执行 `-FsUnlock` | 未执行 |
| 不删/不移动/不清理 `.guardtmp` | 未做（8 件仍在） |
| 不触碰 1111 / 123123 保护账号 | 未触碰（未连库、未启服） |
| 不部署、不启停服务 | 未做 |
| push 前查分叉、不 force push、不覆盖其他提交 | 已查（父提交 = `43f0c6e`，快进推送）；未 force，未改写历史 |
| 未经额外授权不提交或推送 | 本轮提交推送属 R-6 卡片 §7 明确要求的"归档完成"动作；**未**推送任何 R-5 之外的业务改动 |
| 不擅自安排 G22-447 | 未安排（下一编号留给复核人） |
| Git 仅核查 main/HEAD/双端一致性 | 未动其他分支、未改 tag、未动其它 remote |

**明确声明：本次证据归档不构成任何部署授权，也不代表 B-01～B-07 验收通过。**

---

## 8. 本轮交付件与自指说明

| 文件 | 说明 |
|---|---|
| `G22-444R-6_REPORT.md` | 本报告 |
| `G22-444R-6_GIT_RECEIPT.txt` | 提交链、远端状态、镜像校验、三点一致性、边界声明 |
| `G22-444R-6_SHA256.csv` | 37 件（源 ↔ 仓库副本）字节与 SHA256 逐件对照 |
| `scripts/R6_gen.ps1`（附） | 本轮 `SHA256.csv` 与 `GIT_RECEIPT.txt` 的生成器，只读、幂等，供复核人重跑复算 |

自指处理沿用 R-5/R-4 的既有做法（材料与索引分两次提交）：

1. **材料提交** `2653cb1`（37 件，已双端一致）。
2. **索引提交**：本轮三份 R-6 文件所在的第二次提交；其哈希无法写入自身内容，故记入 `R6_VERIFY.txt`（第三次提交），并在该文件中记录推送后的三点复核值。

因此复核人核对顺序建议：`GIT_RECEIPT`（材料提交 `2653cb1` + 双端状态）→ `R6_VERIFY.txt`（索引提交哈希 + 最终三点）→ `SHA256.csv`（逐件哈希）。

---

## 9. 下一步建议（不自行立项）

1. **B-02 → B-01 顺序**：先定 ACL DENY 实测方案（含专用低权身份、`icacls` 拒绝项、审计证据口径），再落实身份创建；否则实测无主体可测。
2. **B-03**：以 `B03_callers.csv` 的 66 条调用者为迁移清单，先做 `mem.ps1` 单点替换的等价性验证设计（不改生产）。
3. **B-06**：仅在取得清理授权后，按"先证同哈希 → 再删"的顺序清理 8 件 `.guardtmp`，且需保留删除前后计数证据。
4. **SID 收敛（可选，LOW）**：如需从公开面移除完整机器 SID 具体值，需另行授权并接受"历史提交仍保留"的事实。
5. 本轮结束后**停止**，等待复核结论；不安排 G22-447、不推进部署。
