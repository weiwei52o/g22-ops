# G22-383 正式部署与部署后验收报告（D1/D2 登录保护补丁）

- 任务号：G22-383（部署阶段）
- 候选版本：Git `9f66daf`（G22-383 候选包）
- 部署基线：G22-382 已部署值
- 方案：D2 采用**方案 A（全站 5 分钟 fail-closed，回环 <LOOPBACK> / <LOOPBACK-V6> 保底救援通道）**，已获用户批准
- 部署窗口：2026-12-25 22:44:54 — 22:44:55（深夜低峰，服务未启停、未回收应用池）
- 结论：**部署成功，FAIL=0；D1/D2 验收按"受控证据 + 部署后只读核验"口径全部满足；建议通过，可关闭 GM 登录安全修复阶段。**

---

## 1. 部署前核对（阶段0）

| 项目 | 结果 |
|---|---|
| `default.aspx` | `1FB1F854（前 8 位；完整值仅本地保留）` 183,134 B ✔ 与 382 基线一致 |
| `dl.aspx` | `6DC589E5（前 8 位；完整值仅本地保留）` 43,010 B ✔ |
| `dlzip.aspx` | `081C776F（前 8 位；完整值仅本地保留）` 20,239 B ✔ |
| `SHA256SUMS.txt` 复核 | 条目 33，异常 0 ✔ |
| `_gmfail` ACL | IIS_IUSRS(OI)(CI)(RX)、DefaultAppPool(OI)(CI)(M)、Administrators(F)、SYSTEM(F) |
| `state.tsv` | 0 B / 0 行（空状态），SHA256=E3B0C442…B855（空文件） |
| `_gm_auth.log` | 1,823 B / 34 行，末行 22:00:40 |
| `gm.pass` / `gm.allow.txt` | 仅记录元数据（8 B / 314 B、LastWrite 20:10:50 / 20:11:52），**未读取内容、未修改** |
| W3SVC | Running（StartType=Automatic） |
| 生产目录 `web\gm` | 10 个文件，部署前后未增删 |
| 入口 GET | `/gm/default.aspx` 200 / `/gm/dl.aspx` 200 / `/gm/dlzip.aspx` **403（既有行为，见 §6）** |

## 2. 部署过程

`deploy_run_383.ps1`（管理员会话，串联执行，证据 `EVIDENCE\09-deploy-run-20261225_224454.txt`）：

1. `apply_383.ps1`（DRY-RUN）→ **FAIL=0**，未写任何文件；应用池断言本次**正确读到 `DefaultAppPool`**（`appcmd list app "mabinogi-web/"` + `applicationHost.config` 双印证均 PASS；站点级 `applicationDefaults.applicationPool` 恒空仅记 INFO）。
2. `apply_383.ps1 -Commit` → 备份 3 页到 `backup\20261225_224454\*.BAK`（哈希=382 基线，PASS）→ 覆盖 3 页 → 写后哈希=候选值、逐字节一致（6 项全 PASS）→ **COMMIT 结束 FAIL=0**。
3. 未启停 IIS、未回收应用池、未新建状态目录、未改 ACL、未碰 `gm.pass` / `gm.allow.txt` / `.bak_*` / `web.config` / 数据库。

## 3. 部署后三页哈希（逐字节核对）

| 页面 | 部署后 SHA256 | 字节 | 判定 |
|---|---|---|---|
| `default.aspx` | `5FB3E284（前 8 位；完整值仅本地保留）` | 188,202 | PASS |
| `dl.aspx` | `7F25F14A（前 8 位；完整值仅本地保留）` | 48,078 | PASS |
| `dlzip.aspx` | `A170C51D（前 8 位；完整值仅本地保留）` | 25,307 | PASS |

命中候选值 3/3；`apply` 阶段另做 `ReadAllBytes` 逐字节比较，三页均一致。

**更强的等价性证据（`EVIDENCE\11-post-deploy-regression.txt`）**：从生产三页中按偏移提取补丁核心块，提取块 SHA256 = `CC4C64C9（前 8 位；完整值仅本地保留）`，与受测核心 `src\guard_block_v2.txt` **逐字一致**（起始偏移 10894 / 6060 / 4730），且 379 旧核心在生产三页中命中 0 次。

## 4. D1 验收（状态记录 200 条上限）

生产侧只做只读核对（`state.tsv` 0 B、四字段结构未变、ACL 未变），行为验收采用**候选包内已完成的受控实测**（同一份测试代码，v1 核心 28/7 失败、v2 核心 35/0 通过）：

| 验收项 | 证据 | 判定 |
|---|---|---|
| 满 200 条后新 IP 可持久化 | T12：种子 200 条 → 第 201 个 IP 落盘（在库=True）且行数仍 ≤200（200） | PASS |
| 满额下保护仍然生效 | T13：满额状态新 IP 连错 5 次仍触发锁定（级别=1） | PASS |
| 淘汰不误伤有效记录 | T14：先丢空闲记录，有效计数保留（空闲在库=False / 新增在库=True / 行数=200）；T9 过期锁定回收 | PASS |
| 并发写入无丢失 | T15：IPv4/IPv6 混合 10 线程并发新增，缺失=0、临时文件残留=0；T5 12 线程并发失败计数无丢失 | PASS |
| 四字段格式不变 | 源码断言 `Append('\t')`×3 + `Append('\n')`×1；生产 `state.tsv` 仍 0 B 空状态、无头部/无格式变更 | PASS |

## 5. D2 验收（方案 A：全站 5 分钟 fail-closed）

| 验收项 | 证据 | 判定 |
|---|---|---|
| 写失败后非回环来源被拒 | T16：`why=fail-persist:persist-write:IOException`、剩 300 秒；T17 只读文件同样拒绝该来源与其他来源 | PASS |
| `lockSec` ≥ 300 秒 | T16/T17 实测 300 秒；代码 `lockSec` 抬升至 ≥`GMFAIL_PERSIST_MIN=5` 分钟 | PASS |
| 回环救援通道保留 | T16「写失败时回环仍可进」、T4 损坏时回环放行、T7 回环不计数不落盘 | PASS |
| 状态恢复后自动恢复保护 | T19：损坏→fail-closed→修复为空状态后立即恢复（前=True 后=False），计数恢复正常 | PASS |
| 审计区分 `persist-` 与 `corrupt:` | T20：两类失败在审计中可区分（`corrupt:badfields:line1` / `persist-write:…`） | PASS |
| 目录不可写（真实 ACL 拒绝） | `run_d2_acl.ps1` 提权 `icacls /deny` 实测 4/4 PASS（`persist-write:UnauthorizedAccessException`、lockSec=300、其他来源 fail-persist、回环放行），测试后已恢复 | PASS |
| 生产不制造故障 | 生产侧未做任何 ACL 破坏、磁盘故障注入、真实连续错误登录 | 守规 |

## 6. 生产状态与入口（部署后只读，`EVIDENCE\10-post-deploy-readonly_20261225_224516.txt`）

- `_gmfail` ACL：与部署前完全一致（IIS_IUSRS RX / DefaultAppPool M / Administrators F / SYSTEM F），目录内仅 `state.tsv`（0 B）。
- `state.tsv`：0 B，SHA256=E3B0C442…B855（空状态，无任何登录尝试后的残留）。
- `_gm_auth.log`：1,879→1,935 B、34→36 行，新增 2 行为本次部署自检的两个 `GET /gm/dlzip.aspx` 触发的 `dlzip | no-cookie | ip=<LOOPBACK>`（22:44:54 / 22:44:55），**无登录尝试记录**。
- 敏感信息：`pass`/`Pass`/`pwd`/`pwd=`/`token`/`Token` 出现 **0 次**，`Wangxin` **0 次**；`cookie` 15 次均为事件字面量 `no-cookie`/`bad-cookie`，不含任何 Cookie 值。日志格式为 `时间 | tag | 事件 | ip=` 四段。
- `W3SVC=Running`；部署全程未启停服务、未回收应用池。
- 入口 GET：`/gm/default.aspx` → **200**（6,595 B，无 ASP.NET 编译错误文本）、`/gm/dl.aspx` → **200**（3,016 B）、`/gm/dlzip.aspx` → **403**。

**关于 `dlzip.aspx` 403**：部署前（22:44:54 阶段0）即为 403，属**既有行为不是本次回归**——`dlzip.aspx` 自身按 Cookie 令牌校验，无令牌直接返回 403 并写 `no-cookie` 审计行（22:00:22 / 22:00:40 已有同样记录）。`web.config` 无 `authorization`/`deny`/`dlzip` 相关节。该页只服务已登录后的下载动作，GM 登录入口是 `default.aspx`，不受影响。

## 7. 部署后 check / selfcheck

- `check_383.ps1` 复跑：**38/38 PASS，FAIL=0**（`EVIDENCE\05-check383.txt`、`CHECK_383.txt`）
- `guardtest_383_v2.exe` 复跑：**SUMMARY pass=35 fail=0**
- 生产页核心块提取校验：3/3 与受测核心逐字一致
- 记忆体系 `check` / `selfcheck`：均 **PASS**（见 `CHECK_SELFCHECK.txt`）

## 8. 回滚能力确认

- 备份：`backup\20261225_224454\{default,dl,dlzip}.aspx.BAK`，哈希均 = 382 基线（PASS）。
- 回滚命令：`pwsh -NoProfile -File <DEPLOY-ROOT>\G22-383\rollback_383.ps1 -Commit`（默认 DRY-RUN）。
- 回滚源：优先本次 BAK，缺失自动退回 `work\*.BASE382`（同基线哈希）。
- `state.tsv` 无需回滚（字段结构未变，382 页面可直接读取）；`_gmfail` 与 ACL 无需回滚（本次未改）。
- 回滚演练：沙箱 `-Commit` 已验证 FAIL=0、回滚后哈希=382 基线。

## 9. 遗留与后续

- `TODO-20261225-040/041`（382B 两条 NOT TESTED：应用池回收后锁定状态保留、生产实机连错 5 次触发锁定）**仍保持 NOT TESTED**——本轮红线禁止真实连续错误登录，不制造生产风险；建议由用户在维护窗口手工连错 5 次（预期：锁定 300 秒、日志 5 条 `login-bad`、`state.tsv` 出现该 IP、第 6 次正确密码在锁定期内仍被拒）作为可选闭环。
- 建议关闭 GM 登录安全修复阶段，进入 G22-384（全项目功能缺口普查与正常游戏体验恢复）。
