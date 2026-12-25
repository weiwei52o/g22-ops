# G22-373 GM v2 受控部署与隔离执行 —— 执行报告

- 执行时间：2026-12-25 19:17—19:23（UTC+8）
- 执行环境：<HOST> / Windows / PowerShell 7.6.4 / 用户 `youyou`（本机 Administrators 成员，日常令牌被 UAC 过滤）
- 执行方式：**UAC 提权子进程**（`Start-Process -Verb RunAs`）跑 `run_elevated_apply.ps1`，实测 `IsAdmin=True` 后按任务书顺序执行
- 最终状态：**部署 PASS / 功能验收 FAIL（发现 v2 页面缺陷）→ 已按任务书第 6 条「立即停止」停在现场，未自行回滚，等幽幽决定**

---

## 一、结论摘要

| 项 | 结论 | 依据 |
|---|---|---|
| 管理员会话 | PASS | 提权进程 `IsAdmin=True`（EVIDENCE\02-elevated-run.log 第 2 行） |
| 应用池身份 = DefaultAppPool | PASS | 编译目录属主 `IIS APPPOOL\DefaultAppPool`，SID `S-1-5-82-3006700770-…-4004696415` |
| 部署包完整性 | PASS | 对 372 `SHA256SUMS.txt` 逐件复算：**一致 50 / 不一致 0 / 缺失 0** |
| 部署前生产零漂移 | PASS | 5 件生产哈希 = `*.BEFORE`，漂移 0 |
| apply -Commit | PASS（exit 0） | 身份 PASS、前置 17 项 PASS、已备份、已写入、写后校验 PASS |
| 密钥外置 + ACL | PASS | 目录 SYSTEM/Administrators=F、DefaultAppPool=R、IIS_IUSRS=R；`_gm_auth.log` 仅 DefaultAppPool=M；无 Authenticated Users、无 Users、目录无写权限（按 SID 核验） |
| 审计可写（端到端） | PASS | `_gm_auth.log` 实测写入 14 条（本次探测产生），主落点可用、未走兜底 |
| 五个 `.bak_*` 隔离 | PASS | 5 件复制到 `08_Quarantine\G22-372-gm-bak`，逐件 SHA256 一致；**源文件原位未动** |
| 服务状态 | PASS（未启停） | 前后均 W3SVC Running / WAS Running / w3wp 1 个 / 18085 监听 |
| **GM 页面可用性** | **FAIL** | 白名单内访问 `default.aspx` → **HTTP 500**（`NullReferenceException` @ `Page_Load`）；`127.0.0.1` 访问全站 `/gm/*` → 404（白名单解析缺陷） |
| 人工登录 / 旧 Cookie / 非白名单拒绝 | NOT RUN | 需人工 + 禁止 POST，见 VERIFY_PLAN |
| GitHub 公开镜像 | BLOCKED | 368/371/372 同一根因（`remote address is not allowed: github.com`），任务书禁止改镜像配置 |

---

## 二、实际做了什么（时间序）

1. **前置检查**（`EVIDENCE\01-preflight.txt`）
   - `IsAdmin=False`（日常令牌）→ 判定必须提权；本机 `Administrators` 组含 `Administrator`、`youyou`，具备 UAC 同意提权条件。
   - 应用池属主 `IIS APPPOOL\DefaultAppPool`，与任务书要求一致。
   - 包 50/50 哈希一致；生产 5 件与 `BEFORE` 逐字节一致（漂移 0）；停用桩 4 件齐备。
   - 服务基线：W3SVC Running/Automatic、WAS Running/Manual、w3wp 1、18085 监听 `:: pid=4`。
   - `/gm` 目录 ACL 仍全继承（`Authenticated Users:(I)(M)` 等），与 372 记录一致。
2. **UAC 提权执行**（`EVIDENCE\02-elevated-run.log`）
   - `apply.ps1 -Commit` → **exit 0**：身份核对 PASS → 前置校验 PASS → 备份 4 件到 `…\G22-372\rollback\at_20261225_191818\gm` → 建 `D:\g22\_newshop\server\server_gmsecret`（gm.pass 24B、gm.allow.txt 243B、预建 `_gm_auth.log` 0B）→ 设 ACL → 覆盖 4 件 → 写后校验 PASS。
   - `quarantine_bak.ps1 -Commit` → **exit 0**：5 件复制 + 逐件校验 PASS，源未动。
   - `verify.ps1 -NoPost` → **exit 1**：脚本自身在第 21 行 `$script:F++` 崩溃（`$F` 与循环变量 `$f` 同名，PowerShell 变量名大小写不敏感）→ **验收未产出**。属工具缺陷，非生产问题。
3. **补验**（因为上一步崩在文件层之前）
   - 修 `$F/$f` 冲突后复制为 `verify_fixed.ps1`（**不改 372 包内文件**，保持 372 包哈希不变），提权重跑：文件/凭据/ACL 层 **22 PASS**，HTTP 层 8 FAIL（原因见第四节）。
   - 独立只读探测定位 404/500 真因：`probe_http.ps1`、`curl.exe`、`EVIDENCE\06-iis-bindings.txt`、`07-authlog-read.txt`、`07b-allow-parse.txt`、`08-default-lan.html`。

---

## 三、部署后的生产实际状态（已上线，未回滚）

- **生产 4 件 = 372 v2 payload**：`dl.aspx FCE29E11…`、`dlzip.aspx 0DAEC87D…`、`default.aspx DD6C6532…`、`RechargeAdmin.aspx.cs B87EC578…`（`RechargeAdmin.aspx` 未动，`54EBC6C2…`）。
- **口令已外部化**：`D:\g22\_newshop\server\server_gmsecret\gm.pass`（24B），旧硬编码口令在 4 件生产文件中已不存在（布尔比对 PASS，明文未输出、未入库）。
- **ACL**（实测 icacls + SID：
  - 目录：`SYSTEM=F`、`Administrators=F`、`IIS APPPOOL\DefaultAppPool=R`、`IIS_IUSRS=R`；继承已移除；**无写权限授予应用池**。
  - `_gm_auth.log`：`SYSTEM=F`、`Administrators=F`、`DefaultAppPool=M`（仅此身份可写）。
- **审计已工作**：`_gm_auth.log` 现有 14 条 `deny-ip` 记录（来自本次只读探测），证明写入链路端到端可用，且未落到 CodegenDir 兜底。
- **隔离区**：`D:\G22_CENTER\08_Quarantine\G22-372-gm-bak\` 5 件 + `SHA256SUMS.txt`；五个 `.bak_*` 生产源文件**仍在原位未删未移**。
- **服务**：未启停，状态与部署前完全一致。

---

## 四、发现的两个真缺陷（这是本次停在现场的原因）

### F1（阻断级）`default.aspx` 运行时 500 —— GM 登录页不可用

- 现象：白名单内请求 `http://<LAN-HOST>:18085/gm/default.aspx` → **HTTP 500**，ASP.NET 黄页：
  `System.NullReferenceException`，堆栈 `ASP.gm_default_aspx.Page_Load(Object, EventArgs)`（`EVIDENCE\08-default-lan.html` 原文）。
- 根因：`payload\gm\default.aspx:228` `string op = F("op");`，而 `F(string k)`（第 139 行）= `return Request.Form[k];`。**GET 请求没有 Form，索引器返回 null**，第 230 行 `if (op.Length > 0 && …)` 直接 NRE。同一文件第 322 行已有 `F("ip") ?? ""`，说明作者知道可能为 null，唯独 `op` 漏了。
- 引入点：G22-370 把 CSRF 校验提到 `Authed()` 之前（370 payload 第 214/216 行同样写法），372 原样继承；**离线编译查不出运行时 NRE**，371/372 的复核只到"编译 + 文件 + ACL"层，没有人在白名单内真正 GET 一次。
- 为何此前没暴露：`127.0.0.1` 被 F2 挡住，一直走 404 分支（第 226 行 `!IpAllowed()` 提前 return），`op` 那段根本执行不到。**F2 意外遮蔽了 F1**。

### F2（功能级）白名单解析把注释行粘到首个 IP —— `127.0.0.1`/`::1` 永不命中

- `gm.allow.txt` 内容为 2 行 `#` 注释 + `127.0.0.1,::1,192.168.1.*`。
- 页面 `IpAllowed()` 把**整份文件**按 `,` 切分再 `Trim()`，于是首个 token = `"# G22 /gm 访问白名单（…）\r\n# 20261225 G22-370：…）\r\n127.0.0.1"`（长度 115）→ 与 `127.0.0.1` 永不相等。
- 实测：`127.0.0.1 → False`、`<LAN-HOST> → True`、日志 `EVIDENCE\07b-allow-parse.txt`、`07-authlog-read.txt`。
- 影响：本机（含 `hosts` 里 `127.0.0.1 rd.343499.xyz`，页面自己提示的访问地址 `http://rd.343499.xyz:18085/gm/default.aspx`）**一律 404**；局域网 `192.168.1.*` 可达（此时撞上 F1 的 500）。
- 结论：fail-closed 本身是对的（读不到 = 拒绝），但**"读到了却解析错"**把白名单写歪了，属 372 交付缺陷。

---

## 五、v3 修复候选包（已备好，**未部署**）

目录：`D:\G22_CENTER\07_Deploy\G22-373\fix_v3\payload\gm\`

| 文件 | 改动 | 大小 | SHA256 |
|---|---|---|---|
| `default.aspx` | `F()` 改为 `return Request.Form[k] ?? "";` + 插入 `AllowClean()` + 调用点改 `AllowClean(GmSecret(...))` | 173,461 B | `FACE111BE38E8404D4BB3774B87FC6F5D9E9421FE7625391384785B8050B8BA4` |
| `dl.aspx` | 插入 `AllowClean()` + 调用点替换 | 33,226 B | `4F7A2D3D53D84F5B83660782294CCE43E8B4E50D08B51AA84C567BDB098DF076` |
| `dlzip.aspx` | 同上 | 10,369 B | `589DB609AEC79D4D835FE8ECB785D2A3D222267ABF3B75AD01FC62C9960FF2D2` |

`AllowClean()` 语义：按行去 `#` 注释、去空行，再拼成纯 CSV；全注释/空 → 空串 → 仍走 fail-closed。

离线证据：
- 编译：3 件 script 块 + 渲染块（dl.aspx 58 块、dlzip 1 块）**v2/v3 全 PASS，FAIL=0**（`EVIDENCE\09b-compile-check-v3.txt`）。
- 语义实测（把 v3 里抽出的 `AllowClean` 原样编成 exe，用真实白名单文件跑）：`clean=[127.0.0.1,::1,192.168.1.*]`，`127.0.0.1→True`、`<LAN-HOST>→True`、`8.8.8.8→False`、全注释→长度 0（`EVIDENCE\10-allowclean-test.txt`）。
- 部署脚本：`apply_v3.ps1` DRY-RUN **exit 0**（身份 PASS、前置 PASS、候选包无旧口令）；`rollback_v3.ps1` DRY-RUN exit 0。
- 部署范围：**只覆盖上述 3 个页面**；密钥目录、ACL、web.config、Launcher/updates、数据库、服务一律不动。

---

## 六、未执行 / 需授权事项

| 项 | 状态 | 说明 |
|---|---|---|
| 部署 v3 修复包 | **NOT RUN，待授权** | 需重新 `apply_v3.ps1 -Commit`（管理员会话），之后才会出现可用的 GM 登录页 |
| 人工登录（新口令） | NOT RUN | 需幽幽在浏览器手输；任务书禁止我读取/输出新口令、禁止 POST |
| 旧 Cookie 失效实测 | NOT RUN | 需人工先登录再验旧 Cookie |
| 非白名单 IP 拒绝 | NOT RUN | 本机只有 `<LAN-HOST>`（白名单内），无法造非白名单源；只做到"非白名单 IP 解析判定为 False"的单元级证据 |
| 充值/发物品/删角色回归 | NOT RUN（禁止） | 任务书明确禁止真实业务动作 |
| 五个 `.bak_*` 移出 web 根 | NOT RUN | 只授权复制，源必须保留 |
| GitHub 镜像同步 | BLOCKED | 与 368/371/372 同因，禁改配置 |
| 368 遗留（364 部署等） | NOT RUN | 不在本轮范围 |

---

## 七、安全停用方案（若幽幽决定"先别修、先关掉 GM"）

现成可用：`…\G22-372\rollback\disable\*.DISABLED` 是 4 个返回 503 的停用桩，`rollback.ps1 -Mode Disable` 可一键把 4 件换成停用桩（先备份现场到 `rollback\at_<时间戳>\`）。**注意：当前状态本身已是"打不开"（登录页 500 / 本机 404），停用只是把不可用变成显式的 503，避免 500 黄页暴露堆栈信息。** 该动作需授权。

不建议回滚到 `RestoreBefore`：BEFORE 版本含已进公开 Git 历史的旧硬编码口令，`rollback.ps1` 本身就硬拒绝（exit 5）。

---

## 八、证据索引（EVIDENCE\）

| 文件 | 内容 |
|---|---|
| `01-preflight.txt` | 部署前：身份、组、应用池、包 50/50、生产 5 件哈希、备份完整性、服务基线、`/gm` ACL、密钥目录现状 |
| `02-elevated-run.log` | **提权执行全日志**：apply（含身份/前置/ACL/写后校验）/ quarantine / verify / 服务前后 / 部署后哈希对照 |
| `02-elevated-summary.txt` | 退出码汇总（APPLY=0 / QUARANTINE=0 / VERIFY=1） |
| `05-verify-output.txt` | `verify_fixed.ps1` 逐项结果（文件/凭据/ACL 22 PASS；HTTP 层 8 FAIL） |
| `05b-http-probe.txt` | 只读 HTTP 探测（含 `/version.txt 200` 证明站点在服务） |
| `06-iis-bindings.txt` | IIS 站点/绑定/应用池/应用物理路径（`mabinogi-web` → `D:\g20s2\web` Junction → `wwwroot\web`） |
| `07-authlog-read.txt` | `_gm_auth.log` 14 条实测记录 + 密钥目录 ACL |
| `07b-allow-parse.txt` | 白名单原文逐行 + 按页面算法模拟切分（说明 127.0.0.1 为何不命中） |
| `08-default-lan.html` | `default.aspx` 的 500 黄页原文（NullReferenceException + 堆栈） |
| `09-build-v3.txt` / `09b-compile-check-v3.txt` | v3 构建记录 / 编译校验 |
| `10-allowclean-test.txt` | `AllowClean` 真实文件语义实测 |

---

## 九、纪律自查

- 未启动/停止任何服务；未写数据库；未执行任何 POST / 充值 / 重置 / 加物品；未登录 GM。
- 未开放公网 GM；未改 IIS 全局绑定与下载链路（`/version.txt` 仍 200，`dl.ashx` 未动）。
- 未移动/删除五个 `.bak_*` 源文件；未清理历史日志中的旧口令（`web\logs\all_req.log` 原样）。
- 未改 NAS / Gitea / GitHub 镜像配置；未强推、未重写历史。
- 新口令未出现在本报告、任何日志、任何清单里；`HASHES.txt`/`SHA256SUMS.txt` 均不登记 `gm.pass`。
- 发现缺陷后**未自行回滚**，按第 6 条停在现场并保留全部证据。
