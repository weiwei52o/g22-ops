# G22-462｜提交链与三端一致性记录

- 仓库：`D:\G22_CENTER\04_Repository\g22-ops`（分支 `main`）
- 远端：`origin` = `http://192.168.1.2:3000/wenwen/g22-ops.git`（Gitea，内网）；`github` = `https://github.com/weiwei52o/g22-ops.git`（公开镜像）
- 提交方式：**普通新增提交**（`add` / `commit` / `push`），全程未使用 `--force`、`--amend`、`rebase`、`reset`；未新建、未移动、未推送任何 tag（核对时 tag 总数 30，与起点一致）

## 提交链

| 序 | 提交 | 内容 | Gitea | GitHub | 三端一致 |
|---|---|---|---|---|---|
| C0 | `93c591f` | 起点（G22-461 收尾） | — | — | 基准 |
| C1 | `e3759c5` | 20 个文件：REPORT / OPEN_ISSUES / NEXT_FIX_PLAN / BLOCKED_ITEMS / EVIDENCE_MANIFEST / SHA256SUMS / evidence×11 / tools×3 | ✅ | ✅ | True |
| C2 | `6b044a6` | `CHECK.log`（`*.log` 被 .gitignore 忽略，用 `git add -f` 纳入） | ✅ | ✅ | True |
| C3 | `6f1cf74` | `logs/` 回执三件（`push_gitea.txt`、`push_github.txt`、`final_three_end.txt`，同样 `-f` 纳入） | ✅ | ✅ | True |
| C4 | `c60e47d` | `logs/final_three_end.txt` 更新（C1–C3 逐条 equal=True） | ✅ | ✅ | True |
| C5 | 本次 | `COMMIT_CHAIN.md` + `CHECK.log` 两轮双检（PASS1 提交前 / PASS2 推送后，FAIL=0）+ `tools/selfcheck.ps1` S6 判定收窄 | ✅ | ✅ | 推送后 ls-remote 复核见交付目录 `logs/final_three_end_last.txt` |

## 推送回执（原文）

C1（`93c591f..e3759c5`）：

```
To http://192.168.1.2:3000/wenwen/g22-ops.git
   93c591f..e3759c5  main -> main
To https://github.com/weiwei52o/g22-ops.git
   93c591f..e3759c5  main -> main
```

C2（`e3759c5..6b044a6`）：

```
To http://192.168.1.2:3000/wenwen/g22-ops.git
   e3759c5..6b044a6  main -> main
To https://github.com/weiwei52o/g22-ops.git
   e3759c5..6b044a6  main -> main
```

C3（`6b044a6..6f1cf74`）：

```
To http://192.168.1.2:3000/wenwen/g22-ops.git
   6b044a6..6f1cf74  main -> main
To https://github.com/weiwei52o/g22-ops.git
   6b044a6..6f1cf74  main -> main
```

C4（`6f1cf74..c60e47d`）：

```
To http://192.168.1.2:3000/wenwen/g22-ops.git
   6f1cf74..c60e47d  main -> main
To https://github.com/weiwei52o/g22-ops.git
   6f1cf74..c60e47d  main -> main
```

## 三端核对方法（可复核，只读）

```powershell
$git='C:\Program Files\Git\cmd\git.exe'; $repo='D:\G22_CENTER\04_Repository\g22-ops'
& $git -C $repo rev-parse HEAD
& $git -C $repo ls-remote origin refs/heads/main
& $git -C $repo ls-remote github refs/heads/main
```

- 每个提交推送后都执行一次上述比对，全部 `equal = True`。
- 最后一次（C5）推送后的比对结果写在交付目录 `D:\G22_CENTER\07_Deploy\G22-462\logs\final_three_end_last.txt`（自引用限制：提交自身无法把「自己推送之后的核对」写进自己）。

## 工作区状态

- 除本目录外，`git status` 只剩 1 个**与本任务无关的历史未跟踪文件**：`tools/watch_ch01 的冲突文件 2026-12-27 19：37：14.557948.ps1`。本轮**未添加、未删除、未修改**它。
- 仓库内 `docs/G22-461*`、`docs/G22-419`、`docs/G22-422`、`docs/G22-431*` 等既有交付**零改动**（本提交链只新增 `docs/G22-462/**`）。
