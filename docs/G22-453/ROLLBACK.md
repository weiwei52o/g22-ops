# G22-453 ROLLBACK

本轮回滚的**唯一对象是文档提交**，不涉及生产、ACL、数据库、服务、云盘。

## 1. 本轮改动了什么

| 类型 | 内容 | 可逆性 |
|---|---|---|
| 新增目录 | `D:\G22_CENTER\07_Deploy\G22-453\`（5 份文档 + `evidence/` 13 件 + `scripts/` 3 支） | 可整目录移除（不影响生产） |
| 新增 Git 提交 | `docs/G22-453/**` 入仓（见 `CHECK.log` 的 `HEAD`） | 可 `git revert` |
| 新增 tag | `g22-453-final`（指向该提交） | 可保留不动；**不移动、不覆盖** |
| 未改动 | Production 任何文件、ACL、DB、服务、启动脚本、既有 tag | — |

## 2. 撤回方式

### 2.1 只撤 Git 侧（推荐）

```
& 'C:\Program Files\Git\cmd\git.exe' -C D:\G22_CENTER\04_Repository\g22-ops revert --no-edit <G22-453 提交号>
& 'C:\Program Files\Git\cmd\git.exe' -C D:\G22_CENTER\04_Repository\g22-ops push origin main
& 'C:\Program Files\Git\cmd\git.exe' -C D:\G22_CENTER\04_Repository\g22-ops push github main
```

- 产生一个**新的** revert 提交，历史保留，旧 tag 不动。
- **禁止**：`reset --hard`、`push --force`、`tag -f`、`rebase`、`amend`。

### 2.2 同时撤本地目录

```
Remove-Item -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-453' -Recurse -Force
```

- 仅在该目录**只含本轮产物**时执行；执行前先 `Get-ChildItem -Recurse | Measure-Object` 确认件数 = 文档 5 + evidence 13 + scripts 3。
- 若目录内出现非本轮文件（例如幽幽放入了批注），**只删本轮文件，不删整目录**。

### 2.3 tag 处理

- 保留 `g22-453-final` 指向原提交（revert 后它仍指向"被撤回的内容"，作为历史节点存在，属正常）。
- 若需标注"已撤回"，**新建** `g22-453-final-reverted` 指向 revert 提交；**不得**移动 `g22-453-final`。

## 3. 不该回滚的情形

- 报告里出现**结论层面的错误**（例如把 BLOCKED 写成 PASS）→ **不回滚**，按 `G22-452R` 的补正范式：新建提交 + 新 tag（`g22-453-final-r1`）+ 追加勘误段，保留原结论与改正过程。
- 证据文件本身有误（哈希算错）→ 重算并在 `EVIDENCE_MANIFEST.md` 追加"更正记录"，不覆盖原行。

## 4. 回滚后必须复核

1. `git log --oneline -3` 能看到 revert 提交；
2. `git ls-remote origin refs/heads/main`、`… github …` 与本地 HEAD 一致；
3. `g22-453-final` 指向未变；
4. Production 5 项保护哈希仍 MATCH（`evidence/E04_protected_hashes.txt` 可复核）；
5. 未产生任何生产写入、未启停服务、未操作云盘。
