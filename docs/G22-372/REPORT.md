# G22-372 任务报告 —— GM ACL 与验证脚本修正（v2 候选包）

- 任务号：G22-372
- 日期：2026-12-25
- 执行环境：DESKTOP-IAI62H7 / Windows / PowerShell 7.6.4 / **非管理员会话**（IsAdmin=False）
- 交付目录：`D:\G22_CENTER\07_Deploy\G22-372\`
- 最终状态：**候选包 v2 就绪，生产零写入，停在待幽幽复核与部署授权**

---

## 一、结论摘要

| 项 | 结论 | 依据 |
|---|---|---|
| 370 的 R1 阻断（ACL 授给空组 `IIS_IUSRS`） | **已修正**：改为授 `IIS APPPOOL\DefaultAppPool:(OI)(CI)R`，`IIS_IUSRS` 仅作兜底 | `apply.ps1` §4 |
| 审计日志权限最小化（R3） | **已实现**：预创建 `_gm_auth.log`，只给池身份 `(M)`；目录仍只给 `R` | `apply.ps1` §4 |
| 白名单失败开放（fail-open） | **已修正**：文件缺失/为空/读取失败一律 **拒绝** | 四件 payload 的 `IpAllowed/GmIpAllowed` |
| 审计写入静默失败 | **已修正**：主落点失败退 `HttpRuntime.CodegenDir`，再失败留 `AUTHLOG_ERR` + `Trace.TraceError` + 页面横幅 | 四件 payload 的 `GmAuthLog` |
| verify 的 POST 风险（R4） | **已修正**：默认 **零 POST**、零动作探测；需显式 `-AllowPost` / `-AllowActionProbes` 且获授权 | `verify.ps1` |
| 回滚重新引入旧口令 | **已消除**：`-Mode RestoreBefore` 运行时硬拒绝（exit 5）；默认回滚改为「停用桩」 | `rollback.ps1` |
| `.bak_*` 隔离 | **只做了方案与脚本**，5 件现场未动（哈希与 371 登记值逐一相符） | `quarantine_bak.ps1` DRY-RUN |
| 编译/静态/DRY-RUN/双检 | **全 PASS**：编译 0 错（含渲染块）、断言 120 PASS/0 FAIL、apply DRY-RUN exit 0 | `EVIDENCE\compile-check.txt`、`static-assertions.txt`、`06-*.txt` |
| 生产写入 / 服务启停 / 数据库 | **0 / 0 / 0** | `EVIDENCE\04-env-snapshot.txt` §8 |
| GitHub 镜像 | **仍未同步**（沿用 368/371 的 N1/N2 阻塞），本轮未动 NAS | `GIT_STATUS.txt` |

---

## 二、相对 G22-370 的四处代码级修正

### 1) ACL 授权对象（R1，阻断级）

370 写的是 `icacls ... 'IIS_IUSRS:(OI)(CI)R'`。本机 `IIS_IUSRS` **成员数为 0**（`net localgroup` 成员段为空，`Win32_GroupUser` 全表 9 行无匹配），而 `/gm` 由 `IIS APPPOOL\DefaultAppPool` 处理（`Temporary ASP.NET Files\root` 属主为该池身份）。收紧继承后，工作进程读不到 `gm.pass`：

- `GMPASS.Length > 0` 不成立 → **GM 全员登录被拒**（fail-closed，但服务不可用）
- `gm.allow.txt` 读不到 → 旧代码 `return true` → **白名单静默失效**（fail-open）
- `_gm_auth.log` 写不进去 → 旧代码 `catch (Exception) { }` → **审计静默丢失**

v2 的 ACL（`apply.ps1` §4）：

```powershell
icacls $Sec /inheritance:r /grant:r 'SYSTEM:(OI)(CI)F' 'Administrators:(OI)(CI)F' `
    "${PoolId}:(OI)(CI)R" 'IIS_IUSRS:(OI)(CI)R'
New-Item -ItemType File -Path (Join-Path $Sec '_gm_auth.log') -Force
icacls (Join-Path $Sec '_gm_auth.log') /inheritance:r /grant:r 'SYSTEM:F' 'Administrators:F' "${PoolId}:(M)"
```

其中 `$PoolId = "IIS APPPOOL\$AppPool"`，`$AppPool` 默认 `DefaultAppPool`。

**两道新增守卫**（370 没有）：

- **落地前身份核对**：读 `Temporary ASP.NET Files\root` 的属主，若 ≠ 目标池身份则 **exit 6 中止**，防止再次授给错的身份；允许 `-AppPool <池名>` 指定或 `-SkipIdentityCheck` 显式跳过。
- **落地后按 SID 核对 ACE**：解析 `Get-Acl`，逐条判定「池 SID 有 Read」「审计日志池 SID 有 Write」「无 `S-1-5-11`」「目录无 `S-1-5-32-545`」，任一不满足 **exit 5**。

### 2) 白名单 fail-closed

四件的判断从

```csharp
if (allow.Length == 0) return true;   // 未配置=不限制
```

改为

```csharp
if (allow.Length == 0) { GmAuthLog("deny-noallow", "<tag>"); return false; }
```

顺带把「读取失败」与「文件为空」合并为同一拒绝语义（`GmSecret()` 读异常返回 `""`）。这一改动带来一个**可观测的好处**：白名单不可读时页面返回 404 而不是 200，验收层因此能用「GET 是否 200」反证「工作进程能读到白名单文件」。

### 3) 审计写入失败不静默

```csharp
static string AUTHLOG_ERR = "";
static void GmAuthLog(...) {
    try { File.AppendAllText(Path.Combine(GmDir(), "_gm_auth.log"), line, Encoding.UTF8); return; }
    catch (Exception ex1) {
        try { File.AppendAllText(Path.Combine(HttpRuntime.CodegenDir, "g22_gm_auth.log"), line, Encoding.UTF8);
              AUTHLOG_ERR = "主审计目录不可写，已退到 CodegenDir（" + ex1.GetType().Name + "）"; }
        catch (Exception ex2) { AUTHLOG_ERR = "审计双落点均失败（...）"; Trace.TraceError("G22-372 GM 审计写入失败: " + AUTHLOG_ERR); }
    }
}
```

- 二落点选 `HttpRuntime.CodegenDir`：ASP.NET 必须能写自己的编译目录，作为落点天然可用，且仍在服务器本地。
- `AUTHLOG_ERR` 在 `default.aspx` / `dl.aspx` / `RechargeAdmin` 的已登录界面**渲染成红色横幅**，人肉眼可见，不再靠翻日志才发现。

### 4) verify 默认零副作用

`verify.ps1` 的参数语义：

| 参数 | 默认 | 作用 |
|---|---|---|
| （无） | — | 只读文件/ACL + 4 个**无参数 GET** |
| `-NoPost` | — | 显式声明不发 POST（与默认等价） |
| `-AllowPost` | **关** | 才发「无 token 的 POST」负向探测（需授权） |
| `-AllowActionProbes` | **关** | 才发「GET 带动作参数」负向探测（需授权） |
| `-NoHttp` | 关 | 完全离线，只查文件与 ACL |

370 的 `verify.ps1` L76-77 有 2 处无条件 POST（`a=reset`），v2 里它们被 `if ($AllowPost -and -not $NoPost)` 包住；未跑时在输出里写 **`NOT RUN`** 并计入 `NOT RUN` 计数，不写 PASS。

### 5) 回滚不再恢复旧口令

`rollback\gm\*.BEFORE` 就是部署前生产原件，四件里都含硬编码旧口令（该口令已进 GitHub 公开历史）。v2 的 `rollback.ps1`：

- `-Mode RestoreBefore` → **无条件 exit 5 拒绝**，并提示替代路径；
- `-Mode Noop`（前滚修复说明，不动文件）；
- `-Mode Disable`（默认）：用 `rollback\disable\*.DISABLED` 四个 503 停用桩覆盖 4 件。桩里**没有口令、没有认证、没有数据库调用**（静态断言逐个验证），`RechargeAdmin.aspx` 本身无口令，保持不动。

---

## 三、本轮新增发现：旧口令还留在本机日志里

`wwwroot\web\logs\all_req.log` 有一条 2026-12-24 15:20:54、来源 `192.168.1.3` 的记录：

```
/gm/default.aspx?k=****   （?k= 后为 14 字符明文，口令值不落盘、不打印）
```

- 该明文值**不等于**当前生产四件里的硬编码常量（逐文件布尔比对全为 False），说明它是一枚**更早期用过**的 GM 入口凭据 —— 仍然是「已暴露的明文凭据」。
- Web 可达性实测：`/logs/all_req.log` → **404**（`.log` 被请求筛选挡掉），`/logs/` → **403**。故泄露面限于「能读磁盘 / 备份 / 同步副本的人」，不是公网可读。
- 处置口径：370 方案本就是**全新随机口令**（非复用），轮换后该旧值一律失效；日志文件本身**本轮未删、未改、未移动**，是否纳入隔离/保留策略另行授权。

证据：`EVIDENCE\02-log-plaintext-credential.txt`、`EVIDENCE\01-gm-access-source.txt`。

---

## 四、离线验证结果（全部可复跑）

| 检查 | 命令 | 结果 |
|---|---|---|
| 构建（含命中计数断言） | `build_v2.ps1` | 11 处替换全部「命中 1 次 / 区间 448 字符」OK |
| 编译（BEFORE/AFTER/STUB） | `compile_check.ps1` | 4 件 × 3 版本全部 **0 错误**；`FAIL 计数 = 0` |
| 渲染块编译（`<% %>`） | 同上（新增 RENDER 通道） | `dl.aspx` 58 块 **PASS**、`dlzip.aspx` 1 块 PASS |
| 静态断言 | `assert_static.ps1` | **PASS=120 FAIL=0** |
| apply 前置 + 身份核对 | `apply.ps1`（DRY-RUN） | 身份核对 PASS（属主=DefaultAppPool）、前置 PASS、**exit 0**、零写入 |
| rollback Disable | `rollback.ps1` | DRY-RUN **exit 0**，零写入 |
| rollback RestoreBefore | `rollback.ps1 -Mode RestoreBefore` | **exit 5**，拒绝，零写入 |
| rollback Noop | `rollback.ps1 -Mode Noop` | **exit 0**，零写入 |
| 隔离副本 | `quarantine_bak.ps1`（DRY-RUN） | 5 件大小/哈希与 371 登记值**逐一相符**，零写入 |
| 脚本语法 | Parser 解析 7 个脚本 | **PARSE OK ×7** |

生产 4 件与 `BEFORE` 逐字节一致（不一致件数 = 0），三方哈希见 `EVIDENCE\03-prod-vs-before.txt`，370→372 的 payload 差异见 `EVIDENCE\03b-payload-diff-370-vs-372.txt`。

---

## 五、风险登记

| 编号 | 风险 | 级别 | 现状与处置 |
|---|---|---|---|
| R1 | ACL 授错身份导致 GM 锁死 / 白名单 fail-open | **已消除** | 身份核对 exit 6 + ACE 按 SID 核对 exit 5 |
| R2 | 300-500 行的渲染块（`<% %>`）无法用常规 csc 校验 | 已缓解 | 新增 RENDER 通道把渲染块拼进方法体编译，BEFORE/AFTER 均 0 错 |
| R3 | 审计日志写入点被目录 ACL 挡住 | 已缓解 | 预创建文件 + 文件级 `(M)`；双落点 + 横幅 |
| R4 | verify 触发业务 POST | 已消除 | 默认 0 POST，需显式开关 + 授权 |
| R5 | 停用桩影响玩家下载链路 | 低 | `/gm/*` 与 `/updates`、`/Launcher` 无调用关系；本机日志显示近两天 `/gm` 访问全部来自 127.0.0.1 与 192.168.1.3（GM 自己），见 EVIDENCE 01 |
| R6 | 部署时应用池身份与 371/372 记录不一致 | 中 | `apply.ps1` 落地前强制重取属主，不一致即 exit 6 |
| R7 | 非管理员会话无法设 ACL | 已知 | 非管理员 `-Commit` 会在 ACL 段记 PENDING 并 exit 4；ACL 必须管理员会话 |
| R8 | 旧口令仍留在日志/`.bak_*` | 中 | 轮换后失效；`quarantine_bak.ps1` 提供只复制方案，未执行 |

---

## 六、验收对照

| 任务书验收项 | 结果 | 证据 |
|---|---|---|
| DefaultAppPool 读取权限有明确验证依据 | PASS（身份旁证 + 落地后 ACE 按 SID 核对 + 页可读反证） | EVIDENCE 04 §2/§3、apply §4 |
| 白名单读取失败时拒绝访问 | PASS（断言 + 代码 diff） | static-assertions、03b |
| 审计日志权限最小化 | PASS（目录 R / 文件 M，无 Authenticated Users） | apply §4、verify §2 |
| verify 默认无 POST | PASS（1 处 POST 且被 `$AllowPost` 包住） | static-assertions |
| 回滚不重新引入旧口令 | PASS（RestoreBefore 硬拒绝 exit 5；停用桩无口令） | 06-rollback-RestoreBefore-refused.txt |
| 部署包哈希 / 仓库副本 / check / selfcheck | 见 `SHA256SUMS.txt`、`GIT_STATUS.txt` 与台账双检 | — |
| 生产零写入 | PASS（4 件哈希与 BEFORE 一致；未建密钥目录；未动 ACL/`.bak_*`） | EVIDENCE 03、04 |
| 最终停在待授权 | 是 | 本文 |

---

## 七、待幽幽决定（不动手，只列）

1. **是否批准部署**：`apply.ps1 -Commit`（**必须管理员会话**，退出码 0/2/3/4/5/6 含义见 `DEPLOY_READINESS.md`）。
2. **是否批准「停用兜底」预置**：`rollback.ps1 -Mode Disable -Commit` 只在出事时用，不预执行。
3. **五个含旧口令 `.bak_*`**：是否批准 `quarantine_bak.ps1 -Commit` 复制到 `08_Quarantine`（只复制，不删源）。
4. **日志残留**：`all_req.log` 里的 `?k=` 明文（14 字符、非当前常量）是否要按保留策略处理。
5. **公网 GM 入口**：白名单当前只有 `127.0.0.1,::1,192.168.1.*`；若要从公网进 `/gm`，需先给出口 IP，本轮不扩。
6. **GitHub 镜像**：沿用 368 的 N1（NAS `/etc/hosts` 固定 github IPv4）/ N2（`app.ini` 放行域名），待授权。

---

## 八、交付清单

| 文件 | 说明 |
|---|---|
| `REPORT.md` | 本报告 |
| `DEPLOY_READINESS.md` | 就绪检查表、执行顺序、退出码、批准清单 |
| `ROLLBACK_PLAN.md` | 三档回滚与禁止事项 |
| `VERIFY_PLAN.md` | 分层验证方案与 NOT RUN 口径 |
| `SHA256SUMS.txt` | 交付物 + 包内关键件哈希 |
| `GIT_STATUS.txt` | 本地/Gitea/GitHub 三方 HEAD |
| `apply.ps1` `verify.ps1` `rollback.ps1` `assert_static.ps1` `compile_check.ps1` `build_v2.ps1` `quarantine_bak.ps1` | 七个可复跑脚本 |
| `payload\gm\*` `payload\secrets\*` | 4 件页面 + 2 件密钥材料 |
| `rollback\gm\*.BEFORE` | 生产原件（**仅取证，脚本拒绝用它覆盖生产**） |
| `rollback\disable\*.DISABLED` | 四个 503 停用桩 |
| `EVIDENCE\*` | 原始证据（日志来源、明文凭据残留、哈希、环境快照、语法解析、各脚本输出、编译与断言全文） |
