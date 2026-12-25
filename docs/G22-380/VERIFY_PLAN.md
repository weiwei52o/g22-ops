# G22-380 部署后验证方案（无副作用）

## 一、总原则

1. **只做 GET，不带参数**。任何 POST（登录、充值、重置、加物品、查库）一律不做。
2. 每个请求都只看“状态码 + 固定文案 + 审计日志是否追加”，不解析业务数据。
3. 判定只有三档：**PASS / FAIL / NOT RUN**。做不到就写 NOT RUN，不补写 PASS。

## 二、请求矩阵（部署后逐条跑）

| # | 请求 | 期望 | 说明 |
|---|---|---|---|
| V1 | `GET /gm/default.aspx` | 200 | 页面可达；不应出现 500 / `NullReferenceException` |
| V2 | `GET /gm/dl.aspx` | 200 | 同上 |
| V3 | `GET /gm/dlzip.aspx`（无 Cookie） | 403 `no auth` | 未登录不得放行；同时应落 `no-cookie` 审计事件 |
| V4 | `GET /gm/RechargeAdmin.aspx` | 200 | 377 白名单修复的回归项 |
| V5 | `GET /gm/<不存在页>` | 404 | 404 处理未被误改成 500 |
| V6 | `GET /` | 302 | 站点根行为未被影响 |
| V7 | `GET /dl.ashx`（无 `X-G22-FP`） | 403 | 主机指纹门禁仍在 |

> V1–V7 均为只读；`dl.ashx` 不带指纹头只返回拒绝，不涉及业务写入。

## 三、白名单验证（不改规则，只观察）

| # | 来源 | 期望 |
|---|---|---|
| W1 | `<LOOPBACK>` | 允许（回环豁免） |
| W2 | `::1` | 允许（归一为 <LOOPBACK>） |
| W3 | 局域网合法 IP（现有名单内） | 允许，且**不再**出现 404 |
| W4 | 名单外 IP | 拒绝（404/403 之一，但必须是“拒绝”而不是放行） |

`gm.allow.txt` 缺失 / 为空 / 全为注释时，必须 **fail-closed**（拒绝）。该三点本轮已由 377 的 `AllowClean` 逻辑与离线用例覆盖（E1/E2）；生产侧属破坏性测试，**部署当天不做**，只记录为“设计已证、生产未测”。

## 四、审计日志验证

| # | 检查 | 期望 |
|---|---|---|
| A1 | `_gm_auth.log` 行数与 mtime 随 V1–V4 增长 | 必须增长 |
| A2 | 事件类型 | V3 → `no-cookie`；白名单拒绝 → `deny-ip` |
| A3 | 字段完整 | 每行含 `时间 | 页面 | 事件 | ip=…` |
| A4 | 无口令 | 全文件**不得**出现口令明文或 `pw=`/`pass` 字样 |
| A5 | 权限 | `DefaultAppPool:(M)`、`Administrators/SYSTEM:(F)`，无 `IIS_USRS` 写 |

读取方式：管理员会话跑 `read_authlog_admin.ps1 -Tag post`，输出落到 `EVIDENCE\07-authlog-post.txt`。

## 五、锁定机制验证（**不在生产做**）

- 生产故意连错 5 次会真实锁定管理员自己的 IP，属“有副作用验证”，**禁止**。
- 采用两条已完成的等价证据替代：
  1. `check_379.ps1` 的 T1–T11 单测（阈值 5、退避 5/10/20/30/30、成功清零、并发不丢、损坏 fail-closed、上限 200、过期回收）；
  2. `verify_380.ps1` 的跨进程夹具：进程 A 连错 5 次 → `LOCKED remain=299`，**全新进程 B** 仍读到 `LOCKED remain=299`（等价应用池回收）；损坏状态 → `fail-corrupt:badfields:line1` 且回环仍放行。
- 生产侧只记录：状态目录是否创建成功、`state.tsv` 是否为 0 字节空库（首次请求前）、ACL 是否符合最小权限。

## 六、判定表（部署当天填写）

| 项 | 结果 | 证据文件 |
|---|---|---|
| V1–V7 | PASS / FAIL | `EVIDENCE\08-get-matrix-post.txt` |
| W1–W4 | PASS / FAIL / NOT RUN | 同上 |
| A1–A5 | PASS / FAIL | `EVIDENCE\07-authlog-post.txt` |
| ACL（目录 + state.tsv） | PASS / FAIL | `EVIDENCE\09-acl-post.txt` |
| 锁定机制（生产） | **NOT RUN**（设计上就不做） | 替代证据见第五节 |
| 登录审计 E3（人工登录） | 待幽幽操作 | `EVIDENCE\07-authlog-after-login.txt` |

## 七、唯一允许的“人工动作”

登录验证仅限幽幽本人：一次错误密码 + 一次正确密码，然后由豆包在管理员会话读日志核对 `login-bad` / `login-ok`。豆包不得代做、不得用脚本伪造 POST。
