# G22-357A｜Gitea 提交与 GitHub 同步记录

记录时间：2026-12-25（Asia/Shanghai）

## 提交

| 项 | 值 |
| --- | --- |
| 提交号 | `0109fa3f21e8c7f0a5a9e35c346a361a9cfc17b1` |
| 提交信息 | `[G22-357A] 部署前专项复核归档：三项失败路径分析、完整diff、apply范围与哈希对照（总判定无BLOCK，未部署）` |
| 父提交 | `106f416`（G22-354 脱敏提交，即 G22-355 三方对齐点） |
| 方式 | 普通 fast-forward push（`106f416..0109fa3 main -> main`），**未使用 force / force-with-lease / rebase / amend / reset** |
| 变更范围 | 仅新增 15 个文件于 `docs/G22-357A/`；**无任何既有文件被修改或删除** |

## 三方对账

| 位置 | HEAD |
| --- | --- |
| 本地仓库 `g22-ops` | `0109fa3f21e8c7f0a5a9e35c346a361a9cfc17b1` |
| 内网 Gitea `main`（`git ls-remote`） | `0109fa3f21e8c7f0a5a9e35c346a361a9cfc17b1` |
| GitHub 只读镜像 `main`（API `commits/main`） | `0109fa3f21e8c7f0a5a9e35c346a361a9cfc17b1` |

一致：**是（三方同值）**。GitHub 侧 `commits/main` 的提交信息与本条一致，说明镜像已跟随本次提交。

## 文件清单一致性（GitHub `contents` API 回读，15/15）

`docs/G22-357A/` 顶层 11 项 + `diff/` 3 项 + `scripts/` 3 项：

- `README.md`
- `G22-357A_部署前专项复核报告.md`
- `G22-357A_FAILURE-PATHS.md`
- `APPLY-SCOPE.csv`
- `SHA256-MAP.csv`
- `staged_sha256.csv`
- `originals_sha256.csv`
- `STATIC-CHECK.txt`
- `SENSITIVE-CHECK.txt`
- `diff/A_tailormgr.unified.diff`
- `diff/B_effecttool.unified.diff`
- `diff/C_xinshou.unified.diff`
- `scripts/apply.ps1.txt`
- `scripts/rollback.ps1.txt`
- `scripts/verify.ps1.txt`

（`SYNC.md` 即本文件，随第二次普通提交入库，见下节“本文件自身的提交”。）

## 访问入口

- 目录：`https://github.com/weiwei52o/g22-ops/tree/main/docs/G22-357A`
- 报告：`https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/G22-357A_部署前专项复核报告.md`
- 失败路径：`https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/G22-357A_FAILURE-PATHS.md`

## 本文件自身的提交

本文件（`SYNC.md`）在上条提交之后追加，用第二次普通提交入库；其提交号与三方 HEAD 见任务完成汇报（`REPORT` 小节）。因为内容只是“记录提交号”，不影响任何复核材料。

## 未做与边界

- 未执行 `apply.ps1`；生产 6 个目标文件仍等于改前哈希（`STATIC-CHECK.txt` 第 5 节）。
- 未改动镜像配置、未手动触发镜像同步；GitHub 侧能读到同值 HEAD 即为同步完成的证据。
- 未查询 Gitea 镜像的 `last_error` 内部字段（本会话无 Gitea API 令牌），改以 GitHub `commits/main` 回读为判据；如需内部字段，另行提供令牌后补查。
