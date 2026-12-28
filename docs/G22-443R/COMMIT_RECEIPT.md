# G22-443R 提交回执（自动核验用）

生成时间：2026-12-28（北京时间）

| 项 | 值 |
|---|---|
| 提交前基线 | `18fa2e538b062b4c2861ecd645c80268a93e933c` |
| 提交 A（443 + 443R 主体材料，37 件 / 183,850 B） | `d67e523f7e7a99cb031a3913fde74a4a7df72053` |
| 提交 B（本回执 + P0 文档 + 报告定稿 + 门禁脚本与清单更新） | 本文件所在提交，`git rev-parse HEAD` 可读；不回填自身 SHA（不可自指） |
| Gitea（Private） | `http://192.168.1.2:3000/wenwen/g22-ops.git` → main |
| GitHub（Public 只读镜像） | `https://github.com/weiwei52o/g22-ops.git` → main |
| 同步方式 | Gitea `origin` 正常推送（exit 0，无 `--force`）；GitHub 侧由 Gitea push mirror 自动同步（本机无 github.com 凭据，直推报 `fatal: unable to get password from user`） |

## 复核命令

```powershell
$git='C:\Program Files\Git\cmd\git.exe'; $repo='D:\G22_CENTER\04_Repository\g22-ops'
& $git -C $repo log --oneline -4
& $git -C $repo rev-parse HEAD
& $git -C $repo ls-remote origin main
& $git ls-remote --heads https://github.com/weiwei52o/g22-ops.git
```

## 内容边界

公开面仅含方法学文档、门禁脚本、证据与清单；**未提交**台账正文（`01` 全量副本、回填明细表、总账行抽样、临时探针），保持"内部台账不进 GitHub"的既定边界。

## 本轮未做（明示）

- 未 `--force`、未改写历史、未删除任何分支/标签；
- 未覆盖豆包现用 Skill；
- 未改生产目录 `D:\g22`；
- 未启停服务、未碰账号 1111 / 123123、未安排 G22-444。
