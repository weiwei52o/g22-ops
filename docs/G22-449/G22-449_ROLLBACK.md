# G22-449 回滚方案（ROLLBACK）

## 0. 前提

本任务原则上只读：**未修改生产目录、未修改客户端、未改 ACL、未启停服务、未触碰 1111/123123、未执行 `-FsUnlock`、未登录云盘**。
实际写入仅两处，均为本任务新建：

1. 交付/取证目录 `D:\G22_CENTER\07_Deploy\G22-449\`（9 份交付 + evidence + scripts + work）
2. 独立暂存目录 `D:\G22_ARCHIVE_STAGING\G22-449\`（`recovered\` 9 件恢复副本 + `include_9.txt` + 空壳 `extract_tmp`）

以及仓库内新增 `docs/G22-449/`（提交后）。

## 1. 回滚目标

把本任务新增的一切移除，使磁盘状态回到 2026-12-28 任务开始前：生产零改动、归档母本零改动、无新增暂存副本。

## 2. 回滚步骤（需幽幽授权后执行）

```powershell
# ① 删除交付目录（连同 evidence/scripts/work）
Remove-Item -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-449' -Recurse -Force

# ② 删除独立暂存目录（含 9 件恢复副本）
Remove-Item -LiteralPath 'D:\G22_ARCHIVE_STAGING\G22-449' -Recurse -Force

# ③ 仓库回滚（仅删除本轮提交的目录，不改历史）
& 'C:\Program Files\Git\cmd\git.exe' -C 'D:\G22_CENTER\04_Repository\g22-ops' rm -r --cached docs/G22-449
Remove-Item -LiteralPath 'D:\G22_CENTER\04_Repository\g22-ops\docs\G22-449' -Recurse -Force
& 'C:\Program Files\Git\cmd\git.exe' -C 'D:\G22_CENTER\04_Repository\g22-ops' commit -m "revert: G22-449 交付回滚"
& 'C:\Program Files\Git\cmd\git.exe' -C 'D:\G22_CENTER\04_Repository\g22-ops' push origin main
& 'C:\Program Files\Git\cmd\git.exe' -C 'D:\G22_CENTER\04_Repository\g22-ops' push github main
```

> 回滚**禁止** force push / 改写历史；用新增 revert 提交保持三端可追溯。

## 3. 绝对不能回滚/删除的对象

| 对象 | 原因 |
|---|---|
| `D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part0*.rar` | 母本归档，9 件原件的**唯一可证副本**，只读引用，任何情况下不得修改/删除/移动 |
| `D:\G22_CENTER\01_Server\Production\*` | 生产目录，本任务零写入 |
| `D:\G22_CENTER\07_Deploy\G22-447\`、`G22-448\` | 前序任务已交付证据，本任务只读取证 |
| 6 个保护文件（台账 md、知识档案 md、events.jsonl、ledger_guard/snapshot/write.ps1） | 保护不变量，哈希须保持 MATCH |

## 4. 意外写入的应急处置

若发现任何**生产目录、归档母本、客户端目录**被本任务意外改动：

1. **立即停止**后续所有写操作，不做二次修改；
2. 记录：时间、完整路径、操作命令、文件字节数、SHA256、以及改动前后的 mtime；
3. 生产文件若被覆盖：使用 `D:\G22_CENTER\07_Deploy\G22-416\backup\` 或 `Server_Backups\_backups\` 中同等哈希备份回填，回填后重算哈希并写入 CHECK.log；
4. 母本归档若被改动：立即登记被改卷名与哈希差，**不要**用任何重建件覆盖，交由幽幽决定；
5. 保留现场（不删除任何中间文件），提交事故说明后再谈恢复。

## 5. 回滚后的验收

- `D:\G22_CENTER\07_Deploy\G22-449` 与 `D:\G22_ARCHIVE_STAGING\G22-449` 均不存在；
- 生产根 9 项仍不存在（与任务前一致）；
- 6 个保护文件哈希 = 基线（MATCH）；
- 母本 3 卷 SHA256 仍为：`FC36D43A…6B0E42` / `F3C4D347…418CF2` / `65D486BB…A81B86`；
- Git 工作区干净，仅剩既存未跟踪文件 `tools/watch_ch01 的冲突文件 2026-12-27 19：37：14.557948.ps1`（不删不提交）。
