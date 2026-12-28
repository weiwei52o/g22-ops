# G22-453 RISK_MATRIX

- 生成时间：2026-12-29（只读调查，本轮不处置任何风险）
- 等级定义：**严重**=可直接导致数据不可恢复或全服停摆；**高**=可导致大范围越权写入/误删；**中**=可控但会造成返工或口径混乱；**低**=噪音级，按偏好不追。
- "需授权"列：处置动作是否必须经幽幽单独批准（本轮一律"是"）。

| ID | 域 | 风险 | 等级 | 实际证据 | 影响 | 处置建议 | 需授权 |
|---|---|---|---|---|---|---|---|
| R-01 | 安全/ACL | 868 个目录对 `Everyone` 授 `FullControl`（866 在 `GameServer64_ch1\data`，2 在 `_bak\script_junk_20261213`），抽样文件同显式 Everyone:F | **高** | `E03b_acl_full_tree.txt`、`E03c_acl_explicit_dirs.csv`、`E03d_acl_baseline_diff.txt` | 任何本机进程（含被投毒的脚本、误跑的 BAT、同步客户端）都能改写/删除 `data\` 下的 script/world/db；等于服务端资源零写保护 | 分阶段收敛到「服务身份 + Administrators + SYSTEM」；先只做 `data` 子树 866 项，`_bak` 2 项随后 | 是 |
| R-02 | 恢复 | **无服务器全量备份**；27.47 GB / 273,834 文件无任何整树快照 | **严重** | `E05_backup_artifacts.csv`、`E07_archive_staging.txt`；REPORT §3.1 | 盘毁/勒索/误删后无法回到当前状态；仅母本(落后 2 个月)+DB+51.5 MB 配置还原点 | 一次性建基线包 + 周频全量任务（`RECOVERY_PLAN.md` 方案 A/B） | 是 |
| R-03 | 安全/云同步 | `D:\G22_CENTER` 整树在云盘同步范围内（`localPath=D:/G22_CENTER`，repoId 3350448），生产/交付/备份同根 | **高** | `E10_cloud_scope.txt` | 若同步开启，任一端误删可被同步传播到云端与其它设备（12-23 清空事件与"云端 16:01 索引 47 → 21:11 空"时间线吻合，但发起者未定） | 保持客户端不启动；若要用，把 `01_Server\Production`、`02_Client`、`07_Deploy` 加入排除 | 是 |
| R-04 | 运维 | `清空日志.bat` 含 20+ 条 `del /s /f /q`（范围限定日志扩展名，但为全局递归 + 强制 + 静默） | **中** | `E06_bat_status.txt`（`del /s` 命中）、G22-450 分类 `MAINT_REQUIRED/DEL_TREE` | 扩展名写错一位即删数据文件；静默失败难察觉 | 换 PowerShell 白名单版（显式目录+扩展名+`-WhatIf` 预演）；或保留 BAT 但加二次确认 | 是 |
| R-05 | 运维 | 备份脚本双版本并存：在用 `backup_db.ps1`（15 日+2 周） vs 旧 `g22_db_backup.ps1`（17 库、无周分支） | **中** | 两脚本源码 + `E09_schtasks.txt`（`G22_DB_DailyBackup`=Disabled，动作走旧脚本） | 手跑旧版会得到"17 库"错误预期、覆盖 `backup.log` 口径；误以为"少备了 2 个库" | 旧脚本移入 `_deprecated` 或加 `.disabled`；在 `05_Tools` 写明唯一在用的是 `backup_db.ps1` | 是 |
| R-06 | 运维 | 危险入口在位：`工具\删除服务.bat`（`sc delete`）、`网关\moint.bat`（厂商看门狗 `monitor.exe` 无限循环） | **中** | `E06_bat_status.txt`、G22-450 `RoleClass`（`OBSOLETE_MAINT`/`VENDOR_WATCHDOG`） | `sc delete` 误跑可移除服务注册；`moint.bat` 与"不要看门狗"策略冲突，可能反复拉起已停进程 | 两文件加 `.disabled` 后缀或移入 `_deprecated`；保留内容不删 | 是 |
| R-07 | 系统 | C 盘仅剩 5.5 GB（97.1 GB 总） | **中** | REPORT §2.1 | Windows/Temp/更新易撑爆；SQL Server 临时文件或日志可致服务异常 | 清理 C 盘（`%TEMP%`、旧更新缓存、日志截断），或迁移 SQL 备份临时目录 | 是 |
| R-08 | 恢复 | 客户端备份停在 **1.2.74**（2026-12-03），现役 **1.5.85** | **高** | `E11_client_version.txt` + 备份 `安装说明.txt` | 离线恢复只能回到 12-03；到现役需在线更新链路（IIS/`dl.ashx`）可用，链路故障时无法自举 | 在稳定版本点重打 1.5.x 全量包（4 卷 + SHA256SUMS + 安装说明） | 是 |
| R-09 | 安全 | `Production\server_gmsecret` 非提升会话不可读（内容与 ACL 均 denied） | **中** | `E03b` BLOCKED 2 条 | 权限与内容是否合规**未知**（可能含密码/凭据） | 在获授权下用提升会话单点取证，仅记录不修改 | 是 |
| R-10 | 备份 | 客户端包"可解压可启动"未验证（仅外层哈希 + 清单一致性） | **中** | REPORT §8 NOT TESTED | 哈希对 ≠ 能装能跑；损坏包会在真正恢复时暴露 | 在隔离目录解压到临时盘做一次"解压 + 启动器自检"，不改现役目录 | 是 |
| R-11 | 运维 | `G22_内存采样` Disabled 且 `LastTaskResult` 为失败码；`G22CleanBinOnce` 一次性任务留在任务库 | **低** | `E09_schtasks.txt` | 内存趋势无数据；一次性任务残留造成"看起来还在跑"的误判 | 明确停用原因并记录；一次性任务可保留（无害） | 否（仅记录） |
| R-12 | 数据 | 12-23 21:05 Production 根 47 项被整体清空，发起者 UNKNOWN | **严重** | G22-447 REPORT（`$RECYCLE.BIN\S-1-5-18` 已空、`fsutil usn readjournal` 需管理员） | 同类事件可再发；无审计轨迹 | 打开对象访问审计（SACL）或启用 USN 保留 + 定期导出；**本轮不做** | 是 |
| R-13 | 结构 | Junction 自指 8 处 + `D:\g22\_newshop\server` → Production（同一物理目录） | **中** | G22-451 结论 + 本轮路径核验 | 备份/扫描若按"两个目录"处理会重复计数；"用 `_newshop` 备份到 `Production`"等于自覆盖 | 备份脚本显式排除 Junction；文档统一写"Production 是唯一物理位置" | 否（已登记） |
| R-14 | 备份 | DB 备份全在 D 盘同一物理盘（`03_Project_Memory\_backups\db` + `01_Server\Server_Backups\_backups\db`） | **高** | `E08_db_backup_20261229.csv`、`E05` | 盘毁则库备份与生产同亡 | 至少一份落到第二块物理盘/外置盘（不落云同步根） | 是 |
| R-15 | 运维 | 全中心 306 支 BAT/CMD 分散在备份区/仓库/历史快照，搜索命中率高 | **低** | REPORT §4.1 | 容易被误点历史快照里的同名 BAT（如 `G22-330_repo_server_root_before` 的 21 支） | 备份区 BAT 加 `.bak` 后缀或移入 `_archive`；只保留 `Production` 根为可执行区 | 是 |

## 分级汇总

| 等级 | 条数 | ID |
|---|---:|---|
| 严重 | 2 | R-02、R-12 |
| 高 | 4 | R-01、R-03、R-08、R-14 |
| 中 | 7 | R-04、R-05、R-06、R-07、R-09、R-10、R-13 |
| 低 | 2 | R-11、R-15 |

> 等级是本轮按"能否导致不可恢复 + 影响面"的定性判定，非量化评分；每条都能回溯到 `evidence/` 下的具体文件。
