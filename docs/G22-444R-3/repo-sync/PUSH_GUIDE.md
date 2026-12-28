# G22-444R-3 离线同步说明（repo-sync）

## 1. 本次提交

| 项 | 值 |
|---|---|
| 仓库 | `g22-ops`（Gitea Private 权威 / GitHub Public 只读镜像） |
| 分支 | `main` |
| 主体提交 | `5f6882c61d10d8caf1f50eb64dba06d3b3f38d79`（`docs/G22-444R-3/` 42 个文件） |
| 追加提交 | `b47c7f63aec2d01befc875c122db22ec02b005dc`（repo-sync/PUSH_GUIDE.md） |
| 勘误提交 | `7b91f78f741b4534694cb7bf4a3dcaf6740983cc` / 本条说明的修订提交（见 `git_receipt.txt`） |
| 父提交 | `27e85a47af64bb8ce97fb40a2e6dce0cb35647a5`（G22-444R-2 定稿） |
| 内容 | 报告 1 + 文档 8 + 候选代码 7 + 证据 19 + 门禁 4 + 清单 3 |
| 不含 | `sandbox\`（测试现场）、bundle 实体（见 §4） |

## 2. 用 bundle 恢复到另一台机器

```powershell
& 'C:\Program Files\Git\cmd\git.exe' clone -b main D:\G22_CENTER\04_Repository\g22-ops g22-ops-restore
& 'C:\Program Files\Git\cmd\git.exe' -C g22-ops-restore bundle verify <bundle路径>\g22ops-444r3.bundle
& 'C:\Program Files\Git\cmd\git.exe' -C g22-ops-restore fetch <bundle路径>\g22ops-444r3.bundle main:refs/remotes/bundle/main
& 'C:\Program Files\Git\cmd\git.exe' -C g22-ops-restore checkout -B from-bundle refs/remotes/bundle/main
```

bundle 是**增量包**（`27e85a4..5f6882c`，120,660 B），前置提交 `27e85a4` 必须在目标仓库已存在；`bundle verify` 会打印 `The bundle requires this ref` 并核对。

## 3. 校验（离线也能做）

```powershell
Get-FileHash <bundle路径>\g22ops-444r3.bundle -Algorithm SHA256
```

交付根 `MANIFEST.csv` / `SHA256SUMS.txt` 可对 38 个交付文件逐条核验。

## 4. bundle 的存放位置（重要）

`.gitignore` 第 94 行 `*.bundle` 使 bundle **不入仓库**（444R-2 同样只有 `PUSH_GUIDE.md` 入库，`git ls-files` 已核）。bundle 实体只存在于交付目录：

```
D:\G22_CENTER\07_Deploy\G22-444R-3\repo-sync\g22ops-444r3.bundle
```

需要离线搬运时直接取该文件；仓库内 `docs/G22-444R-3/repo-sync/` 仅有本说明。

## 5. 边界

- 本目录与 `sandbox\` 均**不入** MANIFEST（`selfcheck.ps1` 有断言）；
- 未改 Git 历史、未 force push；GitHub 侧为只读镜像，同步延迟 5–8 分钟，核验在 Linux 侧 `git ls-remote --heads` 做。
