# G22-377 + G22-378 合并部署报告（已部署，生产已生效）

- 执行时间：2026-12-25 20:44:49（apply_merge.ps1 -Commit）
- 部署方式：一次合并部署，两个文件同批写入，ASP.NET 在首个请求时一次性重编译（`default.aspx` 的改动会触发站点级重编译，`RechargeAdmin.aspx.cs` 同批进编译单元）
- 会话：`<HOST>\<USERPROFILE>`，`IsAdmin=False` —— gm 目录 ACL 对 Authenticated Users 授 Modify，写入不需要提权，全程未弹 UAC
- 服务：部署前后 `W3SVC=Running`，未启停 IIS、未回收应用池、未重启任何游戏进程

## 1. 部署对象与结果

| 文件 | 部署前（基线） | 部署后（候选） | 体积 | 结果 |
| --- | --- | --- | --- | --- |
| `gm\RechargeAdmin.aspx.cs` | `B87EC578（前 8 位；完整值仅本地保留）` | `8722CF95（前 8 位；完整值仅本地保留）` | 26,812 → 27,747 B | PASS |
| `gm\default.aspx` | `FACE111B（前 8 位；完整值仅本地保留）` | `7895EE5C（前 8 位；完整值仅本地保留）` | 173,461 → 174,339 B | PASS |

- 写后校验：`Get-FileHash` 命中候选值 + `File.ReadAllBytes` **逐字节比对一致**（不只比哈希）
- 备份：`<DEPLOY-ROOT>\G22-377_378\backup\20261225_204449\`（`RechargeAdmin.aspx.cs.BAK`、`default.aspx.BAK`，两件哈希均=基线）
- 旁证：同目录 8 个文件（`RechargeAdmin.aspx`、`dl.aspx`、`dlzip.aspx`、五个 `.bak_*`）部署前后 SHA256 逐一比对**全部未变**

## 2. 白名单修复验证（G22-377）

| 探测 | 部署前 | 部署后 |
| --- | --- | --- |
| `GET /gm/RechargeAdmin.aspx`（源 IP <LOOPBACK>，在白名单内） | **404**（注释解析缺陷，本机被误判为非白名单） | **200**（正常返回充值管理页 1,925 B） |

即 G22-373 记录的缺陷在实机上被修复（E3 动态证据）。语义矩阵（离线，12/12 PASS，见 `G22-377\EVIDENCE\02-check.txt`、`03-allow-matrix.txt`）：`<LOOPBACK> / ::1 / ::ffff:<LOOPBACK> / <LAN-HOST-B>` 放行，`8.8.8.8 / 10.0.0.1 / 192.168.2.5` 拒绝；白名单文件本身一条未改（`3C619BFC…` / 314 B 未变），fail-closed 保持。

## 3. 登录审计验证（G22-378）

- 代码级（E2）：`LogSafe()` 7 组用例 PASS（CRLF 注入被剥除、`|`→`/`、超长 64/32 截断加 `~`、null 安全）；三态 `login-ok` / `login-bad` / `login-locked` 均已插桩并在离线编译中通过
- 实机（E3）：**NOT RUN** —— 本轮按任务卡「不做登录 POST / 不做业务动作」未发起任何登录，且 `server_gmsecret` 对普通会话连目录列表都不允许（实测 `UnauthorizedAccessException`），无法读取 `_gm_auth.log` 内容
- 需要的一次人工验证（约 1 分钟，不必重启任何服务）：
  1. 浏览器打开 `http://<HOST>:<PORT>/gm/default.aspx`，输错口令一次 → 应提示「密码不对（同一 IP 连错 5 次开始锁定）」
  2. 再输对口令一次 → 正常进入面板
  3. 用管理员会话打开 `<JUNCTION-SERVER>\server_gmsecret\_gm_auth.log`，应新增 `login-bad` 与 `login-ok` 两行（字段：时间 | tag | result | ip=）
- 审计不记录口令、Cookie、Token；`_gm_auth.log` 与目录 ACL 未改动

## 4. 非 GM 链路回归

| 探测 | 部署前 | 部署后 | 判定 |
| --- | --- | --- | --- |
| `GET /`（站点根） | 302 | 302 | 未变 |
| `GET /gm/dl.aspx` | 200 | 200 | 未变 |
| `GET /gm/dlzip.aspx`（无 Cookie） | 403 `no auth` | 403 `no auth` | 未变 |
| `GET /dl.ashx`（无指纹头） | 403 | 403 | 未变 |
| 四个 GM 页面 HTTP 500 / `NullReferenceException` | 无 | 无 | PASS |

## 5. 验证边界（如实登记）

- **未做**：登录 POST、任何业务 POST、充值/重置/发道具、数据库业务校验、服务启停、应用池回收、公网 GM 暴露
- 登录审计的实机写入证据（E3）留待人工按 §3 步骤确认；在此之前该项只能判「代码已部署 + 离线验证通过」，不得写成「审计已实机验证」
- 生产零写入已保持到部署前的那一刻；本次写入即批准的部署动作，范围严格限于上述两个文件

## 6. 回滚

见 `ROLLBACK_PLAN.md`；脚本 `rollback_merge.ps1`（`-List` / `-Last -Commit`），只接受哈希=基线的备份，DRY-RUN 已验证。

## 7. 证据清单

| 文件 | 内容 |
| --- | --- |
| `EVIDENCE\01-apply-dryrun.txt` | DRY-RUN 全量前置检查（FAIL=0） |
| `EVIDENCE\01-apply-commit_20261225_204449.log` | COMMIT 全量执行记录（备份/写入/逐字节/旁证，FAIL=0） |
| `EVIDENCE\02-verify-pre.txt` | 部署前 GET 基线（记录 RechargeAdmin=404 缺陷现场） |
| `EVIDENCE\02-verify-post.txt` | 部署后 GET 验证（RechargeAdmin=200，无 500） |
| `EVIDENCE\05-git-status.txt` | 本地/Gitea/GitHub 三面状态 |
| `EVIDENCE\06-check-selfcheck.txt` | check / selfcheck 结果 |
