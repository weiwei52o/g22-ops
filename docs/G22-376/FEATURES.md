# G22 GM 后台功能清单（G22-376 普查结果）

- 普查对象：`<SERVER-ROOT>\wwwroot\web\gm\` 现役 4 个活件（`default.aspx` 173,461 B、`dl.aspx` 33,226 B、`dlzip.aspx` 10,369 B、`RechargeAdmin.aspx` 1,775 B + `RechargeAdmin.aspx.cs` 26,812 B）
- 方法：读代码（E1）+ 无副作用 GET 实测（E3）。**未执行任何写动作，因此"功能可用"仅指"入口可达、代码路径存在"，不等于业务结果已验证**
- 普查时间：2026-12-25

---

## 一、`/gm/default.aspx`（主后台）

认证链：IP 白名单（fail-closed）→ `op` 非空则校验 CSRF → 登录（`gm.pass`，同 IP 连错 5 次锁 5 分钟）→ Cookie `gm_auth`（12h、HttpOnly、`Path=/gm`、`SameSite=Lax`）。

### 1.1 查询动作（GET/表单，只读）

| 动作 | 说明 |
| --- | --- |
| `search` / `acc` | 按账号 ID 或角色名解析账号（`ResolveAccount`），支持模糊匹配 + 分页（30/页） |
| `charsearch` / `char` | 按角色名精确查角色卡 |
| `itemsearch` | 物品中心按道具名/ID 检索 |

### 1.2 九个标签页

| 标签 | key | 卡片/内容 | 能力 |
| --- | --- | --- | --- |
| 首页 | `home` | `ServerCard` + `QuickCard` + `LogCard(12)` | 服务器/在线概览、常用入口、最近 12 条 GM 操作日志 |
| 账号 | `acc` | `SearchBox` + `AccountCard` + `AccListCard` + `CreateAccountCard` | 查账号明细、账号分页列表、**新建账号**、加余额/改密码/封禁解封入口 |
| 角色 | `char` | `SearchBox` + `CharCard` | 角色金币、物品、宠物明细；**改金币、发物品、删物品、恢复物品、删宠物、删角色**入口 |
| 发货 | `give` | `ItemCenter` | 道具检索（名称/ID）、**单角色发放 / 多角色批量发放** |
| 充值 | `pay` | `PayCard` | 待处理充值订单：**单笔通过（payok）/ 单笔驳回（payno）/ 批量粘贴单号处理（paybatch）** |
| 排行 | `rank` | `RankCard` | 排行榜只读 |
| 公会 | `guild` | `SearchBox` + `GuildCard` | 公会检索、成员/等级查看 |
| 活动 | `events` | `EventCard` | **只读**：CH1/HOUSE `Maintain\LocalData.xml` 白名单基线快照（大小/BOM/SHA256/活动数）+ 活动元数据筛选；不写白名单、不调服务端命令 |
| 维护 | `maint` | `BlockedCard` + `CardListCard` + `ArchiveCard` + `OrphanCard` + `PathsCard` + `LogCard(40)` | 封禁列表、卡密列表、归档、**孤儿数据清理（clean）**、路径展示、40 条操作日志（可关键词过滤） |

### 1.3 写动作全量（`switch(op)`，21 个）

| op | 方法 | 作用 | 触及数据 |
| --- | --- | --- | --- |
| `createacc` | `DoCreateAccount` | 新建账号（可设角色槽位） | account 表 |
| `add` | `DoAdd` | 账号级加点（点券/积分/美容点等，按 kind） | account / account_pawncoin |
| `passwd` | `DoPasswd` | 修改指定账号密码 | account |
| `block` / `unblock` | `DoBlock` | 封禁 N 天 / 解封 | account 封禁字段 |
| `gold` | `DoGold` | 改角色金币（`Character.wealth`） | Character |
| `giveitem` | `DoGiveItem` | 单角色发道具（clsid + 数量） | 角色物品 |
| `giveitemmulti` | `DoGiveItemMulti` | 多角色批量发同一道具 | 角色物品 |
| `delitem` | `DoDeleteItem` | 删除角色某件物品 | 角色物品 |
| `restoreitem` | `DoRestoreItem` | 按 aid 恢复物品 | 角色物品/日志 |
| `delpet` | `DoDeletePet` | 删除宠物 | 宠物数据 |
| `card` | `DoIssueCard` | 发卡密 | 卡密表 |
| `delcard` / `delpetcard` | `DoDeleteCard` / `DoDeletePetCard` | 删卡密 / 删宠物卡 | 卡密表 |
| `delchar` | `DoDeleteCharacter` | 删角色 | Character 及关联 |
| `delacc` | `DoDeleteAccount` | 删账号 | account 及关联 |
| `clean` | `DoCleanOrphans` | 清理孤儿数据 | 多表（危险动作） |
| `fixflag` | `DoFixFlag` | 修角色 flag/状态位 | Character |
| `payok` / `payno` / `paybatch` | `DoPayOk` / `DoPayNo` / `DoPayBatch` | 充值订单通过/驳回/批量 | 充值订单表 + account |

> 所有写动作均要求 **POST + CSRF**（G22-370 起），GET 链接无法改数据；操作写入 GM 操作日志表（`EnsureLogTable` + `EnsureArchiveTable`，可归档）。

### 1.4 已知缺口（本轮发现）

- 登录成功/失败**不进** `_gm_auth.log`（F3）；
- 口令 8 位纯字母数字、锁定是进程内静态字典（F4）。

---

## 二、`/gm/dl.aspx`（下载授权后台）

- 认证：同一 `gm.pass`（`GMPASS` 属性同实现），独立 Cookie **`g22dl`**（与后台 `gm_auth` 互不通用）；IP 白名单 + CSRF 同源实现；登录成功写 `_gm_auth.log` 的 `dl | login-ok`。
- 能力：**新增授权并生成启动器包**、**切换机器绑定**（切换时清空已绑定地址）、按授权码查看/维护下载授权。
- 与口令的关系：`Token() = SHA256(SECRET|GMPASS)`，口令一换，所有已发 `g22dl` 会话立即失效。

## 三、`/gm/dlzip.aspx`（登录器包打包）

- 认证：IP 白名单 → `g22dl` Cookie（无则 403 `no auth`，先于认证的白名单失败为 404）。
- 能力：按 `code` 生成登录器 zip（内存组装 `ZipOut`），返回 `G22Launcher_<code>.zip`。
- 实测：带有效 `g22dl` + 不存在 code → 400（非 403），证明认证通过；未做过真实打包（未取有效 code，避免产生分发件）。

## 四、`/gm/RechargeAdmin.aspx`（充值管理）

- 认证：`GmIpAllowed()`（**未过滤注释行 → F2**）→ 会话登录（`AdminPw = gm.pass`，`Session["RC_ADMIN"]`）→ 动作需 POST + CSRF。
- 能力：待处理订单列表、**批量粘贴单号核对**（正则提取 8–64 位单号 tokens）、订单处理状态回显、登出。
- 现状：**本机 `127.0.0.1`/`::1` 恒 404**（F2）；局域网 `<LAN-SUBNET>.*` 可进入。

---

## 五、认证与安全机制（四页共性，G22-369/370/372/374 的沉淀）

| 机制 | 实现 | 备注 |
| --- | --- | --- |
| 口令外置 | `server_gmsecret\gm.pass`，逐请求 `ReadAllText(UTF8).Trim()` | 改文件即时生效，无需回收应用池（本轮 E3 印证） |
| 签名盐 | `web.config → appSettings file="secrets\appsettings.config"` 的 `GmSignSalt` | 改它可一次性作废所有旧 Cookie |
| IP 白名单 | `server_gmsecret\gm.allow.txt`，支持 `1.2.3.*` 前缀通配 | **fail-closed**：缺失/为空/读取失败＝拒绝 |
| CSRF | 页面 token ↔ HttpOnly Cookie `gm_csrf` 双提交，常量时间比对 | `op` 非空即校验 |
| 审计 | `server_gmsecret\_gm_auth.log`：`时间 | tag | result | ip=` | 写失败退到 CodegenDir，再失败置 `AUTHLOG_ERR` 并在页面顶部红条显示 |
| 登录锁定 | 同 IP 连错 5 次锁 5 分钟 | 进程内字典，w3wp 回收即复位（F4） |
