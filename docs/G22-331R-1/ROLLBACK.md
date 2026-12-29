# G22-331R-1 ROLLBACK

本任务的写操作只有一处落在 `07_Deploy` 之外：**新增** `D:\G22_CENTER\05_Tools\Scripts\_tools\watch_ch01.ps1`。其余改动都在仓库（`tools\watch_ch01.ps1`、三个文档、`docs\G22-331R-1\`）。

## 1. 回滚目标态（三种，按需选）

| 场景 | 目标态 | 命令 | 已演练 |
| --- | --- | --- | --- |
| R1 撤销生产落位（回到"文件不存在"） | `05_Tools\Scripts\_tools\` 恢复为 25 文件、无 `watch_ch01.ps1` | `pwsh -NoProfile -File "D:\G22_CENTER\07_Deploy\G22-331R-1\scripts\rollback_331R1.ps1" -Apply` | `S1`（沙箱）通过，`S3`（生产 dry-run 不改动）通过 |
| R2 撤销脚本代码改动（回到 12,396 B 旧版） | `tools\watch_ch01.ps1` 字节还原为 `1874736B…` | `Copy-Item "…\07_Deploy\G22-331R-1\BACKUP\watch_ch01.ps1_before" "…\g22-ops\tools\watch_ch01.ps1" -Force`（或 `08_Original_Backups\G22-331R-1_before\watch_ch01.ps1`） | 备份件哈希已核（`C-26`） |
| R3 撤销文档改动 | `README.md` / `TASKS.md` / known-issues 回到 `eb6edc6` 版本 | `git -C D:\G22_CENTER\04_Repository\g22-ops checkout eb6edc6 -- server_root/_deprecated/README.md TASKS.md "docs/known-issues/01-已知问题登记表.md"` | 改前/改后哈希见 `evidence\E07_DOC_BEFORE_HASHES.txt` |

注意：R3 的 `checkout` 只取文件内容，不改分支指针、不重写历史。

## 2. 生产回滚的可恢复性验证（不是嘴上说）

`tests\rehearse_rollback_331R1.ps1` 在 `%TEMP%` 沙箱里跑了三条：

- `S1`：沙箱目录只放落位件、无备份 → `rollback -Apply` 后文件消失，退出码 0。
- `S2`：沙箱放落位件 + 一份 `watch_ch01.ps1.bak_*` → `rollback -Apply` 后字节还原，哈希等于备份件（即旧版 `1874736B…`）。
- `S3`：对**生产**跑 dry-run（不带 `-Apply`）→ 退出码 0 且生产文件哈希前后不变。

日志：`logs\REHEARSE_ROLLBACK_331R1.log`（PASS=6 FAIL=0）。

## 3. 回滚后需要一并注意的事

1. `apply_331R1.ps1` 默认 DRY-RUN；若将来重新落位，先把当前文件备份成 `BACKUP\watch_ch01.ps1.bak_<时间戳>`，回滚脚本会自动优先还原该备份（`FILTER 'watch_ch01.ps1.bak_*'`；历史原件 `watch_ch01.ps1_before` 不会误当备份使用）。
2. `D:\g22\_tools` junction 未动（仍是 → `05_Tools\Scripts\_tools`），所以 R1 之后旧路径再次失效——这与任务前状态一致，不是新增缺陷。
3. 旧入口 `10_频道进度监视.bat` 从未回填生产，任何回滚都无需、也不应恢复它。
4. 回滚不涉及数据库、`youyou.mint`、`shangdian.mint`、ItemDB、客户端、任何服务端进程。

## 4. 生产零副作用基线（回滚时可用于对拍）

`evidence\E06_PROD_P_HASHES.txt`：P-11..P-19 九项在任务期全 `SAME`。若回滚后要确认"没碰到游戏数据"，重跑 `scripts\capture_evidence.ps1` 再比一次即可。
