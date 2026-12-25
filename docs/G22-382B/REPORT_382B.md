# G22-382｜GM 登录安全收尾审计与功能回归准备（只读）

- 任务：G22-382（用户卡：GM 登录安全收尾与功能回归准备）
- 执行时间：2026-12-25 22:00–22:25（部署 22:00:09 由前序 382 完成；本轮为收尾审计）
- 执行环境：<HOST>（Windows / PowerShell 7.6.4），权限模式 full_access；提权会话仅用于只读读取密钥目录
- 交付目录：`<DEPLOY-ROOT>\G22-382B\`

## 0. 一句话结论

**GM 登录安全模块（G22-379 + G22-381R）在本轮审计中未发现高危缺陷，建议关闭本轮 GM 安全修复**；同时登记 **1 项低-中风险逻辑缺口（状态表 200 条上限时新 IP 计数可能被静默丢弃）** 与 **1 项保护降级风险（状态写失败不 fail-closed）**，均属"边界存在、当前不可达/需外部条件"类，作为独立小补丁立项，等幽幽单独授权后再动，不在本轮修改。

## 1. 授权边界（本轮实际遵守）

| 禁止项 | 是否触碰 |
|---|---|
| 启动/停止/回收 IIS、应用池 | 否（W3SVC/WAS 始终 Running，w3wp PID 5884 全程未变） |
| 修改生产页面 / ACL / 状态目录 | 否（三页哈希与 mtime 与 382 部署值逐字一致；ACL 只读打印） |
| 执行真实连续错误登录 | 否 |
| 读取或修改 `gm.pass` | 否（仅读文件大小 8 B 与 mtime，未读内容、未轮换） |
| 数据库 / 保护账号 1111 | 未触碰 |
| 修改已验收的 379 / 381R | 否（`apply_379.ps1` = `37029A55…` 未变） |
| 无关重构 | 未做 |

本轮全部写操作仅发生在 `<DEPLOY-ROOT>\G22-382B\`（证据与本报告）、记忆台账、知识档案与仓库副本。

## 2. 第一节：G22-379 / G22-381R 状态核对

### 2.1 生产三页（只读，`EVIDENCE\04-prod-snapshot.txt`）

| 文件 | 大小 | SHA256 | mtime |
|---|---|---|---|
| `gm\default.aspx` | 183,134 B | `1FB1F854（前 8 位；完整值仅本地保留）` | 2026-12-25 20:46:37 |
| `gm\dl.aspx` | 43,010 B | `6DC589E5（前 8 位；完整值仅本地保留）` | 2026-12-25 20:46:37 |
| `gm\dlzip.aspx` | 20,239 B | `081C776F（前 8 位；完整值仅本地保留）` | 2026-12-25 20:46:37 |

三值与 G22-382 部署后验收（`G22-382\EVIDENCE\05-post-deploy-verify_20261225_220022.txt`）逐字相同，**生产未被本轮触碰**（PASS）。

### 2.2 服务与应用池归属

- `W3SVC=Running`、`WAS=Running`、`w3wp` PID **5884**（与部署时同一进程 → 未被回收，也未因本轮读取重启）。
- `appcmd list site mabinogi-web` = `SITE "mabinogi-web" (id:2, bindings:http/*:18085:, state:Started)`。
- `appcmd list app "mabinogi-web/"` = `APP "mabinogi-web/" (applicationPool:DefaultAppPool)`；根应用池**已实测取到**（`applicationDefaults.applicationPool` 恒为空，仅证明该属性节点不存在，不是缺陷）。
> **补记（22:29 终检）**：终检时发现 w3wp 进程已自然回收（原 PID 5884 不存在），一次本机只读 `GET http://<HOST>:<PORT>/gm/default.aspx` 返回 **200** 并拉起新工作进程 PID **19940** —— 属 IIS 默认空闲超时回收，非本轮任何操作导致（本轮未启停、未回收）。这同时证明：回收后站点与 `/gm` 页面仍正常服务；但当前 `state.tsv` 为 0 行，无法据此证明「锁定状态跨回收保留」（仍为 NOT TESTED）。

### 2.3 安全资产与 ACL（提权只读，`EVIDENCE\01-gm-secret-state.txt`）

- `server_gmsecret` 本层：`IIS_IUSRS (OI)(CI)(R)`、`IIS APPPOOL\DefaultAppPool (OI)(CI)(R)`、`Administrators (OI)(CI)(F)`、`SYSTEM (OI)(CI)(F)` → **应用池身份对本层只读**，`gm.pass`/白名单不可被站点进程改写（PASS）。
- `_gmfail`：`IIS_IUSRS (OI)(CI)(RX)`、`DefaultAppPool (OI)(CI)(M)`、`Administrators (OI)(CI)(F)`、`SYSTEM (OI)(CI)(F)` → 写权限仅授予默认应用池、且只在该子目录（PASS，与 379 批准方案一致）。
- `gm.allow.txt` 314 B = 两行注释 + `<LOOPBACK>,<LOOPBACK-V6>,<LAN-SUBNET>.*`，注释明写"仅本机 + 局域网；不开放公网 GM 入口"。→ **GM 面板未经公网暴露**，这一事实直接决定了第 4 节若干"明文 HTTP"风险的定级。
- `state.tsv` 0 B，SHA256 `E3B0C442（前 8 位；完整值仅本地保留）`（空文件标准值），mtime 22:00:09 → 当前无任何 IP 处于计数/锁定态。
- `gm.pass` 8 B，mtime 2026-12-25 20:10:50（未读内容、未修改，本轮不涉及轮换）。

### 2.4 审计日志现状

- `_gm_auth.log` 1,823 B / **34 行** / `E4F41A87（前 8 位；完整值仅本地保留）`，mtime 22:00:40。
- 事件分布：`dlzip` 15（其中 no-cookie 12、bad-cookie 1、deny-ip 2）、`default` 9（deny-ip 7、login-bad 1、login-ok 1）、`dl` 3（deny-ip 2、login-ok 1）。
- 存在**两代格式**：G22-378 之前为 3 段 `时间 | 事件 | ip=…`（7 行），之后为 4 段 `时间 | tag | 事件 | ip=…`（27 行）。属历史演进，非缺陷；解析脚本需兼容两种（本轮扫描已兼容）。

### 2.5 三端 HEAD（提交前基线 + 推送后，`EVIDENCE\06-three-heads.txt`）

- 本地 = Gitea main = `425b0634（前 8 位；完整值仅本地保留）`，工作区 clean。
- GitHub `weiwei52o/g22-ops` main = `425b063…`（**镜像已追平**，`push_mirror` 记录 `last_update 2026-12-25 22:15:57`、`last_error` 空）。
- 即 G22-381R 轮"GitHub 落后一条纯文档提交"的问题已自行消解，三端一致。

### 2.6 台账 / 知识档案 / 交接

- `03_修改变更记录.md` 末两条：`CHG-20261225-050`（379 部署）、`CHG-20261225-051`（381 回灌）。
- `08_测试验收记录.md` 末两条：`TEST-20261225-043`（379 部署后验收 FAIL=0）、`TEST-20261225-044`（回灌后复验）。
- `09_待办与后续计划.md`：`TODO-20261225-039`（359 遗留三项）、`TODO-20261225-040`（回灌已闭环，剩两项待授权）。
- `19_交接摘要.md` 有 G22-381 回灌节；`<WEB-ROOT-PARENT>\docs\G20魔改知识档案.md` 第 16,720 行有"G22-381 补记"专节（含 `applicationDefaults.applicationPool` 恒空这条踩坑）。

**第一节结论：PASS** —— 379/381R 最终状态与既有台账、部署验收记录完全一致，无漂移。

## 3. 第二节：GM 登录安全模块完整审计

方法分层：**E1 生产源码逐行审查**（`EVIDENCE\05-code-review.txt`，按行号抽取，330 行）、**E2 离线实机（guardtest.exe，18 项）**、**E3 生产实机只读证据**（页面哈希、ACL、日志、状态文件）、**E4 生产实机主动测试（被禁止）**。

### 3.1 登录成功与失败处理 — PASS

- 成功：`GmFailClear(ip)` 清零计数与锁定级别 → `GmAuthLog("login-ok")` → 下发会话 Cookie。`E3`：`21:08:54 login-ok`（default）、`dl` 亦有 login-ok。
- 失败：`GmFailRegister(ip)` → 审计 `login-fail[:lockedNmin][:persist-err]` → 返回提示，不透露剩余次数。`E3`：`21:08:50 login-bad` 存在且早于 login-ok，顺序正确。
- 顺序正确性：锁定判定先于口令比较（`default.aspx` 436–459、`dl.aspx` 514–523、`dlzip.aspx` 349–372 三处一致）→ 锁定期间即使口令正确也拒绝（`E2` T1/T3 覆盖）。

### 3.2 连续 5 次失败锁定 — PASS

`Fails>=5` → `Fails=0`、`LockCount+1`、起始 5 分钟。`E2` T1：连错 4 次不锁定（计数=4）、第 5 次锁定 300 秒、触发后计数归零、锁定级别=1。`E4`（生产连错 5 次）按禁令未做 → NOT TESTED（但不影响判定：同一份代码在 `E2` 已过同参数测试，且生产页哈希与候选一致）。

### 3.3 5/10/20/30 分钟退避 — PASS

`for(i=1;i<LockCount && min<30;i++) min*=2` 且 `>30 → 30`。`E2` T2 实测序列 **300/600/1200/1800/1799 秒**（第 5 次起封顶 30 分钟、末次因跨秒显示 1799）。与设计 5/10/20/30 完全一致。

### 3.4 5 分钟锁定与成功清零 — PASS

`E2` T1（5 分钟锁定 + 剩余秒数）、T3（认证成功清空该 IP 记录与锁定）。当前 `state.tsv` 为 0 行 → 生产无残留锁定（`E3`）。

### 3.5 IPv4 / IPv6 / 代理地址归一 — PASS（含 1 项低风险注记）

`GmIpNorm`：`::ffff:` 前缀剥离、`%zone` 剥离、`<LOOPBACK-V6> → <LOOPBACK>`、`ToLowerInvariant`；`GmIpExempt` 仅回环豁免。`E2` T6 五项全 PASS（IPv4-mapped、<LOOPBACK-V6>、zone-id、仅回环豁免）、T7 回环 10 次不计数不落盘。
注记：`GmIpNorm` 只处理地址形态，**不读 `X-Forwarded-For`**。当前 18085 为直连、无反向代理，属可接受；若今后加前置代理，锁定键会退化为代理 IP（全站连坐），需一并改造。

### 3.6 状态文件并发写入与损坏保护 — PASS

命名互斥体 `G22_GM_FAIL_MUTEX` + 临时文件 `state.tsv.<8hex>.tmp` + `File.Replace`（目标缺失时 `Move`）+ 失败清理 tmp。`E2` T5：12 线程并发失败无丢失（锁定级别=2 余数=2，期望一致）、并发后 0 个临时文件残留。损坏保护：任何字段非法 / 目录缺失 / 读取异常 → `ok=false` → 调用方 fail-closed（`remainSec=30*60`），且损坏时 `GmFailClear` 主动不清（`E2` T4、T11）。空文件视为空状态不误判（T10）。

### 3.7 应用池重启后状态持久化 — NOT TESTED（被禁止）

状态落在磁盘 `state.tsv`、进程内无内存态（代码级：`GmFailRead/GmFailWrite` 每次从文件读写），逻辑上可跨进程重启；但"回收应用池后锁定仍保留"的**实机**验证需回收应用池，属本轮禁止项 → 保持 `TODO-20261225-040` 挂账，结论写"代码级可信、实机未验证"。

### 3.8 日志敏感信息泄露 — PASS

- 审计写入只走 `LogSafe`（去 CR/LF、`|`→`/`、限长 32/64），事件字段是枚举名 + 数值，**不含口令、Cookie 值、Token**。
- 真实凭据形状精扫（提权，`EVIDENCE\02-authlog-secret-scan.txt`）：`gm_csrf=<hex>` 命中 **0**、`pw|pass|password|token|authorization|bearer=<值>` 命中 **0**、64 位十六进制命中 **0**、`gm_ok|gm_auth|gmcsrf` 命中 **0**。
- 首轮"命中 13"是扫描式 `Cookie` 关键词误把事件名 `no-cookie`/`bad-cookie` 当泄漏（自造假阳性），已在精扫中排除并留证（`EVIDENCE\03-authlog-unparsed-shape.txt` 另证 7 行为旧格式而非异常行）。

### 3.9 白名单与 fail-closed — PASS

`AllowClean` 按行去注释/空行后拼 CSV；空/全注释/读失败 → `deny-noallow` + 拒绝。`E3` 日志有 7 条 `deny-ip`，说明拦截链在真实流量上生效。白名单仅本机 + `<LAN-SUBNET>.*`。

## 4. 第三节：遗留测试四分类

完整矩阵见 `TEST_MATRIX.md`（9 大类 34 个检查点，逐项标注证据级别）。汇总：

| 分类 | 数量 | 说明 |
|---|---|---|
| 有实测证据（E2 离线 / E3 生产只读） | 27 | guardtest 18 项 + 生产哈希/ACL/状态/日志 9 项 |
| 仅代码审查证据（E1） | 5 | 持久化可见性、审计双落点、Cookie 属性、锁键与日志 IP 一致性、白名单注释解析 |
| 需生产实测但本轮禁止（NOT TESTED） | 2 | 应用池回收后锁定保留；生产实机连错 5 次触发锁定 |
| 真实缺陷（需最小修复） | 0 高危 / 2 低-中 | 见第 5 节 D1、D2；其余 6 条为 P4 清理/一致性项 |

## 5. 第四节：遗留问题与风险（详见 `ISSUES.md`）

- **D1（低-中风险，逻辑缺口）** `state.tsv` 达到 200 条上限时，`GmFailWrite` 在枚举中途 `break`，**本次新增/变更的 IP 可能不被写盘** → 该 IP 每次失败都从旧文件读到 0，永不锁定；且清理条件要求 `Fails==0`，`Fails>0` 的陈旧记录永不回收，加速占满。触发前提：同一状态文件内已存在 200 个不同源 IP 的计数。当前白名单仅局域网（最多约 254 个地址）→ **当前场景下处于"可达但需刻意铺路"的边界**；若白名单将来放开或引入 IPv6，风险上升为实际可利用的绕过。最小修复：写盘前按 `Until` 升序排序并**强制保留本次变更的 IP**，或对"变更项"单独落盘优先级——不改变 `state.tsv` 字段结构。
- **D2（低风险，保护降级）** `GmFailRegister` 落盘失败时（ACL 破坏、磁盘满、被锁）只返回 `persist-err` 并在审计记录，调用方**不 fail-closed**，于是此后计数永远从旧文件读 0 → 暴力破解保护静默失效（仅留日志痕迹）。最小修复：`err` 非空时按"锁定/拒绝"处理，或在页面显式提示管理员。
- **P4 级（清理/一致性，不影响安全结论）**：`LOGIN_FAIL/LOGIN_LOCK` 死代码；审计 `ip` 用原始 `UserHostAddress` 未归一（IPv6 下与锁键不同形，排障易误判）；`dl.aspx` Cookie 7 天 vs `default.aspx` 12 小时不一致、dl 登录未做 CSRF；`gm_ok` Cookie 无 `Secure`（站点为 HTTP）且 Token 为静态派生（改口令即失效）；提示文案 `_gm_fail` 与实际目录 `_gmfail` 不一致；`gm` 目录 ACL 继承 `Authenticated Users:(M)`（站点整树既有继承，非本轮引入，属加固观察项）。

## 6. 第五节：结论

1. **状态核对 PASS**：379 / 381R 落地状态、台账、交接、知识档案、三端 HEAD 全部一致，GitHub 镜像已追平 `425b063`。
2. **模块审计 PASS**：9 个审计维度中 7 项 PASS、2 项 NOT TESTED（均因任务禁令），**未发现高危缺陷**。
3. **GM 安全修复可以关闭**：G22-379 + G22-381R 的锁定/退避/归一/并发/审计/白名单/fail-closed 均有可复查证据（离線 18/18 + 生产只读）。
4. **建议**：把 D1、D2 作为"GM 锁定强化小补丁"独立立项（改 20 行以内，无需改状态格式、无需重部署三页以外文件），与功能回归并行推进；在授权前**不改任何生产文件**。
5. 本轮**不部署、不启停、不回收**；生产零写入。

## 7. 证据与哈希

`SHA256SUMS.txt`（本目录 11 项稳定件）。原始证据：

- `EVIDENCE\01-gm-secret-state.txt` 密钥目录/ACL/白名单/state.tsv/日志统计
- `EVIDENCE\02-authlog-secret-scan.txt` 凭据形状精扫（0 命中）
- `EVIDENCE\03-authlog-unparsed-shape.txt` 旧格式 7 行形态
- `EVIDENCE\04-prod-snapshot.txt` 三页哈希/服务/应用池/gm 目录 ACL
- `EVIDENCE\05-code-review.txt` 生产源码按行号抽取（330 行）
- `EVIDENCE\06-three-heads.txt` 三端 HEAD（提交前 / 推送后两阶段）

外部引用（不在本目录）：`G22-382\EVIDENCE\05-post-deploy-verify_*.txt`（部署后验收 FAIL=0、guardtest 18/18）、`G22-379\EVIDENCE\02-check.txt`、`G22-381R\EVIDENCE\`。
