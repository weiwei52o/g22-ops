# G22-280 体积膨胀溯源、开发产物价值审计与安全瘦身 —— 完整报告

> 执行日期：2026-12-23　执行方式：本地 PowerShell（无测试服、未启停正式服务、未改 SQL 物理路径）
> 结论先行：**90.53 GiB 中真正"现役游戏资产"约 42 GB，"必要备份/回滚"约 34 GB，"开发工具链"约 13 GB，"项目记忆"约 2.7 GB；其中约 11.6 GB 是结构性重复（不可删）。本轮实际删除 14 项、释放磁盘 2.01 GB（D 盘 85.09 → 87.10 GB），G22_CENTER 由 90.53 GiB 降至 88.65 GiB。**

---

## 一、第一阶段：90.53GB 的真实账单

### 1.1 口径（本轮修正了 G22-279 的一个计数陷阱）

- 扫描器：`_migration\g280_scan.ps1`（.NET `EnumerationOptions`，`AttributesToSkip = ReparsePoint`，同时导出 reparse 清单）
- 首轮结果：354,256 文件 / 96,767,103,663 B = 90.121 GiB —— **比 G22-279 台账的 92,699.2 MB（90.53 GiB）少 415 MB**
- 差异已定位：`02_Client\Client\package\470_SQ.pack`（413.5 MB）的 NTFS 属性带 `ReparsePoint` 位（`dir` 与 `Get-FileHash` 证明它是完整可读的真实文件，SHA256 `AB1D0213…98ED` 与 `_master\updates\package\470_SQ.pack` 完全一致），`EnumerationOptions.AttributesToSkip=ReparsePoint` 把它整条跳过了
- **修正后的真值：清理前 354,257 文件 / 90.527 GiB**（与 G22-279 的 90.53 GiB 完全吻合），清理后 **321,565 文件 / 88.654 GiB**
- 一级目录求和闭合（差额仅为根目录 4 个散文件）；无 NTFS 硬链接、无稀疏文件；`AGENTS.md` 一处硬链接（与 `D:\g22\AGENTS.md` 同 inode，不重复计空间）
- **这项修正同时否定了"G22-279 重复统计了 8 条 junction"的猜测** —— junction 遍历本来就不重复计空间，真实差异是这一个带 reparse 位的 413.5 MB 文件

### 1.2 一级目录账单（清理前 → 清理后，GiB）

| 目录 | 清理前 | 占比 | 清理后 | 变化 | 性质 |
|---|---|---|---|---|---|
| 01_Server | 32.41 | 35.79% | 32.13 | −0.28 | 现役服务端 + 备份 + 服务端工具 |
| 07_Archives | 25.19 | 27.83% | 24.90 | −0.30 | 整包 rar + 构建产物归档 |
| 05_Tools | 14.40 | 15.91% | 13.31 | −1.09 | 逆向/自动化工具链与输出 |
| 02_Client | 10.30 | 11.38% | 10.30 | 0 | 客户端母本（现役，含 470_SQ.pack 413.5 MB） |
| 08_Original_Backups | 5.15 | 5.69% | 5.15 | 0 | 原版/隔离区 |
| 03_Project_Memory | 2.92 | 3.23% | 2.63 | −0.30 | 项目记忆与快照 |
| 06_Documentation | 0.13 | 0.14% | 0.13 | 0 | 文档 |
| _migration | 0.02 | 0.02% | 0.16 | +0.14 | 本轮扫描清单留证（gzip 后新增约 110 MB） |
| 04_Repository | 0.01 | 0.01% | 0.01 | 0 | Git 仓库 |
| **合计** | **90.53** | 100% | **88.65** | **−1.87** | |

### 1.3 二/三级关键构成

- `01_Server\Production` 28.69 GB：`_master` 9.64（更新母本）、GameServer64_ch1 2.84、`_house` 2.69、`工具` 2.44、MabiPacker 1.71（含 G20 原始 data 1.31）、NpcClient_ch1/ch2/house 各 1.64–1.69、LoginServer64 1.08、`_bak` 0.54、127.0.0.1 0.35、sqlbak 0.23、`publish` 0.22（33,436 文件）、`__DumpEventLog` 0.15
- `01_Server\Server_Backups\_backups` 3.39 GB / 323 文件（12-03、12-14 打包与回滚点，含 470 历史 pack 4 份）
- `07_Archives` = `BuildArtifacts` 16.72 GB + 根目录 3 个 `server新商城*.rar` 8.37 GB
- `05_Tools`：`Utilities\RE_Tools` 9.05 / 18,598 文件、`Scripts\_tools` 3.13 / 14,501、`G22_AUTONOMOUS` 1.45、`G22_DIAG` 0.71
- `08_Original_Backups\_quarantine\g247_pack_bak_20261222` 4.25 GB / 35 文件

### 1.4 时间与类型分布（清理后）

- 年份：2026 年 112,837 文件 / 68.26 GB（77%）；2025 年 5.68 GB；2022 年 4.44 GB；2023 年 3.74 GB
- 扩展名：`.pack` 18.54 GB（39 个）> `.zip` 11.74（193）> `.rar` 8.44（9）> `.dmp` 5.46（3）> `.gbf` 4.19（Ghidra 工程库）> `.xml` 3.86（68,311）> `.area` 3.71（7,732）
- ≥200 MB 文件 62 个合计 57.24 GB —— 即 **63% 的空间压在这 62 个文件上**，全部是 pack / 整包 zip/rar / dmp / ghidra 库 / SQL 库文件

---

## 二、第二阶段：迁移新增 22.31GB 到底是什么

对应 G22-278 的 `CHG-20261223-018`（"D 盘根目录 g22 构建/临时目录与 `D:\_backups` 归集至 07_Archives，429 文件 22,884.7 MB"）。逐目录溯源结果（详见 `G22-280-ORIGIN-TRACE.csv`）：

| 原始路径（G22-278 之前） | 归集后 | 内容 | 容量 |
|---|---|---|---|
| `D:\g22\_dist\20261203\` | `07_Archives\BuildArtifacts\_dist` | 2026-12-03 客户端整包 4 卷 zip | 10,369.2 MB |
| `D:\g22\_dump\` | `_dump` | GameServer(x64) 全量崩溃转储 4 个 | 11,177.8 MB |
| `D:\g22\_extract_data` / `_extract_sqldb` / `_extract_pet` | 同名 | pack 与 SQL 库导出件 | 831 MB |
| `D:\g22\_tmp_pet` / `_tmp_login` / `_tmp_gmprev` / `_tmp_wording` / `_unpack` / `_build` | 同名 | 宠物卡、登录、GM 预览、文案替换等实验输出 | 313 MB |

- 原始位置现已全部不存在（`D:\g22` 下只剩 SQL 数据目录、`_newshop\server` junction、AGENTS.md 与启动脚本）
- 其中 **5,588.9 MB 是 2 对内容完全相同的 dmp**（`GameServer(x64).exe.1788.dmp` / `.22120.dmp` 的 `(1)` 副本）+ 3 个同哈希 pack，已由 **G22-279 删除（7.92 GB）**，因此本轮接手时 BuildArtifacts 已是 16.72 GB / 396 文件
- 本轮再删其中的 2025-06 SQL 库导出副本 277.8 MB（与 `_origshop\small\sqlbak`、`Production\127.0.0.1` 同哈希）
- **判定**：`_dump` 剩余 2 个唯一 dmp（5.46 GB）与 `_dist`（10.13 GB）是**唯一发行/故障快照**，属 B 类，保留；`_build`/`_tmp_*`/`_unpack`/`_extract_data` 无独有价值但体量仅约 0.7 GB，登记 D 类暂留

---

## 三、第三阶段：开发产物逐项裁决

### 3.1 客户端与资源

| 对象 | 容量 | 判定 |
|---|---|---|
| `02_Client\Client`（母本 1,725 文件） | 9.89 GB | A 现役 |
| `_master\updates\package`（gfx1/gfx2/material1/470 等） | 5.9 GB | C 结构性（更新母本 vs 客户端实读，同哈希但两侧各自被读取） |
| `_quarantine\g247_pack_bak_20261222`（3 个 470 备份 + gfx1.bak） | 4.25 GB | C 红线（隔离区，改包回滚唯一源） |
| `packtest`（470_test/470_test3） | 827 MB | D 12-10 测试产物，哈希与现役 470 均不同 |
| `_out\motion`（pack 导出 motionlist XML） | 741 MB | D 研究产物，可重导出 |

### 3.2 服务端

- 每个分服目录（ch1/ch2/house）各有完整 `data.zip` + `package\data_00002..00008`（951 MB / 各约 31 MB / PleioneD.dll），**三份同哈希属结构性重复**（各服独立进程分别读取，删一份就少开一个服）
- `_backups\20261204_195059\NpcClient_house` 内的 itemdb.xml（42 MB）、PleioneD.dll（31 MB）、data_00003/00005/00006（98.7 MB）与现役逐字节相同 → **本轮删除**
- `_bak\revert_20261214b\data.zip.orig` 264 MB 与 house 现役 `data.zip` 同哈希 → **本轮删除**；`data.zip.orig2` 哈希不同 → 保留
- `publish\MabinogiCashShop.exe.bak_20261030_mod` 28.8 MB 与现役 exe 同哈希 → **本轮删除**；`.g22auth_broken` 哈希不同 → 保留

### 3.3 工具与分析产物（05_Tools 14.40 GB 拆解）

| 组成 | 容量 | 结论 |
|---|---|---|
| `RE_Tools\_out\g246_offline` | 3.25 GB | 含 SQL 在用 `mabi_a/b.mdf`、`mabi_c.ldf` 1.15 GB（红线）+ ghidra `g246.rep` 2.4 GB（重建需数小时，D 类） |
| `RE_Tools\_ghidra_proj` | 1.36 GB | Ghidra 反编译工程，D 类 |
| `RE_Tools\ghidra` 程序本体 + `jdk25` | 1.13 GB | A 工具本体 |
| `RE_Tools\dotnet-sdk` | 714 MB | **与 `Scripts\_tools\dotnet-sdk` 完全重复 → 本轮删并重建 junction** |
| `Scripts\_tools`（其余） | ~2.4 GB | 脚本工作副本 + `ghidra\proj\G22Big.rep` 518 MB + 470 改前备份 413 MB |
| `G22_AUTONOMOUS\tools` | 1.45 GB | blender 解压 892 MB（在用）+ zip 379.9 MB（**本轮删**） |

### 3.4 项目记忆

- `_backups\20261126_152300\cache`（27,575 文件 / 131.7 MB）是旧 `script_cache` 快照，现役 cache 已重建 → **本轮删**
- 另有 8 个 0 文件空快照目录 → **本轮删**
- `07_文件版本与SHA256_历史存档.md`（510.7 MB 单文件）与 `_archive_g20s2\docs`（616 MB）体积大但为历史证据，D 类保留，建议后续压缩/切分

---

## 四、第四阶段：Gitea 接管范围

详见 `G22-280-GITEA-COVERAGE.md`。核心结论：

1. 仓库 1,368 tracked / 7.9 MB，HEAD = origin/main = `a76ad34`，工作区干净，未启用 LFS
2. `tools/`（1,123 文件 / 1.80 MB）与工作副本 `05_Tools\Scripts\_tools`（14,501 / 3,205 MB）同名 1,118 个，抽样 400 个**同哈希仅 58、不同 342** → 仓库是旧快照，**工作副本不可删**
3. `docs/` 仅 43 文件 / 0.7 MB，**不含项目记忆原件** → `03_Project_Memory` 不能因"已入库"而瘦身
4. 大二进制（pack/zip/rar/dmp/mdf/ldf）被 `.gitignore` 全量排除 → **不存在"已由 Git 接管可撤"的重复备份**，本轮未删除任何代码/文档

---

## 五、第五阶段：重复文件分析

`g280_dup.ps1` 对 ≥20 MB 候选 369 个、同尺寸组 86、涉及 251 文件计算 SHA256，得 **79 组同哈希、理论可释放 13.058 GB**（清单 `G22-280-DUPLICATES.csv`）。四分类：

- **A 类（临时垃圾，已删）**：blender zip、`_g20ref` 的 .bak、`orig_list_plain.txt`、`_extract_sqldb` 库导出副本、空快照目录
- **B 类（有完整替代件，已删）**：`_backups\20261204_195059\NpcClient_house` 5 件、`_bak\revert_20261214b\data.zip.orig`、`publish\*.bak_20261030_mod`、`RE_Tools\dotnet-sdk`
- **C 类（结构性重复，必须保留，约 11.6 GB）**：`_master\updates` ↔ `02_Client\Client` 的 gfx1/gfx2/material1/470（5.9 GB）；NpcClient ch1/ch2/house 三份 data_0000x + PleioneD.dll（约 2.6 GB）；`_quarantine` 隔离区（3.5 GB gfx1.bak 等）；多进程共读的 db XML（itemdb.xml 42 MB ×5）与 StandardD64/GameSystemD64（约 1 GB）
- **D 类（用途不明/重建成本高，登记不删）**：ghidra 三处工程 4.3 GB、`_out\motion` 741 MB、`packtest` 827 MB、`_extract_data\data.pack` 406 MB、`_dump` 5.46 GB、`server新商城*.rar` 8.37 GB

**为什么不能靠 SHA256 直接删**：上述 C 类每一份都被不同进程/不同用途独立读取（更新母本 vs 客户端实读、三个分服各自加载、隔离区回滚），删除会导致服务端起不来或失去回滚点。

---

## 六、第六阶段：实际清理结果

执行脚本 `_migration\g280_cleanup.ps1`：逐项校验"保留参照件存在且同哈希"后才 `Remove-Item -Force`，全部记录在 `G22-280-CLEANUP.csv`。

| # | 对象 | 释放 | 保留参照 |
|---|---|---|---|
| C01 | `G22_AUTONOMOUS\tools\blender-4.5.18-windows-x64.zip` | 379.9 MB | 已解压目录在用 |
| C02 | `_extract_sqldb\...\mabinogi`（2025-06 库导出） | 277.8 MB | `_origshop\small\sqlbak` 同哈希 |
| C03 | `publish\MabinogiCashShop.exe.bak_20261030_mod` | 28.8 MB | 现役 exe 同哈希 |
| C04 | `G22_DIAG\orig_list_plain.txt` | 30.5 MB | `_out\g257_rar_list.txt` 同哈希 |
| C05 | `_g20ref\mabinogi_s2_20261125.bak` | 22.8 MB | `_tools\_g20db\mabinogi_s2.bak` 同哈希 |
| C06–C10 | `_backups\20261204_195059\NpcClient_house` 的 itemdb.xml / PleioneD.dll / data_00003 / 00005 / 00006 | 171.7 MB | 全部与现役同哈希 |
| C11 | `_bak\revert_20261214b\data.zip.orig` | 264 MB | house 现役 data.zip 同哈希 |
| C12 | `_backups\20261126_152300\cache`（旧 script_cache 快照） | 128.6 MB | 现役 cache 已重建 |
| C13 | `RE_Tools\dotnet-sdk`（5,140 文件） | 714.1 MB | `Scripts\_tools\dotnet-sdk` 同哈希；删后重建 junction，`dotnet.exe` 可用 |
| C14 | 8 个 0 文件空快照目录 | 0 | — |
| | **合计** | **≈ 2.04 GB** | |

**前后对比**

| 指标 | 清理前 | 清理后 |
|---|---|---|
| G22_CENTER 占用 | 90.53 GiB | **88.65 GiB**（−1.87 GiB） |
| 文件数 | 354,257 | **321,565**（−32,692） |
| D 盘可用 | 85.09 GB | **87.10 GB**（+2.01 GB） |
| junction 数 | 8 | 9（新增 dotnet-sdk 去重链接） |

**清理后验证**：SQL 19 个用户库全部 ONLINE、物理路径未变；IIS `http://127.0.0.1:18085/` HTTP 200（7,225 B）；10 条关键路径 Test-Path 全 OK；服务端进程 0（未启停服务）。

---

## 七、最终结论：88.2GB 的价值观分解

| 类别 | 容量 | 说明 |
|---|---|---|
| **真正有价值的现役游戏资产** | **≈ 42 GB** | 客户端母本 9.89 + 服务端现役运行体（data/package/exe/wwwroot/_master 等）约 27 + 服务端工具安装包与 G20 参考 3.7 |
| **必要的备份与唯一回滚点** | **≈ 34 GB** | 07_Archives 24.90（12-03 客户端整包、server新商城 rar、2 个崩溃 dmp）+ 08_Original_Backups 5.15 + Server_Backups 3.72 + 记忆内快照 |
| **开发工具链** | **≈ 13 GB** | RE_Tools 7.9（含 SQL 在用库 1.15 与 ghidra 工程 4.3）+ Scripts 2.0 + AUTONOMOUS 0.86 + DIAG 0.68 |
| **项目记忆与文档** | **≈ 2.7 GB** | 03_Project_Memory 2.62 + 06_Documentation 0.13 |
| **开发过程遗留物（可压缩/外置，非垃圾）** | **≈ 3–5 GB** | ghidra 工程、`_out` 导出、packtest、motion、`_tmp_*` |
| （其中）**结构性重复** | **≈ 11.6 GB** | 已含在上述目录内，不可删，仅作口径说明 |

一句话：**90 GB 不是"膨胀"，而是"游戏本体 42 + 备份 34 + 工具 13 + 记忆 2.7"的正常分布**；真正属于"可以不要"的纯垃圾只有约 1 GB（本轮已删），其余空间要降下来只能靠**外置归档**（`_dist` 10.13 + rar 8.37 + dmp 5.46 ≈ 24 GB 可移出本地盘），而不是继续在盘内找删除理由。

---

## 八、第七阶段：长期空间增长控制（已落地）

| 组件 | 路径 |
|---|---|
| 维护脚本 | `05_Tools\Scripts\_tools\space_maint.ps1` |
| 规则说明 | `06_Documentation\G22-280\空间维护规则.md` |
| 计划任务 | `G22_SPACE_MAINT`（每日 04:30，`-Apply`） |
| 报告输出 | `03_Project_Memory\_logs\space_maint\`（每日 txt、每周 csv、每月汇总） |

脚本行为（默认只读，`-Apply` 才删，且只删白名单）：
1. **每日**：清理 `_logs\maint_tmp` 内 >7 天临时文件、`G22_CENTER` 内 0 文件空目录（不跨 junction）、`*.tmp`/`*.~tmp`；生成磁盘剩余与一级目录容量快照
2. **每周**（周日）：扫 ≥200 MB 文件与 ≥20 MB 同尺寸候选，出 CSV 待人工确认（**脚本不自动删大文件**）
3. **每月**（1 日）：对比一级目录容量变化，>5 GB 增长则标注
4. **DMP 生命周期**：`_dump` 内 dmp 超过 3 个时只报告不删除（人工裁定）
5. 任一删除失败 → 立即停止后续删除并以非 0 退出码结束，不触碰正式服务
6. 磁盘剩余 <20 GB 时写入 `ALERT` 行（可后续接通知）

---

## 九、交付物清单

| 文件 | 位置 |
|---|---|
| G22-280-SPACE-MAP.csv | `06_Documentation\G22-280\`（52 行，L1+L2） |
| G22-280-LARGE-FILES.csv | 同上（62 个 ≥200 MB，含"现状是否仍存在"） |
| G22-280-ORIGIN-TRACE.csv | 同上（22 条归集溯源） |
| G22-280-DUPLICATES.csv | 同上（79 组同哈希） |
| G22-280-CLEANUP.csv | 同上（14 项删除记录 + SHA256 + 参照件） |
| G22-280-GITEA-COVERAGE.md | 同上 |
| G22-280-REPORT.md | 同上（本文件） |
| 原始扫描 | `_migration\g280_all_files.csv.gz`、`post\g280_all_files.csv.gz` |

## 十、未处置清单（需用户拍板）

1. `07_Archives` 约 24 GB（`_dist` 10.13 + rar 8.37 + dmp 5.46）是否外置云盘/离线盘后删本地 —— TODO-20261223-031 仍 OPEN
2. Ghidra 三处工程 4.3 GB 是否外置（重建需数小时）
3. `MabiPacker\G20服务端原始data` 1.31 GB 是否归入 `07_Archives\_g20ref`（只归类，不省空间）
4. `07_文件版本与SHA256_历史存档.md` 510.7 MB 单文件是否切分/压缩
5. `_extract_pet` 8 个同哈希副本 17.9 MB（整目录含唯一旧 itemdb，未拆）
