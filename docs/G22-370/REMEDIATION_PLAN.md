# G22-370 生产变更计划（REMEDIATION_PLAN）

> 状态：**待授权**。本文只描述"获批后怎么落地"，不构成已执行记录。执行前请先读 REPORT.md 的 §六 风险。

## 0. 变更范围（只这四件事）

| # | 动作 | 目标 |
|---|---|---|
| A | 覆盖 4 个页面文件 | `D:\G22_CENTER\01_Server\Production\wwwroot\web\gm\{dl.aspx, dlzip.aspx, default.aspx, RechargeAdmin.aspx.cs}` |
| B | 新建凭据目录并写入 2 个文件 | `D:\g22\_newshop\server\server_gmsecret\{gm.pass, gm.allow.txt}` |
| C | 收紧该目录 ACL | 去继承；SYSTEM/Administrators=完全控制，IIS_IUSRS=只读 |
| D | 部署后验收 | 运行 `verify.ps1`（只读探测） |

**明确不做**：不改 `web.config`、不改 `_master\Launcher*` 与 `_master\updates*`（玩家下载链路）、不碰 `Launcher_dev`/`Launcher_pub`、不动 IIS 全局绑定、不改数据库、不启停任何服务、不移动任何 `.bak_*`、不清理任何目录。

## 1. 前置条件

1. 幽幽对 `apply.ps1 -Commit` 的明确授权（一句话即可，但要指明"允许改 gm 四页 + 建 server_gmsecret"）。
2. 建议在 **管理员会话** 里执行，否则 C 步 ACL 会跳过（脚本退出码 4，仍算"部分完成"，需补做）。
3. 确认口令目录取值：
   - 默认 `D:\g22\_newshop\server\server_gmsecret`（脚本首选，需创建）
   - 若幽幽坚持任务书原路径 `D:\g22_newshop\server\server_gmsecret`，则需**该路径存在**（`D:\g22_newshop` 目前整条不存在），脚本会自动改用已存在者。
4. 确认白名单：默认 `127.0.0.1,::1,192.168.1.*`。**若幽幽要从公网面板操作**，必须先给出出口 IP，否则部署后公网进不来（预期行为，不是故障）。

## 2. 执行顺序（严格按序，任一步失败即停）

```
# ① 空跑确认现场未漂移（应在任何时间点都能 PASS）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-370\apply.ps1

# ② 真写（授权后）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-370\apply.ps1 -Commit

# ③ 部署后验收（只读探测 + 行为断言）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-370\verify.ps1
```

- ① 的退出码：0=可写，2=前置校验失败（现场漂移/材料缺失），**不要越过 2 去执行 ②**。
- ② 的退出码：0=全成功；3=写后校验失败（立即 `rollback.ps1 -Commit`）；4=页面与口令已写好但 ACL 未设（补管理员会话重跑 ②，或手工执行计划里的 icacls）。
- ③ 的退出码：0=全 PASS；1=有 FAIL，按 FAIL 行定性（见 §4）。

## 3. 每步的边界与可核对点

**① 前置校验**：逐件比对"生产 vs `rollback\gm\*.BEFORE`"哈希必须一致（不一致=现场已被改过，先查清谁改的，再谈部署）；确认 `payload\secrets\gm.pass` 长度 24、`gm.allow.txt` 含指定三元组；确认密钥目录不在 `wwwroot` 内。

**② 真写**：
- 先备份现场 4 件到 `rollback\at_<时间戳>\gm\`（先备份再覆盖，反序即事故）；
- 建目录 → 写 `gm.pass`（24B、无换行）/ `gm.allow.txt`；
- `icacls <dir> /inheritance:r /grant:r "SYSTEM:(OI)(CI)F" "Administrators:(OI)(CI)F" "IIS_IUSRS:(OI)(CI)R"`，并回显 `icacls <dir>` 结果；
- 覆盖 4 件 → 写后逐件哈希比对 + 口令长度 + 白名单内容复核。

**③ 验收**：GET/POST 探测 127.0.0.1:18085，检查：4 件哈希=候选包、`gm.pass` 24B、白名单内容、`GET dl.aspx?a=reset` 403、`POST dl.aspx`（无 token）403、未认证 `dlzip.aspx` 403、登录页含 `GM_CSRF`、`gm_csrf` Cookie 带 HttpOnly+SameSite=Lax、`RechargeAdmin.aspx?k=…` 不产生登录态。

## 4. 失败判据（出现即回滚，不"再看看"）

1. 任一页面返回 500（含 `CS1010`/`CS1513` 之类动态编译错误）。
2. `default.aspx`/`dl.aspx` 正常返回但**不含** CSRF token（说明页面被旧文件顶替或被缓存）。
3. `GET dl.aspx?a=reset&c=…` 返回 200（门禁没生效）。
4. `/gm` 登录用新口令进不去，且 `gm.pass` 长度/哈希都对（→ 应用池读不到文件，先查 ACL 身份，别改代码）。
5. 玩家下载链路异常（`/dl.ashx/*`、`updates`、`files.txt`）—— 虽然有守卫脚本不该发生，一旦发生按"最高优先恢复"处理，立即 `rollback.ps1 -Commit`。

## 5. 时间窗口与影响面

- 影响面：只有 `/gm/*` 四个管理页；玩家侧（登录、下载、游戏服务）零改动。
- 是否需要停服：**不需要**。页面为动态编译，换文件后首次请求自动重编译；口令逐请求读文件，无应用池回收需求。
- 部署后必须做的一件事：**用新口令重新登录一次 `/gm`**，确认能用；旧口令/旧 Cookie 会立即失效（这是设计目标，不是故障）。
- 建议窗口：玩家少的时候（部署本身不断线，但 GM 面板会短暂需要重新登录）。

## 6. 部署后仍需另行授权的事（不在本计划内）

1. 5 个含旧口令的 `.bak_*` 移出 web 根（方案见 REPORT §五）。
2. GitHub 公开镜像同步（渲染旧口令历史；NAS 侧 `remote address is not allowed`，需先修镜像）。
3. 若日后要开公网 GM：先定出口 IP，再改 `gm.allow.txt`，改完无需重启。
