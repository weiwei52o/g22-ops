# G22-380 执行报告：378 登录审计闭环 + 379 候选包最终复核

- 执行时间：2026-12-25 20:56 — 21:10（本地，UTC+8）
- 执行环境：`<HOST>`（Windows，pwsh 7.6.4），普通会话 `IsAdmin=False`；密钥目录/审计日志读取走提权只读会话
- 任务边界（严格遵守）：不部署 379、不启停服务、不回收应用池、不写数据库、不改生产 ACL/页面/状态文件、不改 NAS/Gitea/GitHub、不轮换 `gm.pass`、不输出任何口令明文、**不冒充人工登录**

## 一、结论速览

| 项 | 结果 |
|---|---|
| 377+378 生产文件哈希 | **PASS**：6 个 GM 文件 + 5 个 `.bak_*` 与上轮部署后基线逐一相同，无漂移 |
| IIS 状态 | **PASS**：`W3SVC=Running`，`w3wpid=1188`，站点 `mabinogi-web` Started，物理根 `<WEB-ROOT-PARENT>\web`，根应用 `DefaultAppPool`，身份 `ApplicationPoolIdentity` |
| `_gm_auth.log` 可写与格式 | **PASS**：1,367 B / 26 行，mtime 20:44:54（部署后仍在写），字段 `时间 | 页面 | 事件 | ip=`；无口令明文（命中 0） |
| 378 登录审计 E3（人工一次错一次对） | **NOT RUN**：需幽幽本人操作，任务卡禁止代做；已备好一键读取脚本，见第五节 |
| 379 候选包 11 项复核 | **PASS ×11，FAIL=0**（详见 `REVIEW_379.md`） |
| 379 离线校验复跑 | **PASS**：`check_379.ps1` exit=0，46 项 PASS、FAIL=0（三页编译 + 18 单测 + 静态断言） |
| 部署后验证方案 | **已产出**（`VERIFY_PLAN.md`），全部无副作用 |
| 生产写入 | **0 字节**：三页、ACL、状态目录、日志内容均未被本轮改动（三页哈希三次复核均为基线） |
| 部署动作 | **未执行**，等幽幽批准 |

## 二、378 登录审计现状（实测）

基线（`EVIDENCE\07-authlog-baseline.txt`，21:02:35 提权只读）：

- `Length=1367 B`，`mtime=2026-12-25 20:44:54`，`总行数=26`，`SHA256=D152D580…93D4F`
- 事件分布：19 点 17 行、20 点 9 行；类型以 `deny-ip`、`no-cookie` 为主，另有 1 行 `dl | login-ok`（20:12:48，`dl` 页面历史登录）
- 口令泄露静态检查：含口令明文行数 **0**，含 `pass`/`pw=` 字样行数 **0**

**关键缺口**：目前全文件**没有 `login-bad` 事件**（`default.aspx` 的错密码路径从未被真实触发）。这正是 E3 必须由真人补齐的原因：`login-bad`/`login-ok` 这对事件只能由真实登录产生，脚本伪造即违反任务卡。

## 三、379 复核要点（11 项）

完整表格见 `REVIEW_379.md`，此处只摘“值得单独说”的三条：

1. **应用池回收后锁定保留**：生产未部署，用跨进程夹具等价验证——进程 1 连错 5 次得 `LOCKED remain=299`，**全新进程** 读同一 `state.tsv` 仍得 `LOCKED remain=299`。进程边界 = AppDomain 重建 = 应用池回收，因此“回收会不会把锁定洗掉”这个疑问已被证明不成立。损坏状态时得 `fail-corrupt:badfields:line1`（remain 1800），且回环 `<LOOPBACK>` 仍放行（管理员恢复通道不被自己锁死）。
2. **回环通道不可被请求头伪造**：三页静态扫描 `X-Forwarded-For / X-Real-IP / Client-IP / HTTP_X_FORWARDED / Headers[ / ServerVariables` 命中 **0**；IP 唯一来源是 `Request.UserHostAddress`（IIS 按 TCP 连接给出），客户端无法用头部把自己伪装成 `<LOOPBACK>` 从而绕过计数。
3. **`server_gmsecret` 父目录 ACL 未变**（提权实测）：`IIS_IUSRS:(R)`、`DefaultAppPool:(R)`、`Administrators:(F)`、`SYSTEM:(F)`，**目录层没有任何写权限**；只在将要新建的 `_gmfail` 子目录内给 `DefaultAppPool` 修改权。`gm.allow.txt` 仍 `3C619BFC…`、`gm.pass` 仍 8 B `1BC10EEC…`（未读内容）。

## 四、本轮对脚本的两处修正（只动 `07_Deploy`）

| 文件 | 改动 | 目的 |
|---|---|---|
| `G22-379\rollback_379.ps1` | 新增 `-RemoveState` / `-StateDir`（默认 `…\server_gmsecret\_gmfail`），加两道保险：目录名必须恰为 `_gmfail`、三页必须已全部回基线，否则拒绝；清理前强制备份 `state.tsv.bak_<stamp>` | 原方案只说“可人工清理”，没有可执行路径，属于回滚闭环缺口 |
| `G22-380\verify_380.ps1`（新建） | ACL 演练顺序改为“先设文件 ACL → 再收紧目录 → 最后做写入拒绝探针” | 非管理员上下文先收紧目录会导致路径不可达而自锁；改序后既能跑通，又能实测证明最小权限真的挡住了普通用户 |

`apply_379.ps1` **未改动**（它本身以管理员运行，顺序无问题）。

## 五、给幽幽的两个动作（唯一需要人工的部分）

1. 本机浏览器打开 `http://<HOST>:<PORT>/gm/default.aspx`，**第一次故意输错密码**；
2. **第二次输入正确密码**（口令不轮换、不改、不外传）。

两步做完告诉豆包一句“登录过了”，我立刻用管理员会话执行：

```powershell
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-380\read_authlog_admin.ps1 -Tag after-login
```

核对四件事：`login-bad` 出现且带 `ip=`、`login-ok` 紧随其后、两次时间差与操作吻合、日志行数从 26 增长且仍无口令明文。若 `login-bad` 不出现或 `login-ok` 缺失，则 378 判 FAIL，转入排查而不是部署 379。

## 六、证据清单

| 文件 | 内容 |
|---|---|
| `EVIDENCE\02-check379-rerun.txt` | `check_379.ps1` 全量复跑（exit=0，46 PASS） |
| `EVIDENCE\03-review-379.txt` | 11 项复核完整输出（FAIL=0） |
| `EVIDENCE\04-secretdir-acl.txt` | 密钥目录/关键文件 ACL、哈希、应用池与站点状态、GM 目录哈希、五个 `.bak_*` |
| `EVIDENCE\04b-apppool-identity.txt` | `applicationHost.config` 摘录：`DefaultAppPool` + `processModel identityType="ApplicationPoolIdentity"` |
| `EVIDENCE\06-rollback-removestate.txt` | 沙箱回滚（含 `-RemoveState`）实测 |
| `EVIDENCE\07-authlog-baseline.txt` | 审计日志基线（26 行 / 1,367 B / 无口令） |
| `07-authlog-after-login.txt` | **待生成**（幽幽登录后） |

## 七、三方与资产状态

- 本地 / Gitea / GitHub 分别见 `GIT_STATUS.txt`；
- 本轮**不改** NAS、Gitea 服务配置、GitHub 镜像策略，镜像若仍 BLOCKED 只如实记录；
- 口令保持现状：`gm.pass` 8 B、哈希 `1BC10EEC…40B4F`，未读、未改、未轮换。

## 八、待幽幽决定

1. 现在能否做那两次登录（能 → E3 当场闭环；不能 → 本项维持 NOT RUN，379 部署继续挂起）；
2. `dlzip` 的“带错 Cookie 才计数、无 Cookie 不计数”是否符合“三入口统一计数”的业务预期；
3. `server_gmsecret\_gmfail\` 子目录给 `DefaultAppPool` 修改权是否可接受；
4. 379 是否进维护窗口部署（本轮不视为授权）。
