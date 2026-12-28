# G22-444R-5 · 回滚说明（ROLLBACK）

## 1 · 本轮改动了什么

**正式生产零写入。** 本轮（R-5）只在下列位置**新增文件**，全部位于部署暂存区：

| 位置 | 内容 | 性质 |
| --- | --- | --- |
| `D:\G22_CENTER\07_Deploy\G22-444R-5\` | 5 份交付件 + 5 个只读脚本 | 新建目录 |
| `D:\G22_CENTER\07_Deploy\G22-444R-5\evidence\` | 26 件只读快照 | 新建子目录 |

**未改动**（可逐项复验）：
- 正式 `ledger_guard.ps1` / `ledger_snapshot.ps1` / `ledger_write.ps1`
- 正式台账 `03_Project_Memory\01_当前项目状态.md`、`02/03/05/08/09_*.md`、`每日工作日志\2026-12-28.md`
- 正式知识档案 `D:\g20s2\docs\G20魔改知识档案.md`
- 正式 `_registry`（`events.jsonl`、`hashes.json`；`txn_journal.jsonl`/`id_reservations.jsonl` 未创建）
- 8 个正式 `.guardtmp`（未删、未移、未清理）
- ACL（未新增/未修改/未删除任何 ACE，未执行 `-FsUnlock`）
- `mem.ps1` 及任何读者入口（未迁移、未修改）
- Git（未提交、未推送、未改历史；工作区仅保留既存未跟踪文件）
- 服务（未启停）、数据库（未操作）、保护账号 1111/123123（未触碰）

## 2 · 回滚动作（如需撤销本轮产物）

```
# 1) 先确认生产未被本轮影响（应全部 MATCH=True）
pwsh -NoProfile -File "D:\G22_CENTER\07_Deploy\G22-444R-5\R5_check.ps1" -VerifyOnly

# 2) 直接删除本轮暂存目录（唯一回滚动作）
Remove-Item -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-444R-5' -Recurse -Force
```

- 删除本目录**不会**影响任何正式文件；也不影响 R-4 包（`…\G22-444R-4\`）与仓库副本（`…\04_Repository\g22-ops\docs\G22-444R-4\`）。
- 本目录**不在** Git 仓库内（仓库根为 `04_Repository\g22-ops`），故无需 Git 回滚。

## 3 · 回滚后必须复核的不变量

| 项 | 期望值 |
| --- | --- |
| `01_当前项目状态.md` | 751,193 B / `8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0` |
| `G20魔改知识档案.md` | 2,414,466 B / `00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF` |
| `_registry\events.jsonl` | 4,338,858 B / `75C0E7DC1F2C3ABEEE991018BA603E8D2F8FB45C80885360171B586E5ADF80FE` |
| `ledger_guard.ps1` | 8,786 B / `38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D` |
| `ledger_snapshot.ps1` | 9,122 B / `2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86` |
| `ledger_write.ps1` | 2,741 B / `F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717` |
| `.guardtmp` | COUNT=8 / BYTES=7,774,745 |
| 双端 Git main | `43f0c6e2762f8f025e67a72b2a65f858d76643d0`（local = Gitea = GitHub） |

## 4 · 禁止的回滚方式

- **不要**用"恢复 R-4 备份覆盖正式台账"来回滚本轮——本轮没有写过正式台账，覆盖只会造成真实损失。
- **不要**为"清理痕迹"删除任何 `.guardtmp`（那是 B-06 的独立窗口事项，且现权限下删除会被 DENY 拒）。
- **不要**用 `git reset`/`push -f` 处理本轮产物（本轮无提交）。
