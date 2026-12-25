# G22-378 REPORT —— GM 登录审计补丁（候选包，未部署）

任务：G22-378（P1）。给 `default.aspx` 登录的成功/失败/锁定三个分支补写 `_gm_auth.log`，并给审计字段加清洗（防日志注入与超长输入）。
状态：**候选包完成全部离线验证；生产未改动；等复核与部署授权。**

---

## 1. 改前是什么样（代码事实）

`default.aspx` 第 254–288 行 `op=login` 分支三条出口**都没有审计**：

- 锁定命中 → 只 `Response.Write(LoginHtml("密码连错太多次…"))`
- 口令正确 → 清计数、下发 `gm_auth` Cookie、`Redirect` 回去
- 口令错误 → `cnt++`、必要时锁 5 分钟、`Response.Write(LoginHtml("密码不对…"))`

结果是：**谁在什么时候、从哪个 IP、登录成功还是失败，全都查不到**（只有 IP 被拒、白名单缺失这类旁路事件有日志）。G22-376 遗留的 F3 就是这个。

同时 `GmAuthLog` 原来的写法是把 `tag` / `result` / IP 直接拼进一行 `|` 分隔的日志：

```csharp
string line = DateTime.Now.ToString(...) + " | " + tag + " | " + result + " | ip=" + ... ;
```

`result` 里一旦带了 `\r\n`，就能在日志里**伪造出一条完整记录**；带了 `|` 就能打乱字段；无限长就会把单行撑爆。

---

## 2. 改了什么（12 增 2 删）

1. **新增 `LogSafe(string s, int max)`**：去 `\r`、去 `\n`、把 `|` 换成 `/`、超长截断并追加 `~`（`null` 安全返回空串）。
2. **`GmAuthLog` 一行改造**：三个字段全部过清洗 —— `LogSafe(tag,32)` / `LogSafe(result,64)` / `LogSafe(ip,64)`。
3. **三个分支各补一条审计**：
   - 锁定：`GmAuthLog("login-locked", "default");`
   - 成功：清计数之后 `GmAuthLog("login-ok", "default");`
   - 失败：`GmAuthLog("login-bad", "default");`

口径：日志行 = `时间 | tag | 结果分类 | ip=`，**只记结果与来源 IP，不记口令、不记 Cookie、不记 Token、不记录表单其它字段**。原因分类靠 `result` 标签：`login-ok` / `login-bad` / `login-locked`（另沿用的 `deny-ip` / `deny-noallow` 不变）。

写入失败处理**沿用 G22-372 已建好的三级机制**，未削弱：
`server_gmsecret\_gm_auth.log` → 失败退 `HttpRuntime.CodegenDir\g22_gm_auth.log` → 再失败置 `AUTHLOG_ERR` + `Trace.TraceError`，登录页登录后显示红色横幅。**审计写不进去绝不影响登录本身**（调用点不含任何 `return`/`throw` 分支）。

---

## 3. 验证证据（全部离线）

| 验证项 | 方法 | 结果 |
|---|---|---|
| 锚点唯一性 | 5 处替换，每处必须命中且仅命中 1 次 | **5/5 PASS** |
| 生产件 script 块编译 | 抽出 `<script runat="server">` 包进 `System.Web.UI.Page` 子类，`csc /target:library /langversion:5` | **PASS**（无警告无错误） |
| 候选件 script 块编译 | 同法 | **PASS** |
| 渲染块编译 | `<% %>` 渲染块计数并编译 | 两个版本均为 **0 处**（该页无内联渲染块） |
| `LogSafe` 语义 | 从候选件原样抽出函数，编 exe 跑 7 组用例 | **7/7 PASS** |
| 结构断言 | 12 条（含"未传入口令/Cookie/Token"、"双落点失败仍置 AUTHLOG_ERR"、"TraceError 保留"、"无 BOM"、"CRLF 未新增"） | **12/12 PASS** |
| apply DRY-RUN | 前置检查 + 哈希对照 | **FAIL=0**，明确"未写入任何生产文件" |
| 沙箱往返 | 复制生产件到 `work\sandbox` → `apply -Commit -TargetPath 沙箱` → `rollback -Last -Commit` | **PASS**：写后 = 候选哈希，回滚后 = 基线哈希 |
| 生产零写入 | 演练前后哈希对照 | **`FACE111B…` 未变** |

`LogSafe` 实测输出（摘自 `EVIDENCE\03-logsafe.txt`）：

```
case1 普通       [login-ok]
case2 竖线注入   [ok/2020-01-01 00:00:00 / forged / ip=1.2.3.4]
case3 换行注入   [ok2020-01-01 00:00:00 / default / login-ok / ip=6.6.6.6]
case4 单CR/LF    [abc]
case5 超长64     len=65 尾部=~
case6 超长32tag  len=33
case7 null       []
```

case3 是关键：注入串里的换行被吃掉，**伪造不出第二条记录**；case2 里竖线变成 `/`，字段分隔不被破坏。

---

## 4. 对正常登录的影响

- 登录判定逻辑**一行没改**：`if (GMPASS.Length > 0 && Same(F("pw"), GMPASS))` 原样；锁定判定、计数规则、Cookie 下发（12h / `Path=/gm` / HttpOnly / SameSite=Lax）、`Redirect` 全部原样。
- 唯一新增动作是"多写一行日志"。写日志失败不会抛到页面。
- 审计写入是**同步追加**，量级 = 每次登录尝试一行，对 GM 这种低频后台可忽略。

---

## 5. 部署方式（未执行）

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File <DEPLOY-ROOT>\G22-378\apply_378.ps1            # DRY-RUN
pwsh -NoProfile -ExecutionPolicy Bypass -File <DEPLOY-ROOT>\G22-378\apply_378.ps1 -Commit    # 授权后
```

部署后无副作用验证：`GET /gm/default.aspx` 不带参数，确认页面 200、无 500；**不执行登录 POST**（真人登录留给你自己点）。审计是否真的在写，可在你登录一次后看 `_gm_auth.log` 末尾是否多出 `login-ok` 行。

---

## 6. 明确没做

- 未部署（生产 `default.aspx` 仍是 `FACE111B（前 8 位；完整值仅本地保留）`）。
- 未改 `gm.pass` / `gm.allow.txt` / `web.config` / 其它页面 / 数据库。
- 未启停服务、未回收应用池。
- 未碰 NAS / Gitea / GitHub 配置；未动五个 `.bak_*`。
- 失败锁定机制本身不在这里改（见 G22-379 调查）。
