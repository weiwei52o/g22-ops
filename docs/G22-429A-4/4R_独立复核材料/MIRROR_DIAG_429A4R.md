# G22-429A-4R / 第二部分：GitHub 镜像落后原因调查（只读）

结论先说：**原因是 Gitea Push Mirror 向 GitHub 推送时被 GitHub 判为认证失败（Authentication failed），属于一次瞬时故障；该镜像在下一个 10 分钟调度点（11:00:59）已自动恢复正常，`main` 已推进到 `89eeb26`。全过程没有改配置、没有换凭据、没有 force push、没有从本地绕过 Gitea 直推 GitHub。**

## 1. 镜像配置（只读取证，未修改）

来源：Gitea `28.5.0` 只读 API `GET /api/v1/repos/wenwen/g22-ops/push_mirrors`（账号 wenwen，凭据取自 Windows 凭据管理器，未输出密码）。
原始记录：`MIRROR\PUSH_MIRROR_STATUS_429A4R.log`、`MIRROR\push_mirrors_raw.json`

| 字段 | 值 |
|---|---|
| remote_name | `remote_mirror_aL5UO68cXV` |
| remote_address | `https://github.com/weiwei52o/g22-ops.git` |
| created | 2026-12-24T23:17:05+08:00 |
| interval | `10m0s` |
| sync_on_commit | `true` |
| last_update（故障时读数） | **2026-12-27T10:41:29+08:00** |
| last_error（故障时读数） | `performPush(code) failed: PushToExternal failed: push failed: fatal: Authentication failed for 'https://github.com/weiwei52o/g22-ops.git/' - fatal: Authentication failed for 'https://github.com/weiwei52o/g22-ops.git/'` |

镜像类型判定依据：`GET /api/v1/repos/wenwen/g22-ops` 返回 `mirror=False`、`mirror_interval` 为空 → 该仓库本体**不是** pull 镜像；推送到 GitHub 的行为来自 push mirror 记录（remote_name 以 `remote_mirror_` 前缀，Gitea 的 push mirror 命名规则），与仓库 `mirror` 字段无关。

## 2. 时间线（全部有读数支撑）

| 时间（+08） | 事件 | 证据 |
|---|---|---|
| 09:14:21 | T1 提交 `d900334` 生成 | git log |
| 09:30:59 | GitHub 仓库最后一次成功写入（`pushed_at = 01:30:59Z`），此时 GitHub main = `d900334` | GitHub 只读 API |
| 10:25:26 / 10:25:40 | P1 `19b5ac9`、P2 `89eeb26` 提交并推送到 Gitea | git log / ls-remote |
| 10:31 ~ 10:37 | 本地复读 GitHub main 连续 10 次仍为 `d900334` | `G22-429A-4\logs\MIRROR_STATE_429A4.log` |
| 10:41:29 | Push Mirror 调度执行，**认证失败**，`last_error` 写入，GitHub 未更新 | push_mirrors API |
| 11:00:59 | 下一个 10 分钟调度点执行，`last_error` 清空，GitHub 更新为 `89eeb26` | push_mirrors API + `pushed_at = 03:00:58Z` |
| 11:06 ~ 11:10 | 本地/Gitea/GitHub 三联读数全为 `89eeb26` | ls-remote + GitHub API |

## 3. 原因分类（不含猜测）

按任务要求的四类逐一排除/确认：

| 候选原因 | 判定 | 依据 |
|---|---|---|
| 定时未到 | **排除** | `interval = 10m0s`，10:41:29 已实际执行过；执行了但失败了，因此不是「还没轮到」 |
| 网络故障（Gitea 侧到 GitHub） | **不是主因** | 同期同一镜像进程已能建立与 GitHub 的连接并走到 git 认证环节；错误文本是 `Authentication failed`，不是连接超时/重置 |
| 认证失败 | **确认** | `last_error` 逐字为 `fatal: Authentication failed for 'https://github.com/weiwei52o/g22-ops.git/'` |
| 权限问题（GitHub 侧对目标仓库无写权限） | **未见证据** | 同一凭据在 09:30:59 与 11:00:59 两次成功写入同一仓库；若为权限缺失则不会自愈 |
| 其他（Gitea 内部任务异常等） | **未见证据** | 后续调度正常完成，无其它错误文本 |

对「认证失败」的具体触发源（GitHub 临时拒绝凭据、token 生效状态抖动等），**Gitea 只暴露最后一次结果，不提供逐次任务日志的 API 入口，本机亦无 Gitea 管理员权限读取服务端日志，因此无法从可见证据进一步定位**。此处按限制记录，不做推断。

同时记录一个**独立的**本地侧现象：本轮本地直连 GitHub 出现间歇性 `Recv failure: Connection was reset` / `Could not connect to server (21043 ms)`（10:37 与 11:08 两次），与镜像故障是两条不同链路，不能互相解释。

## 4. 恢复方式（未越界）

- **没有**修改 Push Mirror 配置，**没有**更换凭据，**没有**调用 Gitea 的手动同步接口。
- 恢复由镜像自身的 10 分钟调度完成（10:41:29 失败 → 11:00:59 成功）。
- **没有** force push、**没有** rebase / amend、**没有**删除远端分支、**没有**从本地绕过 Gitea 直推 GitHub。
- 因此不存在「先报告再执行」的重试动作——本轮没有执行任何重试写入。

## 5. 现状与未闭合项

- 现状：GitHub `main` = Gitea `origin/main` = 本地 HEAD = `89eeb26bf23dd47e53bf8a0eb8f602550e22074c`（VERIFIED，双侧读数 + GitHub API 三重核对）。
- 未闭合：本次瞬时认证失败的具体触发源无法取证；若再次出现同类失败，需要 Gitea 管理员权限查看 `gitea` 服务日志或把 mirror 的 `last_error` 逐次留存，才能定位到凭据侧原因。
- 该滞后曾使 G22-429A-4 的镜像核验只能写 UNVERIFIED；本轮已转为 VERIFIED，但 **429A-4 的验收结论仍由幽幽裁定，本文件不代表验收通过**。
