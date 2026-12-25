# G22-376 报告：GM 后台密码修复与功能扩展

- 任务号：G22-376（附 G22-375 白名单注释修正，**分开提交、分开验收**）
- 执行时间：2026-12-25 20:09 – 20:13（本机时间）
- 执行环境：唯一正式环境 `<CENTER-ROOT>`（服务端 `01_Server\Production`，IIS 站点 `mabinogi-web`，应用池 `DefaultAppPool`）
- 执行身份：`<HOST>\<USERPROFILE>`（管理员会话提权执行，`IsAdmin=True`）
- 服务状态：**全程未启动、未停止、未回收任何服务**（W3SVC/WAS 前后均 Running，w3wp 进程数前后均 1）
- 口令口径：本次新口令由用户在任务书中指定，**明文未写入本报告、任何日志、Git、截图或审计材料**；本报告只记录长度、字节数与短哈希前缀

---

## 结论摘要

| # | 项 | 结论 | 证据等级 |
| --- | --- | --- | --- |
| 1 | 原密码为什么无法登录 | **已查明**：生产 `gm.pass` 自 2026-12-25 18:02:24 起是 G22-370 生成的一枚 **24 位随机串**，从未交付给用户、从未出现在任何文档/日志（5,597 个文件全扫命中 0）；用户手上仍是更早的 8 位硬编码旧口令，必然不匹配。文件本身无 BOM、无换行、无空白，**编码/路径/换行均不是原因** | E1（字节级）+ E3（旧值实测被拒） |
| 2 | 生产口令已改为用户指定新口令 | **已生效**：`gm.pass` 8 B / SHA256 前8 `1BC10EEC` / mtime 20:10:50；UTF-8 无 BOM、无 CRLF；回读 `.Trim()` 与目标值逐字符相等 | E3 |
| 3 | 新口令认证成功 | **成功**：POST `op=login` 返回 302 → 后台页面 200（10,037 B，已登录界面）；下载授权页 `dl.aspx` 用同一口令 302 且下发 `g22dl` Cookie | E3 |
| 4 | 旧口令失效 | **失效**：旧 24 位口令 POST 返回「密码不对」且不下发 Cookie；用旧口令推出的旧 `gm_auth` token 访问后台被拒（回到登录页） | E3 |
| 5 | 认证逻辑未改 | **零改动**：`default.aspx` / `dl.aspx` / `dlzip.aspx` / `RechargeAdmin.aspx(.cs)` 哈希全部与 G22-374 上线值一致，`web.config`、`secrets\appsettings.config` 亦未变 | E1（SHA256 对照） |
| 6 | 其他生产配置无漂移 | 除 `gm.pass`、`gm.allow.txt`（375）外，9 个受检文件哈希全部与既有登记一致；ACL 未变；五个 `.bak_*` 原位未动 | E1 |
| 7 | G22-375 白名单注释 | **已修**：仅替换第 1 行注释文案，第 2/3 行逐字符未动，语义回归 6 组 IP + 3 组 fail-closed 边界全部与旧文件一致 | E1 + E3（本机 127.0.0.1 放行仍 200） |
| 8 | 新发现缺陷 F2（充值管理页） | **未修，等授权**：`RechargeAdmin.aspx.cs` 的 `GmIpAllowed()` 未做注释行过滤，白名单首 token 被注释黏连 → **本机 `127.0.0.1`、`::1` 一律 404**（局域网 `<LAN-SUBNET>.*` 可进）。与 G22-373 的 F2 同源，v3 只修了三页、漏了这一页 | E1 + E3（实测 404 + 镜像算法复现） |
| 9 | 新发现缺陷 F3（审计缺口） | **未修，等授权**：`default.aspx` 登录成功/失败**不写** `_gm_auth.log`；`dl.aspx` 会写 `login-ok`。GM 主入口的登录留痕是空的 | E1 + E3（对比两条实测记录） |
| 10 | 敏感配置可访问性 | **安全**：`/secrets/appsettings.config`、`/secrets/`、`/web.config` 实测 404/403，未被 IIS 静态下发 | E3 |

---

## 一、原密码为什么无法登录（根因链）

### 1.1 生产读取口径（E1，代码原文）

`web\gm\default.aspx`：

```csharp
static string GMPASS { get { return GmSecret("gm.pass"); } }        // 每次请求都重新读文件
static string GmSecret(string file) {
    return File.ReadAllText(Path.Combine(GmDir(), file), Encoding.UTF8).Trim();
}
```

- 认证值 = `server_gmsecret\gm.pass` 全文按 UTF-8 读入后 `Trim()`；
- 逐请求读取 → **改文件即生效，不需要回收应用池**（本次实测印证）；
- `GmDir()` 取首个存在的密钥目录（`<JUNCTION-SERVER>\server_gmsecret`，是 `Production\server_gmsecret` 的同一处）；
- 登录成功写 Cookie `gm_auth = SHA256(GmSignSalt + "|" + GMPASS)`，12 小时、`HttpOnly`、`Path=/gm`、`SameSite=Lax`。

### 1.2 变更前 `gm.pass` 的字节级事实（E1，提权只读）

| 检查项 | 变更前实测值 |
| --- | --- |
| 大小 | 24 B |
| SHA256（前 8） | `C754FC9A` |
| UTF-8 BOM | **无** |
| CR / LF / TAB / 空格 | **均无** |
| 字符数 / 去空白后 | 24 / 24 |
| 非可打印 ASCII | 0 |
| 纯字母数字 | 是（首字节 `0x54`） |
| mtime | 2026-12-25 18:02:24 |
| 是否等于历史硬编码旧口令（8 位） | **否**，且不含其作为子串 |
| ACL | Administrators/SYSTEM 完全控制；IIS_IUSRS 读；DefaultAppPool 读（均继承） |

### 1.3 根因判定

**原因不是技术故障，而是"口令被换过但没交到人手里"。**

1. G22-368 发现旧口令以硬编码常量进了 GitHub 公开镜像 → G22-370 决定外置，生成一枚 24 位随机串写入 `gm.pass`；
2. G22-373 才真正把该文件上线（mtime 18:02:24），但**这枚随机串从未以任何形式告知用户**，370/373/374 的报告与台账只写"24 B / 前 8 位 C754FC9A"；
3. 用户此时仍在用记忆中的旧 8 位口令 → `Same(pw, GMPASS)` 必然不等 → 一直停在登录页。

本轮对 `07_Deploy`、`03_Project_Memory`、`04_Repository`、`g20s2\docs` 共 **5,597 个文本文件**做旧口令布尔比对，**命中 0**（证据 `EVIDENCE\02-rotate-and-verify.log` §1b）→ 反向证明"这枚口令从未落进任何可查记录"，用户无从得知。

**排除项**：编码（无 BOM）、换行/空白（无）、路径（`GmDir()` 命中首选目录且应用池可读，登录页正常响应）、文件权限（可读，否则 `GMPASS` 为空会走另一分支）。这四类均**不是**原因。

---

## 二、口令轮换实施

### 2.1 变更前后对照（不含口令内容）

| 项 | 变更前 | 变更后 |
| --- | --- | --- |
| 文件 | `<SERVER-ROOT>\server_gmsecret\gm.pass` | 同 |
| 大小 | 24 B | **8 B** |
| SHA256（前 8） | `C754FC9A` | **`1BC10EEC`** |
| 完整 SHA256 | 见 `backup\gm.pass.bak_20261225_201035`（本地证据，不入库） | 见 `EVIDENCE\02-rotate-and-verify.log`（本地证据，不入库） |
| 编码 | UTF-8 无 BOM | UTF-8 无 BOM |
| 结尾换行 | 无 | 无 |
| mtime | 2026-12-25 18:02:24 | **2026-12-25 20:10:50** |
| ACL（4 条） | Administrators / SYSTEM 完全控制；IIS_IUSRS 读；DefaultAppPool 读（继承） | **完全一致（逐条比对 True）** |

> 写入口径与生产实现严格对应：`[Text.UTF8Encoding]::new($false).GetBytes(口令)` 直接 `WriteAllBytes`，**不加 BOM、不加换行**；写入后回读 `ReadAllText(UTF8).Trim()` 与目标值做逐字符相等判定 → True。

### 2.2 备份与回滚点

| 备份件 | 大小 | SHA256 | 用途 |
| --- | --- | --- | --- |
| `backup\gm.pass.bak_20261225_201035` | 24 B | `C754FC9A（前 8 位；完整值仅本地保留）` | 原位回滚点（G22-370 期口令） |
| `backup\gm.allow.txt.bak_20261225_201152` | 243 B | `E54FFEC8（前 8 位；完整值仅本地保留）` | G22-375 回滚点 |

回滚步骤见 `ROLLBACK_PLAN.md`。

### 2.3 未改动项（逐项哈希取证，见 `HASHES.txt`）

`default.aspx`、`dl.aspx`、`dlzip.aspx`、`RechargeAdmin.aspx`、`RechargeAdmin.aspx.cs`、`web.config`、`secrets\appsettings.config`、五个 `.bak_*`、密钥目录 ACL、`_gm_auth.log` 既有内容格式 —— 全部未动。

---

## 三、认证验证结果（实测）

验证脚本 `rotate_pass.ps1` / `verify_gmchain.ps1`（口令从任务书附件在内存解析，不落盘、不打印）。原始记录：`EVIDENCE\02-rotate-and-verify.log`、`EVIDENCE\04-gmchain-verify.log`。

| # | 用例 | 结果 | 判定 |
| --- | --- | --- | --- |
| 3.1 | GET `/gm/default.aspx`（127.0.0.1） | 200，6,506 B，含登录表单，下发 `gm_csrf`（32 字符） | PASS |
| 3.2 | POST `op=login` + 新口令 + CSRF | **302** → `Location: /gm/default.aspx`，下发 `gm_auth` | PASS |
| 3.3 | 带新会话 GET 后台 | 200，10,037 B，已登录界面（无登录表单，含退出入口） | PASS |
| 3.4 | POST `op=login` + **旧 24 位口令** | 200 且正文含「密码不对」，**未下发** `gm_auth` | PASS（旧口令失效） |
| 3.5 | 用旧口令算出的旧 `gm_auth` token 直接访问 | 200 但仍显示登录页 | PASS（旧 Cookie 全部失效） |
| 3.6 | 用新口令算出的 token 直接访问 | 200 已登录界面 | PASS |
| 3.7 | `/gm/dl.aspx` 带新会话 GET | 200（该页有自己的登录页，2,915 B） | PASS（行为与 374 一致） |
| 3.8 | `/gm/dlzip.aspx` 无 `g22dl` | 403 `no auth`（7 B，与 374 一致，设计如此） | PASS（预期） |
| 3.9 | `/gm/RechargeAdmin.aspx`（127.0.0.1） | **404**，1,630 B（页面自带 404 正文） | **FAIL → F2（新发现，见下）** |
| 4.1 | `/gm/dl.aspx` POST 口令=`gm.pass` 现值 | **302**，下发 `g22dl` | PASS（同一口令对下载授权页同样有效） |
| 4.2 | `/gm/dlzip.aspx?code=G22TEST01` 带 `g22dl` | 400（授权码不存在）；**非 403**，说明白名单与认证均已通过 | PASS（链路通） |
| 5.1 | `/version.txt`、`/index.aspx`、`/dungeonboard/dungeonboard.aspx` | 200 / 302 / 200（6,910 B） | PASS（站点其它链路无回归） |
| 5.2 | 审计日志 | 新增 `dl | login-ok | ip=127.0.0.1`；验证性 GET 产生 `dlzip | no-cookie`、`deny-ip` 若干条 | 见 F3 |

**关于 3.4 的锁定机制**：`default.aspx` 同 IP 连错 5 次锁 5 分钟（静态字典，w3wp 回收即复位）。本次只做 **1 次**旧口令失败用例，未触发锁定；3.2 成功登录时会把该 IP 的失败计数清零。

**关于 Cookie 失效**：`Token() = SHA256(GmSignSalt|GMPASS)`，口令一变所有旧 `gm_auth`、`g22dl` 会话自动失效 —— 这是"改口令即踢线"的设计结果，属于预期副作用，用户需在浏览器重新登录 GM 后台与下载授权页。

---

## 四、GM 后台功能普查

完整清单（9 个标签页 / 21 个写动作 / 3 个查询动作 / 3 个独立页面）见 **`FEATURES.md`**；扩展建议含优先级、成本、风险、是否改库，见 **`PROPOSALS.md`**。

一句话概览：

| 入口 | 能力 | 认证 |
| --- | --- | --- |
| `/gm/default.aspx` | 服务器状态、账号查询/新建/加余额/改密码/封禁、角色查询/金币/发物品/删物品/恢复物品/删宠物/删角色、发货中心（物品搜索+单发/多发）、充值订单处理（单笔/批量粘贴单号）、排行榜、公会查询、活动白名单只读查看、维护区（封禁列表/卡密/归档/孤儿清理/路径/操作日志） | `gm.pass` + IP 白名单 + CSRF + 12h Cookie |
| `/gm/dl.aspx` | 下载授权后台：新增授权、机器绑定切换、生成登录器包 | 同一 `gm.pass`（独立 Cookie `g22dl`） |
| `/gm/dlzip.aspx` | 按授权码打包登录器 zip | `g22dl` Cookie + 白名单 |
| `/gm/RechargeAdmin.aspx` | 充值管理：待处理订单、批量核对单号、payok/payno | 会话登录 + 同一 `gm.pass` + 白名单 + CSRF |

---

## 五、本轮新发现问题（均未擅自修改，等幽幽授权）

| 编号 | 问题 | 影响 | 证据 | 建议 |
| --- | --- | --- | --- | --- |
| **F1** | 生产口令是"未交付的随机串"，用户无从得知 | 已由本轮轮换解决 | §1.3 | 关闭 |
| **F2** | `RechargeAdmin.aspx.cs` 的 `GmIpAllowed()` 未过滤 `#` 注释行，白名单首 token 被注释黏连 → 本机 `127.0.0.1` / `::1` 恒 404 | 充值管理页**本机进不去**（局域网 `<LAN-SUBNET>.*` 仍可进，因第三条规则含 `<LAN-SUBNET>.*` 前缀通配） | 实测 404 + 镜像算法：`127.0.0.1` 现值 False / 期望 True | 最小补丁：给该页加与其他三页相同的 `AllowClean()`（1 处调用 + 1 个函数），走部署包 + 回滚 |
| **F3** | `default.aspx` 登录成功/失败不写审计 | GM 主入口没有登录留痕，异常登录无法追溯（`dl.aspx` 有 `login-ok`） | 审计日志里只有 `dl | login-ok`，无 default 登录行 | 加 2 行 `GmAuthLog("login-ok"/"login-fail","default")` |
| **F4** | GM 口令 8 位纯字母数字，且失败锁定是进程内静态字典 | w3wp 回收/应用池重载即清零锁定计数，可被慢速爆破 | 代码 `static Dictionary LOGIN_FAIL` | 建议后续提高强度（≥12 位含符号）或把锁定计数落文件/DB |
| **F5** | `push.aspx` 只剩 `.bak`（`push.aspx.bak_moved_20261204`），`/gm/push.aspx` 实测 404 | 无实际影响（已迁走），仅提示不要再引用 | 目录清单 + 404 | 无需处理 |
| **F6** | 敏感配置可访问性 | **安全**：`/secrets/appsettings.config` 404、`/secrets/` 403、`/web.config` 404 | 实测 | 无需处理 |

---

## 六、本轮实际写入了什么（生产侧只有 2 个文件）

| 文件 | 动作 | 变更前 | 变更后 |
| --- | --- | --- | --- |
| `server_gmsecret\gm.pass` | 内容替换（8 B） | 24 B / `C754FC9A…` | 8 B / `1BC10EEC…` |
| `server_gmsecret\gm.allow.txt` | **仅第 1 行注释文案**（243 B → 314 B） | `E54FFEC8…` | `3C619BFC…` |

- 未写数据库（未执行任何 SQL，未跑 `payok`/`add`/`giveitem` 等业务动作）；
- 未启停服务、未回收应用池；
- 未动 ACL、未动 `web.config`、未动任何 `.aspx/.cs`；
- 未删/未移五个 `.bak_*`；
- 未动 NAS / Gitea 服务配置 / GitHub 镜像策略。

---

## 七、G22-375（白名单注释修正，独立验收）

**问题**：`gm.allow.txt` 第 1 行注释写「空/不存在=不限制」，与 G22-372 起实施的 fail-closed（缺失/为空/全注释＝拒绝全部）**语义相反**，属于误导性文档。

| 项 | 值 |
| --- | --- |
| 变更前 | 243 B，SHA256 `E54FFEC8（前 8 位；完整值仅本地保留）`，CRLF，无 BOM，4 行（末行为空行） |
| 变更后 | 314 B，SHA256 `3C619BFC（前 8 位；完整值仅本地保留）`，CRLF，无 BOM，同样 4 行 |
| 第 1 行（改） | `# G22 /gm 访问白名单（逗号分隔；支持 1.2.3.* 前缀通配；# 开头为注释行，不参与匹配；文件缺失/为空/全为注释=拒绝全部访问）` |
| 第 2 行 | **逐字符未变**（True） |
| 第 3 行（规则行） | **逐字符未变**（True）：`127.0.0.1,::1,<LAN-SUBNET>.*` |
| ACL | 未变（4 条，全部继承） |

**语义回归**（用与生产相同的 `AllowClean`+`Split` 算法，新旧文件逐 IP 对撞）：

| IP | 旧文件 | 新文件 | 一致 |
| --- | --- | --- | --- |
| 127.0.0.1 | True | True | ✅ |
| ::1 | True | True | ✅ |
| <LAN-HOST-B> | True | True | ✅ |
| <LAN-HOST-A> | True | True | ✅ |
| 8.8.8.8 | False | False | ✅ |
| 10.0.0.1 | False | False | ✅ |
| 边界：空文本 / 仅注释 / 仅逗号 | False | False | ✅（fail-closed 保持） |

**实测旁证**：改后 `/gm/default.aspx` 从 `127.0.0.1` 仍 200（白名单放行路径未坏）。

> 说明：本次注释里加入了「`#` 开头为注释行」这句，让 F2 那类"实现没过滤注释"的偏差在文档层面显性化 —— 但这只是**注释**，不改变任何解析逻辑；F2 需要代码补丁才能解决。

---

## 八、PASS / FAIL / NOT RUN

**PASS**
1. 新口令真实认证成功（302 + 后台 200 + `g22dl` 登录成功）
2. 旧口令被拒（正文「密码不对」+ 不下发 Cookie）
3. 旧 `gm_auth` Cookie 失效
4. `gm.pass` 字节口径与实现一致（无 BOM / 无换行 / 回读相等）
5. 口令文件 ACL 未变（4 条逐条比对）
6. 认证逻辑零改动（4 个页面 + 2 个配置哈希与 374 上线值一致）
7. 生产其它文件零漂移（含五个 `.bak_*`）
8. 服务未启停（W3SVC/WAS Running、w3wp=1）
9. G22-375：仅注释行变化，规则行逐字符不变，6 组 IP + 3 组边界语义一致
10. 敏感配置不可 HTTP 取（404/403）
11. 站点非 GM 链路无回归（`/version.txt`、`/index.aspx`、`/dungeonboard`）
12. 明文口令零落盘（07_Deploy\G22-376 全目录扫描：0 命中；任务书临时副本与误建备份已删除）

**FAIL（未修，等授权）**
1. **F2**：`/gm/RechargeAdmin.aspx` 从 `127.0.0.1` 返回 404（注释行未过滤），充值管理页本机不可用
2. **F3**：`default.aspx` 登录事件不进审计日志

**NOT RUN（明确未执行，不冒充通过）**
1. 未在真实浏览器人工登录后台点按各标签页（只做 HTTP 层验证）
2. 未执行任何业务 POST（`add`/`card`/`payok`/`giveitem`/`passwd`/`block` 等一律未跑）
3. 未连数据库做业务校验（本轮零 SQL）
4. 未测试 8.8.8.8 等外部 IP 的白名单拒绝（无外部源；只能用离线镜像算法证明）
5. 未清理历史日志中的旧口令（任务书禁止）
6. 未移动/删除五个 `.bak_*`（任务书禁止）
7. 未修 F2/F3/F4（超出本轮授权范围，等幽幽拍板）

---

## 九、Git / 仓库状态

见 `GIT_STATUS.txt`。要点：
- 本地仓库 `<REPO-ROOT>` 与 Gitea `main` 同步，本次分两个提交（376 密码与功能、375 注释修正）；
- GitHub 只读镜像沿用上轮 **BLOCKED** 状态（`remote address is not allowed: migration/cloning from 'github.com' is not allowed.`），本次如实记录，未改 NAS/Gitea/GitHub 任何配置；
- 入库材料为**脱敏副本**（不含口令、不含完整哈希、不含内网明文主机与本地路径）。

---

## 十、收尾状态

- 本轮结束动作：暂停，**等幽幽复核**；
- 未经复核不做的事：修 F2/F3/F4、追加 GM 功能、清理 `.bak_*`、动 GitHub 镜像策略；
- 下一步建议（按价值排序）：① 授权修 F2（充值页 404，10 分钟级）+ F3（登录审计 2 行）；② 把新口令交给**唯一可信渠道**（本机直接看文件或当面），并在下一次换口令时同步写进"交付确认"；③ 评估 F4（口令强度/锁定持久化）。

## 十一、收尾记录（2026-12-25 21:0x，本轮最后一段）

### 台账（已落库，编号可检索）
| 类型 | 编号 | 内容 |
| --- | --- | --- |
| 变更 | CHG-20261225-042 | `gm.pass` 24 B→8 B 口令轮换（`C754FC9A…`→`1BC10EEC…`） |
| 变更 | CHG-20261225-043 | G22-375 `gm.allow.txt` 第 1 行注释修正 |
| 测试 | TEST-20261225-037 | 认证链路矩阵（新口令成功 / 旧口令与旧 Cookie 失效 / dl 链路 / 非 GM 无回归） |
| 缺陷 | BUG-20261225-010 | F2 `RechargeAdmin.aspx` 本机 404（`GmIpAllowed` 未去注释），待修复 |
| 待办 | TODO-20261225-032 | 等授权：F2 修复 / F3 登录审计 / F4 口令强度与锁定持久化 / 人工浏览器登录 |
| 修复 | FIX-20261225-002 | “原密码登不进”根因定案：24 位随机串从未交付 |

- `01_当前项目状态.md` 已追加本轮小节；`<WEB-ROOT-PARENT>\docs\G20魔改知识档案.md` 已追加“G22-376 GM 后台口令轮换”章节并重登记哈希（`1e7df95e（前 8 位；完整值仅本地保留）`，2,137,107 B）。
- `mem.ps1 check` → **完整性检查：PASS**；`mem.ps1 selfcheck` → **selfcheck: PASS**（`EVIDENCE\05-check.log`、`EVIDENCE\06-selfcheck.log`）。
- 说明：`mem.ps1 log -Files` 会对传入路径算 SHA256，而 `server_gmsecret\gm.pass` 非管理员不可读 → 首次登记因此 Access denied；改为不把密钥文件交给 `-Files`、在标题里记路径与“长度/前 8 哈希”，属刻意取舍。

### Git（三次提交，均普通 push，无 force）
`765d462`（376 五文档）→ `ce3649b`（375 文档）→ `01f2417`（GIT_STATUS 脱敏补充）→ 第四次（本次收尾：GIT_STATUS 回填 HEAD + 本小节）。本地 = Gitea；**GitHub 镜像仍 BLOCKED**（`remote address is not allowed: migration/cloning from 'github.com' is not allowed.`），未改任何镜像/NAS 配置。

### 仍未做（NOT RUN，交幽幽）
1. 浏览器人工用新口令登录 GM 后台、点按 9 个标签页、下载授权页真实取件。
2. 任何业务 POST（发版/暂停/恢复/回退、充值、重置、加物品）与数据库业务校验。
3. 外部来源 IP 的白名单拒绝实测（无法伪造公网源 IP，仅做离线语义验证）。
4. F2 / F3 / F4 的修复（超出本轮授权）。
5. 历史日志中旧口令的清理、五个 `.bak_*` 的移动（任务书明确不动）。
