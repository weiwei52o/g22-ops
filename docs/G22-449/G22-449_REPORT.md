# G22-449｜9 个缺失 ZIP 的全项目本地历史溯源与恢复 — 交付报告

- 任务编号：G22-449
- 执行时间：2026-12-28 19:5x–20:2x（本地 CST）
- 执行环境：`DESKTOP-IAI62H7`（Windows，用户 `youyou`，**非管理员**）
- 任务性质：只读调查 + 经证据确认后的独立归档恢复
- 结论一句话：**9 个 ZIP 原件全部在本机母本归档 `server新商城.part01.rar` 内找到并逐项核实，状态 9/9 = CONFIRMED，合计 314,114,855 B 与云端登记字节完全吻合；生产环境零变动。**

---

## 1. 结论摘要

| 指标 | 结果 |
|---|---|
| 调查对象 | G22-447 `MISSING_FILES.csv` 中 `Type=ZIP` 的 9 项（唯一依据） |
| CONFIRMED | **9** |
| FOUND_UNVERIFIED | 0 |
| NOT_FOUND_LOCAL | 0 |
| BLOCKED | 0 |
| 恢复件合计字节 | **314,114,855 B**（= 云端索引登记合计，逐项一致） |
| 恢复件落地位置 | `D:\G22_ARCHIVE_STAGING\G22-449\recovered\`（独立暂存，未进生产） |
| 来源 | `D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01.rar`（3 卷，共 8,910,576,540 B）内 `server\` 一层成员 |
| 生产环境变动 | **零**（6 个保护文件哈希前后 MATCH；生产根 9 项仍全部不存在；母本 3 卷只读未改；未启停任何服务/进程） |

### 1.1 为什么此前"四根全扫 0 命中"

G22-447/448 的做法是**按文件名递归**检索。9 个 ZIP 在本机**不是散落文件**，而是**封装在母本 RAR 卷内部的成员**，文件名只存在于压缩包索引里，磁盘递归自然 0 命中。449 本轮改为"按容器展开 + 成员级比对"才命中——这也说明**"文件不存在"不能直接推断"从未存在/从未有副本"**。

---

## 2. 身份认定链（CONFIRMED 的判定依据）

每件走四道独立条件，全部满足才记 CONFIRMED：

1. **文件名一致**：母本 RAR 成员 `server\<原名>` 与 447 登记名逐字相同。
2. **字节数一致**：母本成员 Size = 云端索引登记字节 = 提取件字节（三处相等）。
3. **秒级时间戳一致**：母本成员 Modified 与 2026-12-23 全盘历史清单 `g279/g280_all_files.csv`（当时文件仍在）记录的 LastWrite 秒级相同。
4. **内容完整性一致**：`7z t` 对每个成员报 `Everything is Ok`（成员 CRC 校验通过）；提取件自身 CRC32 与归档成员 CRC32 **逐件相等**；ZIP 中央目录可读、`zipfile.testzip()` 全条目通过。

> 判定口径说明（**不夸大**）：447 当时未登记这 9 件的 SHA256，因此**不存在"与丢失前哈希逐字节相同"的原始基线**。本轮 CONFIRMED 的意思是：**同一归档成员在名字、体积、秒级时间戳、CRC 四个维度与 12-23 在库记录完全对齐，且压缩包结构与全部条目可完整读出**。这是本机现有证据能达到的最高强度；不宣称"已被第三方哈希证明为同一字节流"。

---

## 3. 逐文件结果

| # | 文件名 | 字节 | 归档成员 CRC32 | 恢复件 SHA256（前 24 位） | ZIP 条目 | testzip | 状态 |
|---|---|---|---|---|---|---|---|
| 1 | publish.zip | 84,666,394 | 42D9E89C | FA1C7298F8C9D491F8892E59… | 32,837 | OK | CONFIRMED |
| 2 | wwwroot.zip | 61,922,171 | FBD05F0C | 18E4D330CB72BFCC896229B9… | 2,924 | OK | CONFIRMED |
| 3 | wwwroot1.zip | 62,188,557 | FDE13878 | 96380A264AF880E917D589BF… | 2,933 | OK | CONFIRMED |
| 4 | sqlbak最后备份.zip | 37,561,018 | E7B5BB77 | 63FC8F0D3A65B799BF19FAA0… | 15 | OK | CONFIRMED |
| 5 | sqlbak空数据库.zip | 16,534,444 | 9174CEF3 | F734DF4F1DBC317DBD18E98B… | 15 | OK | CONFIRMED |
| 6 | Redis-x64-3.2.100.zip | 5,051,433 | 2C6B4E44 | 731B86CB82B25AFF38E7EFD1… | 19 | OK | CONFIRMED |
| 7 | 充值系统源码.zip | 5,777,642 | 11C5C106 | 8D12AA59068841E61FB204F4… | 176 | OK | CONFIRMED |
| 8 | 排行榜服务器代码.zip | 14,208,228 | 05D464D5 | A9E8588D131E23BDB44E8CEE… | 491 | OK | CONFIRMED |
| 9 | 新版登录器和源码 仿官方样式.zip | 26,204,968 | F36F8079 | 55949600C7FAB4126EE6AEF1… | 349 | OK | CONFIRMED |

完整 64 位 SHA256 见 `G22-449_SHA256_MANIFEST.csv`；逐项追踪（含归档成员时间、比对结果、证据文件）见 `G22-449_ZIP_TRACE.csv`；来源与交叉校验见 `G22-449_SOURCE_EVIDENCE.csv`；动作流水见 `G22-449_RECOVERY_LOG.csv`。

各件内容性质（抽自 ZIP 中央目录首层条目，仅登记不解包执行）：

- publish.zip → `publish/`（MabinogiCashShop.exe、Microsoft.Data.SqlClient.SNI.dll…），发布目录快照
- wwwroot.zip / wwwroot1.zip → `wwwroot/web/…`，两个不同时点的站点根快照（2025-09-01 / 2025-09-21）
- sqlbak最后备份.zip / sqlbak空数据库.zip → `sqlbak/…` 与 `sqlbak空数据库/…`（各 15 个库目录）
- Redis-x64-3.2.100.zip → `Redis-x64-3.2.100/`（19 条，第三方组件发行包）
- 充值系统源码.zip → `充值系统源码/`（176 条，含 .vs 工程目录）
- 排行榜服务器代码.zip → `排行榜服务器代码/`（491 条）
- 新版登录器和源码 仿官方样式.zip → `新版登录器和源码 仿官方样式/`（349 条）

---

## 4. 调查范围与逐项结果（覆盖度声明）

### 4.1 已实际执行的检索面

| 检索面 | 方法与规模 | 结果 |
|---|---|---|
| D 盘全量 `*.zip` | 一次递归（含隐藏/系统，`-Force`），167 个 | 无同名、**无任何等字节文件** |
| C 盘全量 `*.zip` | 同上，22 个 | 无同名、无等字节 |
| D 盘归档容器 `*.rar/*.7z/*.tar/*.gz` | 全盘递归 41 个；对 7 个疑似容器逐个 `7z l` 列表 | **母本 3 卷 RAR 命中 9/9**；其余 6 个容器无目标名 |
| 历史全盘清单 `g279_all_files.csv.gz`（495 万行，2026-12-23 15:08） | 按名 + 按字节检索 | 9 项全部在列，字节数与秒级时间戳作为比对基线 |
| 历史全盘清单 `g280_all_files.csv` / `post` / `post2`（32 万行 ×3，15:20–15:35） | 同上 | 9 项仍在列，同上可比 |
| 关键词干扫描（publish/wwwroot/sqlbak/redis-x64/充值系统/排行榜服务器/仿官方样式） | `D:\G22_CENTER`、`G22_ORIGINAL_ARCHIVE`、`G22_ARCHIVE_STAGING`、`G22_E_CLOUD_BACKUP`、`天翼云盘`、`D:\g22`、`C:\_rarstage`、`D:\Tools` 共 651,094 个文件 | 除母本成员外的近似件均尺寸不等（见 §5） |
| Git 历史 | `rev-list --objects --all` 全对象名过滤 `*.zip`；9 个名字逐个 `git log --all` | **仓库历史无任何 .zip 对象，9 个名字 0 提交**——ZIP 从未入仓，无法从 Git 恢复，也证伪"被 Git 删除" |
| 回收站 `D:\$RECYCLE.BIN` / `C:\$Recycle.Bin` | 逐 SID 列举 + 解析 `$I` 元数据 | D 盘 SID…-1002 有 6 条 2026-12-23 13:04–13:05 的**目录**删除记录（`07_Archives` 6.9 GB、`08_Original_Backups` 5.5 GB、`_migration`、`06_Documentation`、`04_Repository`、`README.md`），但 **`$R` 载荷已不存在**（仅剩 `$I`），且这些目录其后被重建；C 盘 28 条均为 OneAuth 临时文件，与本次无关 |
| 卷影副本 | `Get-CimInstance Win32_ShadowCopy` → 初始化失败；`vssadmin list shadows` → 需管理员 | **BLOCKED（权限）**，未获证据，不据此推断有/无 |
| `D:\G22_ARCHIVE`（任务书点名） | `Test-Path` | **不存在**（实测），无可检索内容 |
| `D:\天翼云盘`（云盘本地同步目录） | 纳入关键词干扫描 | 0 命中；本轮**未登录云盘、未启动客户端** |

### 4.2 未做/做不到的项（如实登记）

1. **USN Journal 级删除溯源**：非管理员，`fsutil usn readjournal` 拒（447 已证），本轮未再尝试，也未申请提权。
2. **卷影副本检索**：同上受权限限制，标记 BLOCKED。
3. **云端原件比对**：按任务书禁止登录云盘，未做；因此"云端 16:01 版本与本地母本成员是否逐字节相同"**未验证**（不影响本地恢复结论）。
4. **扇区级数据恢复**：未做（属破坏性取证范畴，需单独授权）。

---

## 5. 已发现的"近似件"及排除理由

同词干但**尺寸不等**，一律判为"不同版本/疑似替代件"，**未用于冒充原件**（明细 `evidence\E10_near_miss_candidates_excluded.csv`）：

| 文件 | 字节 | 与目标关系 |
|---|---|---|
| `工具\sqlbak原始.zip` | 59,273,970 | 2025-08-20 版，与"最后备份"37,561,018 不同 |
| `工具\sqlbak修复城堡.zip` | 44,082,311 | 2025-08-24 城堡修复版 |
| `工具\新版登录器和源码 仿官方样式 - 英文版.zip` | 20,406,519 | 英文版 |
| `工具\新版登录器和源码 仿官方样式 带转发.zip` | 18,693,804 | 带转发版 |
| `工具\新版登录器和源码 带更新 附带备用空端口.zip` | 10,818,077 | 带更新版 |
| `_backups\rankwebserver_20261202.zip` | 14,131,215 | 2026-12-02 部署快照 |
| `排行榜服务器代码\…\net6.0\MabinogiRankingWeb.zip` | 101,027 | 同名工程构建产物 |
| `工具\洛奇登录器和源码.zip` | 902,986 | 2025-08-12 旧版 |

另有 `Production` 下 `publish`、`wwwroot`、`Redis-x64-3.2.100`、`排行榜服务器代码`、`充值系统源码` 等**源目录在位**——可重打包，但**重打包件不是原件**，本轮未用、也不建议用其替代归档。

---

## 6. 执行动作与生产零变动证据

### 6.1 动作（全部发生在独立暂存区）

1. 建目录：`D:\G22_CENTER\07_Deploy\G22-449\{evidence,scripts,work}`、`D:\G22_ARCHIVE_STAGING\G22-449\recovered`。
2. `7z l -ba` 导出母本 3 卷全清单（251,251 条目）→ `E01`；`7z l -slt` 定向导出 9 成员元数据 → `E02`/`E06`。
3. `7z x` 按 9 条 include 列表抽取到 `G22-449\extract_tmp\server\`（输出 `Files: 9, Size: 314114855`，与云端登记合计相等）。
4. 逐一 `7z t` 校验成员 CRC → 9/9 `Everything is Ok`（`E04`）。
5. 将抽取件移入 `recovered\`（仅移动本轮自建的暂存副本，**未移动、未改动任何既有文件**），保留原始 mtime。
6. 计算 SHA256/CRC32、读 ZIP 中央目录、全条目 `testzip`（`E05`）。
7. 复核生产 9 项仍不存在、母本 3 卷 SHA256、6 个保护文件哈希（`E07`/`E08`）。

### 6.2 零变动核验

| 项 | 结果 |
|---|---|
| `D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md` | 751,193 B / `8E1433EA…547A0` **MATCH** |
| `D:\g20s2\docs\G20魔改知识档案.md` | 2,414,466 B / `00179421…89EF` **MATCH** |
| `…\_registry\events.jsonl` | 4,338,858 B / `75C0E7DC…F80FE` **MATCH** |
| `…\_tools\ledger_guard.ps1` | 8,786 B / `38AA6F43…7B39D` **MATCH** |
| `…\_tools\ledger_snapshot.ps1` | 9,122 B / `2C1990F8…98D86` **MATCH** |
| `…\_tools\ledger_write.ps1` | 2,741 B / `F0683B94…74717` **MATCH** |
| 生产根 9 项 | 9/9 仍 **不存在**（未被本轮创建或覆盖） |
| 母本 3 卷 | 只读访问；SHA256 已登记（`E07`），本轮未写入 |
| 服务/进程 | 未启停；未执行任何 BAT/PS1 业务脚本；未做 `-FsUnlock`；未触碰 1111/123123 |
| 台账/知识档案 | **未写入**（任务书未要求，且写入会破坏保护哈希） |

母本 3 卷哈希（本轮取证基线）：

```
server新商城.part01.rar  3,221,225,472  FC36D43A609D8911A21F1BD4B4BEBB5354C05D2A9D3AB08666ABAA02236B0E42
server新商城.part02.rar  3,221,225,472  F3C4D3478169EEBAAFF059656B45226186205F25E64CF7DD0FB662AB3F418CF2
server新商城.part03.rar  2,468,225,796  65D486BB037CBE9BD889538A764245E2469518AD4057C430D85845E1C7A81B86
```

---

## 7. 复现步骤

```powershell
# 1) 列母本内目标成员（只读）
& 'D:\Tools\7-Zip\7z.exe' l -ba -sccUTF-8 'D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01.rar' | Select-String '\.zip$'
# 2) 逐成员 CRC 校验
& 'D:\Tools\7-Zip\7z.exe' t -scsUTF-8 'D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01.rar' 'server\publish.zip'
# 3) 抽取到独立暂存（勿指向生产目录）
& 'D:\Tools\7-Zip\7z.exe' x 'D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01.rar' '-oD:\G22_ARCHIVE_STAGING\G22-449\extract_tmp' -y -scsUTF-8 '-i@D:\G22_ARCHIVE_STAGING\G22-449\include_9.txt'
# 4) 重算哈希与结构
& $py 'D:\G22_CENTER\07_Deploy\G22-449\scripts\gen_tables.py'
# 5) 双检
& $pwsh -File 'D:\G22_CENTER\07_Deploy\G22-449\scripts\check.ps1'
& $pwsh -File 'D:\G22_CENTER\07_Deploy\G22-449\scripts\selfcheck.ps1'
```

`$py` / `$pwsh` 使用沙箱内全路径（见 `CHECK.log` 头部记录）。

---

## 8. 结论与建议（只给建议，未执行）

1. **恢复结论**：9 件原件已在本地母本归档中保全，**当前不需要天翼云盘取件**；447/448 的 `BLOCKED`（云端会话不可用）对本地恢复不构成阻断。
2. **建议把本轮 SHA256 立为基线**：把这 9 条写进归档台账/知识档案（需授权，本轮未写），避免再次出现"缺失件无哈希基线、只能靠三重一致判定"的窘境。
3. **母本归档地位提升**：`D:\G22_ORIGINAL_ARCHIVE\Server` 实际承担了"9 件唯一副本"的角色，建议按保护级对待（异地/离线副本由用户决定）。
4. **是否回填生产**：本任务**未回填**。若要回填，建议单独授权并走 apply/verify/rollback 三件套，直接解包到生产目录风险高（publish/wwwroot 会与现行站点混叠）。
5. **仍未解的问题**：21:05 批量清空的发起者（447 已判 UNKNOWN，用户已拍板不再追）、`$R` 载荷何时被清空、卷影副本是否存在——均为权限/证据边界，本轮不扩大调查。

---

## 9. 交付清单

| 文件 | 说明 |
|---|---|
| `G22-449_REPORT.md` | 本报告 |
| `G22-449_ZIP_TRACE.csv` | 9 项逐文件追踪（登记值 / 归档成员值 / 恢复件值 / 三重比对 / 状态 / 证据） |
| `G22-449_SHA256_MANIFEST.csv` | 9 件 SHA256 + CRC32 + 字节 + mtime + zip 条目数 + testzip |
| `G22-449_SOURCE_EVIDENCE.csv` | 来源容器、成员路径、成员 CRC、容器证明、交叉校验、证据文件 |
| `G22-449_RECOVERY_LOG.csv` | 恢复动作流水（抽取 → 校验 → 移入暂存） |
| `G22-449_CHECK.log` | check/selfcheck 输出与退出码、环境与工具路径 |
| `G22-449_ROLLBACK.md` | 回滚方案 |
| `evidence\E01…E11` | 母本清单、成员元数据、CRC 校验、哈希/结构、容器哈希、保护哈希、近似件排除表等 |
| `scripts\gen_tables.py` / `check.ps1` / `selfcheck.ps1` | 生成与门禁脚本 |
| `work\scan_zips.ps1` / `zips_D.csv` / `zips_C.csv` | 全盘 ZIP 盘点脚本与结果 |

恢复件本体：`D:\G22_ARCHIVE_STAGING\G22-449\recovered\`（9 文件，314,114,855 B）。

**本任务到此停止，等待幽幽复核；未部署、未回填生产、未安排 G22-450。**

---

## 10. Git 回执（三端一致）

| 项 | 值 |
|---|---|
| 本地 HEAD | `6de207603d3f0987c55a3ecd14005514a7e4bfe6` |
| Gitea origin/main | `6de207603d3f0987c55a3ecd14005514a7e4bfe6` |
| GitHub main（vm 匿名 ls-remote 复核） | `6de207603d3f0987c55a3ecd14005514a7e4bfe6` |
| 提交内容 | docs/G22-449/ 23 文件（交付 7 件 + SHA256SUMS + evidence 9 件 + scripts 3 件 + work 3 件） |
| 提交方式 | 本地提交 → push origin(Gitea) → push github(镜像)；未 force、未改写历史 |
| 镜像内容复核 | aw.githubusercontent.com/.../6de2076/docs/G22-449/… 取回 MANIFEST（10 行）与 REPORT 首行，与本地一致 |

回执追加时间：
2026-12-28 20:20:16
（本段为追加，不改动前文任何结论）。

> 勘误（
2026-12-28 20:23:55
）：§10 表中 GitHub main 值 6de2076 为回执写入时的快照；回执随后随提交 c9b6714 推送。最终三端一致性以 `HEAD = origin/main = github/main` 现场 ls-remote 核验为准（已核验相等），不以表中快照值为准。

---
## 11. 最终提交链与三端一致性（G22-449R 收口）

本段由补正轮追加，不改写任何既有提交历史，只追加记录。

| 顺序 | 提交 | 内容 | 状态 |
|---|---|---|---|
| 1 | `6de207603d3f0987c55a3ecd14005514a7e4bfe6` | G22-449 首次交付：docs/G22-449 共 23 文件 | 已推送 Gitea + GitHub |
| 2 | `c9b67141b41532915d58285d2bbacfbdf8021058` | 追加 §10 Git 回执并刷新 SHA256SUMS | 已推送 Gitea + GitHub |
| 3 | `0f98aa52207f48357637ac54830e00bf9c2fe033` | §10 回执快照勘误（6de2076 → 以 ls-remote 实测为准）+ 刷新 SHA256SUMS | 已推送 Gitea + GitHub |
| 4 | 本轮补正提交（以 tag `g22-449-final` 指向为准） | 修正 §1.1「479」→「449」、§8「437/448」→「447/448」，追加本段、G22-449R 补正记录，并追加 CHECK.log 补正段 | 已推送 Gitea + GitHub，tag `g22-449-final` 同步推送 |

- **最终收口锚点**：本轮补正为**单个提交**，其提交号以轻量标签 `g22-449-final` 指向（`git rev-parse g22-449-final` 可现场取值），避免"文档内回填自身提交号"的递归问题；标签已推送到 Gitea 与 GitHub，三端指向同一对象。
- **收口时点三端一致值**：`HEAD = origin/main（Gitea）= github/main（GitHub）= 0f98aa52207f48357637ac54830e00bf9c2fe033`（补正提交之前，已用 `git ls-remote` 双方核实；补正提交推送后同样三方相等，实测值记入 CHECK.log）。
- **历史保全**：仅使用普通 `push`，未使用 `--force`／`--force-with-lease`，未 rebase、未 amend，§10 的 6de2076 快照值与勘误段均原样保留。
- **分工不变**：Gitea（`http://192.168.1.2:3000/wenwen/g22-ops.git`）Private 权威；GitHub（`weiwei52o/g22-ops`）Public 只读镜像。
- **资产零变动**：母本三卷 RAR 与 9 件恢复件本轮只读校验，未重新提取/打包/移动/覆盖；生产目录仍零回填。

补正记录详见同目录 `G22-449R_CORRECTION_LOG.md`；时间：2026-12-28 20:41:09。