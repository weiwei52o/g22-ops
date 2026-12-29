# G22-453 ROLLBACK（G22-453R 补正版）

本轮回滚的**唯一对象是文档提交**，不涉及生产、ACL、数据库、服务、云盘。
G22-453 的补正轮（453R）不推翻历史提交，只在其上**新增提交 + 新增 tag**。

## 1. 本轮（G22-453 + 453R）改动了什么

| 类型 | 内容 | 可逆性 |
|---|---|---|
| 新增目录 | `D:\G22_CENTER\07_Deploy\G22-453\`（5 份文档 + `evidence/` 13 件 + `scripts/` 4 支 + `CHECK.log`） | 可整目录移除（不影响生产） |
| 新增 Git 提交 | `docs/G22-453/**` 入仓（含 `CHECK.log`，共 2 次提交 + 453R 收口提交） | 可 `git revert` |
| 新增 tag | 最终 tag = **`g22-453-final-r7`**（指向 453R 最终收口提交） | 保留不动；**不移动、不覆盖** |
| 历史 tag（**不得移动/覆盖**） | `g22-453-final`（首次交付）、`g22-453-final-r1`、`g22-453-final-r2`、`g22-453-final-r3`、`g22-453-final-r4`、`g22-453-final-r5`、`g22-453-final-r6` | 一律原地保留 |
| 未改动 | Production 任何文件、ACL、DB、服务、启动脚本、既有 G22-450/452 系列 tag | — |

## 2. 实际提交链（与本文件的回滚说明逐条对应）

| 顺序 | 提交 | 说明 | 对应 tag |
|---|---|---|---|
| 0 | `cea09dd` | G22-452R-3 收口基线 | `g22-452-final-r3-1` |
| 1 | `a7da758` | docs(G22-453) 首次交付（5 文档 + 13 证据 + 3 脚本） | `g22-453-final` |
| 2 | `2d2234f` | selfcheck 锚定附注 tag 对象 + 日志退出码断言 | `g22-453-final-r1` |
| 3 | `676d14f` | selfcheck 计划任务逐名基线 10 条 + Join-Path 修正 | `g22-453-final-r2` |
| 4 | `4d1b6ca` | selfcheck 自匹配排除 + GitHub API 缓存穿透重试 | `g22-453-final-r3` |
| 5 | `8d8d023` | 453R 首收口：CHECK.log 入仓、四份文档口径补正、seal.ps1 新建、22 项 sums 重算 | `g22-453-final-r4` |`r`n| 6 | `e110d95` | selfcheck 目标 tag 同步 r5、REPORT 门禁数字对齐 | `g22-453-final-r5` |`r`n| 7 | `66cd74c` | 旧 tag 断言聚合为 1 条、selfcheck 20 断言、seal 新建 | `g22-453-final-r6` |`r`n| 8 | **453R 最终收口提交** | 证据总字节笔误更正（222,061→221,767）、目标 tag 同步 r7、封版校验 | **`g22-453-final-r7`** |

- 上表 1–4 的 SHA 为已落地事实；第 5 行的确切 SHA 以 `git rev-parse HEAD`、`CHECK.log` 的 `SEAL` / `GIT RECEIPT` 段为准，**本文件不预填可能变化的 SHA**。
- 每轮修正都是**普通新提交**，未使用 `--amend` / `rebase` / `reset --hard` / `--force` / `tag -f`；被修正的旧 tag 全部原地保留，作为"当时判定"的历史节点。

## 3. 撤回方式

### 3.1 只撤 Git 侧（推荐）

```
& 'C:\Program Files\Git\cmd\git.exe' -C D:\G22_CENTER\04_Repository\g22-ops revert --no-edit <收口提交号>
& 'C:\Program Files\Git\cmd\git.exe' -C D:\G22_CENTER\04_Repository\g22-ops push origin main
& 'C:\Program Files\Git\cmd\git.exe' -C D:\G22_CENTER\04_Repository\g22-ops push github main
```

- 产生一个**新的** revert 提交，历史保留，所有既有 tag 不动。
- **禁止**：`reset --hard`、`push --force`、`tag -f`、`rebase`、`amend`。
- 若只需废弃 453R 的文档补正而保留首次交付，则 revert **仅第 5 个提交**，前 4 个保持不变。

### 3.2 同时撤本地目录

```
Remove-Item -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-453' -Recurse -Force
```

- 仅在该目录**只含本轮产物**时执行；执行前用 `Get-ChildItem -Recurse -File | Measure-Object` 核对件数 = 文档 5 + evidence 13 + scripts 4 + SHA256SUMS + CHECK.log。
- 若目录内出现非本轮文件（例如幽幽放入了批注），**只删本轮文件，不删整目录**。

### 3.3 tag 处理（不可移动原则）

- `g22-453-final`、`-r1`、`-r2`、`-r3`、`-r4`、`-r5`、`-r6`、`-r7` **全部保留在原指向**，即便其中某个 tag 锚定的是后来被补正的版本——它们记录的是"当时的判定"，删或移都会破坏审计链。
- 若需标注"某版已撤回"，**新建** `g22-453-final-reverted`（指向 revert 提交）；**不得**移动任何既有 tag，**不得**对既有 tag 执行 `tag -f` 或 `push --force`。
- 后续再有补正，一律新建 `g22-453-final-r8/r9…`，编号单调递增。

## 4. 不该回滚的情形

- 报告里出现**结论层面的错误**（例如把 BLOCKED 写成 PASS）→ **不回滚**，按 `G22-452R` 范式：新建提交 + 新 tag（`g22-453-final-r8`）+ 追加勘误段，保留原结论与改正过程。
- 证据文件本身有误（哈希算错）→ 重算并在 `EVIDENCE_MANIFEST.md` 追加"更正记录"，不覆盖原行。

## 5. 回滚后必须复核

1. `git log --oneline -3` 能看到 revert 提交；
2. `git ls-remote origin refs/heads/main`、`… github …` 与本地 HEAD 一致；
3. `g22-453-final`、`-r1`～`-r7` 指向均未变（逐条 `git rev-parse <tag>` 对照）；
4. Production 5 项保护哈希仍 MATCH（`evidence/E04_protected_hashes.txt` 可复核）；
5. 未产生任何生产写入、未启停服务、未操作云盘、未启动任何测试实例。
