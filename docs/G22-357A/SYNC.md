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

---

## G22-357C 索引补齐与在线复核直达（2026-12-25）

- 目的：让复核人逐个直接打开全部关键材料，并可按需审读改前改后完整代码。
- 本轮只新增 4 个文件、修改 1 个既有索引文件（`README.md` 增补 1 行指针 + 4 行表项）：

| 文件 | 字节 | SHA256 |
| --- | --- | --- |
| `REVIEW-INDEX.md` | 8,687 | `4066929FAAFE0A4AE4BDD364B22B737387B2553672DC517FB127C703819613F2` |
| `README.md`（改后） | 4,230 | `FD4310DD1A9143B7D01C274DA1CB68DD90C77D4DC161A6C8CB56900A8392E27B` |
| `code/A_tailormgr_code.md` | 8,842 | `5125B80A3549270235B81C45EE34F2760842BFE6AA6C2F3B20FF4209A32D7F4D` |
| `code/B_effecttool_code.md` | 11,433 | `124D8E57FBEB37A0F84B82C79E73FE7DCBAE4A253CAE87E3881B81CFFD22B271` |
| `code/C_xinshou_code.md` | 15,511 | `F2006823BB1B4B9F8DC479B4AB7F173ECC8CE139C2D7875824C899EA63EE17D9` |

- 敏感扫描：上述 5 份文件六类模式扫描 0 命中（IP / 内网 / 凭据词 / 连接串 / 邮箱 / 保护账号）。
- 提交：`20d50a1`（`docs(357C): 新增G22-357A在线复核直达索引与三份只读代码摘录`），普通 `git push`，无 force。
- 三方 HEAD：本地 = Gitea `main` = GitHub `main` = `20d50a136b041f61908b1ba334778387b092ebc1`。
- 链接核验：`REVIEW-INDEX.md` 列出的 20 个文件，GitHub 页面 HEAD 全部 200；逐文件取 `raw.githubusercontent.com` 字节与其 Git blob 比对 **20/20 一致**。
  - 说明：工作区副本为 CRLF、仓库 blob 为 LF（`.gitattributes` 文本规范化），因此「raw 字节 = 本地工作区字节」对含 CRLF 的 9 份文件不成立；判定口径采用「raw 字节 = 提交 blob 字节」，该口径 20/20 通过。同一提交哈希即可证明 Gitea 与 GitHub 内容一致。
- 索引入口：[REVIEW-INDEX.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/REVIEW-INDEX.md)｜目录：[docs/G22-357A](https://github.com/weiwei52o/g22-ops/tree/main/docs/G22-357A)
- 仍未部署：生产 6 个目标文件保持改前哈希；未执行 `apply.ps1` / `rollback.ps1`，未启停服务，未改库。