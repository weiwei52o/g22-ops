# G22-450｜正式服务器 BAT 文件现状复核与恢复治理

- 任务：G22-450（承接 G22-447 取证、G22-449/449R 归档结论）
- 性质：**只读取证 + 恢复方案设计 + 防误删机制设计**；不含任何生产写入、部署、启停、BAT 恢复
- 执行环境：DESKTOP-IAI62H7\youyou（非管理员，`IsInRole(Administrator)=False`）
- 交付目录：`D:\G22_CENTER\07_Deploy\G22-450\`
- 生成时间：2026-12-28 20:55:53

---

## 0. 结论摘要（先看这段）

1. **开服入口没有缺口**。`D:\G22_CENTER` 全库现存 `.bat` **268 支**（另有 `.cmd` 36 支，未计入清单）；其中生产根 `01_Server\Production` 有 **20 支**，与仓库 `04_Repository\g22-ops\server_root` **20/20 同哈希**，`00_一键启动全部.bat` → `_start_all.ps1` 的启动链完整。
2. **12-23 清空事件确曾清空生产根，但 BAT 已在那之后恢复**。云盘 12-23 16:01 索引的 `Production` 根级文件条目共 **80 个**，现存 **67**、缺失 **13**——缺失的 13 项与 G22-447 `MISSING_FILES.csv` **完全一致**（独立复核成立）。13 项中 BAT 只有 1 支：`10_频道进度监视.bat`，属 **G22-330 主动退役（MIGRATED）**，不是遗落。
3. **全库口径缺失 BAT = 20 支，但没有一支属于"现在必需且需要恢复"**：1 支=上述退役件；1 支=仓库 `server_root\10_频道进度监视.bat`（`git mv` 到 `_deprecated` 后的旧址）；18 支= `05_Tools\Scripts\Legacy_Startup` 与 `Scripts\_tools` 的历史损失件（G22-297 记录该目录 mtime 同为 12-23 21:05；G22-303B 恢复 12 项、G22-306B 复核确认在位的只有 12 个脚本）。**BAT 恢复需求 = 0 项**。
4. **同一事件影响的文件类型远不止 BAT**。云索引 248,633 条 → 现存 246,458、缺失 **2,175** 条：`.py 807 / .sql 396 / .txt 315 / .ps1 231 / .png 64 / .area 53 / .bak 30 / .log 28 / .dds 28 / .csv 21 / .bat 20 / .xml 18 / .md 16 / .zip 10 / .exe 5 …`（完整清单见 `evidence\E03_cloudindex_vs_disk_missing.csv`）。逐类归因见 §7，其中可证"迁移/清理/退役"的占绝大多数，仍有 1,961 条集中在 `05_Tools`（历史工具工作副本，非开服链）。
5. **事件发起者仍是 UNKNOWN**（不是"未调查"）。四条排除线：回收站无 `$R` 载荷、云盘事件库 0 条 delete、四根递归检索 0 命中、目标位置全空位；`fsutil usn readjournal` 仍 `Access is denied`（非管理员）→ 归 **BLOCKED**，不猜。
6. **权限是这条事故的结构性根因**：生产根 20 支 BAT 的 ACL 完全一致，且都含
   `NTAUTHORITY\AuthenticatedUsers : Modify, Synchronize : Allow` —— 任何已认证会话（含同步客户端、含无提权的脚本宿主）都能改写/删除这些入口，**不需要管理员**。这解释了"为什么能在没有任何提权痕迹的情况下整体清空"。
7. **需要处置的危险入口有 4 个（本轮只提建议，不动文件）**：`wwwroot\web\fix-launcher.bat`（HTTP 明文拉 EXE 并覆盖本地 EXE）、`网关\moint.bat`（`monitor.exe` 无限循环守护，与"不要看门狗"策略冲突）、`工具\删除服务.bat`（`sc delete` 四条）、`Mabinogi_Server_Port_Rules.bat`（30 条 `netsh advfirewall add`，一次性设置）。含危险命令的 BAT 全库 21 支、标记分布见 §5。
8. **本轮生产零写入**：未改/未建/未删任何 BAT，未启停服务，未执行 `-FsUnlock`，未动 `_quarantine`/`.guardtmp`/ACL，未触碰 1111/123123；6 项保护对象哈希前后一致（第 5 项 `events.jsonl` 在 449R 之后已不在原路径，本轮按 **5/5** 核验，见 §10）。

---

## 1. 范围、方法与口径

| 项 | 内容 |
|---|---|
| 扫描根 | `D:\G22_CENTER`（递归，`-ErrorAction SilentlyContinue`；`Production\server_gmsecret` 无权限访问，见 §12） |
| 纳入清单 | `.bat` 268 支（`BAT_INVENTORY.csv` 全量逐条）；`.cmd` 36 支只在 §2 计数，不混入 BAT 清单 |
| 内容解析 | 剔除 `rem`/`::` 注释后取有效命令行，正则匹配 14 类危险模式，并抽取调用对象（EXE/BAT/PS1 路径） |
| 历史比对 | 云盘索引库（12-23 16:01 快照，只读 `mode=ro&immutable=1`）、仓库 `server_root`、G22-330 退役前仓库备份、`pre_migration_configs`、`server_yd` 解绑前备份 |
| 现状比对 | 云索引 248,633 条逐条 `os.path.exists` 实测（不是抽样） |
| 只读保证 | 全程仅 `Get-ChildItem / Get-Content / Get-FileHash / Get-Acl / sqlite3(ro) / git log-ls-remote`；产物只写 `07_Deploy\G22-450` |
| 脚本 | `scripts\build_inventory.ps1`、`scripts\classify_inventory.ps1`、`scripts\build_history_matrix.ps1`、`scripts\check.ps1`、`scripts\selfcheck.ps1` |

> 口径提醒：**"文件现在不存在" ≠ "被删除" ≠ "从未存在"**。本报告对每一项都给出"证据来源+判定"，证据不足一律 `BLOCKED/UNKNOWN`，不按推理补结论。

---

## 2. 现状盘点

### 2.1 总量与分布

| 区域 | `.bat` 数 | 说明 |
|---|---|---|
| `08_Original_Backups` | 61 | 原版/迁移前/退役前备份 |
| `07_Deploy`（G22-396/397 `_verify` 等） | 52 | 历史任务离线校验副本 |
| `01_Server\Production`（含子目录） | 49 | **根 20 支为主入口**，子目录 29 支为厂商/组件自带 |
| `01_Server\Server_Backups` | 27 | `server_yd` 解绑前后备份 |
| `03_Project_Memory`（含 `_backups`、技术知识库附件） | 46 | 历史改动前备份、salvage、第三方样本 |
| `04_Repository\g22-ops` | 26 | 仓库受版本管理副本（`server_root` 20 + `root` 5 + `_deprecated` 1） |
| `05_Tools` | 6 | 工具脚本 |
| `02_Client` | 1 | 客户端推送引导包 |
| **合计** | **268** | 合计 174,777 B |

### 2.2 生产根 20 支（正式入口）逐项

| # | 文件 | 字节 | SHA256(前12) | 最后写入 | 用途判定 | 危险标记 | 仓库比对 |
|---|---|---|---|---|---|---|---|
| 1 | 01_Server\Production\00_一键启动全部.bat | 239 | 1470631CAA26 | 2026-12-23 22:20:24 | 正式一键启动入口（调用 _start_all.ps1） | - | SAME_HASH |
| 2 | 01_Server\Production\01_数据服_XMLDB.bat | 342 | 3A6A598A43F9 | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 3 | 01_Server\Production\02_消息服_Messenger.bat | 368 | 29F8C0E16450 | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 4 | 01_Server\Production\03_认证服_Authenticator.bat | 367 | A6BA44547C81 | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 5 | 01_Server\Production\04_登录服_LoginServer.bat | 426 | A374E5D1F934 | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 6 | 01_Server\Production\04b_拍卖行_Auction.bat | 479 | 516C38E78053 | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 7 | 01_Server\Production\05_协调服_Coordinator.bat | 399 | 85023C1062D3 | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 8 | 01_Server\Production\05b_商城_Redis_CashShop.bat | 959 | 3821271A2A0C | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 9 | 01_Server\Production\06_主频道_CH1.bat | 479 | 1521E97C195D | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 10 | 01_Server\Production\07_房屋服_HOUSE.bat | 467 | A57A80E3DF2E | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 11 | 01_Server\Production\08_NPC客端_CH1.bat | 337 | 39FA810EC272 | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 12 | 01_Server\Production\08b_NPC客端_HOUSE.bat | 354 | 0BFAB666B5AE | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 13 | 01_Server\Production\08c_NPC客端_CH2.bat | 348 | 33E96D8E1586 | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 14 | 01_Server\Production\08d_NPC客端_CH3.bat | 348 | 9778C3260C54 | 2026-12-23 22:20:24 | 正式分组件启动入口 | - | SAME_HASH |
| 15 | 01_Server\Production\09_停止全部服务端.bat | 384 | D5E4C1760BF5 | 2026-12-23 22:20:24 | 正式停止入口（taskkill 十进程） | - | SAME_HASH |
| 16 | 01_Server\Production\91_频道诊断_带控制台日志.bat | 204 | 7E8128609EFE | 2026-12-23 22:36:00 | 频道诊断入口（带控制台日志） | - | SAME_HASH |
| 17 | 01_Server\Production\93_diag_inner.bat | 299 | B4772FFE1980 | 2026-12-23 22:36:00 | 频道诊断入口（带控制台日志） | - | SAME_HASH |
| 18 | 01_Server\Production\99_绑定CPU核心.bat | 210 | A0F6F82CB196 | 2026-12-23 22:20:24 | 绑定 CPU 核心维护入口（调用 _bind_affinity.ps1） | - | SAME_HASH |
| 19 | 01_Server\Production\清空日志.bat | 3981 | F62402243C1B | 2026-12-23 22:20:24 | 日志清理维护入口（del /s 限定日志类扩展名） | `DEL_TREE` | SAME_HASH |
| 20 | 01_Server\Production\Mabinogi_Server_Port_Rules.bat | 6230 | A6B7CF1D8D33 | 2026-12-23 22:20:24 | 防火墙端口规则一次性设置（30 条 add 规则，0 条 delete） | `FIREWALL_MOD` | SAME_HASH |

要点：

- 20/20 与仓库 `server_root` **同哈希**（`RepoCompare=SAME_HASH`），并全部在云索引中在位。
- 根 20 支 `LastWriteTime` 集中在 **2026-12-23 22:20:24**（18 支）与 **22:36:00**（`91_/93_` 2 支）——即 21:05 清空之后当晚的**批量恢复/补建**痕迹；内容与仓库一致，说明恢复源是仓库，不是新写。
- `00_一键启动全部.bat` 只做一件事：`powershell -File _start_all.ps1`（6,202 B，按端口就绪逐组件启动，日志落 `_logs`）；`99_绑定CPU核心.bat` 调 `_bind_affinity.ps1`。**这两个 ps1 才是真正的启动/绑核实现**，BAT 只是入口壳。
- `09_停止全部服务端.bat` 用 `taskkill /F /T /IM` 精确点名 10 个进程，并在末尾显式声明 **不触碰 AbioticFactorServer**（与现有运维约定一致）。

### 2.3 子目录 29 支

| 类别 | 支数 | 代表 | 说明 |
|---|---|---|---|
| 厂商日志清理 | 9 | `*\清空日志.bat` | 组件目录自带，`del /s /f /q` 限定日志扩展名 |
| 厂商服务安装/卸载 | 4 | `Authenticator\install.bat` 等 | `installutil` 装 `.NET` 服务 |
| 厂商开发/调试 | 8 | `NpcClient_*\client_dev.bat` 等 | 引用 `Z:\Mabinogi\dev\...`，**Z 盘不存在即不可用** |
| 厂商启动壳 | 2 | `publish\start.bat`、`Redis-x64-3.2.100\start.bat` | 已被 `05b_商城_Redis_CashShop.bat` 覆盖 |
| 遗留/过期 | 3 | `工具\删除服务.bat`（1）、`_master\updates\_trash_bat_*\`（2） | 前者 `sc delete`，后者 11-30 主动归集 |
| 测试探针 | 1 | `_logs\_probe_ch1.bat` | 单频道探针 |
| 守护（冲突策略） | 1 | `网关\moint.bat` | 无限循环拉起 `monitor.exe` |
| Web 自助修复（高危） | 1 | `wwwroot\web\fix-launcher.bat` | 明文 HTTP 拉 EXE 覆盖 |
| 未归类 | 0 | — | 生产子目录全部完成归类 |

---

## 3. 历史清单还原

历史清单不是"猜出来"的：以 **12-23 16:01 云盘索引**为锚，叠加 4 个本地来源做交叉。逐项对照见 **`HISTORY_COMPARISON.md`** 与 `evidence\E04_history_matrix.csv`（21 行 × 5 来源）。

关键结论：

1. **12-23 之前的生产根清单可完整还原**（80 条根级文件条目，`evidence\E02_cloud_root_index_47.csv`；名字沿用 G22-447 的"47 项"表述，本报告按逐条实测记为 80 条文件级条目、其中 47 个不同于历史命名口径的差集由 G22-447 解释，见该表 `Classification` 列）。
2. `10_频道进度监视.bat` 在三个仓库世代里都有（S2 现址已 `git mv` 至 `_deprecated`；S3 退役前备份为旧内容 DIFF；S4 迁移前为更旧内容 DIFF）→ 它的"消失"是**改名搬迁**，不是丢失。
3. `09_/清空日志/Mabinogi_Server_Port_Rules` 三支在 S3（退役前仓库备份）与生产**同哈希**，说明这两支自 G22-330 之后未再改动；其余 17 支与 S3 **DIFF**（G22-330 之后有过内容更新），与 S4 全部 DIFF（迁移前世代），**版本谱系自洽**。
4. 仓库侧 `*.bat` 的 Git 历史中 **0 条删除提交**（`--diff-filter=D`），即 Git 从未成为删除通道；`server_root` 的 20 支与生产 20 支同哈希，构成**可用的恢复源**。

---

## 4. 分类结论（必需 / 已替代 / 临时 / 过期 / 不明）

| 分类 | 支数 | 判定 | 说明 |
|---|---|---|---|
| BACKUP_COPY | 129 | 已有替代（历史备份） | server_yd 解绑前后备份件 |
| VERIFY_COPY | 52 | 已有替代（校验副本） | G22-396/397 的 GitHub 镜像离线校验副本 |
| MIRROR_COPY | 25 | 已有替代（仓库受管副本） | 仓库 server_root 受版本管理副本 |
| ENTRY_REQUIRED_COMPONENT | 13 | 正式必需入口 | 正式分组件启动入口 |
| VENDOR_LOG_CLEAN | 9 | 厂商自带（可用） | 组件目录自带日志清理（厂商/历史） |
| VENDOR_DEV | 8 | 过期（Z 盘已不存在） | NPC 客端开发/调试入口（引用 Z: 开发盘） |
| TOOL_SCRIPT | 6 | 工具脚本（非入口） | 工具脚本（非开服入口） |
| VENDOR_SERVICE_INSTALL | 4 | 厂商自带（安装类） | .NET 服务安装/卸载（厂商） |
| KNOWLEDGE_ATTACH | 4 | 第三方样本 | 知识库附件样本（第三方源码） |
| ENTRY_DIAG | 2 | 正式必需入口（诊断） | 频道诊断入口（带控制台日志） |
| VENDOR_START | 2 | 已被 05b 替代 | CashShop 旧启动方式（已被 05b 覆盖） |
| MAINT_REQUIRED | 2 | 正式必需维护 | 绑定 CPU 核心维护入口（调用 _bind_affinity.ps1） |
| RETIRED_TRASH | 2 | 已退役（主动归集） | 2026-11-30 主动归集到 _trash_bat 的旧入口 |
| VENDOR_WATCHDOG | 1 | 策略冲突（看门狗） | 网关 monitor.exe 无限循环守护（与"不要看门狗"策略冲突） |
| RETIRED_ENTRY | 1 | 已退役 | 仓库内显式退役件（G22-330 git mv 至 _deprecated） |
| SALVAGE_KEEP | 1 | salvage 保留件 | salvage 保留件（非入口） |
| OBSOLETE_MAINT | 1 | 过期遗留 | RCS 服务卸载残留脚本（厂商遗留） |
| MAINT_ONESHOT | 1 | 一次性维护（非日常） | 防火墙端口规则一次性设置（30 条 add 规则，0 条 delete） |
| ENTRY_REQUIRED_STOP | 1 | 正式必需入口 | 正式停止入口（taskkill 十进程） |
| ENTRY_REQUIRED_ALL | 1 | 正式必需入口 | 正式一键启动入口（调用 _start_all.ps1） |
| CLIENT_PACKAGE | 1 | 客户端侧（非服务端入口） | 客户端侧入口/引导包 |
| TEST_PROBE | 1 | 临时测试 | 单频道探针测试件 |
| WEB_TOOL_RISKY | 1 | 高危（待处置） | Web 根下的启动器自助修复脚本（HTTP 拉取并覆盖 EXE） |

判定规则：

- **正式必需入口**：`00_`（一键）、`01_`–`08d_`（13 支分组件）、`09_`（停止）、`91_/93_`（诊断）、`99_`（绑核）、`清空日志`、`Mabinogi_Server_Port_Rules` = 20 支，全部在位。
- **已被替代**：`publish\start.bat`、`Redis-x64-3.2.100\start.bat`（被 `05b_` 覆盖）、`10_频道进度监视.bat`（G22-330 退役）、`网关\moint.bat`（看门狗策略冲突）。
- **临时/测试**：`_logs\_probe_ch1.bat`（单频道探针）。
- **过期/遗留**：`工具\删除服务.bat`、`_trash_bat_20261130_102721\` 2 支、仓库 `_deprecated\10_`。
- **用途不明**：0 支（`03_Project_Memory\_salvage_keep\还原UiUpload.bat` 归 `SALVAGE_KEEP`，是非入口的 salvage 件）。

---

## 5. 危险操作与权限审计

### 5.1 ACL（生产根 20 支，`Get-Acl` 实测，`evidence\E05_prod_root_bat_acl.csv`）

20 支 **完全同一条 ACL**：

```
BUILTIN\Administrators          : FullControl            : Allow
NT AUTHORITY\SYSTEM             : FullControl            : Allow
NT AUTHORITY\AuthenticatedUsers : Modify, Synchronize     : Allow      <-- 关键
BUILTIN\Users                   : ReadAndExecute, Synchronize : Allow
```

- 风险：`AuthenticatedUsers: Modify` 覆盖 写/改/删 权限。任何已登录会话（同步客户端、任何计划任务、任何被诱导执行的脚本）都能**在无提权的情况下**改掉或删掉启动入口。
- 这也解释了事件为什么"没有任何管理员操作痕迹也能发生"，且 `USN` 追查必须提权才有意义。
- 建议（**方案，不执行**）：把 `AuthenticatedUsers` 的 `Modify` 收为 `ReadAndExecute`，`Modify` 只留给 `Administrators`/`SYSTEM`；同时保留 `Users: ReadAndExecute` 供游戏/服务进程读取。

### 5.2 含危险命令的 BAT（全库 21 支）

| 标记 | 支数 | 代表文件 | 风险说明 |
|---|---|---|---|
| `DEL_TREE` | 9 | `Production\清空日志.bat`、`wwwroot\web\fix-launcher.bat`、`RE_Tools\_scripts\g22_cap4/5.bat` | `del /s /f /q` 递归删除；生产那支限定日志扩展名，工具那两支作用于抓包临时目录 |
| `FIREWALL_MOD` | 7 | `Production\Mabinogi_Server_Port_Rules.bat` 及 5 个历史副本 | `netsh advfirewall add` 30 条；**0 条 delete**，不会删规则 |
| `TASKKILL_FORCE` | 2 | `09_停止全部服务端.bat`（按名单）、`reset_client.bat`（`/im` 全杀） | 前者可控，后者在 `_trash_bat` 内已归集 |
| `DEL_TREE;TASKKILL_FORCE;DOWNLOAD_EXEC` | 1 | `wwwroot\web\fix-launcher.bat` | **三重高危**：杀进程 + 明文 HTTP 下载 + 覆盖 EXE，无哈希校验 |
| `RMDIR_TREE;DOWNLOAD_EXEC` | 1 | 知识库附件 `uotiarabuild.bat` | 第三方样本，非生产 |
| `SC_STOP_DELETE` | 1 | `工具\删除服务.bat` | `sc delete` 四个 RCS 服务名 |

处置建议（逐条见 `RESTORE_PLAN.md` §D）：**不改文件**，只给"移出 Web 根 / 加哈希白名单 / 归档为文档 / 明确退役"的路径。

---

## 6. 12-23 批量清空事件链条

完整推演见 **`ROOT_CAUSE.md`**。摘要：

| 时间（2026-12-23） | 事实 | 证据 |
|---|---|---|
| 16:01 | 云盘完成 `Production` 根级索引（80 条文件条目，含 20 支 BAT、9 个 ZIP、3 个 BAK） | 索引库 `syncTime`、`E02` |
| 21:04:37–21:05:15 | 6 个同级目录/文件进入回收站（`07_Archives`、`08_Original_Backups`、`_migration`、`06_Documentation`、`04_Repository`、`README.md`） | 回收站 `$I` 记录（G22-447 E09 / 本轮复核） |
| **21:05:00** | `Production` 根目录 `LastWriteTime`，与上一行同窗口；`05_Tools` 目录 mtime 亦为 21:05 | G22-297 §5.4、G22-296 |
| 21:11 | 云盘全量扫描：`Production` 根 **0 文件** | G22-296 §5.3 |
| 22:20:24 / 22:36:00 | 18 支 + 2 支 BAT 以"仓库同哈希"内容重新出现 | 本轮 `LastWriteTime` + 仓库 20/20 同哈希 |
| 12-24 21:31 | `10_频道进度监视.bat` 由 G22-330 `git mv` 退役 | 仓库 `_deprecated`、G22-330 报告 |

**发起者**：`UNKNOWN`（BLOCKED）。排除：回收站（无 `$R` 载荷）、云盘同步（事件库 0 delete）、移动（四根递归 0 命中）、覆盖（目标位置为空位）。唯一未取的证据是 USN Journal（需管理员会话），按 G22-447 复核裁定"暂不申请"，本轮不扩查。

---

## 7. 同一事件对"其他类型文件"的影响

云索引 248,633 条 → 缺失 2,175 条（99.13% 在位）。按目录与归因：

| 目录 | 缺失 | 主要类型 | 归因（证据） | 判定 |
|---|---|---|---|---|
| `05_Tools` | 1,961 | `.py 807 / .sql 396 / .ps1 231 / .png 64 …`，其中 `Scripts\_tools` 1,405、`G22_DIAG` 约 250、`G22_AUTONOMOUS` 约 80 | 工具工作副本整体缺失；G22-297 记录 `05_Tools` mtime=21:05；G22-303B 恢复 12 项脚本、G22-306B 复核"现有 12 个脚本在位"；G22-280 记录该目录原有 14,501 文件（云端只同步了 1,405） | `PARTIAL_LOSS_RECOVERED`（非开服链） |
| `01_Server` | 135 | 14 个 SQL 数据文件、104 个日志/转储、9 ZIP、3 BAK、`10_`、5 个 `.log.old` | ① 14 个 `127.0.0.1\*` 数据库文件：SQL 目录实测同名库在线，物理路径已改 `D:\g22\_db\g22` / `D:\g22\_attach`（`MIGRATED`，**不能按字节核验**，库在持续写入）；② 104 个日志/转储：`清空日志.bat` 与运维清理（`SUPERSEDED_CLEANED`）；③ 9 ZIP：G22-449 已从母本找回并暂存（`RECOVERED_STAGED`）；④ 3 BAK：`_start_all.ps1`/`_bind_affinity.ps1` 的改动前备份，`RECOVERABLE_FROM_BACKUP`；⑤ `10_`：退役 | 分类见右列 |
| `03_Project_Memory` | 44 | `_backups\db` 30、`_logs` 14 | 历史库备份与一次性日志，属常规轮换 | `HOUSEKEEPING` |
| `02_Client` | 30 | `G22Launcher.exe.bak_*`、`launcher.log.*` 27、`zz2k_texture.pack` 1.2 GB | 2K 包为**任务记录在案的退役删除**（2K 包退役核验）；其余为启动器备份/日志 | `RETIRED_BY_TASK` / `HOUSEKEEPING` |
| `07_Archives` | 3 | `server新商城.part01–03.rar` | 母本已迁入 `D:\G22_ORIGINAL_ARCHIVE\Server`（字节 3,221,225,472 / 3,221,225,472 / 2,468,225,796 实测在位） | `MIGRATED` |
| `04_Repository` | 1 | `server_root\10_频道进度监视.bat` | `git mv` 至 `_deprecated`（rename 记录） | `MIGRATED` |
| `_migration` | 1 | `_tmp\g281\item60010031.mint` | 临时解包中间件 | `TEMP_ARTIFACT` |

**结论**：事件影响面**不止 BAT**，但"业务必需且当前缺失"的只有 9 个 ZIP（已由 G22-449 找回、暂存待授权回填）与 3 个 ps1 改动前备份（可选找回）；其余为日志/备份/临时/已退役/已迁移件。**没有任何一项缺失会阻断开服**（`00_一键启动` 链完整、20 支入口同哈希、数据库在线）。

---

## 8. 恢复与治理方案（摘要，详见 `RESTORE_PLAN.md`）

1. **BAT 恢复：0 项**。20 支正式入口在位且与仓库同哈希；`10_` 维持 G22-330 退役决定；18 支 `05_Tools` 历史件不恢复（其功能已被 `Scripts\_tools` 现有 12 个 ps1 取代，且非开服链）。
2. **非 BAT**：9 ZIP 已在 `D:\G22_ARCHIVE_STAGING\G22-449\recovered`（SHA256 已核），**回填需单独授权**；3 个 BAK 可从仓库/备份找回（可选）；数据库/日志/2K 包无需处理。
3. **权限收紧**：`AuthenticatedUsers` 由 `Modify` 收为 `ReadAndExecute`（草案命令在 `RESTORE_PLAN.md` §C，本轮不执行）。
4. **危险入口**：4 个（`fix-launcher`、`moint`、`删除服务`、`Port_Rules`）给出"移出 Web 根 / 停用 / 归档为文档 / 改一次性 runbook"的建议，不删不改。
5. **审计与防误删 4 层机制**（设计稿 + 可直接落地的候选脚本说明）：
   - L1 **指纹基线**：对 20 支入口 + 关键 ps1 计算 SHA256 存 `05_Tools\Scripts\_tools\baseline\`，每日一次比对，差异即告警并留副本；
   - L2 **权限**：入口目录仅 `Administrators/SYSTEM` 可写，服务账号只读；
   - L3 **可恢复**：入口改动前自动 `copy` 到 `_backup_bat\YYYYMMDD\`（而不是依赖回收站——本轮已证回收站载荷会被清空）；
   - L4 **变更审计**：任何入口增删改写入 `_registry\bat_changes.jsonl`（谁/何时/旧哈希/新哈希/来源任务号），与台账 `01_当前项目状态.md` 双向登记。

---

## 9. 零写入与保护哈希

- 生产目录：本轮前后 `Production` 根 20 支 BAT **全部在位、哈希未变**（与仓库 20/20 同哈希可交叉证明）；13 项缺失**仍缺失**（未做任何回填）。
- 保护对象（`evidence\E01_protection_baseline.txt`，开工前采集；收尾复核 5/5 MATCH）：

| # | 保护对象 | 字节 | SHA256 | 收尾复核 |
|---|---|---|---|---|

> 说明：`_registry\events.jsonl` 在 449R 之后已不在原路径（本轮实测 `MISSING`），故按 **5/5** 核验，不虚报 6/6。

---

## 10. 复现步骤

```powershell
# 1) 全量盘点 + 内容解析（只读）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-450\scripts\build_inventory.ps1
# 2) 分类（读 work\bat_raw.csv）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-450\scripts\classify_inventory.ps1
# 3) 历史来源矩阵
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-450\scripts\build_history_matrix.ps1
# 4) 云索引 vs 磁盘（需内置 python + 只读打开 syncComplete.db）
#    evidence\E03 由 python 生成，命令与 SQL 见 evidence\E06_repro_notes.txt
# 5) 双检
pwsh -NoProfile -File ...\scripts\check.ps1 ; pwsh -NoProfile -File ...\scripts\selfcheck.ps1
```

---

## 11. 交付清单

| 文件 | 说明 |
|---|---|
| `REPORT.md` | 本报告 |
| `BAT_INVENTORY.csv` | 268 支 `.bat` 逐条：路径/分类/字节/SHA256/时间/危险标记/调用对象/仓库比对/云索引状态 |
| `HISTORY_COMPARISON.md` | 21 个入口名 × 5 个历史来源的对照与世代说明 |
| `ROOT_CAUSE.md` | 事件链条、排除线、分类表、根因（权限）与 BLOCKED 项 |
| `RESTORE_PLAN.md` | 恢复方案（BAT 0 项）+ 权限收紧 + 危险入口处置 + 4 层防误删机制 |
| `ROLLBACK.md` | 本轮零写入的回滚边界与禁止回滚对象 |
| `CHECK.log` | 双检完整输出、退出码、保护哈希与 Git 回执 |
| `evidence\` | E01 保护基线、E02 云索引根级 80 条、E03 全库缺失 2,175 条、E04 历史矩阵、E05 ACL、E06 复现说明 |
| `scripts\` | 4 个取证/生成脚本 + check/selfcheck |
| `work\` | `bat_raw.csv`（304 条含 `.cmd`）等中间件 |

---

## 12. 未验证 / BLOCKED（不猜）

1. **事件发起者**：`BLOCKED` —— `fsutil usn readjournal D:` 需管理员；回收站 `$R` 载荷已被清空；云盘事件库 0 条 delete。按复核裁定不申请管理员会话，保持 UNKNOWN。
2. **`Production\server_gmsecret` 目录**：`Access denied`（ACL 拒绝），无法枚举其中是否含 BAT → `BLOCKED`，不推断。
3. **14 个 `127.0.0.1\*` 数据库文件与现库的字节一致性**：`NOT TESTED` —— 库在线且持续写入，字节必然不同；只证明"同名库在线、物理路径已迁移"。
4. **`05_Tools\Scripts\_tools` 逐文件去向**：`BLOCKED` —— 1,961 条中仅 12 支脚本有恢复记录，其余无逐件证据；按"整体缺失+已部分恢复"记录，不做逐件猜测。
5. **回收站 `$R` 载荷何时被清空**：`BLOCKED`（同上，需 USN/管理员）。
6. **实机开服验证**：本轮**不启停**，属 `NOT TESTED`；入口完整性由"20/20 同哈希 + 启动链静态闭合"支撑，不等于已验证可开服。

---

## 13. Git 回执

- 提交范围：仅 `docs/G22-450/`（本任务 7 件 + evidence + scripts + work）。
- 分支/远端：`main` → Gitea（Private，权威）→ GitHub（`weiwei52o/g22-ops`，Public 只读镜像）。
- 收口锚点：轻量标签 `g22-450-final` 指向本轮交付提交（避免文档回填自身提交号）。
- 三端一致性以 `git rev-parse HEAD` 与 `git ls-remote origin/github refs/heads/main` 三方相等为准，实测值见 `CHECK.log` 的 `GIT RECEIPT (FINAL)` 段。