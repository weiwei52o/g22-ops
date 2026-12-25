# G22-374 GM v3 紧急热修复与验收 —— REPORT

- 任务：G22-374（修复 G22-373 暴露的 F1 / F2，恢复 GM 页面可用性）
- 执行时间：2026-12-25 19:22（包准备）／19:31:15（部署）／19:48:56（GET 实测）／19:49:09（提权取证）
- 执行环境：`<HOST>`（Windows，本机），提权会话 `IsAdmin=True`（UAC 由用户批准）
- 生产：`D:\G22_CENTER\01_Server\Production\wwwroot\web\gm`（站点 `mabinogi-web`，`http/*:18085:`，应用池 `DefaultAppPool`）

## 0. 结论摘要

| 项 | 结论 |
|---|---|
| v3 部署（3 页覆盖） | **PASS**（`apply_v3 -Commit` exit 0，写后逐件哈希 = v3 登记值） |
| F1（GET 空值 500） | **PASS 已消除**（三来源 GET 均不再出现 `NullReferenceException`） |
| F2（白名单注释解析） | **PASS 已消除**（`127.0.0.1` / `::1` / `<LAN-HOST>` 均通过白名单） |
| 白名单正向（127.0.0.1、::1、192.168.1.50） | **PASS**（离线语义矩阵 + 运行期审计双证） |
| 白名单负向（8.8.8.8 拒绝） | **PASS（语义层）／真实源 NOT RUN**（无法从 8.8.8.8 发起请求） |
| 白名单缺失 / 空 / 全注释 fail-closed | **PASS**（离线矩阵三场景全 REJECT(deny-noallow)） |
| 审计日志 | **PASS**（743 B → 907 B，新增 3 条 `no-cookie`，无 `deny-noallow`） |
| 密钥 / ACL / web.config / Launcher / updates / 数据库 | **未动，PASS**（哈希与 mtime 前后一致） |
| 服务状态 | **PASS**（W3SVC/WAS Running、w3wp=1，部署前后一致，未启停） |
| 人工登录 / 旧 Cookie / `?k=` 入口 | **NOT RUN**（按任务书禁止 POST 与业务动作，留给幽幽人工验证） |

**一句话**：F1、F2 都已消除，GM 登录页对白名单内三个来源恢复正常 200；`gm.pass` 未轮换、ACL 未动、服务未启停；剩余验证项按纪律整段 NOT RUN。

## 1. 部署前检查（全部 PASS）

- `IsAdmin`：日常令牌为 `False`，按上一轮既有做法用 `Start-Process -Verb RunAs` 拉起提权子进程，子进程内实测 **`IsAdmin=True`**（`EVIDENCE\01-elevated-run.log` 第 3 行）。
- 应用池：`appcmd list apps` 输出 `mabinogi-web/ (applicationPool:DefaultAppPool)`；编译目录属主 `IIS APPPOOL\DefaultAppPool` → **与任务书要求一致**。
- 包哈希（3 件，全部 = 373 登记值）：
  - `default.aspx` 173,461 `FACE111B…` / `dl.aspx` 33,226 `4F7A2D3D…` / `dlzip.aspx` 10,369 `589DB609…`
- 生产当前（部署前 = v2 现役，与包内 `V2` 基线逐件相等）：
  - `default.aspx` 172,688 `DD6C6532…` / `dl.aspx` 32,459 `FCE29E11…` / `dlzip.aspx` 9,602 `0DAEC87D…`
- 备份与回滚可用性：`rollback_v3.ps1` 存在（2,898 B）；`apply_v3.ps1` 内置前置校验 17 项（身份 + 3 件基线 + 3 件候选 + 旧口令零命中）→ **前置校验 PASS 后才写**。
- 现场记录：ACL 快照、密钥三件大小/mtime、审计日志 743 B、服务状态均已在写入前落盘。
- 服务状态：`W3SVC=Running`、`WAS=Running`、`w3wp=1`、18085 监听 → **未启停服务**。

## 2. 执行修复

- 命令：`D:\G22_CENTER\07_Deploy\G22-373\apply_v3.ps1 -Commit`（提权会话内执行）
- `APPLY_V3_EXIT=0`
- 自动备份现场 3 件 → `D:\G22_CENTER\07_Deploy\G22-373\rollback\v2_20261225_193115\gm\`（3 件哈希 = 部署前 v2 值）
- 只覆盖 3 页：`default.aspx`、`dlzip.aspx`、`dl.aspx`；写后校验 **PASS（3 件与 v3 逐字节一致；无旧口令）**
- 完整执行记录：`EVIDENCE\01-elevated-run.log`、`D:\G22_CENTER\07_Deploy\G22-373\apply_v3_20261225_193115.log`
- 未修改：`server_gmsecret` 目录与文件、ACL、`web.config`、Launcher、`updates`、数据库、IIS 绑定、五个 `.bak_*`

## 3. 部署后无副作用 GET 实测

`EVIDENCE\04-http-get.txt`（三来源 × 三页面，全部 GET、无参数、无 Cookie、无 POST）

| 来源 | `/gm/default.aspx` | `/gm/dl.aspx` | `/gm/dlzip.aspx` |
|---|---|---|---|
| 127.0.0.1 | **200** len=6506 含登录表单，NRE=NO | **200** len=2915 含登录表单 | 403 len=7 `no auth` |
| ::1 | **200** len=6506，NRE=NO | **200** len=2915 | 403 len=7 `no auth` |
| <LAN-HOST> | **200** len=6506，NRE=NO | **200** len=2915 | 403 len=7 `no auth` |

判读：

- **F1 消除**：三来源均 200 且无 `NullReferenceException`（对比 373：白名单内 500 黄页）。
- **F2 消除**：`127.0.0.1` 与 `::1` 不再 404（对比 373：`deny-ip ip=127.0.0.1` 后 404）。
- `dlzip.aspx` 的 **403 `no auth` 是设计行为**：源码 `dlzip.aspx:175-176` 先 `IpAllowed()`（不过则 404），再 `Authed()`（无 Cookie 则 403）。本次返回 403 说明**白名单已放行**，仅缺登录 Cookie。真实下载功能需人工登录后验证 → **NOT RUN**。
- 站点其余链路未受影响：`/index.aspx` 302、`/version.txt` 200、`/dungeonboard/dungeonboard.aspx` 200；`/dl.ashx` 403 `no token`（未触碰该链路，缺 token 属既有行为）。

## 4. 白名单语义矩阵（正向 / 负向 / 异常输入）

`EVIDENCE\03-allow-semantics-all.txt`、`03-allow-semantics-edge.txt`；测试程序 `AllowTest.cs` 中 `AllowClean` 与 v3 源码**逐字一致**，`IpAllowed` 仅把"取文件内容/取客户端 IP"换成传参。

用**真实 `gm.allow.txt` 原文**（243 B，4 行，含 2 行 `#` 注释）跑：

| 场景 | 输入 | 结果 |
|---|---|---|
| A 真实文件 | `127.0.0.1` | **ALLOW**（exact） |
| A | `::1` | **ALLOW**（映射 127.0.0.1 后 exact） |
| A | `::ffff:127.0.0.1` | **ALLOW** |
| A | `192.168.1.50` | **ALLOW**（wildcard `192.168.1.*`） |
| A | `<LAN-HOST>` | **ALLOW**（wildcard） |
| A | `8.8.8.8` | **REJECT**（no-match） |
| A | `10.0.0.1` | **REJECT** |
| B 文件缺失/读取失败（`""`） | 任意 IP | **REJECT(deny-noallow, fail-closed)** |
| C 空文件 / 只有空白 | `127.0.0.1`、`192.168.1.50` | **REJECT(deny-noallow)** |
| D 全部是注释行 | `127.0.0.1`、`192.168.1.50`、`8.8.8.8` | **REJECT(deny-noallow)** |
| E 只有 `8.8.8.8` | `8.8.8.8` → ALLOW；`127.0.0.1`/`192.168.1.50` → REJECT | 通过 |
| F 对照 373 旧解析 | `127.0.0.1` | 首个 token 长度 **115**、命中 **False**（复现 F2） |

`clean=[127.0.0.1,::1,192.168.1.*]` —— 注释行已被正确剔除。

## 5. 审计日志验证

`EVIDENCE\05-postverify-elevated.log`

- 文件 `D:\g22\_newshop\server\server_gmsecret\_gm_auth.log`：**743 B → 907 B**（+164 B），mtime 19:48:56 与本轮 GET 时刻一致。
- 新增条目 3 条（正是本轮三来源的 `dlzip` 探测）：
  ```
  2026-12-25 19:48:56 | dlzip | no-cookie | ip=127.0.0.1
  2026-12-25 19:48:56 | dlzip | no-cookie | ip=::1
  2026-12-25 19:48:56 | dlzip | no-cookie | ip=<LAN-HOST>
  ```
  → 三条都是 `no-cookie` 而不是 `deny-ip`，**运行期再次证明白名单对三个来源全部放行**；审计链路端到端可写。
- 计数：`deny-ip` 合计 14 条（**全部产生于 19:18–19:19 部署前**旧页面，部署后 0 条新增）、`deny-noallow` 0 条、`no-cookie` 3 条。
- 未出现 `AUTHLOG_ERR`，未落到 `CodegenDir` 备用路径。

## 6. 服务状态前后对照

| 时点 | W3SVC | WAS | w3wp | 18085 |
|---|---|---|---|---|
| 部署前（19:31） | Running | Running | 1 | LISTENING (0.0.0.0 / [::]) |
| 部署后（19:49） | Running | Running | 1 | 仍由 w3wp 提供 200 响应 |

- 未重启、未回收应用池、未启停任何服务；页面由 ASP.NET 首次请求自动重编译（本轮首次 GET 即 200）。

## 7. 安全与边界自查

| 约束 | 结果 |
|---|---|
| 不轮换 `gm.pass` | 24 B、SHA256 前 8 位 `C754FC9A`、mtime 18:02:24 —— **与部署前完全一致** |
| 不改 `gm.allow.txt` | 243 B、`E54FFEC8…`、mtime 18:03:21 未变 |
| 不改密钥目录 ACL | 目录 4 条（SYSTEM/Administrators F、IIS_IUSRS R、DefaultAppPool R，均非继承）；`_gm_auth.log` 仅 DefaultAppPool `Modify`；前后完全一致 |
| 不动五个 `.bak_*` | 未读未移未删（本轮完全没碰 `08_Quarantine` 与源文件） |
| 不开放公网 GM | 白名单仍 `127.0.0.1,::1,192.168.1.*`，未追加任何外网出口 |
| 不写数据库 / 不做业务 POST | 全程仅 GET；无登录、无充值、无重置、无加物品；`_gm_auth.log` 也无任何 `login-ok` 记录 |
| 不改 NAS / Gitea / GitHub 配置 | 未调用任何镜像/仓库配置接口；仅本地 Git 普通提交 + push |
| 不启停服务 | 未执行任何 `Restart-Service` / `iisreset` / `appcmd recycle` |
| 不处理 G22-368 遗留 | 未触碰 |

## 8. 观察到的一个非阻断问题（未改，报告留下）

`gm.allow.txt` 第 1 行注释写着「**空/不存在=不限制**」，但从 G22-372 起实现已改成 **fail-closed（空/缺失/全注释一律拒绝）**。注释与实现相反，会误导日后运维（有人可能以为删空文件就能"放开"）。

- 影响：仅文档/注释层面，功能正确。
- 处置：本轮**未修改**（任务书明确"不修改白名单文件"），建议下一轮单独立项把注释改成「空/缺失/全注释 = 拒绝所有」。
- 编号建议：`BUG` 之下记为文档性待办。

## 9. PASS / FAIL / NOT RUN 清单

**PASS**
1. 部署前 IsAdmin=True、应用池 = DefaultAppPool；2. 包 3 件哈希 = 373 登记；3. 生产 3 件 = v2 基线（无漂移）；4. `apply_v3 -Commit` exit 0 + 写后校验 PASS；5. 自动备份 `v2_20261225_193115` 3 件可回滚；6. 三来源 × `default.aspx`/`dl.aspx` GET 200 且无 NRE（F1 消除）；7. `127.0.0.1`/`::1` 不再 404（F2 消除）；8. 真实白名单语义矩阵 A–F 全符合预期；9. 白名单缺失/空/全注释 fail-closed；10. 审计日志可写并留 3 条实证；11. `gm.pass` 未轮换、`gm.allow.txt` 未改、ACL 未动；12. 服务未启停、页面自动重编译正常；13. 非 GM 链路（`/version.txt` 200、`/index.aspx` 302、`/dungeonboard` 200）无影响；14. 未写库、未 POST、未开放公网、未动 `.bak_*`。

**FAIL**
- 无。

**NOT RUN（按纪律或技术上不可达）**
1. 人工登录（用新口令）与登录后 GM 功能（发版/暂停/恢复/回退）；2. 旧 Cookie 失效验证；3. `?k=` 旧入口失效验证（需 POST 形态）；4. **`8.8.8.8` 真实源拒绝**（本机无法伪造公网源 IP，仅离线语义 + 运行期三来源放行间接证明）；5. `dlzip.aspx` 带 Cookie 的真实下载；6. 数据库侧业务验证；7. 公网入口验证（未开放）。

## 10. 证据索引

| 文件 | 内容 |
|---|---|
| `EVIDENCE\01-elevated-run.log` | 提权执行全记录：部署前现场 → apply 输出 → 部署后现场 → 备份哈希 |
| `EVIDENCE\02-elevated-summary.txt` | 关键退出码摘要 |
| `EVIDENCE\03-allow-semantics-all.txt` | 真实白名单 A–F 场景矩阵 |
| `EVIDENCE\03-allow-semantics-edge.txt` | 异常输入（缺失/空/全注释）矩阵 |
| `EVIDENCE\04-http-get.txt` | 三来源 × 三页面 GET 实测 |
| `EVIDENCE\05-postverify-elevated.log` | 审计日志、白名单原文、ACL、应用池、身份复核 |
| `EVIDENCE\gm.allow.txt.copy` | 白名单原文副本（仅内部证据，不入公开镜像） |
| `HASHES.txt` / `SHA256SUMS.txt` | 部署前后对照 + 工具 + 证据逐件哈希 |
| `GIT_STATUS.txt` | 本地 / Gitea / GitHub 三方状态 |
| `D:\G22_CENTER\07_Deploy\G22-373\apply_v3_20261225_193115.log` | apply 自写日志 |

## 11. 回滚口径（本次未使用）

- 回 v2：`D:\G22_CENTER\07_Deploy\G22-373\rollback_v3.ps1 -Restore v2_20261225_193115`（3 件，字节级还原，回滚备份哈希已登记在 `HASHES.txt`）。
- 回滚后即回到"GM 500/404 但口令仍外置且 ACL 正常"的状态 —— **回滚不会重新引入旧口令**（v2 起已无硬编码）。
- 安全停用（若需）：`D:\G22_CENTER\07_Deploy\G22-372\rollback.ps1 -Mode Disable`。
