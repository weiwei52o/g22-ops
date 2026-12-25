# G22-371 部署后验证方案（VERIFY_PLAN）

**原则：验证不得产生业务副作用。** 分层执行，越往下越需要授权；任何"带 token 的真实动作"一律人工、一律需批准。

| 层 | 手段 | 网络请求 | 会写库/写文件吗 | 需授权 |
|---|---|---|---|---|
| A 离线层 | 哈希 / 文件属性 / ACL 读取 | 无 | 否 | 否（部署后即可跑） |
| B 只读 GET 层 | `Invoke-WebRequest -Method GET`（无参数、无 token） | 有 | 否（仅页面渲染，可能触发 ASP.NET 重编译） | 建议告知 |
| C 门禁负向层 | GET 带参数 / POST 无 token（预期 403，门禁在业务逻辑之前返回） | 有 | 否（代码路径在业务分支之前 return） | **需授权** |
| D 登录级 | 浏览器人工登录（新口令 / 旧口令 / 旧 Cookie） | 有 | 可能（登录留痕写 `_gm_auth.log`） | 人工执行 |
| E 回滚演练 | 跑 rollback DRY-RUN | 无 | 否 | 否（真回滚需授权） |

---

## A. 离线层（零请求，部署后第一件事）

```powershell
$root = 'D:\G22_CENTER\07_Deploy\G22-370'
$prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$sec  = 'D:\g22\_newshop\server\server_gmsecret'

# A1 四件与候选包逐字节一致
'dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs' | ForEach-Object {
  $a=(Get-FileHash "$root\payload\gm\$_" -Algorithm SHA256).Hash
  $b=(Get-FileHash "$prod\$_" -Algorithm SHA256).Hash
  "{0,-24} {1} same={2}" -f $_,$b.Substring(0,16),($a -eq $b)
}

# A2 密钥材料
(Get-Item "$sec\gm.pass").Length            # 期望 24
(Get-FileHash "$sec\gm.pass" -Algorithm SHA256).Hash  # 期望 C754FC9ADA2DDE4A8C8CB7EBF5F130E8ABDB08E62C76D2B6EDEF67C267E78566
Get-Content "$sec\gm.allow.txt" -Raw        # 期望仅 127.0.0.1,::1,192.168.1.*（含注释行）

# A3 ACL：必须出现 IIS APPPOOL\DefaultAppPool，且不再有 Users / Authenticated Users
icacls $sec
icacls "$sec\_gm_auth.log"                  # 期望存在且该身份有 (M)

# A4 备份留档
Get-ChildItem "$root\rollback\at_*" -Directory | Sort-Object Name -Descending | Select-Object -First 1
```

**A 层通过判据**：4/4 `same=True`；`gm.pass` 24B 且哈希匹配；ACL 含 `IIS APPPOOL\DefaultAppPool`、不含 `Users`/`Authenticated Users`；备份目录存在且含 4 件。

**A 层任一 FAIL → 不进入 B，直接按 ROLLBACK_PLAN A 档前滚修复。**

---

## B. 只读 GET 层（无参数、无 token）

```powershell
$base='http://127.0.0.1:18085'
function Get-Code($u){ try { $r=Invoke-WebRequest -Uri $u -Method GET -UseBasicParsing -TimeoutSec 15; @{c=[int]$r.StatusCode;b=$r.Content;h=$r.Headers} } catch { @{c=[int]$_.Exception.Response.StatusCode;b='';h=@{}} } }

$d = Get-Code "$base/gm/default.aspx"        # 期望 200
$l = Get-Code "$base/gm/dl.aspx"             # 期望 200
$z = Get-Code "$base/gm/dlzip.aspx"          # 期望 403（未认证）
$r = Get-Code "$base/gm/RechargeAdmin.aspx"  # 期望 200
```

| 检查 | 期望 |
|---|---|
| `default.aspx` 状态码 | 200 |
| `default.aspx` 页面含 CSRF 注入脚本（`GM_CSRF` 字样） | 含 |
| `default.aspx` 首次响应带 `gm_csrf` Cookie，且 `HttpOnly` + `SameSite=Lax` | 是 |
| `dl.aspx` 状态码 | 200 |
| `dl.aspx` 页面含 `name="csrf" value="<32 hex>"` | 含 |
| `dl.aspx` 页面**不含** `<a href="?a=`（GET 动作链接已消灭） | 不含 |
| `dlzip.aspx` 未认证 | 403 |
| `RechargeAdmin.aspx` 状态码 | 200 |
| `RechargeAdmin.aspx` 页面**不含** `name="k"`（`?k=` 入口已移除） | 不含 |

> 说明：这些 GET 无参数，页面只渲染登录表单，不触发任何动作分支。唯一副作用是 ASP.NET 首次重编译（正常行为，不是"部署动作"）。

---

## C. 门禁负向层（需授权后再跑）

这两项专门证明"没带 CSRF 令牌的动作被挡在业务逻辑之前"。虽然代码路径是 `if (a.Length > 0 && !CsrfOk()) { 403; return; }`——在进入业务分支**之前**返回，仍属"发送了动作请求"，**默认不跑**。

| 检查 | 请求 | 期望 | 备注 |
|---|---|---|---|
| C1 | `GET /gm/dl.aspx?a=reset&c=ZZTEST` | 403 | `c=ZZTEST` 是无效卡号，即使漏过门禁也只会报"卡号无效"，不会改数据 |
| C2 | `POST /gm/dl.aspx`，body `a=reset&c=ZZTEST`，无 token | 403 | 同上 |

**授权口径建议**：把 C1/C2 放在"部署已完成、A/B 层全 PASS"之后再跑；若幽幽不想发任何动作请求，可**跳过 C 层**，用"代码级证明 + B 层页面无 GET 动作链接"替代，并在报告里如实写 `C 层 NOT RUN`。

**禁止（任何情况下不得由脚本代跑）**：
- 任何带有效 `csrf` 的 POST（改金币、发物品、删角色、封号、清零）；
- 发版/暂停/恢复/回退相关动作（`publish`、`push_sync`、`push_pause`、`push_resume`、`devon`、`devoff`）；
- `RechargeAdmin` 的确认到账/驳回/作废/导出。

---

## D. 登录级（人工，浏览器）

| 检查 | 做法 | 期望 |
|---|---|---|
| D1 新口令可登录 | 人工在 `/gm/default.aspx` 输入新口令 | 进入面板 |
| D2 旧口令被拒 | 人工输入旧口令 | 拒绝，页面提示失败 |
| D3 旧 Cookie 失效 | 用部署前留下的浏览器会话刷新 | 被要求重新登录 |
| D4 `?k=` 不再免密 | 访问 `/gm/RechargeAdmin.aspx?k=<任意>` | 仍是登录页，无登录态 |
| D5 审计留痕 | 看 `$sec\_gm_auth.log` | 出现 D1/D2 的时间与结果行 |

**为什么不让脚本做 D**：新口令一旦出现在脚本、命令行或日志里，等于把凭据又落盘一份。人工输入，口令只在浏览器内存。

---

## E. 回滚演练（不执行真回滚）

```powershell
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-370\rollback.ps1     # 默认 DRY-RUN，只校验回滚源
```

期望：输出 4 件 BEFORE 哈希、`DRY-RUN 结束：零写入`、退出码 0。**不加 `-Commit`。**

---

## F. 验收结论写法（口径固定）

- A 层：`PASS/FAIL` 逐项列，附哈希与 `icacls` 原文。
- B 层：逐项状态码与页面特征，附响应片段（不要贴整页）。
- C 层：跑了就写 PASS/FAIL；没跑就写 **`NOT RUN（未授权）`**，不得写成 PASS。
- D 层：由幽幽人工确认，报告里写"人工确认：是/否"。
- E 层：DRY-RUN 输出 + 退出码。
- 总判定只有三种：`可继续` / `需前滚修复` / `需回滚（并注明档位）`。

---

## G. 部署后若出现这些现象，对应处理

| 现象 | 最可能原因 | 处理 |
|---|---|---|
| `/gm/default.aspx` 200 但输入口令一律失败 | `gm.pass` 读不到（ACL 未授 DefaultAppPool） | ROLLBACK_PLAN A 档：补 ACL |
| 任何来源 IP 都能打开登录页，白名单没生效 | `gm.allow.txt` 读不到 → fail-open | 同上（同源故障） |
| `_gm_auth.log` 不生成 | 目录只给读，日志写失败被吞 | 预创建文件 + 文件级 `M` |
| 页面 500 且日志报 `CS1010/CS1513` | 页面被手工改过（`</script>` 截断类） | 用 payload 原文件覆盖，不手改 |
| `dl.aspx` 动作点了没反应 | 表单未带 `csrf`（浏览器缓存旧页面） | 强刷；仍不行则查 `Head()` 注入脚本是否被 CSP/代理剥离 |
