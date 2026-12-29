# G22-453 EVIDENCE_MANIFEST

- 证据根：`D:\G22_CENTER\07_Deploy\G22-453\evidence\`
- 采集窗口：2026-12-29 04:2x–04:40（本机 UTC+8，非提升会话）
- 采集方式：只读（`Get-ChildItem` / `Get-Acl` / `Get-FileHash` / `Get-ScheduledTask` / `[IO.File]::ReadAllBytes`），**无任何写入生产路径的操作**
- 校验：下表字节数与 SHA256 均为落盘后实算；`SHA256SUMS.txt` 覆盖本目录全部**静态**交付件（5 文档 + 13 证据 + 4 脚本 = 22 项）。`CHECK.log` 为追加型日志，不入静态清单，其完整性由"随本目录一并提交进 Git + `seal.ps1` 打印其 SHA256 快照写入日志末尾"两条独立证据承担（见 `REPORT.md §7`）。

## 1. 证据文件一览

| ID | 文件 | 字节 | SHA256 | 覆盖断言 |
|---|---|---:|---|---|
| E01 | `E01_prod_top_level.txt` | 3,392 | `065A39D34F592C8ED7F708B77C457575CA370910989C89F6DC3D86FE9A83DE46` | Production 顶层 71 项（37 目录 + 34 文件），逐项类型/字节/mtime |
| E02 | `E02_prod_acl_root.txt` | 766 | `8545E5E8FC1879B55C24FF413742AB664DD7581F401EB538141C7EA332CE28B6` | 根 ACL：Owner=`DESKTOP-IAI62H7\youyou`、`AreAccessRulesProtected=False`、8 ACE 全继承、显式 0 |
| E03b | `E03b_acl_full_tree.txt` | 76,495 | `0A38995F43DFC1AA9D5FFAD74175C5D2AA3B62197FC0A37F110C0C5EB1CC6DED` | 全树 4,424 目录扫描汇总（显式 900 / Protected 0 / BLOCKED 2）+ 900 条显式目录全路径 + 2 条受阻路径 |
| E03c | `E03c_acl_explicit_dirs.csv` | 125,738 | `619026004D4A624174CC8A51E9B0201173340469716F8D5CDEC12350C52EC820` | 900 行显式 ACE 明细（`Dir,Sig,N,Top`），供与 451 基线比对 |
| E03d | `E03d_acl_baseline_diff.txt` | 224 | `8841F265A08389BC840A30DCDC758965CF2A3081A9792ECE2D8E2A5EA3503AD2` | 与 `G22-451\evidence\E04_explicit_ace_dirs.csv` 归一比对：`BASE=900 NOW=900 ONLY_IN_NOW=0 ONLY_IN_BASE=0 SEMANTIC_MISMATCH=0 RESULT=IDENTICAL_SET_AND_SIGNATURE` |
| E04 | `E04_protected_hashes.txt` | 799 | `1A433D55CD1F1B5B97B1CE1BC3B766397AC94719B0C1BC44491A5769B52FC668` | 5 项保护对象 MATCH + `events.jsonl` 基线 MISSING |
| E05 | `E05_backup_artifacts.csv` | 1,342 | `5AA93A1DA4D90FF201945B35F411D70616214268A9AFC108AEA2F79269E22472` | 8 件大备份物料（母本 3 卷、还原点 1 件、客户端 4 卷）字节 + SHA256 |
| E06 | `E06_bat_status.txt` | 3,091 | `764B63D20341580CEB1649E87ED6D752D87FAF9695AD8799F4FD9A86C43D0CE9` | 根 20 BAT + 3 PS1 逐支 SHA256、递归 51、危险指令扫描（`taskkill`/`del /s`） |
| E07 | `E07_archive_staging.txt` | 1,660 | `540A93E508BC45C4EB477FAE3FD84F2355DF101718A82571692547E58F2DB52A` | `G22-449\recovered` 9 件 314,114,855 B；母本目录 5 项 8,910,680,442 B；`Client\` 仅 1 说明件 |
| E08 | `E08_db_backup_20261229.csv` | 1,888 | `6C21E57C64147AA7097CA8C3FF277B6105CE4A4BB51CCE21B131C15585F2EBE8` | 今日 DB 备份集 15 件逐件字节 + SHA256（总 235.5 MB） |
| E09 | `E09_schtasks.txt` | 4,506 | `D96DDF30190BB48DE4ED3CD6919F37136E32D775DE3ED0639F05E6FB164554BA` | 9 条 G22 相关计划任务状态/触发/动作/LastResult |
| E10 | `E10_cloud_scope.txt` | 1,235 | `917F4D042331F2253299D19408B04EB4CD7D7529E40C9D671E545AAF6B636D9C` | 同步库哈希、单 repo（3350448/G22_CENTER/D:/G22_CENTER）、无 ecloud 进程 |
| E11 | `E11_client_version.txt` | 631 | `3D002BBD109268AA1855A408E6DEEA50FDA73F7099D923061AD8A3C6BD487EEA` | 客户端 1,645 文件/9,695,390,660 B/`version.dat=1.5.85`；备份包 4 卷 + `安装说明.txt`（1.2.74）+ `SHA256SUMS.txt` |

合计 **13 个证据文件 / 221,767 字节**（= 下表逐项字节相加，453R 核对时发现原记 222,061 为笔误，已更正）。

## 2. 断言 → 证据映射

| 报告断言 | 主证据 | 旁证 |
|---|---|---|
| 顶层 71 项、37 目录 34 文件 | E01 | E06（根 20 BAT + 3 PS1 属 34 文件之一部） |
| 根 ACL 8 ACE / 显式 0 / Protected False | E02 | E03b 汇总行 |
| 全树 900 显式 ACE、0 Protected、2 BLOCKED | E03b | E03c（逐条） |
| 无未经授权的权限变化 | E03d | 基线 `G22-451\evidence\E04_explicit_ace_dirs.csv` |
| 868 Everyone:F（866 data 子树 + 2 _bak） | E03c | E03b 分类汇总 |
| 32 `IIS APPPOOL\G22Ranking` RA | E03c | E03b |
| 5 项保护哈希 MATCH | E04 | — |
| 服务端无全量备份 | E05 + E07 | REPORT §3.1 表格（母本/还原点/DB 三段） |
| 客户端 4 卷哈希与自带清单一致 | E05 + E11 | 备份目录自带 `SHA256SUMS.txt`（523 B，同目录直读） |
| 客户端版本 1.2.74 vs 1.5.85 | E11 | `安装说明.txt`（848 B） |
| DB 备份 15/15 成功、VERIFYONLY、保留 5+4 | E08 + E09 | 日备日志 `03_Project_Memory\_backups\db\backup.log` |
| 无服务器/客户端整包自动备份任务 | E09 | 任务名枚举（仅 DB/空间/日志/台账类） |
| 云盘 0 进程、同步范围 `D:/G22_CENTER` | E10 | — |
| 生产根 20 BAT + 3 PS1 哈希 0 变化 | E06 | `G22-450\BAT_INVENTORY.csv`（268 行） |
| 全树 51 BAT/CMD，差 2 为 _trash 副本同哈希 | E06 | 本轮对两处 `_trash_bat_20261130_102721` 副本的哈希核对（`启动_直连.bat`=1D51D966…、`reset_client.bat`=43293ACF…，`SAME=True`） |

## 3. 未纳入的项（如实登记，不补造）

| 项 | 原因 | 处理 |
|---|---|---|
| `_hash_raw.txt`、`E12_*` | 首轮脚本在目录创建前运行，写入失败 | **不补造**；8 件大件哈希统一以 E05 为准，避免两份口径 |
| `server_gmsecret` 内容清单 | 非提升 Access denied | 由 E03b 的 2 条 BLOCKED 记录承载，不伪造 |
| 云盘 `syncStatus` 解码结果 | 二进制字段未解码 | 由 E10 明确标注"仅按库记录判定"，不推断 |

## 4. 复核指引

1. 任一证据可用 `Get-Content -LiteralPath <path>` 原样查看，均为 UTF-8 纯文本/CSV。
2. 重算全部静态件哈希：`scripts\regen_sha256.ps1`（只读，仅写 `SHA256SUMS.txt`，输出 `REGEN_OK files=22`）。
3. ACL 结论复现：把 `E03c` 与 `07_Deploy\G22-451\evidence\E04_explicit_ace_dirs.csv` 按 `REL|SIG` 归一后做差集，应得 0/0/0。
