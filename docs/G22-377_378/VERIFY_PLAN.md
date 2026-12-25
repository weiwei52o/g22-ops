# G22-377/378 部署后验证方案（无副作用）

原则：**只发 GET、不带参数、不带 Cookie、不跟随重定向**；不登录、不提交任何业务表单、不连数据库、不启停服务。

## 1. 一键验证

```powershell
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-377_378\verify_after.ps1 -Phase post
```
输出 `PASS/FAIL` 逐项 + `FAIL=n` 汇总；有任一 FAIL 即说明回归，按 `ROLLBACK_PLAN.md` 处理。

## 2. 手工核对矩阵（期望值 = 部署后实测值）

| # | 请求 | 期望 | 说明 |
| --- | --- | --- | --- |
| 1 | `GET http://<HOST>:<PORT>/gm/default.aspx` | 200，含口令输入框，无 `Server Error` | 重编译成功、无 F1 类 500 |
| 2 | `GET .../gm/RechargeAdmin.aspx` | 200（本机白名单内） | 377 修复生效 |
| 3 | `GET .../gm/dl.aspx` | 200 | 下载口令页未受影响 |
| 4 | `GET .../gm/dlzip.aspx`（无 Cookie） | 403 `no auth` | 鉴权仍在 |
| 5 | `GET .../dl.ashx`（无 `X-G22-FP` 头） | 403 | 指纹校验未受影响 |
| 6 | `GET .../`（站点根） | 302 | 首页跳转未受影响 |
| 7 | 以上任一响应正文含 `NullReferenceException` / `Stack Trace` | 不出现 | 编译或空引用故障报警 |

## 3. 明确的“不做”

- 不 POST `default.aspx` 登录表单（会写审计、会建会话）
- 不调用任何 GM 业务按钮接口（充值、发道具、重置、封号）
- 不读数据库、不查 `_gm_auth.log` 之外的游戏日志
- 不发公网地址请求，不改 hosts、不动防火墙

## 4. 人工登录取证（可选、单独授权后做）

见 `DEPLOY_REPORT_378.md` §实机取证步骤；该项属“业务动作”，必须幽幽本人在场并授权，脚本不代做。

## 5. 判定口径

- 全部 7 项符合期望 → 部署验收 PASS（除 378 的 E3 审计写入仍标 NOT RUN）
- 任一项 500 / 白名单误放行 / 合法 IP 被拒 → FAIL，保留现场（响应头、状态码、时间戳），先报告再决定是否回滚
