# G22-378 部署报告：GM 登录审计补丁（已部署，实机写入证据待人工登录）

## 目标
GM 登录的每一次尝试都要落一条可追溯记录（成功/口令错/被锁），且写入过程不得让口令、Cookie、Token 进日志；写日志失败不能静默。

## 实现
- 新增 `LogSafe(string)`：单行化（剥 `\r\n`）、`|`→`/`、单字段超长截断（时间/标签 64、其余 32，尾部加 `~`）、null → 空串；
- 三个落点按顺序尝试：`server_gmsecret\_gm_auth.log`（主）→ 站点 `App_Data\gm_auth.log`（备）→ 事件日志/响应头 `AUTHLOG_ERR`；三处全失败时在页面输出可见错误标记，**不吞**；
- 三态埋点：`login-ok` / `login-bad`（口令错）/ `login-locked`（锁定命中）；
- 记录字段：`yyyy-MM-dd HH:mm:ss | tag | result | ip=…`，**不含口令、不含 Cookie**；
- 未改 `_gm_auth.log` 的 ACL（仍为 IIS_IUSRS R / DefaultAppPool R / Administrators FC / SYSTEM FC）。

## 部署
- 文件：`gm\default.aspx`，173,461 → 174,339 B
- 基线 `FACE111B（前 8 位；完整值仅本地保留）` → 现役 `7895EE5C（前 8 位；完整值仅本地保留）`
- 与 377 同批写入（一次重编译），写后逐字节校验一致；备份 `backup\20261225_204449\default.aspx.BAK`

## 验证分级
| 级别 | 项 | 结果 |
| --- | --- | --- |
| E1 静态 | 三态埋点存在、LogSafe 唯一、无口令变量进日志、`AUTHLOG_ERR` 分支存在 | PASS |
| E2 离线 | `LogSafe` 7 组用例（CRLF 注入/竖线/超长/null/空串/中文/超长 IP） | 全 PASS |
| E2 编译 | ASP.NET 页面离线编译（`csc /langversion:5` + System.Web 引用） | 0 error 0 warning |
| E3 实机 | 成功登录 + 失败登录各一次，`_gm_auth.log` 应新增两行 | **NOT RUN（本轮禁止登录 POST 且密钥目录普通会话不可读）** |

## 实机取证步骤（人工，约 1 分钟，不需重启任何东西）
1. `http://<HOST>:<PORT>/gm/default.aspx` 输错口令一次；
2. 再输对口令一次；
3. 管理员会话打开 `<JUNCTION-SERVER>\server_gmsecret\_gm_auth.log`，确认新增 `login-bad`、`login-ok` 各一行，`ip=` 为真实来源。

完成后把该文件末尾 3 行（**允许脱敏 IP**）回填到 `EVIDENCE\07-authlog-manual.txt`，本轮 G22-378 才算 E3 闭环。

## 回滚
`G22-378\rollback_378.ps1` 或 `rollback_merge.ps1`；回滚后审计功能消失，登录不受影响。
