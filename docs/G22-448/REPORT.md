# G22-448｜9 个缺失 ZIP 原件取件与完整性核验

- 任务号：G22-448（由 G22-447 复核裁定第 3 项授权派生）
- 执行时间：2026-12-28 18:00–19:14（UTC+8）
- 执行环境：`DESKTOP-IAI62H7`，用户 `youyou`，`IsInRole(Administrator)=False`
- 本轮最终状态：**取件未完成（0/9）**，9 项全部 `BLOCKED`；离线来源证据与登记材料已产出并双检 PASS
- 生产环境：**零变动**（保护哈希 6/6 MATCH，`Production` 根 mtime 仍 `2026-12-26 17:10:43`，G22 进程 0）

---

## §0 结论摘要

1. 9 个 ZIP 的**云端登记身份**已用离线索引库副本逐条核实：路径、字节数、SID、状态、索引时间全部取得，且字节数与 `MISSING_FILES.csv` 记录**完全一致**（9/9）。证据见 `evidence\E01_cloud_index_rows.txt`。
2. 9 个 ZIP 的**实物下载本轮 0 个完成**。天翼云盘网页端处于未登录状态（`cloud.189.cn/web/login.html`，二维码已失效），内置浏览器无任何云盘会话；先后 3 次发起人工登录接管：**2 次被用户跳过、1 次 `interaction_timeout`**，另有 1 次桌面接管返回 `CU_PAUSED`（用户正在使用本机）。
3. 按任务纪律「对找不到的文件记录原因，不使用其他版本冒充原件」，本轮**不产出任何 SHA256、不做任何 ZIP 结构抽检**，相关字段一律写 `N/A` / `NOT TESTED`，并在 `MISSING_ORIGINALS.csv` 逐项登记 `BLOCKED`。
4. 本地四根 + 新建暂存目录按文件名递归复核：9 个文件名 **0 命中**（`evidence\E02_local_absence.txt`），可排除"本地其实有副本、只是位置偏"的可能。
5. 本轮唯一写入是本任务自身的交付目录与空暂存目录 `D:\G22_ARCHIVE_STAGING\G22-448\`（`download` 子目录为空）。未触碰生产、未解压、未执行任何 BAT/PS1/云盘客户端。

---

## §1 任务边界与路径

| 项 | 内容 |
|---|---|
| 授权来源 | G22-447 复核裁定第 3 项：批准网页端取件，先落到独立归档暂存目录，不进生产 |
| 取件源 | 天翼云盘网页端（`cloud.189.cn`），账号会话由用户本人登录产生 |
| 暂存目录（本轮仅创建，未落文件） | `D:\G22_ARCHIVE_STAGING\G22-448\download\` |
| 交付目录 | `D:\G22_CENTER\07_Deploy\G22-448\` |
| 生产目录（只读） | `D:\G22_CENTER\01_Server\Production`（`D:\g22\_newshop\server` 为其 Junction 别名） |
| 仓库 | `D:\G22_CENTER\04_Repository\g22-ops`，入仓子目录 `docs/G22-448/` |

**路径偏差登记**：任务书未再提 `D:\g22_newshop\server`；本任务沿用 G22-447 已确认的真实生产根，不做二次推断。

---

## §2 9 项逐项状态

状态口径：`CONFIRMED` = 已取得实物并核验；`BLOCKED` = 应取但本轮因阻断未取；`NOT TESTED` = 未实测；`PASS` = 实测通过。本轮**未使用 PASS**。

| # | 文件名 | 云端登记字节 | 云端索引时间(CST) | 本地副本 | 取件 | ZIP 可读性 | 状态 |
|---|---|---|---|---|---|---|---|
| 1 | publish.zip | 84,666,394 | 2026-12-23 16:01:13 | 无 | 未取 | NOT TESTED | **BLOCKED** |
| 2 | wwwroot.zip | 61,922,171 | 2026-12-23 16:01:23 | 无 | 未取 | NOT TESTED | **BLOCKED** |
| 3 | wwwroot1.zip | 62,188,557 | 2026-12-23 16:01:18 | 无 | 未取 | NOT TESTED | **BLOCKED** |
| 4 | sqlbak最后备份.zip | 37,561,018 | 2026-12-23 16:01:14 | 无 | 未取 | NOT TESTED | **BLOCKED** |
| 5 | sqlbak空数据库.zip | 16,534,444 | 2026-12-23 16:01:14 | 无 | 未取 | NOT TESTED | **BLOCKED** |
| 6 | Redis-x64-3.2.100.zip | 5,051,433 | 2026-12-23 16:01:17 | 无 | 未取 | NOT TESTED | **BLOCKED** |
| 7 | 充值系统源码.zip | 5,777,642 | 2026-12-23 16:01:11 | 无 | 未取 | NOT TESTED | **BLOCKED** |
| 8 | 排行榜服务器代码.zip | 14,208,228 | 2026-12-23 16:01:22 | 无 | 未取 | NOT TESTED | **BLOCKED** |
| 9 | 新版登录器和源码 仿官方样式.zip | 26,204,968 | 2026-12-23 16:01:23 | 无 | 未取 | NOT TESTED | **BLOCKED** |

合计云端登记字节：**314,114,855 B**（约 299.6 MiB）。逐项明细见 `ZIP_INVENTORY.csv`。

---

## §3 已获得的证据（离线、可复核）

**证据源**：`D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\syncdiskDatabase\36a8fe20a8c8699a5184188b5371eba0\3350448\1652224BA4AE981B0B87D7964A3C62B3\syncComplete.db`
- 字节：33,042,432；SHA256：`90EE2FCAC19592A141BED80DCE35A98797142C9F116CE897BBA6106E1CC1FE2A`
- 表 `syncCompleteTable`，字段 `path, sid, size, version, type, status, syncTime`
- 以 `mode=ro&immutable=1` **只读**打开，未写入、未创建临时库文件

查询结果（全部 9 项命中 1 行，`status=4`）：

| 文件名 | 云端路径 | SID |
|---|---|---|
| publish.zip | `/01_Server/Production/publish.zip` | 823691292642614954 |
| wwwroot.zip | `/01_Server/Production/wwwroot.zip` | 123721292643960580 |
| wwwroot1.zip | `/01_Server/Production/wwwroot1.zip` | 623511292644078441 |
| sqlbak最后备份.zip | `/01_Server/Production/sqlbak最后备份.zip` | 723161292645061667 |
| sqlbak空数据库.zip | `/01_Server/Production/sqlbak空数据库.zip` | 224971292644792966 |
| Redis-x64-3.2.100.zip | `/01_Server/Production/Redis-x64-3.2.100.zip` | 423381292642395846 |
| 充值系统源码.zip | `/01_Server/Production/充值系统源码.zip` | 123201292644822462 |
| 排行榜服务器代码.zip | `/01_Server/Production/排行榜服务器代码.zip` | 323251292643342235 |
| 新版登录器和源码 仿官方样式.zip | `/01_Server/Production/新版登录器和源码 仿官方样式.zip` | 125141292644446007 |

**证据能证明什么 / 不能证明什么**：
- 能证明：截至 2026-12-23 16:01，云端存在这 9 个文件，路径与字节数明确。
- 不能证明：这些文件在**当前**云端仍存在、仍可下载、内容未被替换。索引库副本时间为 2026-12-26 07:02，之后的状态本机无法离线验证——这正是本轮必须由网页端实时确认的原因。

---

## §4 本地存在性复核

`evidence\E02_local_absence.txt`：2026-12-28 18:43:45 递归扫描 `D:\G22_CENTER`、`D:\G22_ORIGINAL_ARCHIVE`、`D:\g22`、`D:\天翼云盘`、`D:\G22_ARCHIVE_STAGING` 五处，9 个文件名**逐项 0 命中**。与 G22-447 结论一致，本轮为独立复算。

---

## §5 取件阻断过程（事实陈述，不推断原因归属）

1. 内置浏览器打开 `https://cloud.189.cn/web/main` → 自动跳转 `…/login.html`，页面仅有"扫码登录 / 账号登录"，二维码显示"二维码已失效 / 请点击刷新"，**无任何已登录会话**。
2. 第 1 次请求人工接管（登录）：**用户跳过**。
3. 通过对话澄清后用户选择"我现在接管登录"，随即第 2 次请求接管：**用户跳过**。
4. 改走可见桌面（`switchDesktop('main')`）以让用户在本机 Edge 中登录：返回 `CU_PAUSED`（提示等待用户恢复），未执行任何桌面输入。
5. 第 3 次请求接管：`interaction_timeout`（无响应）。

结论：**阻断项为"云端账号会话不可用"**，非文件不存在、非链接失效。按纪律不猜测、不使用替代件、不启动云盘客户端（447 已登记本机禁启客户端，且客户端会触发同步写入）。

---

## §6 为什么不用"替代件"充抵

- `publish.zip` / `wwwroot.zip` / `wwwroot1.zip`：源目录 `Production\publish`、`Production\wwwroot` 在位，理论上可重新打包。但**重新打包 ≠ 16:01 原件**：压缩器版本、文件顺序、时间戳、是否含已删文件均不可复现，SHA256 必然不同。故不产出、不登记为原件。
- `sqlbak最后备份.zip` / `充值系统源码.zip` / `排行榜服务器代码.zip` / `新版登录器和源码 仿官方样式.zip`：内容不可本地推导，`MISSING_FILES.csv` 已定性"不可本地重建"。
- `Redis-x64-3.2.100.zip`：官方发行包可在公网重新获取，但与本机 16:01 那份未必逐字节一致，且任务未授权引入外部下载源。
- 因此本轮 `SHA256_MANIFEST.csv` 对这 9 行只写 `N/A`，明确标注"未取到实物，不产出哈希"。

---

## §7 未实测项（一律不写 PASS）

| 项目 | 状态 | 原因 |
|---|---|---|
| 9 个 ZIP 实物下载 | NOT TESTED | 云端会话不可用 |
| 下载后字节与索引比对 | NOT TESTED | 无实物 |
| 9 个 ZIP 的 SHA256 | NOT TESTED | 无实物，不以 N/A 冒充哈希 |
| ZIP 目录结构可读性（`zipfile.testzip`/目录清单） | NOT TESTED | 无实物；且纪律禁止解压到生产 |
| 云端"当前仍存在"状态 | NOT TESTED | 需网页端实时查询 |

---

## §8 零改动声明（实测）

| 校验点 | 实测 |
|---|---|
| `03_Project_Memory\01_当前项目状态.md` | 751,193 B / `8E1433EA…547A0` **MATCH** |
| `D:\g20s2\docs\G20魔改知识档案.md` | 2,414,466 B / `00179421…789EF` **MATCH** |
| `03_Project_Memory\_registry\events.jsonl` | 4,338,858 B / `75C0E7DC…0FE` **MATCH** |
| `ledger_guard.ps1` | 8,786 B / `38AA6F43…9D` **MATCH** |
| `ledger_snapshot.ps1` | 9,122 B / `2C1990F8…D86` **MATCH** |
| `ledger_write.ps1` | 2,741 B / `F0683B94…717` **MATCH** |
| `Production` 根 mtime | `2026-12-26 17:10:43`（未变） |
| `Production` 一级子目录数 | 37（未变） |
| G22 相关进程数 | 0（未启停） |
| `D:\G22_ARCHIVE_STAGING\G22-448\download\` | 空（0 文件） |

---

## §9 纪律对照

| # | 限制 | 执行情况 |
|---|---|---|
| 1 | 只读生产环境 | 遵守，仅递归列目录 / 读文件列表 |
| 2 | 不恢复、不覆盖、不创建任何生产 BAT | 遵守，未创建生产任何文件 |
| 3 | 不解压到正式服务器 | 遵守，未解压任何包 |
| 4 | 不执行 BAT、PS1 或其他程序 | 遵守；本任务自建脚本仅做只读查询与文本生成，未执行任何生产脚本；未启动云盘客户端 |
| 5 | 不修改 ACL、权限、隔离目录、服务状态 | 遵守，未触碰 `_quarantine`、`.guardtmp`、ACL |
| 6 | 不触碰账号 1111、123123 | 遵守，未登录游戏、未读写其数据 |
| 7 | 不删除任何现存文件 | 遵守，无任何删除操作 |
| 8 | 不擅自扩大取件范围 | 遵守，限定 447 清单的 9 个 ZIP，未顺带取 `.bak` 或其他包 |
| 9 | 提交 Gitea 再同步 GitHub 只读镜像 | 已执行，见 §11 |
| 10 | 完成后停止，不安排后续任务 | 遵守，未派生其他任务号 |

---

## §10 回滚

本任务对生产零写入，回滚即"撤销本任务的调查产物"，详见 `ROLLBACK.md`。核心：删除 `D:\G22_CENTER\07_Deploy\G22-448\` 与 `D:\G22_ARCHIVE_STAGING\G22-448\`（均空/自建），并 revert 仓库 `docs/G22-448/` 提交；不需要恢复任何生产文件。

---

## §11 交付件

| 文件 | 说明 |
|---|---|
| `REPORT.md` | 本报告 |
| `ZIP_INVENTORY.csv` | 9 行，16 列，全部 `Retrieved=NO` / `Status=BLOCKED` |
| `SHA256_MANIFEST.csv` | 1 行索引库 + 9 行 ZIP（`SHA256=N/A`、`Status=BLOCKED`） |
| `SOURCE_EVIDENCE.csv` | 9 行，含云端路径/SID/索引时间/本地副本/结论 |
| `MISSING_ORIGINALS.csv` | 9 行，`Blocker=CLOUD_SESSION_UNAVAILABLE` |
| `CHECK.log` | `check.ps1` + `selfcheck.ps1` 双检输出（各 exit 0） |
| `ROLLBACK.md` | 回滚与撤销说明 |

配套：`evidence\`（E01 云端索引行、E02 本地存在性、E03 环境与保护基线）、`scripts\`（gen_tables / check / selfcheck）、`work\`（q_zips.py、zips_cloud_rows.json）。

---

## §12 后续建议（待授权，不在本任务执行）

**G22-448B｜增量取件（建议起点）**
1. 用户在可见桌面或内置浏览器完成天翼云盘登录（一次即可，之后同会话内连续下载）。
2. 逐项定位 `/01_Server/Production/<name>`，先核对云端当前显示大小与 §2 表一致，再下载到 `D:\G22_ARCHIVE_STAGING\G22-448\download\`。
3. 每项完成即计算 SHA256、与云端大小比对，用 Python `zipfile` 以只读方式抽检目录结构（`testzip` + 顶层条目清单），**不解压到磁盘**。
4. 落 `retrieved.json` 后重跑 `scripts\gen_tables.ps1`，`ZIP_INVENTORY.csv` 即从 `BLOCKED` 切换为 `CONFIRMED`，`SHA256_MANIFEST.csv` 同步产出真实哈希。
5. 全部完成后再提交一次 Gitea/GitHub。

**不建议**：把重新打包件当原件入库；用公网 Redis 官方包充抵；启动云盘客户端同步（会写 `D:\天翼云盘`，破坏零变动口径）。

---

## §13 自指声明

本报告所有结论均来自本轮实际执行的只读命令与文件读取；未出现的实测项一律标注 NOT TESTED；9 项均为 BLOCKED，未把"应取到"写成"已取到"。报告与清单的哈希在 `CHECK.log` 中由 `selfcheck.ps1` 输出，若后续文件被改动，重跑即为不一致。

