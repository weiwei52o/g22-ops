# G22-371 报告：G22-370 部署前最终安全复核

- 任务：G22-371（承接 G22-370 候选包 v2，只做复核与方案，不部署）
- 时间：2026-12-25 18:39 ~ 18:50（本机时区 UTC+8）
- 执行环境：DESKTOP-IAI62H7（Windows），PowerShell 7.6.4，**非管理员会话**（Administrators 组为 deny-only）
- 结论：**暂缓部署（BLOCKED on R1）**。370 候选包文件本身无问题，但 370 的 ACL 方案按现证据会把 GM 入口锁死；修完 ACL 口径即可授权
- 生产写入：**0 字节**。4 件生产页面哈希与 370 记录的 BEFORE 逐字节一致，未启停服务、未连数据库、未改 NAS/Gitea/GitHub

---

## 一、结论摘要

| 复核项 | 结论 | 依据 |
|---|---|---|
| IIS 应用池身份 | **/gm 由 `IIS APPPOOL\DefaultAppPool` 处理**（不是 G22Web） | `Temporary ASP.NET Files\root` 属主 + 今日 17:45 写入 + `logs\all_req.log` 属主（EVIDENCE 01） |
| `IIS_IUSRS` 是否能覆盖该身份 | **不能。该组 0 成员** | `net localgroup IIS_IUSRS` 成员段为空；`Win32_GroupUser` 全表 9 行、无 IIS_IUSRS 映射（EVIDENCE 01 [7][8]） |
| 370 的 ACL 方案 | **阻断级缺陷（R1）**：`IIS_IUSRS:R` 授给了一个空组 → 口令文件读不到 | apply.ps1 L91 + EVIDENCE 01/05 |
| 口令读取失败的后果 | **GM 全线锁死**（fail-closed），不是"降级可用" | `GMPASS.Length > 0` 守卫、RechargeAdmin 直接 503（EVIDENCE 05） |
| 白名单读取失败的后果 | **IP 限制静默失效（fail-open）** | `if (allow.Length == 0) return true;`（EVIDENCE 05） |
| 审计日志可写性 | 需该身份对目录**有写权限**，而方案只给读 → 日志静默丢失 | `GmAuthLog` 写 `GmDir()\_gm_auth.log`，异常被 `catch {}` 吞掉 |
| 生产 4 件 vs BEFORE | **4/4 逐字节一致** | EVIDENCE 03 |
| 部署包完整性 | payload/secrets/脚本/BEFORE **17/17 与 370 HASHES 匹配，0 漂移** | EVIDENCE 08 |
| 仓库 370 副本 | 16 文件与本地 0 差异 | EVIDENCE 07 |
| 旧口令失效机制 | **成立**：Token=SHA256(盐\|口令)，换口令即旧 Cookie 全失效 | 代码级（见 §四） |
| 整体回滚是否重新引入旧口令 | **会**（BEFORE 页面内硬编码旧口令）→ 需三级回滚（见 ROLLBACK_PLAN） | EVIDENCE 03 的 `hardcoded_const_hits=1` |
| Git | 本地 = Gitea = `27dcecc`；GitHub `27e2331` BLOCKED | EVIDENCE 07 |

---

## 二、A. IIS 应用池身份与口令文件 ACL 复核

### 2.1 身份取证（非管理员条件下的可行路径）

本轮拿不到 IIS 元数据库（`applicationHost.config` 与 `appcmd` 均 **拒绝访问**，见 EVIDENCE 01 [11] 与更正条），改用三条彼此独立的旁证：

1. `C:\Windows\Microsoft.NET\Framework64\v4.0.30319\Temporary ASP.NET Files\root`（站点**根应用**的编译目录）属主 `IIS APPPOOL\DefaultAppPool`，其下 `profileoptimization.prof` 今日 **2026-12-25 17:45** 仍被写入。
2. `web\logs\all_req.log`、`req.log`、`ErrorLogs` 属主同为 `IIS APPPOOL\DefaultAppPool`，`all_req.log` 末 5 行是**本机 PowerShell 在 17:25 探测 `/gm/*.bak_*`** 的记录 → 说明 `/gm` 的请求确实落在这个应用里。
3. `gm\` 目录下**没有独立 `web.config`** → `/gm` 不是独立应用，继承站点根应用 → 用根应用的池。

对照：`G22Web` 只出现在 `guild / guildlist / register / webshop / webshopvip` 五个子应用的编译目录（属主 `IIS APPPOOL\G22Web`，最后写入停在 11-30），与 `/gm` 无关。

> 口径提醒：AppPool 身份会随 `applicationHost.config` 变更而变。本轮证据链只证明"**2026-12-25 时点** /gm 跑在 DefaultAppPool 上"。部署当天若改过池，需重取本证据（读 `Temporary ASP.NET Files\root` 属主即可，不需要管理员）。

### 2.2 `IIS_IUSRS` 是空组（这是 R1 的根因）

```
net localgroup IIS_IUSRS
  Members
  -------------------------------------------------------------------------------
  The command completed successfully.        ← 成员段为空
Win32_GroupUser 全表 rows=9，匹配 IIS_IUSRS 的行数 = 0
```

`IIS APPPOOL\DefaultAppPool` 的 SID 是 `S-1-5-82-3006700770-…`，`IIS_IUSRS` 是 `S-1-5-32-568`，**两者无包含关系**。所以 370 里那句

```powershell
icacls $Sec /inheritance:r /grant:r 'SYSTEM:(OI)(CI)F' 'Administrators:(OI)(CI)F' 'IIS_IUSRS:(OI)(CI)R'
```

去掉继承后，实际只剩 SYSTEM 与 Administrators 能读 → IIS 工作进程读 `gm.pass` 得到空串。

### 2.3 后果链（为什么这是阻断级而非"小瑕疵"）

- 三页口令比较都写成 `if (GMPASS.Length > 0 && Same(...))` → 口令为空时**任何人不通过**（fail-closed，行为正确但服务不可用）。
- `RechargeAdmin.aspx.cs` 更直接：`if (AdminPw.Length == 0) { 503 }`。
- 白名单则相反：`if (allow.Length == 0) return true;` → 同一个"读不到"故障，在口令侧是锁死、在 IP 侧是**放开**。
- 审计日志 `GmAuthLog` 要往该目录追加 `_gm_auth.log`，读-only ACL 会让每次登录/拒绝的留痕静默丢失（异常被 `catch {}` 吞）。

一句话：**按 370 现状部署，GM 用不了，而且 IP 限制和审计会同时静默失效——不是安全收敛，是假收敛。**

### 2.4 目标 ACL（建议口径，待授权后写）

```powershell
$Sec = 'D:\g22\_newshop\server\server_gmsecret'
& icacls $Sec /inheritance:r `
    /grant:r 'SYSTEM:(OI)(CI)F' `
              'Administrators:(OI)(CI)F' `
              'IIS APPPOOL\DefaultAppPool:(OI)(CI)R' `
              'IIS_IUSRS:(OI)(CI)R'
# 审计日志：预创建并只给该身份追加写，避免为了写日志而放宽整目录
New-Item -ItemType File -Path "$Sec\_gm_auth.log" -Force | Out-Null
& icacls "$Sec\_gm_auth.log" /grant 'IIS APPPOOL\DefaultAppPool:(M)'
```

要点：
- `IIS APPPOOL\DefaultAppPool` 是**必须项**；`IIS_IUSRS` 可留作将来换池的兜底（空组无害）。
- 不给 `Users` / `Authenticated Users` 任何权限（现状是继承来的 `Authenticated Users:(M)`、`Users:(RX)`，等于局域网任何登录用户可读，见 EVIDENCE 02）。
- 不为了"能写日志"给目录 `M`：只给单个文件 `M`，目录保持 `R`。

---

## 三、B. 备份 / 回滚 / 旧口令失效逻辑复核

| 检查 | 结果 |
|---|---|
| 现场备份 | apply 会先 `Copy-Item` 4 件到 `rollback\at_<时间戳>\gm\`，再写 payload（apply.ps1 L75-79） |
| BEFORE 基线 | `rollback\gm\*.BEFORE` 4 件与当前生产**逐字节相同**（3 项 EVIDENCE 03 `same_as_prod=True`，另 1 项同） |
| 失败中止 | 前置校验不过 `exit 2` 且**不写任何文件**；写后哈希校验不过 `exit 3` 并提示立即回滚；ACL 未设 `exit 4` |
| 备份目录是否会重复堆积 | 每次 `at_<时间戳>` 新建，不覆盖；需注意长期会累积（370 已记 `_compile_tmp` 为临时产物） |
| 回滚脚本 | `rollback.ps1` 先备份现场到 `pre_rb_<时间戳>` 再覆盖，回滚后逐件比对 BEFORE |
| 旧口令失效 | 成立：`Token()=SHA256(盐 + "\|" + GMPASS)`；口令变 → Token 变 → `gm_auth` / `g22dl` 旧 Cookie 全部不匹配；`Same()` 为常量时间比较 |
| 旧 Cookie 残留 | Cookie 名与 Path 未变（`gm_auth` Path=/gm、`g22dl` Path=/gm），值不匹配即拒；无需客户端清 Cookie |
| 回滚是否重引旧口令 | **会**：BEFORE 就是硬编码旧口令的页面（EVIDENCE 03 四件 `hardcoded_const_hits=1`）。见 ROLLBACK_PLAN 的三档设计 |

---

## 四、C. 五个含旧口令 `.bak_*` 的迁移与恢复方案

清单（EVIDENCE 04，全部仍在 `web\gm\`，**一件未动**）：

| 文件 | 字节 | SHA256 前 16 |
|---|---|---|
| `default.aspx.bak_pushlink_20261204` | 144,294 | `7F06A75BF84CC5FC` |
| `dl.aspx.bak_fp_1204` | 9,736 | `EF4BB3013CFAD71F` |
| `dl.aspx.bak_pushtoggle_20261204` | 10,640 | `9C7579DEB5446FD3` |
| `dlzip.aspx.bak_fp_1204` | 6,001 | `97FF8384AB8725C9` |
| `push.aspx.bak_moved_20261204` | 5,708 | `BF8E9EC851C3C705` |
| **合计** | **176,379 B** | — |

全量 `*.bak_*`：web 根下 60 件 / 31,023 KB（其余不含凭据）。

迁移方案（**未执行**）：

1. 目标：`D:\G22_CENTER\08_Quarantine\G22-371-gm-bak\<原文件名>`（web 根之外，不参与任何 IIS 静态映射）。
2. 顺序：先 `robocopy` 复制 → 逐个比对 SHA256 → 一致后才删除源（或保留源，改名为 `.quarantined` 之外不占位——**推荐先只复制、不删**，等确认无引用再删）。
3. 恢复：反向 `robocopy` 回 `web\gm\`，按上表哈希校验。
4. 前置确认：IIS 默认不映射 `.bak_*` 扩展名 → 369 实测 HTTP 404（本轮未重发请求，避免触发应用）。迁移属**生产写操作**，需单独授权。

---

## 五、D. 部署后无副作用验证方案

完整版见 `VERIFY_PLAN.md`。核心口径：

- **离线层（零网络请求）**：4 件哈希 = payload、BEFORE 留档存在、`gm.pass` 24B、`gm.allow.txt` 内容、`icacls` 输出含 `IIS APPPOOL\DefaultAppPool`、`_gm_auth.log` 存在。
- **只读 GET 层**：`/gm/default.aspx`、`/gm/dl.aspx`、`/gm/RechargeAdmin.aspx` 应 200 且页面含 CSRF 令牌；`/gm/dlzip.aspx` 未认证应 403；`/gm/dl.aspx?a=reset&c=ZZTEST` 应 403（被 CSRF 门禁挡在业务逻辑之前）。
- **禁止**：任何带 token 的真实业务 POST（改金币、发物品、删角色、发布/暂停推送）。370 的 `verify.ps1` 第 76-77 行有 2 处 POST 探测（`a=reset` 无 token），虽预期 403，仍属"业务 POST"边界——**需单独授权后才可跑那两项**，或先给 verify.ps1 加 `-NoPost` 开关。
- **登录级（人工）**：新口令登录成功、旧口令失败、旧 Cookie 重放被拒——由人在浏览器做，不写进脚本/日志，避免口令进文件。

---

## 六、E. 部署包完整性、Git 与双检

- 包哈希：payload 4 件 + secrets 2 件 + 3 个脚本 + BEFORE 4 件，**17/17 与 370 定稿 HASHES.txt 一致，漂移 0**（EVIDENCE 08）。
- 前置条件独立复算（没有运行 apply，避免它往 370 目录写日志造成副本漂移）：**17 PASS / 0 FAIL**。
- 仓库副本：`docs/G22-370` 16 文件与 `07_Deploy\G22-370` **0 差异**（EVIDENCE 07）。
- Git：本地 `27dcecc` = Gitea `27dcecc`；GitHub `27e2331` **BLOCKED**（NAS 侧 `migration/cloning from 'github.com' is not allowed`，未改 NAS）。
- 双检：`check` PASS、`selfcheck` PASS（见 §八）。

---

## 七、风险登记

| 编号 | 风险 | 级别 | 处置 | 状态 |
|---|---|---|---|---|
| R1 | ACL 只授 `IIS_IUSRS`，而该组 0 成员 → 口令读不到，GM 锁死 | **P1 阻断** | 部署前把 apply.ps1 L91 改为授 `IIS APPPOOL\DefaultAppPool`（§2.4） | 待授权修订 |
| R2 | `gm.allow.txt` 读不到时白名单 fail-open | P1（与 R1 同源） | R1 修好即消除；建议后续版本改 fail-closed（默认拒，仅放行回环） | 建议项 |
| R3 | 审计日志需目录写权限，只给读会静默丢日志 | P2 | 预创建 `_gm_auth.log` 并只给该文件 `M`（§2.4） | 随 R1 一并做 |
| R4 | `verify.ps1` 含 2 处无 token 的 POST 探测 | P2（纪律） | 加 `-NoPost` 或那两项单独授权后再跑 | 待定 |
| R5 | 整体回滚会把旧口令重新放回生产 | P2 | 优先用 ROLLBACK_PLAN 的 A/B 档，C 档必须配即时网络收敛并限时 | 已设计 |
| R6 | 口令目录若被手工预建错路径，`GmDir()` 会选到错目录 | P3 | 部署前确认两个候选目录都不存在（当前均不存在） | 已核实 |
| R7 | 应用池归属可能随配置变化 | P3 | 部署当天重取 `Temporary ASP.NET Files\root` 属主 | 已给方法 |
| R8 | IIS 访问日志仍不可读（非管理员） | P3 | 维持 368/370 的 UNKNOWN 口径，不推断"未被爆破" | 沿用 |

---

## 八、验收状态

- check PASS、selfcheck PASS（台账/交接已更新）。
- 生产零写入：4 件页面、`web.config`、`secrets\`、`Launcher*`、`updates*` 均未变；服务启停 0 次；数据库连接 0 次。
- 本轮只提交复核材料：`docs/G22-371/`（REPORT / DEPLOY_READINESS / ROLLBACK_PLAN / VERIFY_PLAN / SHA256SUMS / GIT_STATUS + EVIDENCE 8 份）。
- **最终状态：待幽幽复核。不部署、不改 ACL、不移 `.bak_*`、不改 NAS。**

---

## 九、交付物清单

```
D:\G22_CENTER\07_Deploy\G22-371\
├─ REPORT.md              本文件
├─ DEPLOY_READINESS.md    部署就绪判定表 + 三项前置条件 + 批准后执行顺序
├─ ROLLBACK_PLAN.md       三档回滚（A 前滚修复 / B 半回退 369 / C 整体回退）+ 旧口令风险控制
├─ VERIFY_PLAN.md         无副作用验证方案（离线 / 只读 GET / 人工登录 / 禁止项）
├─ SHA256SUMS.txt         本轮交付物哈希清单
├─ GIT_STATUS.txt         本地 / Gitea / GitHub 三方 HEAD 与提交记录
└─ EVIDENCE\
   ├─ 01-iis-identity.txt    应用池身份、IIS_IUSRS 空组、服务/端口、SID
   ├─ 02-acl-current.txt     现状 ACL、口令目录候选是否存在、web 根目录清单
   ├─ 03-prod-vs-before.txt  生产 / BEFORE / payload / 369v1 哈希与硬编码计数
   ├─ 04-bak-inventory.txt   五个含旧口令 .bak 清单 + 369 回退材料
   ├─ 05-payload-guards.txt  fail-closed / fail-open / 日志写权限的代码原文
   ├─ 06-package-hashes.txt  370 包全量哈希 + 生产基线
   ├─ 07-git-status.txt      三方 HEAD、仓库 370 副本一致性
   └─ 08-precheck-replay.txt apply 前置条件独立复算 17 PASS + 哈希 17/17 匹配
```
