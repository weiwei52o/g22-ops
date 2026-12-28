# G22-450｜回滚与边界（ROLLBACK）

- 生成：2026-12-28 20:57:34
- 结论：**本任务为只读调查，生产侧没有任何可回滚的变更**（零写入、零部署、零启停、零 ACL 修改、零 BAT 恢复）。

---

## 1. 本轮实际写入了什么

仅写入两处，均在任务自有目录内：

| 位置 | 内容 | 是否可整体删除 |
|---|---|---|
| `D:\G22_CENTER\07_Deploy\G22-450\` | REPORT/BAT_INVENTORY/HISTORY_COMPARISON/ROOT_CAUSE/RESTORE_PLAN/ROLLBACK/CHECK.log + `evidence\` + `scripts\` + `work\` | 是（删除不影响生产） |
| `D:\G22_CENTER\04_Repository\g22-ops\docs\G22-450\` | 上述交付的仓库副本（Git 提交） | 是（`git revert` 该提交） |

**没有**在 `01_Server\Production`、`05_Tools`、`02_Client`、`D:\G22_ORIGINAL_ARCHIVE`、`D:\G22_ARCHIVE_STAGING\G22-449\recovered` 写入任何字节。

---

## 2. 回滚操作（只在需要撤销本任务交付时使用）

### 2.1 撤销 Git 提交

```powershell
$git='C:\Program Files\Git\cmd\git.exe'
cd D:\G22_CENTER\04_Repository\g22-ops
& $git revert --no-edit <G22-450 提交号>     # 生成反向提交，不改写历史
& $git push origin main
& $git -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 push github main
```

禁止：`push --force`、`reset --hard` 后强推、改写既有提交历史。

### 2.2 撤销本地交付目录

```powershell
Remove-Item -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-450' -Recurse -Force
```

（建议先确认无其它任务引用该目录中的哈希清单。）

---

## 3. 明确禁止回滚的对象

| 对象 | 原因 |
|---|---|
| `D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01–03.rar` | 原版母本三卷，SHA256 已登记，任何删除/重打包都不可逆 |
| `D:\G22_ARCHIVE_STAGING\G22-449\recovered\`（9 ZIP） | G22-449 的唯一恢复件，未回填生产；删除即永久失去该次找回结果 |
| `D:\G22_CENTER\01_Server\Production\` 任何文件 | 生产运行目录 |
| `D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_*.ps1` | 台账/记忆门禁脚本，属保护对象 |
| `D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md`、`D:\g20s2\docs\G20魔改知识档案.md` | 保护哈希对象，本轮未改，也不得用本任务任何产物覆盖 |
| 账号 1111 / 123123 相关数据 | 保护账号 |
| `05_Tools\Scripts\_tools` 现有 24 个文件 | 其中 12 个是 G22-303B 恢复成果，删除会重演历史损失 |

---

## 4. 分阶段方案执行后的回滚边界（供将来参考，当前未执行）

| 阶段 | 动作 | 回滚方式 | 风险 |
|---|---|---|---|
| P1 建 L1 基线 | 新增 `_tools\baseline\prod_entry_baseline.csv` | 删除该文件 | 无 |
| P2 9 ZIP 回填 | 生产根新增 9 文件 | 删除新增文件（先确认哈希与清单一致，避免删错） | 314 MB 空间 |
| P3 危险入口处置 | 移动/改名 4 项 | 反向移动回原名（保留原路径登记） | 若有脚本按原路径调用会失败 → 需先全库 grep 引用 |
| P4 ACL 收紧 | `icacls` 改权限 | `icacls /restore`（必须先 `/save`） | 服务写日志失败 → 需停机窗口 |
| P5 L3/L4 钩子 | 接入写入钩子 | 移除钩子、恢复原路径 | 影响所有写入路径 |

---

## 5. 异常处置（若发生意外写入）

1. **立即停止**当前动作，不再叠加新操作；
2. 记录：时间、操作命令、目标路径、操作前/后 SHA256（若未采集，立即补采当前值）；
3. 保留现场：不删除、不覆盖、不移出；
4. 若涉及生产入口，按"仓库同哈希回灌"恢复（S2 为权威源，S3 为一代回退备选）；
5. 在 `CHECK.log` 追加异常段，报告首段标注，等待复核——**不得自行宣布 PASS**。

---

## 6. 与 G22-449/449R 的一致性

- 9 ZIP 哈希以 `D:\G22_CENTER\07_Deploy\G22-449\G22-449_SHA256_MANIFEST.csv` 为唯一权威；
- 母本三卷哈希以 `G22-449\evidence\E07_rar_parts_sha256.csv` 为唯一权威；
- 本轮**不重算、不改写、不替换**这两个登记，只做核对（见 `CHECK.log` 的 `STAGING/ZIP` 与 `RAR` 段）。