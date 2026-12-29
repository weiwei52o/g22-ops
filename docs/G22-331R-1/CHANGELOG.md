# G22-331R-1 CHANGELOG

## 1. 文件级改动（前后路径 / 哈希 / 大小）

| # | 文件（前） | 文件（后） | 前 SHA256 / 字节 | 后 SHA256 / 字节 |
| --- | --- | --- | --- | --- |
| 1 | `04_Repository\g22-ops\tools\watch_ch01.ps1` | 同路径（原地修改） | `1874736B5F95341907C7026EEC9F6FED72FB998A24108038B050C24085B3B8F5` / 12,396 | `91C9E111AF9D260C3E1E171AEF82694E49D9907F63BC17E995B06D967672AF05` / 18,783 |
| 2 | （不存在） | `05_Tools\Scripts\_tools\watch_ch01.ps1` | — / — | `91C9E111AF9D260C3E1E171AEF82694E49D9907F63BC17E995B06D967672AF05` / 18,783 |
| 3 | `server_root\_deprecated\README.md` | 同路径（追加状态段） | 见 `evidence\E07_DOC_BEFORE_HASHES.txt` | 见 `SHA256SUMS.txt` 对应行（仓库侧不在此清单内，见提交差异） |
| 4 | `TASKS.md` P2-8 | 同路径（标完成） | 同上 | 同上 |
| 5 | `docs\known-issues\01-已知问题登记表.md` 第 7 条 | 同路径（标已修复） | 同上 | 同上 |

修改前原件双备份：`07_Deploy\G22-331R-1\BACKUP\watch_ch01.ps1_before` 与 `08_Original_Backups\G22-331R-1_before\watch_ch01.ps1`（两者互为副本，哈希同为 `1874736B…`，12,396 B）。

## 2. 调用关系（谁会用这个脚本）

| 调用者 | 状态 |
| --- | --- |
| `server_root\_deprecated\10_频道进度监视.bat` | **已退役，不恢复**。内容仍是 `powershell … -File "D:\g22\_tools\watch_ch01.ps1"`；因 `D:\g22\_tools` 是 junction 指向 `05_Tools\Scripts\_tools`，落位后它理论上又能跑了，但按任务要求**不回填生产根、不新建 BAT** |
| `01_Server\Production\**\*.bat/*.ps1/*.cmd` | 全量搜索 `watch_ch01` / `_tools\watch`：**0 命中**（生产启动链完全不调用这个脚本） |
| `05_Tools\Scripts\_tools\*.ps1`、`03_Project_Memory\自动化脚本\*` | 0 命中 |
| 人工命令行 | 本次起可用：`pwsh -NoProfile -File "D:\G22_CENTER\05_Tools\Scripts\_tools\watch_ch01.ps1"` |

结论：落位**不会改变任何启动/运行路径**，因为没有任何程序在调用它；它只是一个手工可用的只读采样器。

## 3. 代码改动要点（v331R1）

1. 新增参数 `-AllowMissingLog`。
2. 新增函数 `Classify-GameServerProcess`（四类分流：CH1 / HOUSE / 端口拥有者无文本 / 异常）。
3. `Select-GameServerProcess` 由"返回进程对象"改为"返回判定结构体"，支持 `MULTI_MATCH`。
4. `Resolve-Ch1MonitorState`：新增 `MULTI_MATCH` 状态；`WAITING` 文案按三种成因分流。
5. `Get-Ch1ProcessSelection`（原 `Get-Ch1Process` 逻辑上移），`Get-Ch1Process` 保留为兼容外壳。
6. `Get-Ch1MonitorSnapshot` 增加 `Selection` 字段。
7. 主循环：日志缺失 → `exit 3`；`MULTI_MATCH` → `exit 4`；`logKB` 在降级模式下输出 `N/A`。
8. 文件头注释：更新为落位已达成、旧 bat 永久退役、退出码说明。

## 4. 仓库与生产一致性惯例（落位合法性抽样证据）

| 脚本 | 仓库哈希前缀 | 生产哈希前缀 | 一致 |
| --- | --- | --- | --- |
| `backup_db.ps1` | `212268AEEAF1` | `212268AEEAF1` | 是 |
| `server_health.ps1` | `807F40810017` | `807F40810017` | 是 |
| `g22_preflight_check.ps1` | `36D533BB832D` | `36D533BB832D` | 是 |

即：`tools\` ↔ `05_Tools\Scripts\_tools\` 同哈希是既有惯例，本轮 `watch_ch01.ps1` 遵循同一惯例。

## 5. 同步修改的文档

1. `server_root\_deprecated\README.md`：新增"2026-12-29 状态更新（G22-331R-1）"，写明 ①已完成、②不做，并纠正"脚本内 `$Log` 仍写死旧树路径"这一已过期的描述。
2. `TASKS.md` P2-8：标"已完成（G22-331R-1）"并给出哈希与证据路径。
3. `docs\known-issues\01-已知问题登记表.md` 第 7 条：标"已修复"，保留行以备追溯。

## 6. 门禁脚本自身改动（本轮第二轮，收口用）

| # | 文件 | 改动 | 原因（真实缺陷，不是重构） |
| --- | --- | --- | --- |
| 4 | `scripts\check.ps1` | 新增 `Short7` 帮助函数；`C-24` 改为"`ls-remote` 输出判空 + 4 个 IP 轮试 + `-c` 值用变量承接 + 安全截断" | 旧实现把 `([string]$gh).Substring(0,7)` 直接写在 `Gate` 实参里，GitHub 连接失败时 `$gh` 为空串 → 参数求值即抛 `InvalidOperation` → `Gate` 从未被调用 → 日志少一行 → `selfcheck` 的 `S-06`（声明 26 / 实际 25）FAIL；单 IP 硬编码也会随网络变化整体失效 |
| 5 | `scripts\repro_c24_fail.ps1`（新增） | 负向对照：按旧实现原样复现 A/B1/B2 三条失效机制 | 首轮失败日志被同名 `-Round final` 覆盖，须有可复跑的失败再现作为替代证据 |

- `C-24` 现值（复跑实测）：`local=2c945b6 gitea=2c945b6 github=2c945b6` → PASS。
- 双检复跑：`check PASS=26 FAIL=0 SKIP=0`、`selfcheck PASS=11 FAIL=0`、`run_check -Round final` 输出 `BOTH PASS`。
- 未改动项：`selfcheck.ps1`、`run_check.ps1`、`tests\*`、`apply/rollback`、`watch_ch01.ps1` 本体（第二轮零改动）。
