# G22-369｜GM 发版凭据泄露应急整改（P0）调查报告

- 任务级别：P0（安全事件）
- 执行时间：2026-12-25（UTC+8）
- 执行环境：`client:582478:4316053213289242`（DESKTOP-IAI62H7，Windows，PowerShell 7.6.4，**非管理员**）
- 交付目录：`D:\G22_CENTER\07_Deploy\G22-369\`
- **最终状态：调查完成、整改包齐备、生产零写入、未部署、未改口令、未改 IIS —— 等待幽幽授权**

---

## §0 结论速览

1. **泄露成立且比 368 记录更严重**：旧 GM 口令同时硬编码在生产 **4 个**文件里（`gm\default.aspx`、`gm\dl.aspx`、`gm\dlzip.aspx`、`gm\RechargeAdmin.aspx.cs`），其中**前 3 个**已随 GitHub 公共镜像 `weiwei52o/g22-ops` 匿名可读（`private=false`），拉取字节与生产逐字节一致，文件内含明文口令常量。
2. **该口令必须视为已公开凭据**：任何人 clone 公共镜像即可获得 GM 面板口令。轮换是唯一有效处置；**不能**通过改 Git 历史解决（任务明令禁止重写历史，且已外泄的快照不可召回）。
3. **口令泄露范围已封闭确认**：生产 `wwwroot\web` 全目录扫描，命中旧口令的活文件恰为上述 4 个；另有 5 个 `*.bak_*` 历史备份同样含旧口令，但 HTTP 探测全部 **404**（不可直接下载），属磁盘残留级风险。
4. **整改方案已做成可复核的候选包**，核心是三点：口令 → 移出源码、改读服务器本地文件 `D:\g22\_newshop\server\_gmsecret\gm.pass`（每请求读取，改完立即生效，**不需要回收应用池/重启站点**）；`/gm` 四个页面统一加 **IP 白名单**（页面内实现，因为本机**未安装** IP and Domain Restrictions 模块，写 `<ipSecurity>` 会直接 500.19）；登录成功/失败/拒绝全部写 `_gm_auth.log` 留痕。
5. **零副作用边界**：候选包只改 `/gm` 下 4 个文件 + 新建一个 web 根之外的密钥目录；**不碰** `web.config`、`secrets\appsettings.config`、`Launcher`/`Launcher_dev`/`Launcher_pub`、`updates*`、数据库、IIS 配置、服务进程。
6. **合规性证据**：4 个文件改动前后均通过 `csc` 编译级语法校验（BEFORE/AFTER 各 0 错误）；`apply.ps1` DRY-RUN 通过（前置校验：生产现状与 BEFORE 逐字节一致）；`verify.ps1` 在生产未部署状态下如实报 8 项 FAIL（证明它确实在比对生产，不是空转）。
7. **未覆盖项必须留白**：IIS 访问日志因 ACL 拒绝（需管理员）**无法读取**，因此「是否已被爆破/被登录过」= **UNKNOWN**，不得宣称「无异常访问」；公网是否映射 18085 亦 UNKNOWN（侧证：`dlzip.aspx` 生成的 `server.txt` 把 `base_url` 写成 `http://rd.343499.xyz:18085/dl.ashx/<code>`，说明 18085 至少对玩家公网可达）。
8. **应用侧留痕显示无后续异常动作**：`dbo.gm_ops_log` 共 45 条、`operator` 恒为 `gm`、**最后一次写操作 2026-12-05 22:57:18**；`_push_log.txt` 最后一条 **2026-12-04 23:15:20**（`resume`，对外 1.5.15），`_push_lock.txt` 不存在。即 20 天来没有任何 GM 面板/发版动作，未发现可归属他人的异常操作。

> 一句话给幽幽：**口令已经在公网裸奔了，改是必须改的；改动包我做好了、静态验过了、没动生产一个字节，等你一句授权。**

---

## §1 范围与硬性边界

| 项 | 本轮实际 |
|---|---|
| 生产写入 | **0 字节**（`apply.ps1` 仅 DRY-RUN；`_gmsecret` 未创建，见 EVIDENCE/07） |
| 生产口令 | 未改（仍是旧值，仍有效） |
| 生产 `gm\*.aspx` | 未改（生产 4 件哈希仍等于 368/369 基线） |
| IIS 配置 / 应用池 | 未改、未回收 |
| 服务启停 | 0 次 |
| 数据库 | 仅 SELECT（`gm_ops_log` / `g22_dl`），0 次写 |
| `Launcher` / `_dev` / `_pub` / `updates*` / `_push_*` | 未触碰 |
| G22-364 部署 | 未执行（仍待授权） |
| 受保护账号 1111 / 123123 / 角色幽幽宝宝 | 未触碰 |
| Git | 未重写历史、未强推（本轮只做普通提交，见 §9） |

---

## §2 泄露面（事实）

### 2.1 生产侧硬编码（EVIDENCE/01、EVIDENCE/05）

| 文件 | 字节 | 形态 | 旧口令 | 说明 |
|---|---|---|---|---|
| `gm\default.aspx` | 166,978 | `const string GMPASS = "***"` | 1 处 | 主页（金币/物品/角色/封禁等 18 类动作） |
| `gm\dl.aspx` | 25,950 | `const string GMPASS = "***"` | 1 处 | 下载授权 + 发版/暂停/恢复面板 |
| `gm\dlzip.aspx` | 6,041 | `const string GMPASS = "***"` | 1 处 | 按授权码打启动器 zip |
| `gm\RechargeAdmin.aspx.cs` | 21,191 | `private const string AdminPw = "***"` | 1 处 | 充值审核后台 |

四个文件**共用同一个旧口令**（值不在本报告中出现，任何证据文件均已打码为 `***OLD***`）。

### 2.2 公共镜像侧（EVIDENCE/02）

| 路径 | GitHub size | blob sha | 匿名可读 | 含旧口令 |
|---|---|---|---|---|
| `wwwroot/web/gm/dl.aspx` | 25,950 | `c06b55d4…5841` | 是 | **是** |
| `wwwroot/web/gm/dlzip.aspx` | 6,041 | `21f2ef4f…667b` | 是 | **是** |
| `wwwroot/web/gm/default.aspx` | 166,978 | `91d4233c…5f46` | 是 | **是** |

- 镜像仓：`weiwei52o/g22-ops`，`private=false`，`visibility=public`，`pushed_at=2026-12-25 04:47:47Z`。
- 该路径在 GitHub 上的提交历史：**1 条** —— `fd9b60fe  2026-12-22 17:19:57  [G22-250] 凭据外置：站点 Web.config/站点代码/_tools 脚本去明文`。
  **讽刺点：那次「凭据外置」把 `web.config` 里的明文搬走了，却把 `gm\` 三个页面（含同一口令）整目录入库并推上公网。**
- `RechargeAdmin.aspx.cs` 虽被 Gitea 跟踪，但**未**出现在 GitHub 检索到的 3 条命中里（该文件在镜像仓当前树中存在与否见 §2.3），其口令值与前三个相同，泄露结论不受影响。

### 2.3 生产 vs 仓库一致性（EVIDENCE/00）

- `gm\dl.aspx` 生产 = 仓库 = `436BA03578155A45…`（**逐字节相同**）
- `gm\dlzip.aspx` 生产 = 仓库 = `26E3E1C277009239…`
- `gm\default.aspx` 生产 = 仓库 = `4596909EB402C5FC…`
- Git 跟踪：`wwwroot/web/gm/dl.aspx`、`dlzip.aspx`、`default.aspx`、`RechargeAdmin.aspx.cs` 均在册；`wwwroot/web/secrets/*` **0 条**在册（密钥目录本身没进库，这点是对的）。

### 2.4 `*.bak_*` 残留（EVIDENCE/09）

`gm\` 下 5 个 `*.bak_*` 全部含旧口令（各 1 处），**但 HTTP 探测一律 404**（`.aspx.bak_*` 无 MIME/处理器映射）：

| 文件 | 字节 | HTTP |
|---|---|---|
| `default.aspx.bak_pushlink_20261204` | 144,294 | 404 |
| `dl.aspx.bak_fp_1204` | 9,736 | 404 |
| `dl.aspx.bak_pushtoggle_20261204` | 10,640 | 404 |
| `dlzip.aspx.bak_fp_1204` | 6,001 | 404 |
| `push.aspx.bak_moved_20261204` | 5,708 | 404 |

结论：不是可下载后门，属「磁盘上多留了几份旧口令」的中低风险；建议随整改一并移出 web 根（`quarantine\`），但移动是生产写操作 → 需单独授权，本轮**未动**。

---

## §3 认证链与调用依赖（EVIDENCE/05）

### 3.1 四套认证，一个口令

| 页面 | 口令常量 | 签名盐（AppSettings） | Cookie 名 | 有效期 | 其它防护 |
|---|---|---|---|---|---|
| `dl.aspx` | `GMPASS` | `DlToken` | `g22dl`（Path=`/gm`） | 7 天 | 无 HttpOnly、无失败锁定、无留痕 |
| `dlzip.aspx` | `GMPASS` | `DlToken` | `g22dl` | 同上（同 Cookie） | 未登录直接 403 |
| `default.aspx` | `GMPASS` | `GmSignSalt` | `gm_auth` | 12 小时 | **有** HttpOnly + 同 IP 连错 5 次锁 5 分钟 |
| `RechargeAdmin.aspx.cs` | `AdminPw` | 无（Session） | `Session["RC_ADMIN"]` | 会话 | 另有一条 `?k=口令` 本机一键进入（`Request.IsLocal`） |

- `Token() = SHA256(SALT + "|" + 口令)`；**改口令 = 旧口令与所有已发 Cookie 同时失效**（无需额外失效机制）。
- 结论：四套认证的**唯一共同失败点就是那个明文常量**；把它外置即可一次性收口四页。

### 3.2 `dl.aspx` 的 14 个动作（整改必须全部保持兼容）

`add` / `approve` / `toggle` / `bind` / `unbind` / `unfp` / `reset` / `del` / `push_pause` / `push_resume` / `publish` / `push_sync` / `devon` / `devoff`

- 数据面：仅 `dbo.g22_dl`（全部 `SqlParameter` 参数化，无拼接注入面）。
- 文件面：仅 `D:\g22\_newshop\server\_master` 下 `TRIO`（`files.txt`/`files.txt.sig`/`version.txt`）与 `_push_state.txt`/`_push_lock.txt`/`_push_log.txt`。
- 页面自述的发版命令（L446）：`Invoke-WebRequest http://127.0.0.1:18085/gm/dl.aspx -Method POST -Body @{a='publish'} -WebSession $s` —— **依赖已登录 Cookie 的 WebSession**，改口令后旧 `$s` 失效，需重新登录一次（兼容性要点，见 §5.3）。
- 动作全部可用 GET（`?a=...&c=...`）触发，**无 anti-CSRF token** → 已知残余风险（§8 R-3），本轮不扩范围。

---

## §4 访问日志调查（结论：BLOCKED，不冒充结论）

EVIDENCE/04 记录 5 次尝试：

1. `C:\inetpub\logs\LogFiles` → **拒绝访问**（需管理员）；
2. 提升权限重试 → 仍拒绝（当前非管理员，且不申请改 ACL）；
3. `D:\G22_CENTER` 下 `u_ex*.log` → 0 个；
4. `C:\Windows\System32\LogFiles\Firewall\pfirewall.log` → 不存在（防火墙日志未开）；
5. `C:\Windows\System32\LogFiles\HTTPERR` → 目录存在但仅管理员可读。

**因此：`/gm` 的访问来源 IP、POST 登录尝试次数、是否发生爆破 = UNKNOWN。**

替代证据（应用侧留痕，均只读）：

- `dbo.gm_ops_log`：45 条，`operator` 恒为 `gm`，首条 `2026-12-01 17:41:11`，末条 **`2026-12-05 22:57:18`**；
- `_push_log.txt`：末条 `2026-12-04 23:15:20 | resume | 对外=1.5.15 补传文件=0`，文件 mtime 同步；
- `_push_state.txt` = `resume|2026-12-04 23:15|1.5.15|开启推送`，`_push_lock.txt` 不存在。

**可下的结论**：自 12-05 起 20 天内没有任何 GM 写操作与发版动作；**不能下**的结论：期间没人登录过页面（登录本身不留痕，这正是本轮整改要补的 `_gm_auth.log`）。

> 待授权动作（不在本轮）：以管理员读取 `W3SVC*/u_ex2612*.log`，`grep '/gm/'` 统计来源 IP 与 POST 次数，才能把「是否已被爆破」从 UNKNOWN 变成结论。

---

## §5 整改设计（已做成候选包，未部署）

### 5.1 三个设计决策与理由

| 决策 | 选择 | 理由（含被否方案） |
|---|---|---|
| 口令存哪 | `D:\g22\_newshop\server\_gmsecret\gm.pass`（web 根之外） | 放 `web\secrets\` 会被 `http://host/secrets/gm.pass` 直接下载（IIS 只拦 `.config`，不拦 `.pass`/`.txt`）；放 `appsettings.config` 需回收应用池才生效，且要动配置文件 |
| 怎么读 | 每次请求 `File.ReadAllText` | 改文件立即生效、**零重启**；`static` 缓存会让「改了口令却没生效」变成新事故 |
| `/gm` 访问限制 | 页面内 IP 白名单（`gm.allow.txt`，支持 `1.2.3.*` 前缀） | `ipSecurity` 需 IP and Domain Restrictions 模块，本机 `iprestr.dll` **不存在**（EVIDENCE/07），写进 web.config 会 500.19 全站挂；改 IIS 绑定又会影响玩家侧 18085 下载链路 |

### 5.2 具体改动（4 个文件，逐处可核）

| 文件 | 改动 | 字节变化 |
|---|---|---|
| `dl.aspx` | ①`const GMPASS` → 读 `gm.pass` 的静态属性；②新增 `GmSecret/IpAllowed/Same/GmAuthLog`；③入口 IP 白名单（不通过 → **404** 并留痕）；④登录改常量时间比对 + `GMPASS.Length>0` 空口令一律拒绝；⑤Cookie 补 `HttpOnly`；⑥登录成功/失败留痕 | 25,950 → 28,351 |
| `dlzip.aspx` | ①同上口令外置；②`Authed()` 加空口令拒绝；③入口 IP 白名单 + 未授权留痕 | 6,041 → 8,298 |
| `default.aspx` | ①口令外置；②新增同一组 helper；③`Page_Load` 最前加 IP 白名单；④登录比对改常量时间+空口令拒绝；⑤把页脚提示「登录密码见源码 GMPASS」改成「登录口令见服务器 _gmsecret\gm.pass」 | 166,978 → 169,196 |
| `RechargeAdmin.aspx.cs` | ①`const AdminPw` → 读 `gm.pass`；②`Page_Load` 最前加 IP 白名单 + 空口令 503；③新增 helper | 21,191 → 23,158 |

**未动的**：`web.config`、`secrets\appsettings.config`、`secrets\connections.config`、`gm\RechargeAdmin.aspx`、全部 `.bak_*`、`_master` 下任何分发目录。

### 5.3 兼容性核对（逐项）

| 功能 | 是否受影响 | 说明 |
|---|---|---|
| `dl.aspx` 14 个动作 | 不受影响 | 动作体未改一行；仅入口加了门禁与留痕 |
| 授权码新增/放行/锁定/绑定/解绑/解指纹/清零/删除 | 不受影响 | SQL 与参数化未改 |
| 发版 `publish` / 只记快照 `push_sync` / 暂停 `push_pause` / 恢复 `push_resume` | 不受影响 | `CopyTrio`/`PublishPublic`/`_push_lock` 逻辑未改 |
| 内测通道 `devon`/`devoff` | 不受影响 | `dbo.g22_dl.dev_channel` 逻辑未改 |
| 页面自述发版命令（`-WebSession $s`） | **受影响一次** | 改口令后旧 Cookie 失效，需重新登录取新会话；命令本身不用改 |
| `dlzip.aspx` 打启动器包 | 不受影响 | ZIP 生成、`server.txt` 内容、`Content-Disposition` 未改 |
| `default.aspx` 18 类动作（金币/物品/角色/封禁/改名/合卡…） | 不受影响 | 仅 `F("pw")` 比对方式与入口门禁变化 |
| `RechargeAdmin` 确认/拒绝/作废/生成/CSV/批量 | 不受影响 | 仅 `AdminPw` 取值方式与入口门禁变化 |
| `?k=口令` 本机一键进入 | 仍可用（仅本机） | 但口令经 URL 传递会进 IIS 访问日志 → 见 §8 R-3 |
| 玩家侧下载链路 `/dl.ashx`、`/updates`、`/Launcher` | 不受影响 | 未触碰 `UpdateGuard`、`web.config`、分发目录 |

### 5.4 新口令与白名单

- 新口令：24 位随机（字母去 `I/l/O` + 数字去 `0/1`），`RandomNumberGenerator` 生成，**哈希已登记**（`payload-build-selfcheck.txt` 内有 SHA256，原文仅存 `payload\secrets\gm.pass`），与旧口令不同长度 → 必然不同值。
- 白名单初版：`127.0.0.1,::1,192.168.1.*,10.*`。
  **注意**：若幽幽习惯从公网（`rd.343499.xyz:18085`）进 GM，部署后会被 404 挡掉，需把出口 IP 追加进 `gm.allow.txt`（改文件即生效，无需重启）；也可以留空 = 不限制（等于只靠口令）。

---

## §6 静态验证证据

| 项 | 结果 | 证据 |
|---|---|---|
| payload 生成自检 | 4 件全部「含旧口令=False、读取外置口令=True、花括号平衡」 | `EVIDENCE/payload-build-selfcheck.txt` |
| 编译级语法校验 | BEFORE/AFTER 各 4 件，**全部 0 错误 PASS** | `EVIDENCE/compile-check.txt` |
| BEFORE→AFTER 差异 | 统一 diff，口令已打码，347 行 | `EVIDENCE/08-before-after-diff.txt` |
| `apply.ps1` DRY-RUN | 前置校验 PASS（生产现状与 BEFORE 逐字节一致），**零写入** | `apply_20261225_172353.log` |
| `verify.ps1`（未部署态） | 8 项 FAIL（4 件哈希不等 + 密钥缺失 + 旧口令仍在）——**符合预期，证明 verify 真在比对生产** | `verify_20261225_172353.log` |
| `rollback.ps1` DRY-RUN | 4 件回滚源齐备，零写入 | `rollback_20261225_172353.log` |
| 18485/18085 探活 | `dl.aspx` 200、`default.aspx` 200、`RechargeAdmin.aspx` 200、`dlzip.aspx` 403 | `EVIDENCE/06` |

> 编译校验的做法：把 `<script runat="server">` 段抽出来包成 `System.Web.UI.Page` 子类用 .NET Framework `csc` 编译，BEFORE/AFTER 各编一次比较错误集合。这不是「跑起来验收」，只是语法级门禁，不能替代 §7 的实机验收。

---

## §7 部署与实机验收（需授权后执行）

**部署**：`pwsh -NoProfile -File apply.ps1 -Commit`（前置校验不过会自己中止）。
**验收**：`pwsh -NoProfile -File verify.ps1 -Probe`。
**回滚**：`pwsh -NoProfile -File rollback.ps1 -Commit`。详见 `ROLLBACK_PLAN.md`。

实机验收清单（授权后由幽幽或我在场执行）：

| # | 检查 | 期望 |
|---|---|---|
| V1 | 本机 `http://127.0.0.1:18085/gm/dl.aspx` 打开 | 200，登录框 |
| V2 | 输**旧**口令 | 不进，`_gm_auth.log` 记 `login-fail` |
| V3 | 输**新**口令（从 `_gmsecret\gm.pass` 取） | 进入面板，记 `login-ok` |
| V4 | 刷新后 Cookie 仍有效（7 天） | 不掉登录 |
| V5 | `default.aspx` / `RechargeAdmin.aspx` 用同一新口令 | 均能进（口令共用） |
| V6 | `dlzip.aspx?c=<有效码>` 登录后下载 | 正常出 zip，内容与改造前一致 |
| V7 | 非白名单 IP 访问 `/gm/*` | 404 且 `_gm_auth.log` 记 `deny-ip` |
| V8 | 发版面板显示三通道版本/清单（1.5.99 / 1.5.97 / 1.5.70） | 与改造前一致，未触发任何推送动作 |
| V9 | 玩家侧 `dl.ashx` / `updates` 下载 | 不受影响（不属本改动面，抽验即可） |
| V10 | `verify.ps1 -Probe` | 全 PASS |

---

## §8 未覆盖风险（如实登记）

| # | 风险 | 级别 | 说明 / 建议 |
|---|---|---|---|
| R-1 | IIS 访问日志未读，登录尝试史 UNKNOWN | 高（信息缺口） | 授权后以管理员读 W3SVC 日志补证 |
| R-2 | 旧口令已进公共镜像历史，不可召回 | 高（既成事实） | 只能轮换 + 后续提交删除字面量；不重写历史（任务禁止） |
| R-3 | `/gm` 动作可 GET 触发、无 anti-CSRF；`RechargeAdmin ?k=口令` 走 URL | 中 | 建议后续单独一轮：加 CSRF token、去掉 `?k=`（本轮不扩范围） |
| R-4 | 5 个 `*.bak_*` 仍含旧口令（HTTP 404，不可下载） | 中低 | 建议随整改移入 `quarantine\`，需单独授权 |
| R-5 | 公网是否映射 18085 UNKNOWN | 中 | 页面自述公网 URL + `server.txt` 说明至少玩家可达；建议在 NAT 层把 `/gm` 与玩家下载面分离 |
| R-6 | 四个页面各自复制一份 helper 代码（重复） | 低 | 有意为之：不引入 `App_Code`（新编译单元会让整站编译失败风险上升） |
| R-7 | 口令文件为明文文件，依赖 NTFS ACL | 中 | 建议后续 `icacls` 收紧到 `IIS_IUSRS:(R)` + 管理员，需授权 |
| R-8 | `GmSignSalt` / `DlToken` 也在 `appsettings.config`（未入 Git），但若曾以其它形式外泄则 Cookie 可伪造 | 低 | 本轮未动；如要彻底，可一并轮换盐（会导致所有 Cookie 失效一次） |

---

## §9 Git 与提交

- 本轮只提交**调查材料**（`docs/G22-369/`：REPORT/REMEDIATION_PLAN/ROLLBACK_PLAN/HASHES + EVIDENCE 副本），**不提交** `payload\secrets\gm.pass`（口令原文永不入库）。
- 普通 `push origin main`，不强推、不改写历史。
- GitHub 公共镜像同步：**仍 BLOCKED**（368 已定位 `remote address is not allowed: migration/cloning from 'github.com' is not allowed`，NAS 侧 DNS/ALLOWED_HOST_LIST 未授权修改）；本轮不顺带修 NAS。
- 三方 HEAD 对照见 `GIT_STATUS.txt`。

---

## §10 复现命令

```powershell
# 1) 重新生成候选包（幂等，只写 07_Deploy\G22-369）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-369\build_payload.ps1
# 2) 编译级语法校验
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-369\compile_check.ps1
# 3) 证据采集（全部只读）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-369\collect_evidence.ps1
# 4) 部署前演练（零写入）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-369\apply.ps1
```

---

## §11 明确结论

- **调查：完成**（泄露面、镜像暴露、认证链、依赖面、应用侧留痕全部取证；IIS 访问日志明确标 BLOCKED-UNKNOWN）。
- **整改包：齐备且可复核**（4 件候选 + 2 份密钥材料 + apply/verify/rollback + 347 行 diff + 编译校验 + 哈希清单）。
- **生产：零写入**（0 文件改动、0 服务启停、0 数据库写、0 IIS 变更、`_gmsecret` 未创建）。
- **最终判定：`BLOCKED — 待幽幽授权`**。在授权前，**旧口令仍然有效、`/gm` 仍无 IP 限制**，这一状态必须尽快结束；授权后按 §7 执行。
