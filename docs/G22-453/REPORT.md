# G22-453 正式环境安全与恢复能力审查 · REPORT

- 任务号：G22-453
- 性质：**只读调查 + 方案设计**（不代表批准 ACL 修改、备份部署或任何生产变更）
- 执行时间：2026-12-29 04:2x–05:xx（本机时间，UTC+8）
- 执行环境：`DESKTOP-IAI62H7`（Windows，**非提升**会话：Administrators 为 deny-only，完整性 Medium）
- 生产根：`D:\G22_CENTER\01_Server\Production`（别名 Junction `D:\g22\_newshop\server`，两侧同一物理目录）
- 交付位置：`D:\G22_CENTER\07_Deploy\G22-453\`
- 上游依据：G22-447（BAT 缺失原因）、G22-449R（9 个 ZIP 恢复）、G22-450（BAT 清单 268 行）、G22-451（ACL 基线 900 行显式 ACE）、G22-452/452R/452R-2/452R-3（门禁与时点口径）

---

## 0. 结论摘要（先给答案）

1. **正式环境结构完好**：`Production` 顶层 **71 项**（37 目录 + 34 文件），其中根级 `.bat` **20** 支、`.ps1` **3** 支；全树 **4,424 个目录 / 273,834 个文件 / 27.47 GB**。顶层项数与 G22-451、G22-452 基线一致，无新增/丢失。
2. **ACL 无越权变化（限定时段）**：根 `Protected=False`、总 ACE **8** 条全继承、**显式 ACE = 0**；全树 900 个目录带显式 ACE，与 G22-451 基线（900 行）**逐项比对：集合差集 0、签名语义差 0 → IDENTICAL**。该结论**只覆盖 2026-12-28 基线 → 2026-12-29 04:2x 采集**这一窗口，判 **PASS（窗口内无未经授权的权限变化）**；窗口外时段 **NOT TESTED**。
3. **但既有高危权限仍然存在**：**868 个目录为 `Everyone=FullControl` 显式授权**（866 个在 `GameServer64_ch1\data` 子树、2 个在 `_bak\script_junk_20261213`），且抽样文件同样带显式 `Everyone:F`。这不是本轮新增，是 G22-451 已登记的历史遗留；本轮**只记录、不收权**（需单独授权）。
4. **服务器全量备份：不存在** → **BLOCKED**。全盘最大可用件只有项目起点母本 RAR（`server新商城.part01-03`，8.30 GB，2026-10-26，非官方原版）与一份 51.5 MB 解压量的"还原点"（`G22_还原点_20261214_2318.zip`，4,987 条目，只含 client ItemDB / server RandomItemSet.xml / launcher / script_item 等配置与脚本）。**没有一份覆盖 27.47 GB 生产树的全量快照**。
5. **客户端全量备份：存在但已陈旧** → **PARTIAL**。`D:\天翼云盘\G22_ARCHIVE\20261203\G22客户端_20261203.part1-4.zip`（10.13 GB，4 卷）**四卷 SHA256 与自带 `SHA256SUMS.txt` 逐条一致**（字节数也一致）；但该包版本 **1.2.74**（见 `安装说明.txt`），现役客户端 `version.dat` 为 **1.5.85**，相差 26 天。离线可回到 12-03 基线，**要到现役版本仍依赖启动器在线更新链路**。
6. **数据库备份：PASS（在跑且可校验）**。计划任务 `G22_数据库每日备份` 今日 04:00 运行，**15/15 成功、失败 0**，每份 `WITH CHECKSUM` + `RESTORE VERIFYONLY`；日备 15 库、周日加备 `mabi_chronicle`/`mabi_novel`（故今日不是 17 个，属设计行为，不是缺失）；保留 5 个日目录 + 4 个周包，旧目录自动 7z 归档。今日备份集 15 件 / 235.5 MB **已全部取 SHA256**（`evidence/E08_db_backup_20261229.csv`）。
7. **运维脚本现状稳定但存在"双版本"隐患**：生产 51 支 BAT/CMD 与 G22-450 清单**哈希 0 变化**；新增的 2 支只是 `_trash_bat` 在 `wwwroot\web\updates` 的第二份副本（与 `_master\updates` 侧**同哈希**），**不是新入口**。但 `05_Tools\Scripts\_tools` 同时存在 **在用** 的 `backup_db.ps1`（15 日库 + 2 周库）与 **未挂任务** 的旧版 `g22_db_backup.ps1`（17 库、写法不同），误跑/误改风险成立。
8. **天翼云盘当前 0 进程、同步库只登记 `D:/G22_CENTER` 一个仓库**（`repoId=3350448`，库文件 16,384 B / `5C60CA09…`）。**客户端备份包所在的 `D:\天翼云盘\…` 不在该仓库 localPath 下**（仅按库内记录判定），因此"备份包已被云同步"这一说法**不成立也不被证伪**，登记为 **BLOCKED（开关位未解码）**。
9. **本轮零写入**：未改 Production/ACL/数据库/服务/启动脚本，未运行任何 BAT，未启停服务，未启动/登录/解绑云盘，未触碰 1111/123123，未改 Git 历史、未移动既有 tag。

---

## 1. 范围、方法与偏差登记

### 1.1 本轮覆盖

| 维度 | 覆盖 | 手段 |
|---|---|---|
| 结构 | Production 顶层 71 项、全树目录/文件计数、体量 | `Get-ChildItem -Force`、`[IO.Directory]::EnumerateDirectories` |
| ACL | 根 DACL 全量、全树 4,424 目录逐个 `Get-Acl`、显式 ACE 集合 | `Get-Acl`（只读） |
| 哈希 | 5 项保护对象、8 件大备份物料、今日 15 份 DB 备份、51 支 BAT/PS1 | `Get-FileHash -Algorithm SHA256` |
| 备份 | 全盘 >200 MB 压缩/备份件扫描、DB 备份集、还原点 zip 条目、客户端分卷 | 只读枚举 + `ZipFile.OpenRead`（Read 模式） |
| 自动化 | 计划任务 22 条（筛出 9 条 G22 相关）、备份脚本逻辑 | `Get-ScheduledTask` / `Get-ScheduledTaskInfo`、读脚本源码 |
| 云盘 | 进程、同步库记录、库文件哈希 | `Get-Process`、只读字节读 |

### 1.2 明确未做的事

未执行 `icacls`/`Set-Acl` 任何写操作；未运行 BAT/CMD/PS1；未启停任何游戏服务或 IIS；未连数据库（只读文件，不 sqlcmd）；未打开天翼云盘客户端；未解压任何备份包；未删除、未移动任何文件；未建测试/隔离环境。

### 1.3 偏差与口径登记

| 项 | 任务书/旧口径 | 本轮实际 | 说明 |
|---|---|---|---|
| 服务端路径 | `D:\G22_CENTER\01_Server\Production` | 同一地址，另 `D:\g22\_newshop\server` 为 Junction 指向它 | 两侧同一物理文件，**不能互为恢复源** |
| 生产全树目录数 | G22-451 记 4,307 | 本轮 **4,424** | 差 117 来自 12-28 之后新增/展开（含 `cache` 类），**顶层 71 项未变**；本节只作计数登记，不复核历史成因 |
| BAT 总数 | G22-447 记 49 | 本轮 **51** | 差 2 为 `wwwroot\web\updates\_trash_bat_*` 第二份副本（与 `_master` 侧同哈希），**非新入口** |
| DB 库数 | 脚本注释写 17 库 | 今日实际 15 份 | `backup_db.ps1` 设计为"日备 15 + 周日加 2"，今日周二，属预期 |
| 云盘同步开关 | — | 库记录可读、开关位未解码 | `syncStatus`/`switchStatus` 为二进制字段，未做深解 → **BLOCKED** |

---

## 2. P0：正式环境安全

### 2.1 结构与基线（PASS）

- 顶层 **71 项** = 37 目录 + 34 文件；根级 20 支 `.bat`、3 支 `.ps1`（`_bind_affinity.ps1`、`_start_all.ps1`、`_start_login.ps1`）。
- 全树：**4,424 目录 / 273,834 文件 / 27.47 GB**。
- 磁盘：D: 202.3 GB / 可用 **99.8 GB**；C: 97.1 GB / 可用 **5.5 GB**（C 盘紧张，见风险 R-07）。
- 证据：`evidence/E01_prod_top_level.txt`、`E06_bat_status.txt`。

### 2.2 ACL 现状（PASS：与基线一致，无越权变化）

根 DACL：

| 字段 | 实测 |
|---|---|
| Owner | `DESKTOP-IAI62H7\youyou` |
| DACL Protected | `False` |
| 总 ACE | **8**（Administrators×2、SYSTEM×2、Authenticated Users×2、Users×2，**全部 IsInherited=True**） |
| 显式 ACE | **0** |

全树目录扫描（4,424 个目录，4.6 s）：

| 指标 | 值 |
|---|---|
| 扫描目录 | 4,424 |
| 带显式 ACE 的目录 | **900** |
| DACL 被断链（Protected=True） | **0** |
| 读取受阻 | **2**（均 `…\server_gmsecret`：目录枚举 + ACL 均 Access denied） |

显式 ACE 构成：

| 签名 | 目录数 | 位置 |
|---|---|---|
| `Everyone = FullControl` | **868** | 866 在 `GameServer64_ch1\data`（深度 3–8），2 在 `_bak\script_junk_20261213` |
| `IIS APPPOOL\G22Ranking = ReadAndExecute, Synchronize` | 32 | `排行榜服务器代码\MabinogiRankingWeb\publish` 子树 |

**与 G22-451 基线逐项比对**（`E03d_acl_baseline_diff.txt`）：基线 900 行 / 本轮 900 行，**仅在基线 0、仅在本轮 0、签名语义不一致 0 → `RESULT=IDENTICAL_SET_AND_SIGNATURE`**。

结论（**严格限定时间窗**）：**仅覆盖 2026-12-28（G22-451 取证形成基线）→ 2026-12-29 04:2x（本次采集）这一段**，在该窗口内未出现新增/删除显式 ACE，权限状态与基线一致 → 该窗口内判 **PASS（无未经授权的权限变化）**。**不外推**：更早时段（尤其 2026-12-23 21:05 清空事件前后）与更晚时段均无 ACL 审计轨迹可依，一律 **NOT TESTED**，不得据此认定"历来未被改动"。

### 2.3 保护对象哈希（PASS，5 MATCH + 1 基线缺失）

| 对象 | 字节 | SHA256 前 16 | 判定 |
|---|---:|---|---|
| `03_Project_Memory\01_当前项目状态.md` | 751,193 | `8E1433EA23B65209` | MATCH（与 452R-2 登记一致） |
| `D:\g20s2\docs\G20魔改知识档案.md` | 2,414,466 | `0017942113058555` | MATCH |
| `05_Tools\Scripts\_tools\ledger_guard.ps1` | 8,786 | `38AA6F43C65744B2` | MATCH |
| `05_Tools\Scripts\_tools\ledger_snapshot.ps1` | 9,122 | `2C1990F8F3CE3753` | MATCH |
| `05_Tools\Scripts\_tools\ledger_write.ps1` | 2,741 | `F0683B94596997B2` | MATCH |
| `05_Tools\Scripts\_registry\events.jsonl` | — | — | **MISSING（基线即缺失，非本轮引入）** |

### 2.4 权限风险判定（如实分层）

- **"有没有被越权改动"** → **PASS**（与 451 基线 IDENTICAL）。
- **"当前权限是否安全"** → **FAIL（既有缺陷，非本轮引入）**：868 个目录、以及抽样到的文件，对 **Everyone** 给了 **FullControl**，等于任何本机进程/任何能落地目录的用户都能改写、删除、植入 `GameServer64_ch1\data` 下的 `script`/`world`/`db` 资源。这与"只允许服务身份写数据"的最小权限目标相反。
- **未收权原因**：G22-451/452 的阶段授权（P1/P2/P3…）**尚未获批**；本轮任务卡亦明令"不修改 ACL"。→ 登记风险 R-01，处置建议见 `RISK_MATRIX.md`，**执行需单独授权**。

### 2.5 `server_gmsecret`（BLOCKED）

目录存在（列于顶层 37 个目录之一，mtime 2026-12-25 23:59:37），但非提升会话下**既不能枚举内容、也不能读 ACL**（`Access to the path … is denied` / `Attempted to perform an unauthorized operation`）。因此"该目录权限是否正确、内容是否齐全"**本轮一律 BLOCKED，不猜**。

---

## 3. P1：备份与恢复能力

### 3.1 服务器全量备份：**不存在（BLOCKED）**

全盘（D:，含隐藏）>200 MB 的压缩/DB 件共 17 项 / 21.38 GB，逐项归因后，**没有任何一份是 Production 全树快照**：

| 物料 | 体量 | 时间 | 能覆盖什么 | 不能覆盖什么 |
|---|---:|---|---|---|
| `server新商城.part01-03.rar` | 8.30 GB（3 卷，`FC36D43A…`/`F3C4D347…`/`65D486BB…`） | 2026-10-26 | 项目起点母本（**非官方原版**，见 G22 归档说明） | 10-26 之后 2 个月的全部改动（含 12-24~12-28 的部署） |
| `G22_还原点_20261214_2318.zip`（位于 `01_Server\Server_Backups\_snapshots\`） | 11,094,125 B（`ABCBF85F…`），4,987 条目 / 51.51 MB 解压 | 2026-12-14 | `client/ItemDB.china.txt`、`server/RandomItemSet.xml`、`server/launcher/*`、`server/script_item/*.mint` 等配置与脚本 | 二进制、`data/` 资源、`wwwroot` 站点、DB |
| 今日 DB 备份集 | 235.5 MB（15 件） | 2026-12-29 04:00 | 15 个业务库 | 文件系统侧任何内容 |
| `_snapshots`/`_backups` 下零散 `*.bak` | 149 件 / 4,219.7 MB | 2026-12-21~12-29 | 单库或单文件回滚点 | 全树 |

结论：**服务器"盘毁可重建到当前状态"的能力 = 不具备**。真正可依赖的只有"母本 + DB + 配置/脚本还原点"这三段，中间两个月的二进制与资源变更**无全量兜底**。

### 3.2 客户端全量备份：**存在，校验通过，但版本陈旧（PARTIAL）**

| 分卷 | 字节 | SHA256 | 与自带清单 |
|---|---:|---|---|
| `G22客户端_20261203.part1.zip` | 3,388,998,189 | `925D058F…E3ED7` | **一致** |
| `G22客户端_20261203.part2.zip` | 427,015,858 | `03F0F0DE…B430` | **一致** |
| `G22客户端_20261203.part3.zip` | 3,673,438,676 | `C2CBF88F…C093` | **一致** |
| `G22客户端_20261203.part4.zip` | 3,383,443,136 | `963F6648…EA45` | **一致** |

- 合计 **10.13 GB**，位于 `D:\天翼云盘\G22_ARCHIVE\20261203\`，同目录带 `安装说明.txt` 与 `SHA256SUMS.txt`（523 B，含字节数）。
- 现役客户端：`02_Client\Client` 1,645 文件 / 9.70 GB，`version.dat=1.5.85`，`verify_cache.txt` 1,597 行，`launcher.log` 最后写于 2026-12-23 21:26。
- 备份包版本 **1.2.74**（`安装说明.txt` 明写"清单版本 1.2.74"），**与现役差 1.5.85**。
- 结论：离线可恢复到 12-03 基线并直接进游戏**未实测（NOT TESTED）**；要到 1.5.85 需走启动器在线更新（`rd.343499.xyz:18085` / IIS 站点），即**恢复链依赖网络与站点可用性**。

### 3.3 数据库备份：**PASS（在跑、可校验、有轮转）**

- 计划任务 `G22_数据库每日备份`：动作 `powershell -File …\_tools\backup_db.ps1`，每日 04:00；最近一次 **2026-12-29 04:00:00**，`LastTaskResult=0`，下次 12-30 04:00。
- 今日日志（`03_Project_Memory\_backups\db\backup.log`）：`开始备份 15 个库 weekly=False` → 15 条"成功" → `归档 20261226 -> 20261226.7z（15 个文件）` → `结束 失败 0 个 备份总占用 715.2MB D盘可用 99.8GB`。
- 每份备份均 `BACKUP DATABASE … WITH INIT, CHECKSUM` 并 `RESTORE VERIFYONLY … WITH CHECKSUM`；保留 `KeepDaily=5` 个日目录、`KeepWeekly=4` 个周包，旧目录先 `SetLength(0)` 截断再删壳（避免回收站占空间）。
- 今日集 15 件 / 235.5 MB 已全部取哈希写入 `evidence/E08_db_backup_20261229.csv`（如 `mabinogi_040002.bak` 166,300,160 B / `4307A8CF…`）。
- 另存在**在用脚本之外的旧版** `g22_db_backup.ps1`（17 库、无 `-Weekly` 分支、日志措辞不同，**未挂任何计划任务**）→ 风险 R-05。

**必须分开的两个判断（避免把"能校验"读成"能恢复"）：**

| 判断项 | 结论 | 依据 |
|---|---|---|
| 备份**文件完整性/可读性**（页校验、备份头可解析） | **PASS** | 每份 `.bak` 生成时 `WITH CHECKSUM`，随后 `RESTORE VERIFYONLY … WITH CHECKSUM` 通过；15 份今日集逐件取 SHA256 一致 |
| **实际数据库恢复能力**（真正 `RESTORE DATABASE` 到可用实例并起服验证） | **NOT TESTED** | 本轮只读，未连库、未执行任何 `RESTORE`；`VERIFYONLY` 只证明备份链可读、页校验通过，**不等于**能在真实实例上落盘并承载服务 |

也就是说：**"昨晚的库备是好的"成立，"我能在一小时内把库救回来"仍未被证明**。真实恢复演练需单独授权（见 `RECOVERY_PLAN.md` 审批点 P-5，且按 453R 要求**只做离线校验，不启动任何实例**）。

### 3.4 现有资料能否"恢复服务器 / 恢复客户端"

| 目标 | 判定 | 依据 |
|---|---|---|
| 服务器整机/整目录重建到当前状态 | **NO（BLOCKED）** | 无全树快照；母本落后 2 个月；还原点仅 51.5 MB 配置/脚本 |
| 服务器单库回滚 | **YES（PASS：备份文件完整性）／NOT TESTED（实际 RESTORE）** | 日备 15 库 + 周备 2 库 + `VERIFYONLY`；真实 `RESTORE` 未执行 |
| 服务器配置/脚本回滚 | **YES（部分）** | 12-14 还原点 + `08_Original_Backups` 55 个 `*_before`/`_quarantine` 目录 |
| 客户端离线重装（回到 12-03 基线） | **PARTIAL** | 4 卷哈希全对，但版本 1.2.74；解压验证 NOT TESTED（本轮不解压） |
| 客户端恢复到 1.5.85 现役 | **NO（依赖在线更新）** | 需 `dl.ashx` / IIS 站点可用，属另一条链路 |

### 3.5 自动备份方案评估

结论：**技术可行、成本可控，但必须由幽幽批准后实施**，且必须遵守三条硬约束——① 不放在天翼云盘同步目录内（避免 12-23 那类"同步反噬"重演）；② 不对 SSD 做高频随机写（用一次性顺序读 + 压缩写，日频或更低）；③ 备份与 Prove 分离（写完必须能 `SHA256` 对账 + 抽样解压）。完整设计见 `RECOVERY_PLAN.md`，本轮**未部署、未创建任何任务**。

---

## 4. P2：运维风险

### 4.1 BAT / 启动脚本现状（PASS：无新增入口）

- 生产根：**20 支 BAT + 3 支 PS1**，与 G22-450 清单**同路径同哈希，0 变化**（`E06_bat_status.txt` 逐支列出 SHA256）。
- 全树 BAT/CMD：**51**（20 根 + 31 子目录）。相对 G22-447 的 49，差 2 为 `wwwroot\web\updates\_trash_bat_20261130_102721\{启动_直连.bat, reset_client.bat}`——与 `_master\updates` 同名件**同哈希**（`1D51D966…` / `43293ACF…`），属同一份退役件的第二副本，**不是新入口**。
- 启动入口偏好未被改动：`00_一键启动全部.bat`（239 B / `1470631C…`）→ `_start_all.ps1`（6,202 B / `103C8220…`）仍在位。

### 4.2 危险入口（4 项，均"在位未执行"）

| 入口 | 危险形态 | 现状 | 建议（不执行） |
|---|---|---|---|
| `Production\清空日志.bat`（3,981 B / `F6240224…`） | `del /s /f /q *.log *.mdmp errorlog*.txt …` 递归删 | 在位 | 保留但加"仅日志扩展名 + 二次确认"或改 PowerShell 白名单版；**不建议直接删** |
| `Production\09_停止全部服务端.bat`（384 B / `D5E4C176…`） | `taskkill` 十进程 | 在位，正常停止入口 | 保留，建议加 `-Confirm` 语义 |
| `Production\工具\删除服务.bat`（128 B / `BDEBC041…`） | `sc stop` + `sc delete`（RCS 厂商遗留） | 在位 | **建议移入 `_deprecated` 并加 `.disabled` 后缀**（需授权） |
| `Production\网关\moint.bat`（470 B / `6861ACF6…`） | `monitor.exe` 无限循环守护 | 在位 | 与"不要看门狗"策略冲突，**建议标记禁用**（需授权） |

### 4.3 脚本双版本（R-05，确认存在）

| 脚本 | 字节 | 角色 | 是否挂任务 |
|---|---:|---|---|
| `_tools\backup_db.ps1` | 6,308 | **在用**：日备 15 库、周日加 2、保留 5+4 | **是**（`G22_数据库每日备份`） |
| `_tools\g22_db_backup.ps1` | 5,577 | 旧版：17 库、无周备分支 | 否（另一任务 `G22_DB_DailyBackup` 已 **Disabled**，其动作是 `run_backup.cmd` → 该旧脚本） |

风险：同名族脚本并存、日志格式不同（`开始备份 N 个库 weekly=` vs `===== 开始备份 =====`），一旦有人手跑旧版，会得到"17 库"的错误预期，或覆盖 `backup.log` 口径。

### 4.4 计划任务（E09，22 条中的 9 条 G22 相关）

在跑且 healthy：`G22_数据库每日备份`（04:00，Result 0）、`G22_SPACE_MAINT`（04:30）、`G22_每日维护`（05:00）、`G22_数据库索引维护`（周 03:30）、`G22_V2_*`（22:00 系列）。
异常/需留意：`G22_内存采样` **Disabled** 且 `LastTaskResult=4294770688`（0xFFFF...类失败码）；`G22CleanBinOnce` 为一次性（2026-11-27 已跑，`Result=1`）；`G22_DB_DailyBackup` **Disabled**。**无任何"服务器/客户端整目录备份"任务**。

### 4.5 误启动 / 误删 / 误改风险总表

见 `RISK_MATRIX.md`（15 条，含等级、证据指针、处置建议、是否需授权）。核心三条：R-01 Everyone:F 面（安全面最大）、R-02 无服务器全量备份（恢复面最大）、R-03 云同步目录内含 `G22_CENTER` 全树（误删可被同步放大）。

---

## 5. 云盘状态（E10）

- 进程：`Get-Process` 命中 0 个 ecloud 相关进程（当前仅 `sqlservr` 在跑）→ **同步客户端未运行**。
- 同步库 `C:\Users\youyou\AppData\Roaming\ecloud\syncdiskDatabase\syncdiskRepoDB.db`：16,384 B / `5C60CA09F3184D530133E17F3C152DB84E0B0EE53E0198522DD8DA4BE85C00DD`。
- 库内 `SyncdiskRepoInfoTable` 可读字符串命中：`repoId=3350448`、`repoName=G22_CENTER`、`localPath=D:/G22_CENTER`、`localPathMD5=1652224BA4AE981B0B87D7964A3C62B3`。
- **含义**：被绑定的同步范围是 `D:\G22_CENTER`（即生产、交付、备份全部在同一条同步根下）；`D:\天翼云盘\G22_ARCHIVE\20261203` **不在**该 localPath 内。
- **未解码项**：`status` / `syncStatus` / `switchStatus` 为二进制整型，本轮未做字段级解码 → **BLOCKED**，不对"同步当前是否开启"下断言。

---

## 6. 边界与零写入证明

| 约束 | 执行情况 | 证据 |
|---|---|---|
| 只读，不部署 | 遵守 | 本轮只创建 `07_Deploy\G22-453\` 内文件 |
| 不启停服务 | 遵守 | 未调用 `Start/Stop-Service`、未运行 BAT；进程快照仅 `sqlservr` |
| 不运行 BAT | 遵守 | 仅 `ReadAllBytes` 读文本 |
| 不改 Production/ACL/DB | 遵守 | Production 5 项保护哈希 MATCH；根 ACL 8/0/False 与基线一致 |
| 不启停/解绑/同步云盘 | 遵守 | 0 进程，未启动客户端 |
| 不碰 1111/123123 | 遵守 | 未连库、未登录 |
| 不改 Git 历史、不移 tag | 遵守 | 仅新增提交与**新** tag；旧 tag `g22-450-final`/`g22-452-final*` 指向不变 |
| 不建测试/隔离环境 | 遵守 | 无新建服务、无沙箱实例 |
| 不删不移现有文件 | 遵守 | 无 `Remove-Item`/`Move-Item` 于生产路径 |

---

## 7. 门禁结果

| 门禁 | 结果 | 日志 |
|---|---|---|
| `check.ps1` | **51 条断言全 PASS，exit 0** | `CHECK.log` 段 `CHECK RUN`，逐条 `PASS/FAIL` + `CHECK_SUMMARY` + `EXITCODE` |
| `selfcheck.ps1` | **20 条断言全 PASS，exit 0**（旧 tag 校验 12 条已合为 1 条聚合断言，避免 tag 增加导致断言数漂移） | `CHECK.log` 段 `SELFCHECK RUN`，交付完整性 / 三端一致性 / 零写入复核 |
| `seal.ps1` | 封版校验：22 项 SHA256 全 MATCH + tag 与三端 SHA + CHECK.log 自身快照 | `CHECK.log` 段 `SEAL` |
| 退出码 | 三段均 `=0` | 任一非 0 不写 PASS |

- 检查**执行时点**：`check` 在提交前的工作树上执行（该树与提交内容逐字节相同，由 selfcheck S20 复核）；`selfcheck` 在 `g22-453-final-r7` 打好之后执行，因此它能真实断言"新 tag 指向 HEAD + 三端一致"。
- 提交链（442 格式见 `CHECK.log` 的 `GIT RECEIPT` 段）：`cea09dd`（452R-3 基线）→ `a7da758` → `2d2234f` → `676d14f` → `4d1b6ca` → `8d8d023`（tag `-r4`）→ `e110d95`（tag `-r5`）→ `66cd74c`（tag `-r6`）→ **本轮 r7 收口提交**。
- `CHECK.log` 属**追加型运行日志**，不纳入静态 `SHA256SUMS`（否则"写入即失配"），其完整性由两条独立证据保证：① 该文件已随 `docs/G22-453/` 提交进 Git（可从提交对象取回）；② `seal.ps1` 在封版时刻打印其 `SHA256` 快照并写入同日志末尾。
- 未伪造：所有 FAIL 与修正过程（r1→r6 六次门禁自身缺陷修正，含 selfcheck 旧 tag 断言聚合化使断言数 28→20 的登记）均保留在 `CHECK.log`，未删除、未改写。

---

## 8. BLOCKED / NOT TESTED 清单

**BLOCKED**
1. `Production\server_gmsecret` 内容与 ACL（非提升 Access denied）。
2. 云盘 `status`/`syncStatus`/`switchStatus` 字段语义与"当前是否在同步"。
3. 12-23 21:05 那次 47 项清空的**发起者**（沿用 G22-447 结论：UNKNOWN；`$RECYCLE.BIN\S-1-5-18` 已空、`fsutil usn readjournal D:` 需管理员）。
4. 服务器"当前状态全量快照"——**物理不存在**，无法取证，只能登记缺失。

**NOT TESTED**
1. 客户端 4 卷包**解压安装后能否直接进游戏**（本轮不解压、不登号）。
2. 备份包在"断网 + 站点不可用"条件下的自举能力（依赖 `dl.ashx`/IIS）。
3. 868 个 `Everyone:F` 目录的真实成因（无 ACL 变更审计日志可回溯）。
4. 任一备份件"恢复演练"（本轮禁止部署与解压）。
5. **数据库实际 `RESTORE DATABASE` 落盘并承载服务**——`VERIFYONLY` 通过不等于恢复成功（见 §3.3 分层表）。
6. **ACL 状态在 2026-12-28 基线之前 / 2026-12-29 04:2x 之后**的时段（无审计轨迹，见 §2.2 时间窗限定）。
7. **隔离服务器 / 测试实例启动验证**——按 G22-453R 要求**明确禁止**，一律不得以"演练"名义开启。

---

## 9. 建议（全部待幽幽批准，本轮不执行）

1. **补服务器全量基线**（最高优先）：一次性把 `Production` 27.47 GB 压成 7z 存到**非同步、非系统盘**位置，并生成 `SHA256SUMS`。预计压缩后 8–12 GB，D 盘余量 99.8 GB 可承受。
2. **建常规全量备份任务**：周频（如周日 03:00，避开设 DB 备份的 04:00 与维护 05:00），保留 3–4 份，先 `SetLength(0)` 语义不适用（大文件用覆盖写），并做"写入后哈希对账"。
3. **客户端备份刷新**：现包停在 1.2.74，建议在版本稳定点重打一份 1.5.x 全量包，并保持"4 卷 + SHA256SUMS + 安装说明"结构。
4. **ACL 收权（需单独授权，分阶段）**：把 868 个 `Everyone:F` 收敛为"服务身份 + Administrators + SYSTEM"；`server_gmsecret` 需先提权才能纳入。
5. **脚本去重**：明确 `backup_db.ps1` 为唯一在用，把 `g22_db_backup.ps1` 移入 `_deprecated`（或加 `.disabled`），并在 `05_Tools\README` 标注。
6. **危险入口降级**：`工具\删除服务.bat`、`网关\moint.bat` 建议改名禁用；`清空日志.bat` 建议换白名单实现。
7. **云盘边界**：保持客户端不启动；若要继续用云盘，建议把 `D:\G22_CENTER` 的同步排除项扩到 `01_Server\Production`、`07_Deploy`、`02_Client`，只留文档类。
8. **C 盘空间**：可用仅 5.5 GB，建议清理/迁移（本轮不处置）。

---

## 10. 停止声明

本轮完成调查与交付即停止，**未进入 ACL 实施、云盘解绑、备份部署，也未安排 G22-454**。等待幽幽复核。
