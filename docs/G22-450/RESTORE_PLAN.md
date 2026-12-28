# G22-450｜恢复方案与防误删治理（RESTORE_PLAN）

- 性质：**方案设计**。本文件不代表任何执行授权；生产写入/回填/BAT 恢复/ACL 修改/服务启停**一律需单独批准**。
- 判定基础：REPORT §2–§7、`HISTORY_COMPARISON.md`、`ROOT_CAUSE.md`、`evidence\E02–E05`
- 生成：2026-12-28 20:57:23

---

## 1. 恢复总表（先看这张）

| 对象 | 数量 | 现状 | 是否需要恢复 | 依据 | 授权点 |
|---|---|---|---|---|---|
| 生产根 20 支正式入口 BAT | 20 | **全部在位，与仓库 20/20 同哈希** | **不需要** | REPORT §2.2；`E04` | — |
| `10_频道进度监视.bat` | 1 | 缺失（`_deprecated\` 内） | **不恢复**（维持 G22-330 退役） | G22-330 报告、复核裁定② | — |
| `05_Tools\Scripts\{Legacy_Startup,_tools}` 历史 BAT | 18 | 缺失 | **不恢复**（功能已被 `_tools` 现有 12 个 ps1 取代，非开服链） | G22-303B/306B | 若用户要求另议 |
| 9 个 ZIP（`publish/wwwroot/sqlbak/…`） | 9 | 已从母本找回，暂存 `D:\G22_ARCHIVE_STAGING\G22-449\recovered`（314,114,855 B，SHA256 已核） | **建议回填**，但需授权 | G22-449 REPORT、`E07_rar_parts_sha256.csv` | **需单独批准** |
| 3 个 `.bak`（`_start_all.ps1`/`_bind_affinity.ps1` 改动前备份） | 3 | 缺失 | **可选**（仅历史对照价值） | REPORT §7 | 需单独批准 |
| 14 个 `127.0.0.1\*` 数据库文件 | 14 | 库在线，物理路径已迁 `D:\g22\_db\g22` / `_attach` | **不需要**（且不能按字节核验） | sqlcmd `sys.master_files`（`E06`） | — |
| 104 个日志/转储 | 104 | 缺失 | **不需要**（`清空日志.bat` 日常清理） | REPORT §7 | — |
| `03_Project_Memory` 44 项、`02_Client` 30 项 | 74 | 缺失 | **不需要**（备份轮换/日志/2K 包退役） | 同上 | — |
| 母本 RAR 3 卷 | 3 | 已迁 `D:\G22_ORIGINAL_ARCHIVE\Server`（字节实测一致） | **不需要** | REPORT §7 | — |
| 仓库 `server_root\10_` | 1 | `git mv` 至 `_deprecated\` | **不需要** | `git log --diff-filter=D` = 0 | — |
| `_migration\_tmp\g281\item60010031.mint` | 1 | 缺失 | **不需要**（临时件） | — | — |

**一句话：BAT 恢复需求 = 0 项；唯一"建议恢复"的是 9 个 ZIP（已有暂存件）+ 3 个 BAK（可选）。**

---

## 2. BAT 逐项判定（缺失 20 支）

| # | 缺失 BAT | 位置 | 判定 | 处置 |
|---|---|---|---|---|
| 1 | `10_频道进度监视.bat` (200 B) | `01_Server\Production` | `MIGRATED`（G22-330 退役） | 不恢复；生产侧无引用（`00_一键启动`/`09_停止` 均不调用） |
| 2 | `10_频道进度监视.bat` (176 B) | `04_Repository\g22-ops\server_root` | `MIGRATED`（同一 `git mv`） | 不恢复 |
| 3–13 | `启动_主服.bat`、`启动_主服_管理员.bat`、`启动_登录服.bat`、`安装RCS服务.bat`、`安装RCS服务_sc.bat`、`启动_...`等 11 支 | `05_Tools\Scripts\Legacy_Startup` | `HISTORICAL_TOOLING`（旧启动方式，已被 `00_一键启动` 取代） | 不恢复 |
| 14–20 | `IIS诊断与修复_管理员.bat`、`_run_house_dbg.bat`、`_清理房屋服僵尸.bat`、`getold.bat`、`gs_aff3.bat`、`run_gs_sys.bat`、`修正站点归属并清理18099_管理员.bat`、`数据库备份.bat`、`注册公会与注册页_管理员.bat`、`清理18099废弃站点_管理员.bat`、`清空D盘回收站.bat`、`清空D盘回收站_需管理员.bat`、`补80端口.bat`（共 13 项中在 `_tools` 的 9 支计入本段） | `05_Tools\Scripts\_tools` | `HISTORICAL_TOOLING`（运维辅助；`数据库备份.ps1`/`server_health.ps1` 等已由 `_tools` 现役 ps1 覆盖） | 不恢复 |

> 说明：上表"20"= 1（Production `10_`）+ 1（仓库 `10_`）+ 18（`05_Tools` 两目录合计 18 个名字，含同一名字在不同目录的重复项按文件计）。逐条明细与哈希见 `evidence\E03`（`Ext=.bat` 20 行）与 `BAT_INVENTORY.csv`（`CloudIndex` 列）。

---

## 3. 非 BAT 处置路径

### 3.1 9 个 ZIP（建议回填，需授权）

- 来源：`D:\G22_ARCHIVE_STAGING\G22-449\recovered\`（9 文件，314,114,855 B）
- 目标：`D:\G22_CENTER\01_Server\Production\`（原名同路径）
- 前置校验（回填前必做）：① 文件名与 `G22-449_ZIP_TRACE.csv` 一致；② SHA256 与 `G22-449_SHA256_MANIFEST.csv` 一致；③ 目标路径当前**不存在**同名文件（存在即停止）。
- 回填后校验：`Get-FileHash` 目标件 = 清单值；`Expand-Archive -WhatIf` 或 `7z l` 可读（不解压到生产）。
- 回滚：回填是"新增"，回滚 = 删除新增件（需授权）或移出到暂存。
- **注意**：这些 ZIP 是**归档资产**（`publish.zip`、`sqlbak*.zip`、`wwwroot*.zip`、源码包），不是运行依赖；不回填**不影响开服**。

### 3.2 3 个 BAK（可选）

- `_start_all.ps1.bak_20261208_login_first`（5,255 B）、`_start_all.ps1.bak_npcsplit_20261206_2110`（4,686 B）、`_bind_affinity.ps1.bak_npcsplit_20261206_2110`（2,752 B）
- 处置：若需保留历史对照，从 S2/S3 序列中同名恢复；若不需要，登记为 `INTENTIONAL_CLEANUP` 关闭。

### 3.3 不需要恢复的对象

数据库（迁移已核）、日志/转储（清理）、`03_Project_Memory\_backups\db`（轮换）、`02_Client` 启动器备份与 2K 包（任务退役）、母本 RAR（已归档）、`_migration` 临时件。

---

## 4. 权限收紧草案（**不执行**，仅命令参考）

目标：入口目录"只有管理员/SYSTEM 能写，其他人只读"。

```powershell
# 1) 先备份现 ACL（只读导出，可随时比对）
$P='D:\G22_CENTER\01_Server\Production'
icacls "$P" /save "$env:TEMP\prod_acl_backup.txt" /t /c

# 2) 移除 AuthenticatedUsers 的 Modify（保留读执行）
icacls "$P" /remove:g "NT AUTHORITY\AuthenticatedUsers" /t /c
icacls "$P" /grant:r "NT AUTHORITY\AuthenticatedUsers:(OI)(CI)(RX)" /t /c

# 3) 显式给管理员/SYSTEM 完全控制（幂等）
icacls "$P" /grant:r "BUILTIN\Administrators:(OI)(CI)F" "NT AUTHORITY\SYSTEM:(OI)(CI)F" /t /c

# 4) 回滚
icacls "$P" /restore "$env:TEMP\prod_acl_backup.txt"
```

风险与前置：

1. **服务账号**若以 `AuthenticatedUsers` 身份写日志/写 DB 文件，收紧后可能写失败 → 必须先确认 `XMLDB/GameServer64_*/LoginServer64/Coordinator64/CashShop` 的**运行身份**，并为其单独授权（而不是靠 `AuthenticatedUsers` 兜底）。
2. 建议**先在 `Production\_logs`、`Production\127.0.0.1`（若存在）之外的子目录试点**，观察一天再全量。
3. 收紧前必须做 `icacls /save`；收紧后跑一次 `00_一键启动` 的**只读静态检查**（不启动服务）确认路径可读。

---

## 5. 危险入口处置建议（**不删不改**，逐条给路径）

| 文件 | 危险点 | 建议 | 理由 |
|---|---|---|---|
| `Production\wwwroot\web\fix-launcher.bat` | `taskkill` + 明文 HTTP 拉 EXE + 覆盖 + **无哈希校验** | **移出 Web 根**（挪到 `07_Deploy\_tools\` 或 `05_Tools\Scripts\_tools\`），或改为"下载→校验 SHA256→再覆盖" | Web 根下的可执行脚本可被外部触发；无哈希即等于"谁改服务端文件谁就能下发任意 EXE" |
| `Production\网关\moint.bat` | 无限 `goto` 循环拉起 `monitor.exe` | **停用**（改名 `.bat.disabled` 或移入 `_deprecated\`），改为手工按需启动 | 与"不要看门狗/守护进程"既定策略冲突；会掩盖崩溃、干扰"启动顺序排查" |
| `Production\工具\删除服务.bat` | `sc delete` 四条 RCS 服务 | **归档为文档**（保留内容进 `docs`），文件移入 `_deprecated\` | 厂商遗留，`RCS*` 服务当前不存在，误跑无收益只有风险 |
| `Production\Mabinogi_Server_Port_Rules.bat` | 30 条 `netsh advfirewall add`，**0 条 delete** | **改为一次性 runbook**（写进文档，需要时人工执行）；文件加注释头 `# ONCE-ONLY` | 重复执行会累积重复规则；且 6379 与实际 Redis 8379 不一致，直接复用会开错端口 |
| `Production\_master\updates\_trash_bat_*\`（2 支） | 已归集的历史入口 | 保持现状（已在 `_trash_bat`） | 11-30 已主动退役 |
| `09_停止全部服务端.bat` | `taskkill /F /T /IM` 十进程 | **保留**（这是正常停止入口） | 名单精确、已注明不碰 `AbioticFactorServer` |

> 全部为**建议**。任何移动/改名/删除都需用户单独批准，并走"改前备份 + 哈希登记"。

---

## 6. 防误删与变更审计机制（4 层，设计稿）

### L1 指纹基线（发现丢失）

- 基线文件：`05_Tools\Scripts\_tools\baseline\prod_entry_baseline.csv`（字段：相对路径 / 字节 / SHA256 / 采集时间 / 来源任务）
- 覆盖对象：生产根 20 支 BAT + `_start_all.ps1` + `_bind_affinity.ps1` + `09_` 引用的进程名单（作为文本指纹）
- 校验方式：每日一次（或开服前）比对；**缺失即告警、哈希变化即告警**，输出 `diff_YYYYMMDD.log`
- 落地状态：**未安装**。基线内容可由 `BAT_INVENTORY.csv` 20 行直接生成（本任务已具备全部哈希）。

### L2 权限边界（降低发生概率）

见 §4。核心一条：入口目录不允许 `AuthenticatedUsers: Modify`。

### L3 改动前自动留档（可恢复）

- 规则：任何对入口 BAT/PS1 的写操作前，先 `Copy-Item` 到 `01_Server\Production\_backup_entry\YYYYMMDD_HHMMSS\`（保留 30 天）
- 理由：**不再依赖回收站**——本轮已证 `$R` 载荷会被清空，回收站不可靠。
- 落地状态：未安装；建议作为 `ledger_write` 同级的"入口写入钩子"实现。

### L4 变更审计流水（可追责）

- 文件：`D:\G22_CENTER\03_Project_Memory\_registry\bat_changes.jsonl`（追加写，一行一事件）
- 字段：`ts / actor / action(create|modify|delete|rename) / relpath / old_sha256 / new_sha256 / source_task / note`
- 与台账 `01_当前项目状态.md` 双向登记：任务号 ↔ 变更事件。
- 落地状态：未安装（不写台账是本任务硬约束）。

### 候选脚本规格（未部署）

`05_Tools\Scripts\_tools\bat_guard.ps1`：

```
参数：-Mode baseline|check|snapshot  -Root D:\G22_CENTER\01_Server\Production
baseline ：生成/刷新 prod_entry_baseline.csv（需显式 -Confirm）
check    ：比对，输出 MISSING/CHANGED 列表，退出码 0=一致 1=有差异
snapshot ：把当前入口复制到 _backup_entry\<ts>\（写操作，需 -Confirm）
约束     ：只读默认；任何写操作必须显式 -Confirm；不启停服务；不改 ACL
```

---

## 7. 执行顺序与授权点（建议）

| 阶段 | 动作 | 是否需授权 | 影响面 |
|---|---|---|---|
| P0（已完成） | 本任务只读调查 + 方案 | — | 零写入 |
| P1 | 建立 L1 基线（只写 `_tools\baseline\` 一个新文件） | **需** | 极小 |
| P2 | 9 ZIP 回填（校验后新增） | **需** | 新增 9 文件 314 MB |
| P3 | 危险入口 4 项处置（移出/改名/归档） | **需** | 入口目录结构变化，需同步仓库 |
| P4 | ACL 收紧（先备份、先试点） | **需** | 可能影响服务写日志 → 必须停机窗口 |
| P5 | L3/L4 钩子接入 | **需** | 影响写入路径，需回归测试 |

**建议顺序：P1 → P2 → P3 → P4 → P5**，每步单独验收、单独回滚。P4 只在有停机窗口时做。

---

## 8. 与回滚的关系

本方案全部为"未执行"。一旦某阶段执行，回滚边界见 `ROLLBACK.md` §2 的分阶段表：P1 删基线文件；P2 删新增 ZIP；P3 反向移动；P4 `icacls /restore`；P5 移除钩子。任何一步异常立即停并保留现场。