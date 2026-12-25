# G22-379 候选包最终复核（G22-380）

- 复核时间：2026-12-25 21:00 — 21:03（本地）
- 复核对象：`<DEPLOY-ROOT>\G22-379\payload\gm\` 三页候选 + `apply_379.ps1` / `rollback_379.ps1` / `check_379.ps1`
- 复核方式：**只读**。未部署、未启停服务、未写生产文件、未写数据库、未改 NAS/Gitea/GitHub、未读或输出任何口令明文
- 总判定：**11 项全部 PASS，FAIL=0**（`EVIDENCE\03-review-379.txt`）
- 证据等级：静态与离线实测为 E1/E2 级；生产侧 ACL 为 E1 级实测（提权只读）；**唯一未闭环的实机项仍是登录审计 E3，需幽幽本人登录，见 `REPORT.md` 第 4 节**

## 一、11 项复核结论

| # | 复核项 | 结论 | 关键证据 |
|---|---|---|---|
| 1 | 三页生产基线哈希 | PASS | `default.aspx` 174,339 B `7895EE5C…0C43`、`dl.aspx` 33,226 B `4F7A2D3D…F076`、`dlzip.aspx` 10,369 B `589DB609…F2D2`，与 G22-377/378 部署后基线逐字一致 |
| 2 | 候选包哈希与登记值 | PASS | `183,134 B 1FB1F854…695A` / `43,010 B 6DC589E5…F5` / `20,239 B 081C776F…58B`，三者均 ≠ 生产基线（证明尚未部署） |
| 3 | `_gmfail` 目录 ACL 规格 | PASS（规格演练 + 脚本静态） | 生产尚未创建该目录，用临时目录按 `apply_379.ps1` 同参数实跑 icacls：目录 `SYSTEM/Administrators (OI)(CI)F`、`IIS APPPOOL\DefaultAppPool (OI)(CI)M`、`IIS_IUSRS (OI)(CI)RX`、继承已断无 `Authenticated Users`；`state.tsv` 文件级仅 `DefaultAppPool:(M)`；当前登录用户实际写入被拒（最小权限生效） |
| 4 | `server_gmsecret` 父目录 ACL 未被改动 | PASS | 提权只读 `icacls`：`IIS_IUSRS:(OI)(CI)(R)` / `IIS APPPOOL\DefaultAppPool:(OI)(CI)(R)` / `Administrators:(OI)(CI)(F)` / `SYSTEM:(OI)(CI)(F)`，**目录层无任何写权限**；`gm.allow.txt` 哈希仍 `3C619BFC…EBDC4`、`gm.pass` 仍 `1BC10EEC…40B4F`（8 B，未读取内容） |
| 5 | 并发写入与原子替换 | PASS | `check_379.ps1` T5：12 线程并发失败 → 锁定级别 2、余数 2（无丢失），`.tmp` 残留 0；写路径为 `state.tsv.<8hex>.tmp` + `File.Replace`，失败返回 `write:<Type>` 由调用方包成 `persist-…` 入审计 |
| 6 | 状态文件损坏 fail-closed | PASS | T4：`garbage-line-without-tabs` → `LOCKED why=fail-corrupt:badfields:line1`（remain 1800）；跨进程复验同样命中 `fail-corrupt:badfields:line1`；T11 目录缺失同样 fail-closed；T10 空文件视为空库不误判 |
| 7 | 应用池回收后锁定保留 | PASS（等价代理验证） | 生产未部署，采用跨进程代理：进程 1 连错 5 次 → `LOCKED remain=299`；**全新进程** 读同一状态目录 → `LOCKED remain=299`。进程边界等价于 AppDomain 重建/应用池回收 |
| 8 | IPv4 / IPv6 / IPv4-mapped 归一 | PASS | 10 组全部命中：`::1`→`<LOOPBACK>`(EXEMPT)、`::ffff:<LOOPBACK>`→`<LOOPBACK>`(EXEMPT)、`::FFFF:…` 大小写不敏感、`::ffff:<LAN-HOST-B>`→`<LAN-HOST-B>`(COUNTED)、`2001:DB8::1`→小写、`%eth0` 剥除、首尾空格剥除；仅回环豁免 |
| 9 | `dlzip` Cookie 计数口径 | PASS | 源码路径断言：`if(!Authed())` 内先 `GmFailLocked`，再 `zc != null && Value.Length>0` 才 `GmFailRegister`，否则 `GmAuthLog("no-cookie")` 不计；通过后 `GmFailClear` 清零；三页各含 1 处内联实现 + 1 处调用 |
| 10 | 回环恢复通道不可被请求头伪造 | PASS | 三页静态扫描：`X-Forwarded-For / X-Real-IP / Client-IP / HTTP_X_FORWARDED / Headers[ / ServerVariables` 命中 **0**；IP 唯一来源为 `Request.UserHostAddress`（default 3 处、dl 2 处、dlzip 2 处），该值由 IIS 按 TCP 连接给出，客户端无法用请求头改写 |
| 11 | 回滚能否恢复三页 + 状态文件 + ACL | PASS（含新增强化） | 沙箱 `apply -Commit` → `rollback -Last -Commit -RemoveState` exit=0：三页逐字回到基线（哈希逐个对比）；`state.tsv` 清理前自动备份为 `state.tsv.bak_<stamp>`；状态目录连同其 ACL 整体删除；生产三页全程哈希未变 |

## 二、复核中发现并已修正的两个脚本问题（不改生产）

1. `_gmfail` ACL 演练的“先收紧目录再设文件 ACL”顺序在**非管理员**上下文会因目录遍历被拒而失败。真实 `apply_379.ps1` 以管理员运行不受影响，但复核脚本改为“先设文件 ACL、再收紧目录、最后做写入拒绝探针”，既避免自锁，又能实测证明最小权限。
2. `rollback_379.ps1` 原先只提示“状态目录保留，可人工清理”，没有可执行路径。已新增 `-RemoveState` / `-StateDir`（默认 `<JUNCTION-SERVER>\server_gmsecret\_gmfail`），并加两道保险：目录名必须恰为 `_gmfail`、且三页必须已全部回到基线，否则拒绝清理；清理前强制备份 `state.tsv`。

> 上述两处改动只涉及 `07_Deploy` 下的复核/回滚脚本，**未触碰生产三页、生产 ACL、生产状态文件**。

## 三、仍未闭环 / 需幽幽拍板

- **登录审计 E3**：需要幽幽本人在本机做一次错误密码 + 一次正确密码的登录，再由管理员会话读 `_gm_auth.log`。任务卡明确禁止由豆包冒充人工验证，故本轮不做。
- **`dlzip` 口径确认**：“带错 Cookie 才计数、无 Cookie 不计数”是否满足“三入口统一计数”的业务预期，需幽幽点头。
- **`_gmfail` 子目录给 `DefaultAppPool` 修改权限**是否可接受（密钥目录本层不增加写权限，只在新建子目录内授权）。
- **部署授权**：本轮只出材料，不算部署许可。
