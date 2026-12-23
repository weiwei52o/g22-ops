# G22-278｜D 盘根目录清理、Skill 路径统一与 Junction 退役（2026-12-23）

> 执行身份：G22 运维（Skill g22-permanent-memory V2.3.7）
> 前置任务：G22-277 已完成实际迁移（Git `1d673f6`），旧路径靠 14 条 junction 兼容。
> 本轮目标：让 `D:\G22_CENTER` 成为 G22 唯一规范入口，D 盘根不再散落 G22 工作目录，旧路径不再作为规范路径。
> 红线遵守：未删原版备份、未批量删 junction、未动 SQL 数据文件路径、未启正式服务、未建测试环境。

---

## 一、结论摘要

| 项 | 结果 |
| --- | --- |
| Junction | 14 条 → **13 条已逐条退役**，1 条按 IIS 依赖保留（`D:\g22\_newshop\server`） |
| D 盘根 G22 工作目录 | `G22_PROJECT_MEMORY`/`G22_REPO`/`MabinogiPotato`/`RE_Tools`/`G22_AUTONOMOUS`/`G22_DIAG`/`_backups` **全部不在根** |
| 目录归集量 | 2 个新归档组、429 文件、约 **22.31 GB**（`BuildArtifacts` 400 文件 22,884.7 MB + `launcher_backups_20261203` 29 文件 25.6 MB） |
| 脚本路径归一 | `_tools` 与 `自动化脚本` 下 **1,115 个**代码类文件改写为新路径（其中 .ps1 231 个） |
| 指纹库重整 | 1,747 条 key 迁移到新路径、11 条重算哈希、归档丢弃 0 条 |
| SQL | 19 个用户库全部 ONLINE，物理文件路径未变 |
| IIS | 站点 `web` 经保留 junction 出站，`http://127.0.0.1:18085/` 实测 **HTTP 200**（7,225 B） |
| Skill | V2.3.7 重封封条，`check` **PASS**、`selfcheck` **PASS** |
| D 盘可用空间 | 77.2 GB（Used 125.1 GB / 总约 202.3 GB） |
| 统一中心体量 | `D:\G22_CENTER` 354,248 文件 / 98.43 GB |

---

## 二、D 盘根终态

```
D:\
├─ G22_CENTER            98.43 GB / 354,248 文件   ← G22 唯一规范入口
├─ g22                    4,964.2 MB               ← 仅 SQL 不变量与保留 junction
│   ├─ _db                （19 库 mdf/ldf）
│   ├─ _attach            （附加库 10 文件）
│   ├─ _tmp_db            （g22_orig20251006 库 orig.mdf/orig_log.ldf/orig_item.mdf）
│   ├─ _newshop\server    （junction → 01_Server\Production，IIS 站点 web 物理根）
│   └─ AGENTS.md          （硬链接 ↔ 06_Documentation\AGENTS.md，同 inode）
├─ 天翼云盘               （云盘客户端同步目录，G22 只同步 G22_CENTER）
├─ Tools                  4,235.9 MB（通用共享工具，非 G22，不迁）
├─ g20s2                  32.5 MB（G20 项目，非 G22）
├─ luoqiG28               15,762.3 MB（G28 另一个洛奇项目）
├─ guides-main            1.7 MB
├─ .codebuddy             （工具配置）
└─ $RECYCLE.BIN / System Volume Information（系统）
```

对照任务卡「理想状态」：`D:\G22_CENTER` + `D:\g22`（仅 SQL 路径不变量）+ 天翼云盘 + 其他非 G22 项目 + 必要共享工具 —— **已达成**。

---

## 三、目录归集（原路径 → 新路径）

| 原路径 | 新路径 | 文件 | 大小 | 核验 |
| --- | --- | --- | --- | --- |
| `D:\_backups` | `07_Archives\launcher_backups_20261203` | 29 | 25.6 MB | 29→29，源已消失 |
| `D:\g22\_build` | `07_Archives\BuildArtifacts\_build` | 79 | 74.2 MB | 79→79 |
| `D:\g22\_dist` | `…\BuildArtifacts\_dist` | 7 | 10,369.2 MB | 7→7 |
| `D:\g22\_dump` | `…\BuildArtifacts\_dump` | 4 | 11,177.9 MB | 4→4 |
| `D:\g22\_extract_data` | `…\BuildArtifacts\_extract_data` | 2 | 414.1 MB | 2→2 |
| `D:\g22\_extract_pet` | `…\BuildArtifacts\_extract_pet` | 9 | 59.9 MB | 9→9 |
| `D:\g22\_extract_sqldb` | `…\BuildArtifacts\_extract_sqldb` | 14 | 356.9 MB | 14→14 |
| `D:\g22\_tmp_clientdb` | `…\BuildArtifacts\_tmp_clientdb` | 1 | 87.6 MB | 1→1 |
| `D:\g22\_tmp_db`（5 个 .sql） | `…\BuildArtifacts\_tmp_db` | 5 | 0.0 MB | 5→5；**3 个 mdf/ldf 因 SQL 在用留在原处** |
| `D:\g22\_tmp_gmprev` | `…\BuildArtifacts\_tmp_gmprev` | 56 | 5.2 MB | 56→56 |
| `D:\g22\_tmp_login` | `…\BuildArtifacts\_tmp_login` | 30 | 19.4 MB | 30→30 |
| `D:\g22\_tmp_origpet` | `…\BuildArtifacts\_tmp_origpet` | 6 | 17.9 MB | 6→6 |
| `D:\g22\_tmp_pet` | `…\BuildArtifacts\_tmp_pet` | 159 | 282.9 MB | 159→159 |
| `D:\g22\_tmp_wording` | `…\BuildArtifacts\_tmp_wording` | 13 | 0.1 MB | 13→13 |
| `D:\g22\_unpack` | `…\BuildArtifacts\_unpack` | 15 | 19.4 MB | 15→15 |
| 空壳 `_probe`/`_tmp`/`_tmp_470`/`_dbbackup`/`_extract_client` | — | 0 | 0 | 已确认 0 文件后删除 |
| `D:\G22_REPO`（空壳容器，仅剩 junction） | — | 0 | 0 | junction 退役后随空目录删除 |

核验台账：`D:\G22_CENTER\_migration\g278_dir_move.csv`、`g278_dir_move2.csv`（逐项文件数/大小/ok）。

---

## 四、Junction 清单与退役结果

| # | 原路径（旧入口） | 目标（规范路径） | 处理 | 目标存活 / 文件数 |
| --- | --- | --- | --- | --- |
| 1 | `D:\g22\_newshop\server` | `01_Server\Production` | **保留**（IIS 站点 `web` 物理根 `…\_newshop\server\wwwroot\web`，18085 实测 200） | — |
| 2 | `D:\g22\_logs` | `01_Server\Production\_logs` | 已退役 | ✓ 47→47 |
| 3 | `D:\g22\_backups` | `01_Server\Server_Backups\_backups` | 已退役 | ✓ 323→323 |
| 4 | `D:\g22\_tools` | `05_Tools\Scripts\_tools` | 已退役 | ✓ 14,501→14,501 |
| 5 | `D:\g22\_origshop` | `08_Original_Backups\_origshop` | 已退役 | ✓ 6,128→6,128 |
| 6 | `D:\g22\_quarantine` | `08_Original_Backups\_quarantine` | 已退役 | ✓ 523→523 |
| 7 | `D:\g22\_restore_wwwroot` | `08_Original_Backups\_restore_wwwroot` | 已退役 | ✓ 2,715→2,715 |
| 8 | `D:\g22\_secrets` | `08_Original_Backups\_secrets` | 已退役 | ✓ 1→1 |
| 9 | `D:\G22_PROJECT_MEMORY` | `03_Project_Memory` | 已退役 | ✓ 40,879→40,879 |
| 10 | `D:\G22_REPO\g22-ops` | `04_Repository\g22-ops` | 已退役 | ✓ 2,925→2,925 |
| 11 | `D:\MabinogiPotato` | `02_Client\Client` | 已退役 | ✓ 1,696→1,696 |
| 12 | `D:\G22_AUTONOMOUS` | `05_Tools\G22_AUTONOMOUS` | 已退役 | ✓ 6,431→6,431 |
| 13 | `D:\G22_DIAG` | `05_Tools\G22_DIAG` | 已退役 | ✓ 542→542 |
| 14 | `D:\RE_Tools` | `05_Tools\Utilities\RE_Tools` | 已退役 | ✓ 18,600→18,600 |

退役方式：逐条 `rmdir`（只删重解析点，绝不递归删目标），删前后统计目标文件数并比对一致；禁止批量。
核验台账：`D:\G22_CENTER\_migration\g278_junction_retire.csv`。

---

## 五、路径归一明细

### 5.1 脚本与配置（改写后均为新路径）

- **批量改写**：`05_Tools\Scripts\_tools` 与 `03_Project_Memory\自动化脚本` 下 `.ps1/.bat/.cmd/.json/.py/.vbs/.psm1` 共 **1,115 个**文件（命中 1,115 / 扫描 1,606），字节级等长替换（保留原编码，GBK 脚本中的中文未受影响）。
- 改前原件：`08_Original_Backups\pre_migration_configs\G22-278\_tools_batch\`（扁平命名）；逐文件 `old_sha256/new_sha256/backup` 见同目录 `patch_report_g278_tools.json`。
- **语法校验**：231 个被改 `.ps1` 全量 `Parser::ParseFile`，仅 `argmatrix.ps1` 报 7 处错误 —— 其改前备份同样 7 处（既有问题，非本轮引入）。
- 启动器下发配置：`01_Server\Production\wwwroot\web\Launcher\server.txt` 与 `_master\Launcher\server.txt` 的 `client_dir` 由 `D:\g22\_extract_client\Mabinogi` 改为 `D:\G22_CENTER\02_Client\Client`（原件已备份）。
- `05_Tools\G22_AUTONOMOUS\Config\autonomous.json`：`project_root`/`client_root`/`server_root`/`memory_root`/`autonomous_root` 及 2 处列表项全部改新路径，JSON 解析校验通过。
- 已确认 exe 无路径硬编码：`G22Launcher.exe` 内 `MabinogiPotato` 命中 0（UTF-16 / ASCII 双编码检索）。

### 5.2 计划任务（8 条，动作已指向新路径，本轮回读确认）

| 任务 | 动作 |
| --- | --- |
| G22_DB_DailyBackup | `cmd /c "D:\G22_CENTER\05_Tools\Scripts\_tools\run_backup.cmd"` |
| G22_V2_完整性检查 / 每周复盘 / 每日整理 | `03_Project_Memory\自动化脚本\run_selfcheck.cmd` / `run_weekly.cmd` / `run_daily.cmd` |
| G22_内存采样 / 数据库每日备份 / 数据库索引维护 / 每日维护 | `05_Tools\Scripts\_tools\mem_sample.ps1` / `backup_db.ps1` / `db_index_maintenance.ps1` / `daily_maintenance.ps1` |

调度链 `run_daily.cmd → run_action.cmd → mem.ps1` 的 `LOG` 已指向 `01_Server\Production\_logs\scheduler.log`；原始任务 XML 备份在 `_migration\tasks_before\`。

### 5.3 快捷方式

桌面 `洛奇.lnk` → `D:\G22_CENTER\02_Client\Client\G22Launcher.exe`（G22-277 已改，本轮复核仍在）。

### 5.4 指纹库与 Skill

- `03_Project_Memory\_registry\hashes.json`：1,747 条旧前缀 key 全部迁移为新路径 key，11 条因文件内容变化重算 SHA256，0 条因文件消失被丢弃；旧值追加进 `hashes_archive.jsonl`（reason 标注）。改前库备份 `hashes.json.bak_g278`。
- Skill `g22-permanent-memory` V2.3.7：SKILL.md 新增 §52「统一中心路径归一与 Junction 退役」并写入本轮实测结果；config.json 全字段指向新中心并含 `unified_center` 机器可读块；`mem.ps1` 注释示例更新；legacy 镜像 4 文件同步（SHA256 一致）。
- 封条 `_registry\skill_seal.json` 已按 V2.3.7 重封 5 项（SKILL.md `5fdcab73…`、config.json `2b7cd7c4…`、mem.ps1 `6c71758d…`、`06_Documentation\AGENTS.md` `4b724012…`、迁移包 `e4945bfb…`）。
- 历史基线：`Skill历史版本\v2.3.6_20261223_144020`、`v2.3.7_20261223_144113`。

---

## 六、验证结果

| 验证项 | 方法 | 结果 |
| --- | --- | --- |
| SQL 19 库 | `sqlcmd … sys.master_files` / `sys.databases` | 19 个用户库 **ONLINE**，`_db`/`_attach`/`_tmp_db` 物理路径**未变** |
| IIS 站点 | `Invoke-WebRequest http://127.0.0.1:18085/` | **HTTP 200**，7,225 B（经保留 junction 出站）；站点物理根仍无法非管理员读取 `applicationHost.config` |
| 服务端配置 | 静态检查 `_start_login.ps1`、`ServerInfo.ini`、各服 ini 引用 | 均指向 `01_Server\Production`（本轮批量改写后复检） |
| 客户端 | 目录/关键文件存在性 + 启动器 exe 无硬编码 | `02_Client\Client\G22Launcher.exe` 存在；桌面快捷方式指向正确 |
| 自动化脚本 | 231 ps1 语法解析 + 8 计划任务动作回读 | 仅 1 个既有语法问题（非本轮引入）；计划任务全部新路径 |
| Git 仓库 | `git status` / `log` / `remote` / `branch -vv` | 工作区干净，`main` 与 `origin/main` 一致，远程 `http://192.168.1.2:3000/wenwen/g22-ops.git` 正常 |
| Skill | `mem.ps1 -Action check` / `-Action selfcheck` | **check PASS / selfcheck PASS（双 PASS）** |
| 实机开服 | — | **NOT RUN**（按红线不启正式服务，静态检查不冒充实机验证） |

---

## 七、仍需人工处理的外部/不可控引用

1. **IIS 站点 `web` 物理根**：当前为 `D:\g22\_newshop\server\wwwroot\web`（依据 `_tools\fix_webroot_g22.ps1` 记录）。因 `C:\Windows\System32\inetsrv\config\applicationHost.config` 需管理员会话读取，本轮无法程序化确认与改指。**若改为 `D:\G22_CENTER\01_Server\Production\wwwroot\web`，则最后一条 junction 可退役，`D:\g22` 可只留数据目录。**
2. **`D:\g22\_tmp_db` 的 3 个 SQL 数据文件**：`g22_orig20251006` 库（orig.mdf / orig_log.ldf / orig_item.mdf）在用，属 INV-20261223-006，不可移动。
3. **历史文档类引用未改**：`06_Documentation\G20魔改知识档案.md`（623 处）、`_tools\**\archive_*.md`、`_tools\**\README*.md`、`04_Repository` 历史提交 —— 属历史记录，改会失真，保留原文并在本报告说明。
4. **`D:\g22\AGENTS.md` 硬链接**：与 `06_Documentation\AGENTS.md` 同 inode，保留（不占额外空间，且改任一路径同步生效）。
5. **`_tools` 中引用的 `D:\g22\server???.part01.rar` 等已迁移整包**：`getold.bat` 等一次性脚本的输入包现在 `07_Archives`（4 个 rar），若再用需手动改路径。

---

## 八、天翼云盘设置说明

- 同步目录：**只选 `D:\G22_CENTER`**，不再单独同步任何旧 G22 子目录。
- 与云盘下载目录无父子包含冲突（`天翼云盘` 与 `G22_CENTER` 为同级）。
- 不纳入同步：`07_Archives\BuildArtifacts`（22.3 GB 可重生成产物）、`_logs`、`_registry`、`Skill历史版本` 等缓存类；建议仅同步 `01_Server\Production`（代码/配置，不含大 pack 可选）、`02_Client\Patches`、`03_Project_Memory`、`04_Repository`、`05_Tools`、`06_Documentation`。
- 云端已有资料未做任何清理；容量与历史版本策略需在客户端 UI 确认后开启。

---

## 九、回滚说明

| 类型 | 回滚方式 |
| --- | --- |
| 目录迁移 | `_migration\g278_dir_move*.csv` 含 `src`/`dst`；同卷 `robocopy <dst> <src> /E /MOVE` 即可还原 |
| Junction | `_migration\g278_junction_retire.csv` 含原路径与目标；重建用 `mklink /J <原路径> <目标>` |
| 脚本路径 | `pre_migration_configs\G22-278\` 下按 `D:\` 相对路径存放原件（`_tools_batch\` 为扁平命名），配 `patch_report*.json` 的 `old_sha256` 校验 |
| 指纹库 | `_registry\hashes.json.bak_g278` 直接覆盖回去 |
| Skill | `Skill历史版本\v2.3.6_20261223_144020` 与 `v2.3.7_20261223_144113` |
| 原版备份 | `08_Original_Backups`（`_origshop`/`_quarantine`/`_restore_wwwroot`/`_secrets`）全程未移动、未覆盖、未删除 |

---

## 十、未完成 / 下一步

1. （需要管理员会话）确认或改指 IIS `web` 物理根 → 退役最后一条 junction。
2. 天翼云盘按第八节口径开启同步并确认云端容量。
3. G22-276 youyou 独立商店实机验收仍未开维护窗口（V1–V12 全 NOT RUN）。
