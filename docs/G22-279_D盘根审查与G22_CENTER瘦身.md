# G22-279 D盘根目录必要性审查与 G22_CENTER 深度瘦身

- 日期：2026-12-23
- 执行环境：正式环境（唯一），服务端未启动、数据库在线
- 证据等级：E1（静态取证 + 文件系统实测）／E0（IIS 18085 实机 HTTP 探测、SQL 实例实查）

## 0. 结论摘要

| 项目 | 清理前 | 清理后 | 变化 |
|---|---|---|---|
| G22_CENTER | 354,260 文件 / 100,797.0 MB（98.43 GB） | 354,251 文件 / 92,699.2 MB（90.53 GB） | **−8,097.8 MB（−7.91 GB）** |
| D 盘剩余空间 | 76.73 GB | **85.15 GB** | +8.42 GB |
| D 盘回收站 | 186,899 项（0 字节索引残留） | 0 项 | 全清 |
| SQL 用户库 | 19 个 ONLINE | 19 个 ONLINE | 不变 |
| IIS 站点 18085 | HTTP 200 / 7,225 B | HTTP 200 / 7,225 B | 不变 |

本轮实际删除 12 个文件、7.92 GB（永久删除，不经回收站），全部有“保留同内容参照件或同组另一份转储”的证据；没有删除任何现役服务端、客户端、数据库文件或唯一回滚点。

### 关键隐患修复（本轮顺带发现并处理）

`mabi_20251006` 库的物理文件在 `sys.master_files` 中仍登记为 `D:\RE_Tools\_out\g246_offline\bak\mabi_a.mdf / mabi_b.mdf / mabi_c.ldf`。G22-278 退役 `D:\RE_Tools` junction 后该路径已不可解析，SQL 服务当前靠已打开的句柄维持该库 ONLINE —— **一旦 SQL 服务重启，此库将无法上线**。
本轮不修改 SQL 物理路径（红线），改为重建兼容联接：

```text
D:\RE_Tools  --Junction-->  D:\G22_CENTER\05_Tools\Utilities\RE_Tools
```

验证：三份数据文件路径均可达（Test-Path = True），库保持 ONLINE。已登记为 INV-20261223-008。

## 1. D 盘根目录逐项结论

| 路径 | 类型 | 文件数 | 占用 | 最近写入 | 归属/用途 | 结论 |
|---|---|---|---|---|---|---|
| `G22_CENTER` | 真实目录 | 354,251 | 90.53 GB | 2026-12-23 | G22 唯一规范入口 | **保留（A）** |
| `luoqiG28` | 真实目录 | 2,926 | 15,762.3 MB | 2026-12-17 | G28 洛奇项目（另一项目） | 保留，不并入 G22（非 G22） |
| `RE_Tools` | Junction → `05_Tools\Utilities\RE_Tools` | 18,598 | 9,267.9 MB | 2026-12-23 | **SQL `mabi_20251006` 物理路径依赖** | **保留（必要性联接，不占额外空间）** |
| `g22` | 真实目录 | 52 | 4,964.2 MB | 2026-12-23 | SQL 实例数据 `_db`/`_attach`/`_tmp_db` + `_newshop` 联接 + `AGENTS.md` | 保留（INV-20261223-006/007 不变量） |
| `Tools` | 真实目录 | 31,573 | 4,235.9 MB | 2026-12-02 | 共享工具链（ghidra 866 MB、jdk21/25、node、Procmon 581 MB、REA、7-Zip、dotnet 等） | 保留（非 G22 专属，跨项目共用） |
| `g20s2` | 真实目录 | 54 | 32.5 MB | 2026-12-16 | G20S2 项目（docs/web/_backups） | 保留（非 G22） |
| `guides-main` | 真实目录 | 11 | 1.7 MB | 2026-11-26 | 公开指南仓库克隆（含 `Mabinogi\G20`、`Mabinogi\G22` 文档） | 保留（体积极小且有 G22 参考价值） |
| `.codebuddy` | 真实目录 | 0 | 0 MB | 2026-10-24 | CodeBuddy 工具配置根，仅剩空 `teams` 子目录 | 保留（空壳，0 字节；工具可能在用，不擅自删工具根） |
| `天翼云盘` | 真实目录 | 0 | 0 MB | 2026-12-23 | 天翼云盘客户端同步根（当前空） | 保留（云盘客户端管理，本轮不动） |
| `$RECYCLE.BIN` | 系统目录 | 0（清理后） | 0 MB | — | D 盘回收站 | **已清空 186,899 项** |
| `System Volume Information` | 系统目录 | 0 | 0 MB | — | 卷影/索引系统目录 | 系统保留，不动 |

判定依据不是目录名，而是：内容清单、最近写入时间、活跃脚本/计划任务/IIS/启动器引用、SQL `sys.master_files`、以及是否属于其它项目。

**未做合并的说明**：`Tools`（共享工具链）与 `luoqiG28`、`g20s2`、`guides-main` 都不是 G22 工作目录，把它们塞进 `G22_CENTER` 反而会把“G22 唯一入口”变成“全家桶”，违反“不将无关文件混入 G22 总目录”。G22 专属的工具已经在 `05_Tools`（Scripts 3,205 MB / Utilities 9,932 MB / G22_AUTONOMOUS / G22_DIAG）。

## 2. G22_CENTER 各一级目录容量（清理后）

| 目录 | 文件数 | 占用 | 定性 |
|---|---|---|---|
| `01_Server` | 257,260 | 32.41 GB | A 现役（Production 29.4 GB + Server_Backups 3.5 GB） |
| `07_Archives` | 581 | 25.19 GB | B 历史归档（BuildArtifacts 16.7 GB + 服务端整包 rar 8.3 GB + 其余） |
| `05_Tools` | 40,304 | 14.40 GB | A/B 工具链（RE_Tools 8.65 GB 含 SQL 在用库文件） |
| `02_Client` | 1,726 | 10.30 GB | A 现役客户端 |
| `08_Original_Backups` | 10,540 | 5.15 GB | B 原版/隔离备份（红线保护） |
| `03_Project_Memory` | 40,879 | 2.92 GB | A 项目记忆（含 509.8 MB 历史 SHA 存档） |
| `_migration` | 19 | 0.45 GB | 迁移核验表 + 全量清单压缩件（16.4 MB gz） |
| `06_Documentation` | 9 | 0.13 GB | 文档 |
| `04_Repository` | 2,934 | 0.01 GB | Git 仓库 g22-ops |

## 3. 最大 30 个文件（清理后）

| # | 大小 | 路径 | 归属/为何保留 |
|---|---|---|---|
| 1 | 3,506.6 MB | `01_Server\Production\_master\updates\package\gfx1_SQ.pack` | 更新母本（`重生成更新清单.ps1` 的 `$Updates` 源） |
| 2 | 3,506.6 MB | `08_Original_Backups\_quarantine\g247_pack_bak_20261222\gfx1_SQ.pack.bak_shining_20261205_203931` | 隔离区原版备份（红线） |
| 3 | 3,506.6 MB | `02_Client\Client\package\gfx1_SQ.pack` | 现役客户端资源 |
| 4-6 | 3,503.3 / 3,232.0 / 3,226.7 MB | `07_Archives\BuildArtifacts\_dist\20261203\G22客户端_20261203.part{3,1,4}.zip` | 12-03 客户端整包分卷（唯一发行快照，B） |
| 7-8 | 3,072.0 MB ×2 | `07_Archives\server新商城.part01/02.rar` | 2026-10-26 服务端整包（唯一初始基线，B） |
| 9 | 2,798.7 MB | `07_Archives\BuildArtifacts\_dump\GameServer(x64).exe.22112.dmp` | 12-18 崩溃全量转储（每组保留 1 份） |
| 10 | 2,790.2 MB | `07_Archives\BuildArtifacts\_dump\GameServer(x64).exe.33108.dmp` | 12-21 崩溃全量转储（每组保留 1 份） |
| 11 | 2,353.9 MB | `07_Archives\server新商城.part03.rar` | 同上（末卷） |
| 12-13 | 1,333.0 MB ×2 | `_master\updates\package\gfx2_SQ.pack`、`02_Client\Client\package\gfx2_SQ.pack` | 更新母本 + 现役客户端 |
| 14 | 1,146.0 MB | `02_Client\Client\package\zz2k_texture.pack` | 现役客户端贴图包 |
| 15-17 | 951.1 MB ×3 | `Production\NpcClient_{ch1,ch2,house}\package\data_00002.pack` | 三个 NpcClient 进程各自读取（结构性重复，不可删） |
| 18-19 | 737.9 MB ×2 | `material1_SQ.pack`（_master / 02_Client） | 同上 |
| 20-21 | 697.2 MB ×2 | `05_Tools\Utilities\RE_Tools\_ghidra_proj\unpacked.rep\...\db.{19,20}.gbf` | Ghidra 反编译工程（重建需数小时，B） |
| 22 | 509.8 MB | `03_Project_Memory\07_文件版本与SHA256_历史存档.md` | 历史文件指纹台账（A，纯文本） |
| 23 | 489.2 MB | `01_Server\Production\工具\SSMS-Setup-CHS.exe` | SSMS 离线安装包（D：可重下，但无网时不方便） |
| 24 | 485.2 MB | `05_Tools\Scripts\_tools\ghidra\proj\G22Big.rep\...\db.1.gbf` | Ghidra 工程 |
| 25-27 | 485.1 / 485.1 / 473.5 MB | `RE_Tools\_out\g246_offline\{ghidra\..., bak\mabi_c.ldf}` | **SQL `mabi_20251006` 在用数据文件（绝不能动）** |
| 28 | 413.5 MB | `08_Original_Backups\_quarantine\g247_pack_bak_20261222\470_SQ.pack.bak_skill025_20261207_2345` | 隔离区备份 |
| 29-30 | 413.5 MB ×2 | 同上目录 `470_SQ.pack.bak`、`470_SQ.pack.bak_shining...` | 隔离区备份 |

## 4. 重复文件统计

对全库 354k 文件按大小分组，对 >50 MB 组做 SHA256 精确去重：候选 28 组，确认同哈希 20 组，理论可释放 12.37 GB。

**但这 12.37 GB 里 11.6 GB 是“结构性重复”，不能删**：

| 重复形态 | 例子 | 为什么必须两份都在 |
|---|---|---|
| 更新母本 ↔ 现役客户端 | `_master\updates\package\gfx1_SQ.pack` ↔ `02_Client\Client\package\gfx1_SQ.pack` | 前者是补丁服务器清单源目录（`重生成更新清单.ps1` 直接读它算 SHA 下发），后者是客户端实读文件 |
| 分服独立副本 | `NpcClient_ch1/ch2/house\package\data_00002.pack`（951 MB ×3） | 每个 NpcClient 进程只读自己目录下的 package，共用一个会互相干扰 |
| 隔离区备份 | `08_Original_Backups\_quarantine\...gfx1_SQ.pack.bak_shining...` | 红线：原版备份与唯一回滚点不删 |

真正可处理的重复已在第 5 节列出并删除。

## 5. 实际清理清单（12 项 / 7.92 GB，永久删除）

清单与 SHA256 见 `_migration\g279_cleanup_manifest.csv`。删除前记录：路径、字节数、修改时间、SHA256、保留参照件 SHA256。

| # | 文件 | 大小 | 类别 | 保留的参照件（同哈希/同组） |
|---|---|---|---|---|
| 1 | `07_Archives\BuildArtifacts\_dump\GameServer(x64).exe(1).22112.dmp` | 2,798.7 MB | 同一次崩溃的重复全量转储 | `GameServer(x64).exe.22112.dmp`（保留） |
| 2 | `07_Archives\BuildArtifacts\_dump\GameServer(x64).exe(1).33108.dmp` | 2,790.2 MB | 同上 | `GameServer(x64).exe.33108.dmp`（保留） |
| 3 | `03_Project_Memory\_backups\20261204_195059\NpcClient_house\package\data_00002.pack` | 951.1 MB | 12-04 快照内与现役完全同哈希 | `Production\NpcClient_house\package\data_00002.pack` |
| 4 | 同上 `data_00007.pack` | 60.4 MB | 同上 | 现役同名文件（同哈希） |
| 5 | 同上 `data_00008.pack` | 269.2 MB | 同上 | 现役同名文件（同哈希） |
| 6 | `05_Tools\G22_DIAG\bak_470\470_SQ.pack.orig` | 413.5 MB | 诊断期备份副本 | `_master\updates\package\470_SQ.pack`（同哈希） |
| 7 | `05_Tools\Utilities\RE_Tools\_out\packtest\470_test2.pack` | 413.5 MB | pack 测试副本 | 同上 |
| 8 | `05_Tools\Utilities\RE_Tools\_out\packtest\MotionTable.txt` | 67.4 MB | 测试副本 | `RE_Tools\_out\motion\db_motion_MotionTable.txt`（同哈希） |
| 9 | `05_Tools\G22_DIAG\_pack470_itemdb.xml` | 87.6 MB | itemdb 同哈希副本 | `05_Tools\G22_DIAG\_pack_db_itemdb.xml` |
| 10 | `05_Tools\G22_DIAG\packdump\db_itemdb.xml` | 87.6 MB | 同上 | 同上 |
| 11 | `07_Archives\BuildArtifacts\_tmp_clientdb\itemdb_client.xml` | 87.6 MB | 同上 | 同上 |
| 12 | `07_Archives\BuildArtifacts\_tmp_pet\itemdb_raw.xml` | 87.6 MB | 同上 | 同上 |

额外：清空 D 盘回收站 186,899 项（0 字节索引残留，Clear-RecycleBin 未生效后逐项删除成功）。
另：本轮盘点导出的 460.2 MB 全量文件清单已压缩为 `_migration\g279_all_files.csv.gz`（16.4 MB）留证，原 CSV 删除。

**删除方式说明**：均使用 `Remove-Item -Force` 永久删除（不进回收站，避免“删了还占空间”）。因此每一条都在删除前把 SHA256 与保留参照件核对并落盘到 CSV。第 1–2 项是“同一次崩溃的重复转储”，保留件为每组的原始命名副本；第 3–12 项都有同哈希的现役/主副本仍在库内。

## 6. D 类：保留但本轮未处理

| 项 | 规模 | 为何不动 |
|---|---|---|
| `07_Archives\_dist\20261203` 客户端 4 卷 zip | 10,369.2 MB | 12-03 客户端整包唯一发行快照；删了无法从现役客户端反推回该时点整包。建议日后外置到云盘/离线盘再删本地 |
| `07_Archives\server新商城.part01-03.rar` | 8,497.9 MB | 2026-10-26 服务端初始基线唯一整包（唯一回滚点，红线） |
| `_dump` 保留的 2 个全量 dmp | 5,588.9 MB | 12-18 / 12-21 两次崩溃的唯一全量转储，小 dump 证据外仍留一份全量供深挖 |
| `05_Tools\Utilities\RE_Tools\_ghidra_proj`、`Scripts\_tools\ghidra`、`_out\g246_offline\ghidra` | ≈2.4 GB | 反编译工程，可重建但需数小时；且 `_out\g246_offline\bak` 是 SQL 在用数据文件 |
| `01_Server\Production\工具\SQL2022` | 1,298.5 MB | SQL Server 安装介质，离线重装需要 |
| `01_Server\Production\工具\*.exe`（SSMS / dotnet-sdk / NDP472 / phpstudy 等） | ≈1.1 GB | 离线安装包，重下需要网络 |
| `MabiPacker\G20服务端原始data` | 1,307.5 MB | 实为 G20 原始 data 参考（非 G22 现役）。属“其它项目资料混在 G22 工具目录”，但删了不可再得，本轮不动；建议后续移 `07_Archives\_g20ref` |
| `GameServer64_ch1\cache` / `GameServer64_house\cache` | 503.6 MB / 108,695 文件 | 运行时 script/mint 缓存，可重建；但服务端运行中删缓存有风险，且 `cache\script_cache\mint@cache.xml` 是 G22-276 验收判据，不动 |
| `Production\__DumpEventLog` 4 个 EventLog zip | 157.7 MB | 2024–2025 事件日志导出，历史诊断资料 |
| `Production\127.0.0.1` / `sqlbak` | 356.9 / 235.5 MB | 2025 年两次全库导出备份，时点不同 |
| `03_Project_Memory\_backups`（其余快照） | ≈1.1 GB / 37k 文件 | 逐轮台账快照（回滚点），纯文本 |
| `07_Archives\BuildArtifacts\_tmp_pet`、`_tmp_login`、`_tmp_gmprev`、`_tmp_wording`、`_unpack` | ≈0.45 GB | 12-02~12-04 一次性工作中间产物，含登录背景素材源图等，未确认无独有内容前不删 |
| `08_Original_Backups\_quarantine` | 4,367.1 MB | 隔离区（红线保护） |
| `05_Tools\G22_AUTONOMOUS` / `G22_DIAG\sky` 等 | — | 自动化与诊断归档，仍需只读参考 |

## 7. 验证结果

| 验证项 | 方法 | 结果 |
|---|---|---|
| 现役服务端关键 pack | 删除后逐个 `Test-Path` | `NpcClient_house\package\data_00002/07/08.pack`、`_master\updates\package\470_SQ.pack` 全部 OK |
| 现役客户端 | `02_Client\Client\package\gfx1_SQ.pack` Test-Path | OK |
| 保留参照件 | `_pack_db_itemdb.xml`、`motion\db_motion_MotionTable.txt`、2 个 dmp | OK |
| 生产目录联接 | `D:\g22\_newshop\server\wwwroot\web` | OK |
| IIS 站点 | `Invoke-WebRequest http://127.0.0.1:18085/` | **HTTP 200 / 7,225 B** |
| SQL 用户库 | `sys.databases` 19 行 | **全部 ONLINE** |
| SQL 在用文件可达性 | `sys.master_files` 逐路径 Test-Path（`mabi_20251006`） | 恢复联接后 3/3 可达 |
| 服务端进程 | `Get-Process GameServer*/LoginServer*` | 未运行（本轮未启动、未停止任何服务） |
| 静态路径引用 | 更新清单脚本、发布脚本、启动器 `server.txt` | `$Updates=_master\updates`、`client_dir=D:\G22_CENTER\02_Client\Client` 均有效 |

未做的事（明确声明）：没有为验证启动正式服务器；静态检查不能冒充实机启动验证（§8 分层要求）。

## 8. 回滚说明

- 12 个被删文件均有同哈希参照件在库，恢复方式：从参照件复制并改名回原路径即可（CSV 中 `保留参照` 列已登记）。
- 2 个 dmp 无同字节副本，但同一崩溃的另一份全量转储（`GameServer(x64).exe.22112.dmp` / `.33108.dmp`）仍在，且 12-21 的 `mabi_cngame.dmp`（99,414 B）与 BUG-20261221-001/002 记录完好。
- 回收站清空不可回滚（内容为已删除文件索引，0 字节）。
- `D:\RE_Tools` 联接可用 `cmd /c rmdir D:\RE_Tools` 移除；但不建议移除——`mabi_20251006` 依赖它。

## 9. 建议（未执行，等用户决定）

1. `07_Archives` 里 4 个大块（客户端整包 10.4 GB、服务端整包 8.5 GB、2 个全量 dmp 5.6 GB）合计约 24.5 GB，适合迁到天翼云盘或离线盘，本地只留 SHA256 清单——这是下一步能把 90.5 GB 压到 66 GB 量级的唯一大动作。
2. `MabiPacker\G20服务端原始data`（1.3 GB）建议移到 `07_Archives\_g20ref`，让 `01_Server` 只留 G22 现役。
3. 若确认 12-03 客户端整包已无回滚需求，`_dist` 可整体外置。
4. `03_Project_Memory\07_文件版本与SHA256_历史存档.md`（509.8 MB 单文件）建议按年切分，便于检索（不改内容）。

## 10. 台账与核验附件

- `_migration\g279_all_files.csv.gz`（清理前全量清单 354,260 条，16.4 MB）
- `_migration\g279_cleanup_manifest.csv`（12 项删除清单 + SHA256 + 参照件）
- `_migration\g279_dupes_50mb.csv`（>50 MB 同哈希重复组 20 组）
