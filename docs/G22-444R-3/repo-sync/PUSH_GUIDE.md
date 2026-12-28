# G22-444R-3 离线同步说明（repo-sync）

## 1. 本次提交

| 项 | 值 |
|---|---|
| 仓库 | `g22-ops`（Gitea Private 权威 / GitHub Public 只读镜像） |
| 分支 | `main` |
| 提交 | `5f6882c61d10d8caf1f50eb64dba06d3b3f38d79` |
| 父提交 | `27e85a47af64bb8ce97fb40a2e6dce0cb35647a5`（G22-444R-2 定稿） |
| 内容 | `docs/G22-444R-3/` 42 个文件（报告 1 + 文档 8 + 候选代码 7 + 证据 19 + 门禁 4 + 清单 3） |
| 不含 | `sandbox\`（测试现场）、`repo-sync\`（本目录） |

## 2. 用本目录的 bundle 恢复到另一台机器

```powershell
& 'C:\Program Files\Git\cmd\git.exe' clone -b main D:\G22_CENTER\04_Repository\g22-ops g22-ops-restore
& 'C:\Program Files\Git\cmd\git.exe' -C g22-ops-restore bundle verify <本目录>\g22ops-444r3.bundle
& 'C:\Program Files\Git\cmd\git.exe' -C g22-ops-restore fetch <本目录>\g22ops-444r3.bundle main:refs/remotes/bundle/main
& 'C:\Program Files\Git\cmd\git.exe' -C g22-ops-restore checkout -B from-bundle refs/remotes/bundle/main
```

bundle 是**增量包**，前置提交 `27e85a4` 必须在目标仓库已存在（见上方父提交）；`bundle verify` 会打印 `The bundle requires this ref` 并核对。

## 3. 校验（离线也能做）

```powershell
Get-FileHash .\g22ops-444r3.bundle -Algorithm SHA256
# 交付根 MANIFEST.csv / SHA256SUMS.txt 可对 42 个文件逐条核验
```

## 4. bundle 的存放位置（重要）\n\n`.gitignore` 第 94 行 `*.bundle` 使 bundle **不入仓库**（444R-2 同样只有 `PUSH_GUIDE.md` 入库）。bundle 实体只存在于交付目录：\n\n```\nD:\G22_CENTER\07_Deploy\G22-444R-3\repo-sync\g22ops-444r3.bundle\n```\n\n需要离线搬运时请直接取该文件；仓库内 `docs/G22-444R-3/repo-sync/` 仅有本说明。\n\n## 5. 边界

- 本目录与 `sandbox\` 均**不入** MANIFEST（`selfcheck.ps1` 有断言）；
- 未改 Git 历史、未 force push；GitHub 侧为只读镜像，同步延迟 5–8 分钟，核验请在 Linux 侧 `git ls-remote --heads` 做。
