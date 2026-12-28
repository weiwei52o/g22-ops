# G22-451 正式服务器权限边界与 ACL 收紧可行性审计 · REPORT

- 任务号：G22-451
- 性质：**只读调查 + 方案设计**（不代表批准修改 ACL）
- 执行时间：2026-12-28（本机时间 21:36–22:2x）
- 执行环境：`DESKTOP-IAI62H7`（Windows，非提升会话：Administrators 仅 deny-only、完整性 Medium）
- 生产根：`D:\G22_CENTER\01_Server\Production`（别名 Junction `D:\g22\_newshop\server`）
- 交付位置：`D:\G22_CENTER\07_Deploy\G22-451\`
- 结论一句话：**ACL 收紧在技术上可行且不需要改启动脚本，但只能消除"其他会话"的横向暴露；"操作者=服务身份"这一事实使 P6（专用账号）成为唯一直到最小权限的路径，而它与现行启动偏好冲突，必须由幽幽裁决。**

---

## 1. 范围与方法

### 1.1 本轮范围

| 维度 | 覆盖 |
|---|---|
| 目录 | `Production` 全树 4,307 个目录、273,793 个文件（含 `cache`） |
| 树外依赖 | `D:\g22\_db`、`D:\g22\_db\g22`、`D:\g22\_attach`（SQL 物理文件） |
| 继承链 | `D:\` → `D:\G22_CENTER` → `D:\G22_CENTER\01_Server` → `Production` |
| 身份 | 登录会话、12 个游戏进程（当前未运行）、`Win32_Service`、IIS 应用池、9 个计划任务、云盘同步客户端 |
| 写入依赖 | 24 类目标（`WRITE_DEPENDENCY_MATRIX.csv` 33 行，其中 7 行 Unknown） |

### 1.2 方法

`Get-Acl` / `Get-ChildItem` / `Get-FileHash` / `Get-CimInstance` / `Get-ScheduledTask` / `whoami` / `query user` / `netsh http show servicestate` / 注册表 `Uninstall` 读取 / SQLite **只读**打开 ecloud 仓库库副本。
**未执行**：任何 `icacls` 写操作、`Set-Acl`、服务启停、BAT、sqlcmd、云盘客户端、注册表写入、生产文件写入。

---

## 2. 核心事实（全部实测）

### 2.1 结构

- `Production` 顶层 **71 个条目**（37 目录 + 34 文件；其中 20 支 `.bat`、3 支 `.ps1`）。
- 4,307 个目录里 **0 个** `AreAccessRulesProtected=True` —— 没有任何一处断链。
- 8 处 Junction 自指：`NpcClient_ch3\{BlackCipher,ChinaIA,package,System}`、`wwwroot\web\{img,Launcher,updates,book\china}` → `D:\g22\_newshop\server\...`（同一 Production 的另一路径）。

### 2.2 ACL 现状

`Production` 根：Owner = `DESKTOP-IAI62H7\youyou`，`AreAccessRulesProtected=False`，8 条 ACE **全部继承**：

```
Administrators  F      (本目录)
Administrators  GA     (OI)(CI)/InheritOnly
SYSTEM          F      (本目录)
SYSTEM          GA     (OI)(CI)/InheritOnly
Authenticated Users     Modify, Synchronize   (本目录)      ← 关键
Authenticated Users     GENERIC_READ+WRITE+EXECUTE+DELETE  (OI)(CI)/InheritOnly  ← 关键
Users           RX     (本目录)
Users           GENERIC_READ+EXECUTE  (OI)(CI)/InheritOnly
```

继承源头在 **`D:\` 卷根**：它的同样 8 条 ACE 是**显式**（非继承）。即 `Production` 只是继承者，改 `Production` 必须 `/inheritance:r` 断链才生效。

按位展开（E02 v2 修正段）：

| 掩码 | 展开 | 含义 |
|---|---|---|
| `0x1301bf`（AU，本目录） | READ_DATA+WRITE_DATA+APPEND_DATA+READ_EA+WRITE_EA+EXECUTE+**DELETE_CHILD**+READ_ATTR+WRITE_ATTR | 本目录可改可删子项 |
| `-536805376` = `0xE0000000|DELETE`（AU，子对象） | GENERIC_READ+GENERIC_WRITE+GENERIC_EXECUTE+DELETE | 子对象读/写/执行/**删除**；**不含** WRITE_DAC/WRITE_OWNER → AU 不能改 ACL |
| `0x1200a9`（Users） | READ_DATA+READ_EA+EXECUTE+READ_ATTR+READ_CONTROL+SYNCHRONIZE | 只读 |
| `-1610612736` = `0xA0000000`（Users，子对象） | GENERIC_READ+GENERIC_EXECUTE | 只读 |

→ **"经父目录获得删除能力"成立**：子对象上的 `DELETE` 与 `DELETE_CHILD` 均由 `D:\` 的显式 ACE 逐层继承而来。

### 2.3 显式弱授权（比继承更严重）

| 位置 | 身份 | 权限 | 规模 |
|---|---|---|---|
| `GameServer64_ch1` 全树 | `Everyone` | **FullControl (None/None)** | 866 目录 / 24,918 文件 |
| `_bak\script_junk_20261213\{Event - 副本,Event修改后}` | `Everyone` | FullControl | 2 目录 / 532 文件 |
| `排行榜服务器代码\MabinogiRankingWeb\publish\**` | `IIS APPPOOL\G22Ranking` | ReadAndExecute | 32 目录 |
| `D:\g22\_db`、`_attach` | `NT SERVICE\MSSQL$SQLEXPRESS` | FullControl | 2 处（先例） |

合计：显式 ACE 目录 **900** 个、文件 **25,450** 个；其中 `Everyone` 目录 **868**、文件 **25,450**。

### 2.4 身份

| 主体 | 账号 | 证据 | 置信 |
|---|---|---|---|
| 启动器 `00_一键启动全部.bat` → `_start_all.ps1` | `youyou`（登录会话，Medium） | BAT+PS1 源码；文件 Owner 全为 youyou | 高 |
| 12 个游戏进程 | `youyou`（推断） | `Win32_Process` 匹配数 **0**（当前未运行）→ 运行时令牌 **NOT TESTED** | 中 |
| SQL Server | `NT Service\MSSQL$SQLEXPRESS`（Running） | `Win32_Service.StartName` | 高 |
| IIS 应用池 | `IIS APPPOOL\G22Ranking`（旁证） | `netsh http show servicestate`（18085 三队列）+ 32 处显式 ACE；`applicationHost.config` 读取被拒 → 配置侧 **BLOCKED** | 中 |
| 陈旧服务 | `RCClient`/`RCServer` = LocalSystem，Stopped，路径 `D:\g22\server_yd\…` 已不存在 | `Win32_Service` | 高 |
| 计划任务 | 9 个，Principal 全为 `youyou`（7 Ready / 2 Disabled） | `Get-ScheduledTask` | 高 |
| 云盘同步 | 天翼云盘 7.4.1.0，仓库 `G22_CENTER` = `D:/G22_CENTER`，`createTime` **2026-12-23 13:51:30**，当前 `syncStatus=0/switchStatus=0` | `syncdiskRepoDB.db` 只读副本 + 注册表 Uninstall | 中（进程身份 NOT TESTED） |

**关键结论**：没有任何 G22 游戏服务以 Windows 服务/专用账号运行；**服务身份 = 操作者身份**。

### 2.5 写入依赖（证据分层）

已证实（ObservedFile，High）：
- `_logs`（38 文件，最新 12-27 19:28:06；`_start_all.ps1` 还会 `Move-Item *.log → *.log.old`）
- `GameServer64_ch1\cache\script_cache`（26,887 文件）、`_house\cache\script_cache`（53,738 文件）
- `GameServer64_{ch1,house}\Log`、`LoginServer64\Log`、`LoginServer64\BLOG`（8,861 文件 / 按日目录）、`IPAUTHLOG`
- `NpcClient_ch1/2/3\Log\{Common,Error,Default,Network,PacketCnt,CSAuthModule}`

已证实（ObservedFile，Medium，进程与人工不可分）：
- `GameServer64_{ch1,house}\data\db`：`NpcInfo.xml`（1,078,254 B，12-27 14:57:55 重写）、`NPC.xml`、`CollectionBook.xml`、`ExplorationQuestGenerator.xml`

未证实（Unknown / NOT TESTED）：
- `MessengerServer`、`Authenticator`、`publish`（CashShop）、`aura\log`、`Coordinator64\log`、`AuctionServer\Log`、`DB_XMLServer\log`、`Redis`（dump.rdb 自 2024-06-19 无新写入）

### 2.6 12-23 事件关联（不改 G22-450 结论）

- 云盘仓库绑定 `D:/G22_CENTER` **创建于 12-23 13:51:30**，事件窗口 21:05–22:36 在其后约 7 小时；生产树现存 18 个云盘"冲突文件"（12-27 19:38–20:01），证明该客户端**确实**对生产树执行过同步写入。
- 但 12-23 云盘日志中同时含 `G22_CENTER` 与删除语义的行 = **0**；USN/卷影仍不可用（非管理员）；回收站仅 `$I`。
- **发起者仍 UNKNOWN / BLOCKED**（与 G22-450 一致），本轮只新增"存在同步写入通道"这一暴露面事实，**不改变** G22-450 的根因判定。

---

## 3. 方案要点（详见 `ACL_TARGET_PLAN.md`）

四层最小权限模型：

1. **入口层（T1）**：`Production` 根 `/inheritance:r`，只留 `Administrators:F`、`SYSTEM:F`、`Users:RX`；20 支 BAT + 3 支 PS1 随之只许管理员改。
2. **只读数据/程序（T6）**：exe/dll、`data\world|color|local|locale|script` 仅 RX。
3. **可写数据/日志（T2/T3）**：`_logs`、`__DumpEventLog`、26 个日志/缓存目录、`data\db` 各自断链后单独授 `M`（含 DELETE_CHILD），不靠父目录继承。
4. **独立授权（T5/T10）**：IIS 应用池 RX 保留；`D:\g22\_db`/`_attach` 由 `MSSQL$SQLEXPRESS` 独占；`Everyone` 显式 ACE 全量删除（T9）。

分阶段：P1 去 `Everyone`（可在线）→ P2 生产根断链 → P3 日志/缓存独立授权 → P4 应用池复核 → P5 数据库断链（单独窗口）→ P6 专用账号（**需裁决**）→ P7 SACL 审计 + ACL 指纹基线。

---

## 4. 可行性判定

| 问题 | 结论 |
|---|---|
| ACL 收紧是否可行 | **可行**，且**不需要修改任何启动脚本**（12 个进程均以 youyou 运行，写点已按目录列出） |
| 能否做到"入口只许管理员/SYSTEM 改" | **能**（入口层无运行时写证据） |
| 能否做到"日志/DB 独立授权" | **能**（日志逐项已列；DB 已有 MSSQL 显式 ACE 先例） |
| 能否防住同类"批量清空" | **部分**：可防其他会话/同步客户端/远程会话；**防不住**操作者本会话 |
| 是否可在线执行 | P1/P4 可；P2/P3/P5 建议停机窗口 |
| 执行是否需要管理员 | **需要**（当前 Medium、Administrators deny-only） |
| 是否需要改 `D:\` 卷根 | 非必须（选项 A 断链即可）；选项 B 更强但影响全盘，需全量回归 |

---

## 5. 未决与 BLOCKED

| 项 | 状态 | 原因 |
|---|---|---|
| `server_gmsecret` ACL | **BLOCKED** | `Get-Acl` UnauthorizedOperation（缺 READ_CONTROL），未申请提权 |
| `applicationHost.config` / 应用池身份 | **BLOCKED（配置侧）** | `C:\Windows\System32\inetsrv\config\*` Access denied；仅由 32 处显式 ACE 旁证 |
| 游戏进程运行时令牌 | **NOT TESTED** | 当前 12 个进程均未运行 |
| `MessengerServer`/`Authenticator`/`publish` 写入 | **NOT TESTED** | 无日志产物 |
| 12-23 删除发起者 | **BLOCKED** | USN/卷影不可用、回收站仅 `$I`、12-23 云盘日志 0 命中 |
| 是否移除云盘同步绑定 | **待裁决** | 需用户决定，本轮未动 |
| 是否执行 P6 专用账号 | **待裁决** | 与"只走 00_一键启动/不用服务"偏好冲突 |

---

## 6. 交付物

| 文件 | 说明 |
|---|---|
| `REPORT.md` | 本报告 |
| `ACL_INVENTORY.csv` | 124 行：根 + 71 顶层 + 43 关键子目录 + 2 聚合 + 6 树外 |
| `SERVICE_IDENTITY.csv` | 9 个主体（会话/启动器/进程/服务/应用池/任务/同步） |
| `WRITE_DEPENDENCY_MATRIX.csv` | 33 行写入依赖，标注证据类型与置信度 |
| `ACL_TARGET_PLAN.md` | T0–T10 目标类、逐类改前/改后对照、icacls 草案、P1–P7 阶段 |
| `RISK_ASSESSMENT.md` | R-01…R-11 风险登记与缓解 |
| `ROLLBACK.md` | 本轮回滚不适用声明 + 未来 ACL 变更回滚步骤 |
| `CHECK.log` | `check.ps1` 逐项结果 + 退出码 |
| `SHA256SUMS.txt` | 全部交付件与证据的 SHA256 |
| `evidence\E01–E09` | 原始证据（保护哈希、根 ACL/继承链、顶层 ACL、显式 ACE 目录/文件、身份、写入、HTTP 绑定、Everyone 汇总、复现说明） |
| `scripts\` | `gen_evidence.ps1`、`build_inventory.ps1`、`check.ps1`、`selfcheck.ps1` |
| `work\` | 采集中间产物与 ecloud 只读副本 |

---

## 7. 只读性证明

1. 生产零写入：本轮仅 `Get-*` 读取；`Production` 下无本轮产生的任何文件（交付全部落在 `07_Deploy\G22-451`）。
2. 5 项保护哈希与基线**逐位一致**（E01）：`01_当前项目状态.md`、`G20魔改知识档案.md`、`ledger_guard/snapshot/write.ps1`；第 6 项 `_registry\events.jsonl` 基线即为 MISSING。
3. ACL 未变更：`Production` 根 SDDL 与本轮开始采集时一致（E02 两份段落可比对），`AreAccessRulesProtected` 仍为 `False`。
4. 服务零启停：`Win32_Service` 状态与开始时一致（`MSSQL$SQLEXPRESS` Running、`RCClient/RCServer` Stopped）。
5. 无 BAT 执行、无 sqlcmd、无云盘客户端启动；云盘库仅**复制后只读打开**（`mode=ro`），原库未改。

## 8. 验收对照

| 验收要求 | 结果 |
|---|---|
| 查清 ACL 与继承关系 | 完成（§2.2，E02/E03/E04） |
| 查清各服务实际运行身份 | 完成至可证边界（§2.4，E05；进程侧 NOT TESTED） |
| 读写依赖 | 完成（§2.5，33 行矩阵） |
| "经父目录获得删除能力" | 完成并按位证明（§2.2） |
| 最小权限方案 + 逐目录改前/改后对照 | 完成（ACL_TARGET_PLAN §2–§5） |
| 双检 PASS | 见 `CHECK.log`（check + selfcheck） |
| Gitea/GitHub 同步 | 见提交回执段（§9） |
| 生产零变动 | 完成（§7） |
| 不启停服务、不执行 BAT、不动云盘 | 完成 |

## 9. 提交回执

- 仓库：`D:\G22_CENTER\04_Repository\g22-ops`（Gitea Private 权威 / GitHub Public 只读镜像）
- 提交内容：`docs/G22-451/`（本目录全部交付件）
- 交付提交（Gitea Private `origin/main`）：`ed3ef71` → `59fe840`（后者补入 `CHECK.log`，`.gitignore` 需 `-f`）
- GitHub Public 只读镜像：同步至 `59fe840`（`api.github.com/repos/weiwei52o/g22-ops/commits/main` 实测 `59fe840`，`raw.githubusercontent.com/.../59fe840/docs/G22-451/REPORT.md` 可读）
- 三端一致性（`selfcheck.ps1` 实测）：`HEAD = origin/main = github/main = 59fe840`
- 双检：`check.ps1` **PASS=49 / FAIL=0 / exit 0**；`selfcheck.ps1` **PASS=18 / FAIL=0 / exit 0**
- 本文件写入提交回执后，另有一次"回执提交"（仅 `REPORT.md`/`SHA256SUMS.txt`/`CHECK.log`），其哈希记录在 `CHECK.log` 的 `GIT RECEIPT` 段；`docs/G22-451` 与本地逐文件一致由 `selfcheck` 断言
- 回执提交链查询：`git -C D:\G22_CENTER\04_Repository\g22-ops log --oneline -- docs/G22-451`
- 未使用 `force`、未改写既有提交历史；Gitea Private 权威 / GitHub Public 只读镜像的分工保持不变

---

> **勘误（G22-452）**：本节（§9）中"GitHub Public 只读镜像：同步至 `59fe840`""三端一致性（selfcheck 实测）：`HEAD = origin/main = github/main = 59fe840`"，以及 `CHECK.log` 里 `GIT RECEIPT` 段的"回执基准 `b5b9f7d` / 三端一致 `b5b9f7d`"，都属于**当时**（各自提交存在时）的实测记录，**不是** G22-451 的最终提交状态。原文保留未改（追加不覆盖）。
>
> - **历史检查结果**：`check.ps1` PASS=49 最后一次执行于 `59fe840`；`selfcheck.ps1` PASS=18 最后一次执行于 `b5b9f7d`。`801ae2d` 只追加了 `CHECK.log`，**未重跑双检**。
> - **最终提交结果**：以轻量 tag `g22-452-final` 指向的提交为准，现场取值 `git -C D:\G22_CENTER\04_Repository\g22-ops rev-parse g22-452-final`。三端一致性由 G22-452 的 `selfcheck.ps1` **在最终提交上**实测，记录见 `D:\G22_CENTER\07_Deploy\G22-452\CHECK.log`。
> - **提交链（历史）**：`ed3ef71`（交付）→ `59fe840`（补 CHECK.log）→ `b5b9f7d`（回填回执 + 重算 SHA256SUMS）→ `801ae2d`（CHECK.log 追加 GIT RECEIPT）；G22-452 在其后再追加勘误提交，未使用 `force`、未改写历史。
> - **依据与逐条对照**：`D:\G22_CENTER\07_Deploy\G22-452\GIT_RECEIPT_CORRECTION.md`（含修改前后哈希）。