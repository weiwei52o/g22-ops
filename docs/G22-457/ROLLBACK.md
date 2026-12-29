# G22-457 回滚说明（ROLLBACK）

## 0. 先说结论

**本轮对生产环境零写入**，因此不存在「生产文件回滚」这件事。需要回滚的只有两类东西：

1. **数据层**：本轮新增的三条台账条目（追加型），回滚方式只能是**追加勘误**，不能删除、不能改号。
2. **代码层**：本轮在 `g22-ops` 仓库新增的 `docs/G22-457/` 与一个提交/一个 tag，回滚用 `git revert` 造新提交，**不 reset、不 force、不移动既有 tag**。

## 1. 生产文件：无需回滚（附证明）

| 对象 | 本轮状态 | 证明 |
| --- | --- | --- |
| `GameServer64_ch1\...\enternpc\youyou.mint` | 13,880 B / `91377D44…62FEF`（与 456 交付一致，未再改） | `E04`、`check.ps1` 第 5 组断言 |
| `GameServer64_house\...\enternpc\youyou.mint` | 13,880 B / `91377D44…62FEF` | `E04`、`check.ps1` |
| `GameServer64_ch1\data\db\itemdb.xml` | 前缀 `94B0E7FCA750`（未改） | `E08`、`check.ps1` |
| `470_SQ.pack` | 433,536,262 B / `126FE3C8…F016A`（未改） | `E12`、`check.ps1` |
| `gfx1_SQ.pack` / `gfx2_SQ.pack` | 3,676,964,215 / 1,397,780,876 B（未改） | `E10`、`E11`、`check.ps1` |
| `Production` 目录 | 仍为非 Git 仓库；`D:\g22\_newshop\server` 仍为 Junction → Production | `check.ps1` |
| ACL / 数据库 / 计划任务 / 天翼云盘 | 未触碰 | 本轮无任何写动作；`check`/`selfcheck` 校验脚本内无相应命令 |

## 2. 台账层回滚（追加勘误，不删不改号）

若复核认定本轮某条登记有误，正确做法是：

1. `mem.ps1 log -Type fix -TaskId 'G22-457' -Title '…勘误说明…'` 追加一条 FIX，明确「哪一条编号、哪一字段、改成什么、依据什么证据」。
2. **不修改** `CHG-20261229-001` / `FAIL-20261229-001` / `TEST-20261229-001` 原文，不改号，不删行。
3. 若涉及指纹登记错误，用 `mem.ps1 hash -Path <文件>` 重新登记并在 `-Note` 写清勘误来源。
4. 依据：SKILL 侧「追加不覆盖」「失败即记录、不隐藏」两条纪律；`07_文件版本与SHA256_历史存档.md` 与 `_registry\hashes_archive.jsonl` 只增不删。

> 特别提示：本轮**没有**清空或重算历史哈希文件，也没有删除任何 `.guardtmp` 或「冲突文件」副本（这些属 12-27 云同步遗留，不得清理）。

## 3. 代码层回滚（Gitea / GitHub）

```powershell
# 前置：git 不在 PATH，必须全路径
$git = 'C:\Program Files\Git\cmd\git.exe'

# 1) 撤销本轮提交（生成反向新提交，历史保留）
& $git -C D:\G22_CENTER\04_Repository\g22-ops revert --no-edit <本轮提交SHA>

# 2) 推送（先 Gitea 权威，再 GitHub 只读镜像）
& $git -C D:\G22_CENTER\04_Repository\g22-ops push origin main
& $git -C D:\G22_CENTER\04_Repository\g22-ops push github main
```

规则：

- **只能用 `revert`**。禁止 `reset --hard`、`push --force`、`commit --amend`、`rebase`。
- **tag 只新增不移动**：本轮新建 `g22-457-final`（若需改版则 `g22-457-final-r1`、`-r2`…）；`g22-456-final`、`g22-456-final-r1` 以及 450/452/453/454/455 全部既有 tag **一律不得移动、不得覆盖、不得删除**。
- `revert` 后如需重新交付，必须**新提交 + 新 tag**，不复用旧 tag 名。
- `docs/G22-457/CHECK.log` 在 `.gitignore` 第 61 行 `*.log` 的吞没范围内，**必须 `git add -f`**，否则不进仓库。

## 4. 不可回滚项（客观事实）

- 台账三条编号一旦写入 `events.jsonl` 即为历史事实，无法真正「撤销」，只能追加勘误。
- 本轮产生的证据文件（`evidence\E01`–`E13`）是采集时点的快照，若日后生产被改动，证据本身不会随之更新——复核时必须按文件里的 SHA256 判断「当时是什么状态」。

## 5. 回滚后必须做的事

1. 重跑 `scripts\check.ps1` 与 `scripts\selfcheck.ps1`，退出码必须 `0`。
2. 重算 `SHA256SUMS.txt`（若动了任何交付文件）。
3. 在 `CHECK.log` 追加一段回滚后的复跑记录（append-only，不覆盖历史段）。
4. 推送后核对三端 `main` SHA 一致（本地 / Gitea / GitHub），并把回执写进 `CHECK.log`。
