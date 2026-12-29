# G22-454｜回滚说明

本任务为**只读调查 + 文档交付**，生产侧零写入、服务零启停，因此"回滚"只需处理**交付文档与 Git 记录**，不涉及 Production、ACL、数据库、启动脚本。

## 1. 回滚范围

| 层面 | 需要回滚吗 | 说明 |
|---|---|---|
| Production 文件 | **否** | 本轮未写/未删/未改任何生产文件（`check.ps1` 第 05 断言逐支比对哈希可证） |
| 服务进程 / 端口 | **否** | 采集时即 0 进程 0 端口，本轮未启停 |
| ACL / 数据库 / 计划任务 | **否** | 未触碰 |
| 天翼云盘 | **否** | 未启动、未登录、未解绑、未同步 |
| 本交付目录 `07_Deploy\G22-454\` | 可整目录移走 | 不影响生产 |
| 仓库 `docs/G22-454/` | 可 `git revert` | 不影响生产 |

## 2. Git 回滚方式（唯一允许的方式）

```powershell
# 1) 查看本轮提交
& 'C:\Program Files\Git\cmd\git.exe' -C D:\G22_CENTER\04_Repository\g22-ops log --oneline -5

# 2) 用普通 revert 反向提交（不改写历史）
& 'C:\Program Files\Git\cmd\git.exe' -C D:\G22_CENTER\04_Repository\g22-ops revert --no-edit <commit>
& 'C:\Program Files\Git\cmd\git.exe' -C D:\G22_CENTER\04_Repository\g22-ops push origin main
& 'C:\Program Files\Git\cmd\git.exe' -C D:\G22_CENTER\04_Repository\g22-ops push github main
```

**禁止**：`git reset --hard`、`git push --force`、`git tag -f`、`git commit --amend`、`git rebase`、移动或覆盖任何既有 tag（`g22-450-final` / `g22-452-final*` / `g22-453-final*` / `g22-454-final`）。

## 3. tag 策略

- 本轮只**新增** `g22-454-final`（以及补正时新增 `g22-454-final-r1`、`-r2`…）。
- **既有 tag 一律不动**：`g22-450-final`、`g22-452-final`/`-r1`~`-r3-1`、`g22-453-final`/`-r1`~`-r7`。
- 回滚文档不改 tag，只追加新提交；若需标记"已回滚"，用新 tag（如 `g22-454-final-rN`）指向回滚提交。

## 4. 单文件回滚（交付文档被复核否定时）

| 文件 | 回滚方式 |
|---|---|
| `REPORT.md` | 按复核意见**定点修订**，旧版另存 `REPORT.md.bak-<时间戳>` 于同目录（不改历史提交） |
| `BAT_INVENTORY.csv` | 重新生成前先备份；重生成后必须 `check.ps1` 第 05 断言仍 PASS（逐支哈希一致） |
| `SHA256SUMS.txt` | 用 `scripts\regen_sha256.ps1` 重算，禁止手写 |
| `CHECK.log` | **只追加，不覆盖**；历史失败记录不得删除 |

## 5. 回滚验收

1. `check.ps1` 全 PASS、退出码 0。
2. `selfcheck.ps1` 全 PASS、退出码 0。
3. 三端（本地 / Gitea / GitHub）main 同 SHA；`git tag -n` 中既有 tag 指向未变。
4. Production 顶层仍 71 项、根 BAT 仍 20 支、逐支哈希与 `BAT_INVENTORY.csv` 一致。
5. 服务进程 0、端口 0（本轮不得因回滚动作启停服务）。
