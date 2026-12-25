# G22-370 GM 凭据泄露应急整改及安全收口 — 任务报告

- 任务：G22-370（P0 安全整改，承接 G22-369）
- 执行环境：`client:582478:4316053213289242`（DESKTOP-IAI62H7 / Windows / PowerShell 7.6.4 / **非管理员会话**）
- 时间：2026-12-25
- 最终状态：**候选包已备齐，生产零写入，停在待幽幽复核**

---

## 一、结论（先看这段）

| 项目 | 结论 |
|---|---|
| 四处硬编码旧口令 → 外置凭据 | **候选包已完成**（4 件页面全部改为读 `server_gmsecret\gm.pass`），未部署 |
| 新口令生成 | **已完成**，24 位随机（去 I/l/O/0/1），只存在于 `payload\secrets\gm.pass`，未进 Git/报告/日志/回复 |
| 旧口令失效机制 | 由 `Token()=SHA256(SALT|口令)` 决定：换口令 ⇒ 旧口令与**全部旧 Cookie 立即失效**（部署后生效） |
| anti-CSRF | **已完成**：双提交 Cookie（`gm_csrf`，HttpOnly+Path=/gm+SameSite=Lax），4 页统一门禁，动作改 POST |
| `?k=` 口令入口 | **已移除**（RechargeAdmin 本机一键登录整段删除） |
| 访问控制 | `gm.allow.txt` = `127.0.0.1,::1,192.168.1.*`（**已删掉 369 候选里的 `10.*`**，不擅自扩大）；公网 GM 入口不开放 |
| NTFS ACL | 方案与 `icacls` 命令已写入 apply.ps1；**当前会话非管理员，ACL 属 PENDING ADMIN** |
| 编译级校验 | 4 件 BEFORE/AFTER 全部 **PASS（0 错误）** |
| 静态断言 | **57 项 PASS / 0 FAIL** |
| apply / rollback DRY-RUN | **双 PASS，零写入** |
| 生产写入次数 | **0**（4 件生产文件哈希与 369 基线逐字节一致） |
| 服务启停 / 数据库连接 | **0 / 0** |
| IIS 访问日志取证 | **BLOCKED**（非管理员拒绝访问），不推断"未被爆破" |

---

## 二、泄露面（延续 369，本轮复核未变）

四个活文件共用一条旧口令、四套独立认证：

| 文件 | 认证参数 | Cookie | 有效期 |
|---|---|---|---|
| `default.aspx` | `const string GMPASS`，盐 `GmSignSalt` | `gm_auth` | 12h |
| `dl.aspx` | `GMPASS`，盐 `DlToken` | `g22dl`（Path=/gm） | 7d |
| `dlzip.aspx` | 同 `DlToken` | 同 `g22dl` | 7d |
| `RechargeAdmin.aspx.cs` | `private const string AdminPw` | `Session["RC_ADMIN"]` | 会话 |

GitHub 公开镜像 `weiwei52o/g22-ops` 曾匿名可读 3 个 gm 页面（引入提交 `fd9b60fe`「[G22-250] 凭据外置」，实际未真正外置）；本轮仍无法同步（422），故**公开面尚未消除**，是当前最高优先项。

---

## 三、本轮实际做了什么

### 3.1 候选包（v2，相对 369 v1 的增量）

以 369 已去旧口令的 4 件候选页为输入，逐条精确替换生成（每处替换要求"命中且仅命中 1 次"，否则整脚本失败）：

1. **口令目录双路径回退**：`GMSECS = { D:\g22\_newshop\server\server_gmsecret, D:\g22_newshop\server\server_gmsecret }`，`GmDir()` 返回第一个存在的目录，都不存在时返回首选（部署时由 apply 创建）。任务书写的是后者，实测 `D:\g22_newshop` 整条不存在，故做兼容回退；两者都在 `wwwroot\web` 之外。
2. **CSRF 双提交 Cookie**：`Csrf()` 生成/复用 32 hex token 写入 `gm_csrf`（HttpOnly、Path=/gm、SameSite=Lax）；`CsrfOk()` 取 `Request.Form["csrf"]`（回退 `Request["csrf"]`）与 Cookie 做**常量时间**逐字符异或比较。选双提交而非 Session，是因为 `default.aspx` 不依赖 Session、`dl.aspx` 的 Session 也未启用。
3. **门禁**：
   - `dl.aspx`：`string a = Request["a"]` 之后，`a` 非空即校验，失败 403 + 记 `_gm_auth.log` 的 `deny-csrf`。
   - `default.aspx`：`string op = F("op")` 之后，`op` 非空即校验，失败 403。因该页有 30+ 个 POST 表单，在 `Head()` 里注入一段 JS，用捕获阶段的 `submit` 监听给没有 csrf 的 POST 表单自动补隐藏域（GET 表单不受影响）。
   - `RechargeAdmin.aspx.cs`：`act` 非空即校验；`LoginForm()`、`PostBtn()`、批量、生成四个表单均带 token。
   - `dlzip.aspx`：纯下载、无表单无状态变更，CSRF 不适用，只做密钥目录替换。
4. **GET → POST**：`dl.aspx` 表格里 7 个动作链接（内测/放行/锁定/解绑机器/解绑IP/清零/删除）改为内联 POST 表单（`Act()` 辅助，CSS 保持链接观感，删除/解绑保留 confirm）；`add` 表单 `method=get`→`post`。`RechargeAdmin` 的 `确认到账/驳回/作废/导出CSV/退出口令` 5 个 GET 链接改为 `PostBtn()` POST 表单。
5. **`?k=` 入口移除**：删除 `if (!Logged && Request.IsLocal && (Request["k"] ?? "") == AdminPw) { Session["RC_ADMIN"]="1"; }` 整段。
6. **Cookie 强化**：`gm_auth`、`g22dl` 追加 `SameSite=Lax`（原本只有 HttpOnly）。
7. **空口令 fail-closed**：口令文件不存在/读空 ⇒ 认证必然失败（`Same()` 与空串比对不成立），不因缺文件而放行。

### 3.2 一个真实踩到的坑（已修，留档）

首次生成把 JS 里的 `</script>` 直接写进 `default.aspx` 的 C# 字符串，导致：
- 编译校验报 `CS1010 常量中有换行符` —— 编译器抽取脚本块时被这个 `</script>` 提前截断；
- 更重要的是 **ASP.NET 解析器也会在该处截断 `<script runat="server">` 块**，真部署必然 500。

修法：写成 `" + "</scr" + "ipt>" + "` 拼接，并在静态断言里加了一条硬约束——`default.aspx / dl.aspx / dlzip.aspx` 中 `</script>` 必须恰好出现 1 次。这条以后可作为同类改动的固定检查项。

### 3.3 验证（证据均在 `EVIDENCE\`）

| 证据 | 内容 | 结果 |
|---|---|---|
| `compile-check.txt` | 4 件 BEFORE/AFTER 各编一次（csc v4.0.30319，langversion:5） | 8 次编译全 0 错误，FAIL 计数=0 |
| `static-assertions.txt` | 57 条静态断言（凭据/目录/CSRF/Cookie/脚本块完整性/不碰分发链路） | PASS=57 FAIL=0 |
| `apply_*.log` | apply.ps1 DRY-RUN | 前置校验 PASS，零写入 |
| `rollback_*.log` | rollback.ps1 DRY-RUN | 回滚源齐备，零写入 |
| `bak-inventory.json` | web 根下 `.bak_*` 全量（60 个，30.3 MB） | 见 §五 |
| `bak-oldpass-scan.json` | 含旧口令的 `.bak_*` 逐件布尔扫描 | 命中 5 个，与 369 一致，无新增 |
| `iis-log-attempt.txt` | IIS/HTTPERR 只读尝试 | BLOCKED（UnauthorizedAccess） |

**未执行的一步（有意为之）**：`verify.ps1` 不在此刻跑。它会 POST `a=reset` 等探测请求；当前生产页**尚无 CSRF 门禁**，这种探测可能真的触发页面逻辑去连库。部署前跑 verify = 违反"不连接数据库"，因此 verify 只在 `apply -Commit` 之后执行。

---

## 四、待授权事项（不做即不动）

| # | 事项 | 性质 | 现状 |
|---|---|---|---|
| 1 | `apply.ps1 -Commit`：覆盖 4 页 + 建 `server_gmsecret` + 写新口令 + 设 ACL | 生产写 | 待授权；建议**管理员会话**执行（否则 ACL 跳过，退出码 4） |
| 2 | 5 个含旧口令的 `.bak_*` 移出 web 根 | 生产写 | 方案已备（§五），**未移动** |
| 3 | GitHub 镜像同步（消除公开泄露面） | 外部写 | 阻塞，NAS 侧 `remote address is not allowed` |
| 4 | 公网 GM 入口是否开放 | 策略 | 默认关；如幽幽要从外网进，须先给出出口 IP 再改白名单 |
| 5 | 口令目录最终取值确认 | 事实确认 | 任务书写 `D:\g22_newshop\...`（不存在），实现取 `D:\g22\_newshop\server\server_gmsecret` 优先 + 回退 |

---

## 五、历史文件清理方案（只出方案，不动文件）

web 根下共 60 个 `*.bak_*`，合计 31,023 KB。其中**含旧口令的 5 个**（全部在 `web\gm\`，HTTP 探测均为 404 —— `.aspx.bak_*` 无处理器映射，不是可执行口子，但仍是明文凭据落盘）：

| 文件（相对 `wwwroot\web`） | 字节 |
|---|---|
| `gm\default.aspx.bak_pushlink_20261204` | 144,294 |
| `gm\dl.aspx.bak_fp_1204` | 9,736 |
| `gm\dl.aspx.bak_pushtoggle_20261204` | 10,640 |
| `gm\dlzip.aspx.bak_fp_1204` | 6,001 |
| `gm\push.aspx.bak_moved_20261204` | 5,708 |

**方案**：`Move-Item` 到 `D:\G22_CENTER\06_Quarantine\G22-370\gm_bak\`（保留原相对路径），移动前先写 SHA256 清单，移动后复核目标哈希 = 源哈希；恢复即反向 Move。**APK/EXE 类 `.bak_*`（G22Launcher.exe.bak_* 7 个，约 30.6 MB）不在本轮范围**，它们不含凭据，但注意 `.exe.bak_*` 扩展名是否可被静态下载未验证 —— 列为观察项。

---

## 六、风险与缺口

1. **公开镜像未脱敏**（最高）：GitHub 上 3 个 gm 页面仍是含旧口令的历史版本。口令轮换后旧值失效，可大幅降险，但在镜像同步成功前，源码结构（含认证实现细节）仍公开。
2. **ACL 未设**：非管理员会话写不了 ACL。部署时若也在非管理员下跑，`gm.pass` 会继承父目录权限（IIS_IUSRS 可读、可能 Users 也可读）。apply 会以退出码 4 明确标记。
3. **应用池身份未知**：ACL 按 `IIS_IUSRS` 授予读权限；若应用池用自定义身份，会读不到口令 → 所有登录失败（fail-closed，不是绕过）。verify 的"登录页 200 + CSRF 存在"可间接发现。
4. **白名单未在部署前生效**：白名单是页面内判断（`iprestr.dll` 未安装，写 `<ipSecurity>` 会 500.19），因此部署后公网访问 `/gm` 会被页面 404/403 挡掉——这正是"暂不开放公网 GM"的预期行为，但**幽幽若习惯从公网面板操作会突然进不去**，需提前知会。
5. **访问日志 UNKNOWN**：是否被爆破过无法定性，只能靠"口令已轮换 + 旧 Cookie 全失效"兜住。
6. **未做运行时验证**：本轮无测试服（遵守禁令），因此 CSRF/POST 改造只有编译级 + 静态断言级证据，行为级证据要等部署后 `verify.ps1`。

---

## 七、验收状态

- check：见文末（收尾时执行）
- selfcheck：同上
- 生产零写入：4 件生产哈希与 369 基线一致（`436BA035…/26E3E1C2…/4596909E…/70962046…`）
- `_gmsecret` / `server_gmsecret` 目录：**均不存在**（未创建）
- 服务启停：0；数据库连接：0（本轮唯一一次读库相关操作是零——全部证据来自文件系统）
- **停在待幽幽复核，不推进部署、不轮换、不移动文件**
