# G22-372 验证方案（VERIFY_PLAN）

工具：`verify.ps1`　原则：**默认零副作用** —— 不发任何 POST、不触发任何 GM 业务动作（发版/暂停/恢复/回退一律不碰）。未执行的检查写 `NOT RUN`，**不写 PASS**。

---

## 一、模式矩阵

| 模式 | 命令 | 发 HTTP? | 发 POST? | 用途 |
|---|---|---|---|---|
| 默认（推荐） | `verify.ps1` | 4 个无参 GET | 否 | 部署后第一时间跑 |
| 显式无 POST | `verify.ps1 -NoPost` | 同默认 | 否 | 同默认，语义显式 |
| 全离线 | `verify.ps1 -NoHttp` | 否 | 否 | 无法访问 18085 时（如只在文件层取证） |
| 动作负向探测 | `verify.ps1 -AllowActionProbes` | 额外 1 个 `?a=reset&c=ZZTEST` GET | 否 | 需单独授权；用假参数验证「无 token 被拒」 |
| POST 负向探测 | `verify.ps1 -AllowPost` | 额外 1 个 POST（`a=reset`,`c=ZZTEST`） | 是 | 需单独授权；用假参数，不做真实业务 |

> 负向探测只发**假目标**（`c=ZZTEST`），期望被 403 拒；即使逻辑失效，最多产生一条失败审计，不会对真实授权码/文件做任何动作。

---

## 二、三层检查内容

### L0 授权依据（文件级，无 HTTP）

| 检查 | 期望 |
|---|---|
| `Temporary ASP.NET Files\root` 属主 | `IIS APPPOOL\DefaultAppPool` |
| 池 SID 解析 | `S-1-5-82-3006700770-424185619-1745488364-794895919-4004696415` |

这条是「为什么可以给这个身份授读」的**实证前提**，不是猜的。

### L1 文件与 ACL（无 HTTP）

| 检查 | 期望 |
|---|---|
| 生产 4 件 = 候选包 4 件（SHA256） | 一致 |
| 生产 4 件不含硬编码旧口令 | 全部 False（布尔比对，不打印明文） |
| 密钥目录存在且在 web 根之外 | `D:\g22\_newshop\server\server_gmsecret`，不含 `wwwroot` |
| `gm.pass` 长度 / 哈希 | 24B、与候选包一致 |
| `gm.allow.txt` | 含 `127.0.0.1,::1,192.168.1.*`，**不含** `10.*` |
| 目录 ACE 含池 SID 且 Read | 是 |
| 目录 ACE 无 `S-1-5-11` / `S-1-5-32-545` | 是 |
| `_gm_auth.log` 已预创建 | 是（缺失即 FAIL，因为审计会退到 CodegenDir） |
| `_gm_auth.log` ACE 含池 SID 且 Write | 是 |
| `_gm_auth.log` 无 `S-1-5-11` | 是 |

### L2 HTTP 只读（默认 4 个无参 GET，`127.0.0.1:18085`）

| 请求 | 期望 | 说明 |
|---|---|---|
| `GET /gm/default.aspx` | 200 | 能 200 即反证「工作进程读得到白名单文件」（白名单不可读会 fail-closed 到 404） |
| ↳ 页面含 `GM_CSRF` 脚本 | 是 | CSRF 机制在位 |
| ↳ `gm_csrf` Cookie | `HttpOnly` + `SameSite=Lax` | 防 XSS 读取 + 防跨站带入 |
| `GET /gm/dl.aspx` | 200 | 同上；页面应含 `name="csrf" value="<32hex>"`，且**不得**出现 `<a href="?a=…">`（GET 动作链接已移除） |
| `GET /gm/dlzip.aspx` | 403 | 该端点未认证即拒 |
| `GET /gm/RechargeAdmin.aspx` | 200 | 页面在位，且**不得**出现 `name='k'` / `name="k"`（旧 `?k=` 入口已移除） |

### L3 负向门禁（默认 NOT RUN）

| 请求 | 期望 | 开关 |
|---|---|---|
| `GET /gm/dl.aspx?a=reset&c=ZZTEST` | 403 | `-AllowActionProbes` + 授权 |
| `POST /gm/dl.aspx` (`a=reset`,`c=ZZTEST`) | 403 | `-AllowPost` + 授权 |

---

## 三、脚本覆盖不到、必须人工做的四查

`verify.ps1` **不读、不输出**新口令，因此「用新口令登录成功」这一条只能人工确认：

1. 打开 `/gm/default.aspx`，用**新口令**登录 → 成功。
2. 退出后再试**旧口令** → 必须被拒（页面不给出任何区分性提示）。
3. 部署前已持有的**旧 Cookie**（`gm_auth` 等）→ 刷新后必须失效（因签名密钥随之变化）。
4. 确认地址栏 `?k=` 方式**不再可用**（直接访问 `dl.aspx?k=<旧值>` 应 404/403，`RechargeAdmin` 同理）。

人工完成后，把「谁、何时、结果」写进 `EVIDENCE\07-manual-login.txt`（本轮尚未部署，故此文件未创建）。

---

## 四、判定与出口

- 输出末尾一行：`PASS=<n>  FAIL=<n>  NOT RUN=<n>`，任一 FAIL → 脚本 `exit 1`。
- 报告纪律：FAIL 逐条列出；NOT RUN 逐条列出**原因**；不得把 NOT RUN 计入 PASS，也不得因为「大概率没事」写 PASS。
- 出现 `AUTHLOG_ERR` 横幅 → 说明审计双落点均失败，按 `ROLLBACK_PLAN.md §4` 补 ACL，修好后重跑 L1/L2。

---

## 五、部署后与玩家的隔离确认

| 项 | 期望 | 手段 |
|---|---|---|
| `/updates` 下载清单 | 200 且内容未变 | 浏览器/`Invoke-WebRequest` 只看状态码与首屏，不改任何文件 |
| `/_master/Launcher*`、`/_master/updates*` | 未被本次变更触碰 | 文件时间戳/SHA256 与部署前快照对照（`EVIDENCE\04-env-snapshot.txt`） |
| `/gm/*` 与玩家链路的调用关系 | 无 | 本轮已核：`/gm` 仅 GM 自己使用（近两天访问来源 127.0.0.1 与 192.168.1.3） |

---

## 六、本轮已执行 vs 未执行

| 层 | 状态 | 依据 |
|---|---|---|
| L0 授权依据 | **已执行（部署前已核）** | `EVIDENCE\04-env-snapshot.txt` §2/§3 |
| L1 文件与 ACL | **未执行**（密钥目录尚未创建，ACL 未设） | 部署后才有对象 |
| L2 HTTP 只读 | **未执行**（当前生产仍是旧页面） | 部署后执行 |
| L3 负向门禁 | **未执行** | 需授权 |
| 人工四查 | **未执行** | 部署后人工 |

> 说明：本轮只在**包内**做了等价验证 —— 编译 0 错、120 项静态断言、apply DRY-RUN（身份核对 PASS）、rollback 三模式 DRY-RUN。这些证明「包是对的、脚本逻辑是对的」，**不证明「部署后的生产是对的」**；后者只能由上述 L1–L3 + 人工四查给出。
