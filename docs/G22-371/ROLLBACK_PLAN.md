# G22-371 回滚方案（ROLLBACK_PLAN）

**核心约束：回滚不得重新引入旧口令风险。**

现状事实：`rollback\gm\*.BEFORE` 就是**硬编码旧口令**的四个页面（EVIDENCE 03 四件 `hardcoded_const_hits=1`），而该旧口令已进 GitHub 公共镜像。所以「整体回退 BEFORE」= 把已知泄露的口令重新摆回生产。据此把回滚分三档，**默认走 A，B 次之，C 仅作最后手段且必须配即时收敛**。

---

## 一、三档总览

| 档 | 做法 | 是否重引旧口令 | 适用 | 耗时 | 需授权 |
|---|---|---|---|---|---|
| **A 前滚修复** | 不退回旧页面，直接修 v2 的现场问题（ACL / 口令文件 / 白名单），再重跑校验 | 否 | 99% 的现场问题（尤其 ACL 类） | 1-3 分钟 | 是 |
| **B 半回退到 369 v1** | 恢复 369 的候选页（**口令外置、无 CSRF、无 `?k=`**），并建 `_gmsecret` 放 369 期口令 | 否（369 口令从未泄露） | CSRF 门禁导致无法操作、但外置凭据可用 | 1 分钟 | 是 |
| **C 整体回退 BEFORE** | 用 `rollback.ps1 -Commit` 覆盖 4 件 | **是** | 只有 v2 与 v1 都不可用时 | 1 分钟 + 收敛 | 是 |

---

## 二、A 档：前滚修复（推荐）

触发场景：部署后 GM 登录不了、页面 500、白名单不生效、审计日志没写。

步骤：

1. 读 `EVIDENCE\05-payload-guards.txt` 对号：口令读不到 → ACL；白名单失效 → 同一原因；日志没写 → 文件级权限。
2. 确认池身份：`(Get-Acl 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\Temporary ASP.NET Files\root').Owner`。
3. 补 ACL（管理员）：
   ```powershell
   $Sec='D:\g22\_newshop\server\server_gmsecret'
   & icacls $Sec /inheritance:r /grant:r 'SYSTEM:(OI)(CI)F' 'Administrators:(OI)(CI)F' 'IIS APPPOOL\DefaultAppPool:(OI)(CI)R'
   New-Item -ItemType File -Path "$Sec\_gm_auth.log" -Force | Out-Null
   & icacls "$Sec\_gm_auth.log" /grant 'IIS APPPOOL\DefaultAppPool:(M)'
   ```
4. 重跑 `VERIFY_PLAN.md` 的 A、B 层。
5. 若口令文件本身不对（长度≠24），从 `payload\secrets\gm.pass` 重新复制（哈希 `C754FC9ADA2DDE4A…`），**不要手打口令**。

A 档特点：全程不回退代码，不产生"旧口令重新上线"的窗口。

---

## 三、B 档：半回退到 369 v1（不重引旧口令）

材料（均已存在，本轮只读核对）：

| 文件 | 字节 | SHA256 前 16 |
|---|---|---|
| `G22-369\payload\gm\dl.aspx` | 28,351 | `8B015E2278944540` |
| `G22-369\payload\gm\dlzip.aspx` | 8,298 | `777226E00C72C44A` |
| `G22-369\payload\gm\default.aspx` | 169,196 | `58CAADC8F6D40136` |
| `G22-369\payload\gm\RechargeAdmin.aspx.cs` | 23,158 | `C83EA851728ADFF5` |
| `G22-369\payload\secrets\gm.pass`（369 期口令，24B） | 24 | `C57015CAE781E1B8` |
| `G22-369\payload\secrets\gm.allow.txt`（193B，含 `10.*`） | 193 | `03EC559CEB03A4B6` |

差异要点：369 版口令目录是 **`D:\g22\_newshop\server\_gmsecret`**（单一路径，无双回退），且白名单**含 `10.*`**（v2 已删）。所以 B 档必须：

1. 建目录 `D:\g22\_newshop\server\_gmsecret`，放入 369 的 `gm.pass`（**不要用 v2 的新口令**，否则与页面无关；也不要用旧口令）。
2. 白名单建议直接用 v2 的 `gm.allow.txt`（仅 `127.0.0.1,::1,192.168.1.*`）——369 页面只读内容，格式相同。
3. 覆盖 4 件为 369 版；先备份现场到 `G22-371\backup-<时间戳>\`。
4. 设 ACL（同上，只是目录换成 `_gmsecret`）。
5. 校验：4 件哈希 = 上表；`/gm/default.aspx` 200；用 369 期口令登录成功。

效果：**口令仍然外置、旧口令仍未回生产**，代价是失去 CSRF 门禁与 `?k=` 移除（这两个是 v2 新增的安全项）。适合"CSRF 门禁挡住操作"的应急。

注意：369 版白名单 `10.*` 若被误用会放宽到内网 `10.0.0.0/8`，**必须换成 v2 的 allow 文件**。

---

## 四、C 档：整体回退 BEFORE（最后手段）

### 4.1 明确后果

- 4 件页面恢复硬编码旧口令 → 旧口令（GitHub 公共镜像已公开）**重新成为生产可登录凭据**。
- 旧页面**没有** IP 白名单、**没有** CSRF 门禁、`RechargeAdmin` 还有 `?k=` 本机免密。
- 也就是说：C 档 = 回到 369 之前的风险状态。

### 4.2 因此 C 档必须绑定"即时收敛"

允许 C 档的唯一条件是**同时**做到下面之一（都属生产/配置写，需授权）：

- **C1** 回滚后 5 分钟内把 `/gm` 收敛到本机访问（IIS 层 IP 限制，或临时把 `web\gm` 目录改名，使整目录 404），修好后立刻前滚回 v2；
- **C2** 回滚后 5 分钟内完成 v2 修复并再次部署（即回滚只作为"争取几分钟"的手段）；
- 不接受"回滚后放着不管"。

### 4.3 步骤

```powershell
# 1) 记录现场
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'
robocopy 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm' "D:\G22_CENTER\07_Deploy\G22-371\backup-$stamp" *.aspx *.cs /R:1 /W:1

# 2) 回滚（脚本默认 DRY-RUN，需显式 -Commit）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-370\rollback.ps1 -Commit

# 3) 校验：4 件哈希应等于
#    dl.aspx 436BA03578155A45… / dlzip.aspx 26E3E1C277009239…
#    default.aspx 4596909EB402C5FC… / RechargeAdmin.aspx.cs 70962046AC9BFA93…

# 4) 立即执行 C1 或 C2 的收敛动作
```

### 4.4 回滚后必须知道的四件事

1. `server_gmsecret` 目录**保留不删**（`rollback.ps1` 不删）。里面是新口令，旧页面不读它，属"闲置密钥"，建议后续单独授权删除或轮换。
2. 旧口令立即恢复可登录 → 旧口令泄露风险**实时回归**。
3. 旧 Cookie 是否可用：旧页面 Token 由旧口令派生，若浏览器仍留着 v2 之前的旧 Cookie，会**重新可用**。故回滚后应让所有 GM 浏览器清 Cookie。
4. 回滚不触碰 `web.config`、`Launcher*`、`updates*`、数据库——玩家链路仍然正常。

---

## 五、回滚验收（三档通用）

| 项 | 判据 |
|---|---|
| 文件级 | 4 件哈希 = 目标档的参考值（A 档 = payload；B 档 = 369 payload；C 档 = BEFORE） |
| 页面级 | `/gm/default.aspx` 返回 200 且是登录页（不含面板内容） |
| 登录级 | 用该档对应口令可登录（人工操作，不写脚本） |
| 无副作用 | 玩家 `dl.ashx` / `Launcher*` / `updates*` 不受影响；未启停服务 |
| 记录 | 回滚时间、操作人、涉及的 4 件哈希、收敛动作时间点，全部落到当轮 `EVIDENCE\` |

---

## 六、禁止事项

- 不 `git` 回退/重置（生产目录永不 `git init`；仓库历史不改写、不强推）。
- 不用 `rollback.ps1` 做"试探性回滚"（它是真写），预演只跑 DRY-RUN。
- 不在 C 档回滚后放任旧口令在线超过 5 分钟。
- 不手工编辑 `web\gm\*.aspx` 去"临时改口令"——手工改动会脱离哈希链，后续无法复核。
