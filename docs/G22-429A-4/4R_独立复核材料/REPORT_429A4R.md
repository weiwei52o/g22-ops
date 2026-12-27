# G22-429A-4R 任务报告｜P1/P2 独立复核准备与 GitHub 镜像恢复

执行人：豆包　　复核人：幽幽　　执行日期：2026-12-27（+08）
交付目录：`D:\G22_CENTER\07_Deploy\G22-429A-4R\`
仓库侧材料：`D:\G22_CENTER\04_Repository\g22-ops\docs\G22-429A-4\4R_独立复核材料\`（提交 SHA 见 `SUBMIT_429A4R.md`）

## 1. 结论摘要

| 任务项 | 结果 | 关键证据 |
|---|---|---|
| ① Git 提交身份核对 | 完成：三个提交的完整 SHA、父链、时间、主题、变更清单齐备；本地 = Gitea = GitHub = `89eeb26…`；工作区干净 | `GIT_IDENTITY_429A4R.md`、`EVIDENCE\GIT_IDENTITY_RAW_429A4R.txt` |
| ② GitHub 镜像落后原因 | **查明：Push Mirror 向 GitHub 推送时被 GitHub 判为认证失败（瞬时）；11:00:59 的下一次 10 分钟调度自动恢复**，未改配置、未换凭据、未手动触发同步、未直推 | `MIRROR_DIAG_429A4R.md`、`MIRROR\PUSH_MIRROR_STATUS_429A4R.log` |
| ③ P1 复核材料 | 完成：check 全文、D1.1–D1.6 逐字上下文、钉值来源、五例原始日志、克隆创建/测试/销毁、改前后 SHA256 | `P1_REVIEW_429A4R.md`、`CLONE_SANDBOX_429A4R.md` |
| ④ P2 复核材料 | 完成：九件路径与原始 SHA256、2R 原始清单及其自身哈希、D2.0–D2.12 逐字上下文、四例原始日志、信任根证明 | `P2_REVIEW_429A4R.md` |
| ⑤ 交付与验收准备 | 完成：文档与证据已提交 Gitea；GitHub 镜像已同步到同一 SHA | 本文 §6、`SUBMIT_429A4R.md` |

**本报告不代表 G22-429A-4 验收通过，不代表允许生产部署，不安排 G22-430。**

## 2. 边界与零写入

| 禁止项 | 实际 |
|---|---|
| 部署 / 启动 / 停止服务 | 0 次 |
| 数据库访问或修改 | 0 次 |
| 触碰账号 1111 / 123123 | 未触碰 |
| 修改生产业务脚本 | 未修改（`tools\watch_ch01.ps1` 仍 `1874736B…`，未部署） |
| 修改 L2（允许目录收敛）/ L3（C5.6 时间戳） | 未修改，未标记已修复 |
| force push / rebase / amend | 未执行；本轮推送为普通快进推送 |
| 修改 Gitea / GitHub 镜像配置或凭据 | 未修改（只读 API 查询） |
| 把 GitHub 未同步写成 PASS | 未写：429A-4 轮为 UNVERIFIED，本轮恢复后按 VERIFIED 记录并附读数 |
| 把 CH1/HOUSE 动态验证写成已通过 | 未写，仍为"未做" |

本轮对生产环境的写入量为 0；对正式仓库的写入限于 `docs/G22-429A-4/4R_独立复核材料/` 目录内的新增文件。

## 3. 第一部分：Git 提交身份（要点）

| 角色 | 完整 SHA | 父 | 时间 |
|---|---|---|---|
| HEAD = P2 | `89eeb26bf23dd47e53bf8a0eb8f602550e22074c` | `19b5ac91ce0b665264da8d72d8fa9e2cf1c4d08f` | 2026-12-27 10:25:40 |
| P1 | `19b5ac91ce0b665264da8d72d8fa9e2cf1c4d08f` | `d9003349adab472dc4bf073514017a229bac7064` | 2026-12-27 10:25:26 |
| T1（P1 钉的对象） | `d9003349adab472dc4bf073514017a229bac7064` | `541cf2ca9d76d37b9f63c2ac8dea7ee9ed1241fc` | 2026-12-27 09:14:21 |

提交数 229；`status --porcelain` 为空；`02cc48e` / `541cf2c` / `d900334` 三者 `merge-base --is-ancestor` 均 exit 0。
本地与 Gitea 在核对时完全一致，未触发"不一致即停止"的条件。

## 4. 第二部分：镜像落后原因（要点）

- 镜像记录：`remote_mirror_aL5UO68cXV → https://github.com/weiwei52o/g22-ops.git`，`interval = 10m0s`，`sync_on_commit = true`，创建于 2026-12-24 23:17:05。
- 故障读数（10:41:29）：`last_error = performPush(code) failed: PushToExternal failed: push failed: fatal: Authentication failed for 'https://github.com/weiwei52o/g22-ops.git/'`。
- 分类结论：**认证失败**；排除"定时未到"（已实际执行并失败）；**不是**网络故障（错误文本是认证失败，非连接超时/重置；Gitea 已连到 GitHub 的认证环节）；"权限缺失"无证据（同凭据在 09:30:59 与 11:00:59 两次成功写入同一仓库）。
- 恢复：**11:00:59 的下一次调度自动成功**，`last_error` 清空；GitHub `pushed_at = 2026-12-27T03:00:58Z`（= 11:00:58 +08）与调度点吻合。
- 未闭合：该次瞬时认证失败的具体触发源无法取证（Gitea 只暴露最后一次结果，本机无管理员权限读服务端日志）。已如实记录，不推断。

## 5. 第三 / 四部分：P1、P2 复核材料（要点）

- P1 钉的是**提交对象身份**：`D1.1` 祖先判定 + `D1.2` 父位置 + `D1.3` 主题逐字 + `D1.4` tree 逐字节 + `D1.5` 判定基于 `$T1` 提交对象 + `D1.6` 禁止用"文件是否存在"替代。P1N2 用相同父、相同 tree、相同主题只换提交对象，仍被 `D1.1` 拦下。
- P2 钉的是**2R 九件逐件哈希**：`D2.1`–`D2.9` 逐件存在+哈希，`D2.0` 条数必须 9，`D2.10` 钉值必须能在 2R 自身 `HASHES_429A2R.txt` / `SHA256SUMS.txt` 中找到（信任根可追溯），`D2.12` 钉住 2R 清单自身（`2CF4EE57…`），`D2.11` 禁路径穿越。
- 九例反向验证：P1 四红一绿、P2 三红一绿，每例只命中目标断言。

## 6. 交付与提交

- 交付目录（本机）：`D:\G22_CENTER\07_Deploy\G22-429A-4R\`——5 份说明文档 + 6 份证据子目录文件组 + 镜像取证 + `SHA256SUMS.txt`。
- 仓库侧：`docs/G22-429A-4/4R_独立复核材料/`（含 check/selfcheck 全文副本、D1/D2 逐字上下文、九例原始日志、2R 清单副本、SUMS）。
- 落位说明：门禁 `$ALLOWED` 只有 `docs/G22-429A-2/`、`docs/G22-429A-3/`、`docs/G22-429A-4/` 三条精确前缀；把本轮材料放进 `docs/G22-429A-4/` 之下，是为了**不改门禁、不碰 L2**的前提下让门禁继续绿。若新建 `docs/G22-429A-4R/` 目录，C1.7/C1.8 会判越界——那属于放宽/扩张允许范围，需单独授权，本轮不做。
- 提交与推送：普通快进推送（无 force / rebase / amend），提交 SHA 与父链见 `SUBMIT_429A4R.md`。

## 7. 未验证 / 未闭合事项（如实登记）

1. CH1/HOUSE 双进程动态验证：**未做**，不能声称生产运行验证通过。
2. 部署后验证：**未做**（本轮不部署）。
3. 10:41 那次认证失败的具体触发源：**无法取证**（无 Gitea 管理员日志权限）。
4. 本地直连 GitHub 存在间歇性连不通（10:37、11:08 各一次 `Connection was reset` / `Could not connect (21 s)`）：与镜像故障是两条不同链路，已记录，未与本缺陷混为一谈。
5. L2（允许目录收敛为精确路径清单）、L3（C5.6 时间戳判断）：按任务书**未处理**，不得视为已修复。

## 8. 证据索引

| 文件 | 内容 |
|---|---|
| `GIT_IDENTITY_429A4R.md` | 第一部分：提交身份、父链、变更清单、三联一致性 |
| `MIRROR_DIAG_429A4R.md` | 第二部分：镜像配置、时间线、原因分类、恢复与未闭合项 |
| `P1_REVIEW_429A4R.md` | 第三部分：P1 钉值来源、D1 逐字上下文、五例结果、改前后哈希 |
| `P2_REVIEW_429A4R.md` | 第四部分：九件路径与哈希、2R 清单与自身哈希、D2 逐字上下文、四例结果 |
| `CLONE_SANDBOX_429A4R.md` | 隔离克隆创建/测试/销毁、零写入证明 |
| `MIRROR\PUSH_MIRROR_STATUS_429A4R.log` | 镜像状态三次轮询 + 终态三联核对 + GitHub API 读数 |
| `MIRROR\push_mirrors_raw.json` | push mirror 原始 API 返回 |
| `EVIDENCE\scripts\` | check / selfcheck / 两个反向验证执行器全文副本 |
| `EVIDENCE\D1_CONTEXT_429A4R.txt`、`D2_CONTEXT_429A4R.txt`、`CONST_CONTEXT_429A4R.txt` | 断言段与常量段逐字副本（带行号） |
| `EVIDENCE\logs\` | 九例原始日志 + 两份汇总 CSV + check/selfcheck 门禁日志 |
| `EVIDENCE\2R\` | 2R 原始 `SHA256SUMS.txt`、`HASHES_429A2R.txt`、九件 CSV |
| `EVIDENCE\GIT_IDENTITY_RAW_429A4R.txt` | 第一部分的原始命令输出 |
| `EVIDENCE\SANDBOX_ABSENT_429A4R.txt` | 沙箱已删除、仓库 HEAD/提交数/工作区状态取证 |
| `EVIDENCE\DIFF_429A3_to_429A4.patch` | 429A-3 → 429A-4 门禁差异 |
| `SHA256SUMS.txt` | 本包顶层文件校验总和 |
