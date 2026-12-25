# G22-372 回滚方案（ROLLBACK_PLAN）

脚本：`D:\G22_CENTER\07_Deploy\G22-372\rollback.ps1`　参数：`-Mode Disable|Noop|RestoreBefore`　默认 `DRY-RUN`，`-Commit` 才写。

> **核心原则：回滚绝不恢复硬编码旧口令。** `rollback\gm\*.BEFORE` 里的四件就是泄露源本体（旧口令已进 GitHub 公开历史），把生产回退成它等于**重新启用已泄露的凭据**。因此 `RestoreBefore` 被实现为「运行即拒绝」，只保留原件用于取证与逐字节对照。

---

## 一、三档模式

| 模式 | 做什么 | 写文件 | 退出码 | 使用时机 |
|---|---|---|---|---|
| `Disable`（默认） | 用四个 503 停用桩覆盖 4 件，覆盖前先备份现场到 `rollback\at_<时间戳>\` | 是（`-Commit`） | 0 | 页面出问题，先把 GM 入口彻底关掉 |
| `Noop` | 什么都不写，打印「前滚修复」指引 | 否 | 0 | 只想看还有哪些前滚选项 |
| `RestoreBefore` | **拒绝执行** | 否 | **5** | 永不使用（会复活旧口令） |

### `Disable` 的替换矩阵

| 生产文件 | 停用桩 | 效果 |
|---|---|---|
| `dl.aspx` | `rollback\disable\dl.aspx.DISABLED` | 503 + 一句提示，无口令判断 |
| `dlzip.aspx` | `rollback\disable\dlzip.aspx.DISABLED` | 同上 |
| `default.aspx` | `rollback\disable\default.aspx.DISABLED` | 同上 |
| `RechargeAdmin.aspx.cs` | `rollback\disable\RechargeAdmin.aspx.cs.DISABLED` | 同上 |
| `RechargeAdmin.aspx` | **不动** | 1,775 B，本身不含口令；其 code-behind 已是 503 桩，页面无内容可泄 |

停用桩经静态断言逐个验证：**不含旧口令、不含 `GmSecret`/`ConnectionStrings`/`Request["k"]`/`SqlConnection`**，仅为静态 503 响应。

---

## 二、标准回滚步骤（出问题时）

```powershell
cd D:\G22_CENTER\07_Deploy\G22-372

# 1) 先看计划（零写入）
pwsh -NoProfile -File rollback.ps1 -Mode Disable

# 2) 真执行（建议管理员会话；非管理员也能写 wwwroot，但备份到 rollback\at_* 需要权限）
pwsh -NoProfile -File rollback.ps1 -Mode Disable -Commit

# 3) 确认 GM 入口已关：浏览器访问 /gm/dl.aspx /gm/default.aspx → 期望 503
#    （不做任何 POST；只看状态码）

# 4) 确认玩家侧无影响：/updates、/Launcher 正常 200
```

`-Commit` 会先把现场 4 件复制到 `rollback\at_<yyyyMMdd_HHmmss>\` 并打印每件 SHA256，再覆盖 —— 即「回滚本身也可再回滚」。

---

## 三、分场景处置表

| 现象 | 判定 | 处置 |
|---|---|---|
| 部署后 GM 打不开（401/404/500） | 工作进程读不到密钥或白名单 | 先看 `_gm_auth.log` 与 `CodegenDir\g22_gm_auth.log`；跑 `verify.ps1` 看 ACL 段；按 §4 补 ACL；**不要** RestoreBefore |
| 页面顶部出现红色 `AUTHLOG_ERR` | 审计双落点都失败 | 按 §4 给 `_gm_auth.log` 补池身份 `(M)`；修复后横幅自动消失 |
| 白名单误拦自己 | 白名单里没有你的出口 IP | 改 `gm.allow.txt`（不在本轮范围，需单独授权），改完即时生效，无需回收池 |
| 页面编译失败 | 部署包损坏 | 直接 `Disable -Commit` 止血，再从 372 包重新 `apply -Commit` |
| `apply` exit 3（写后校验失败） | 写入不完整或状态异常 | 立刻 `Disable -Commit`；不要重试 apply |
| `apply` exit 5（ACL 核对失败） | ACL 与实际 ACE 不符 | 见 §4；页面通常仍可用，但审计可能落 CodegenDir |
| `apply` exit 6（身份不符） | `/gm` 不在 DefaultAppPool | 查清真实池名后重跑，**不要** `-SkipIdentityCheck` |

---

## 四、ACL 手工修正（apply exit 4 / 5 时）

```powershell
# 目录：系统全权 + 池读 + IIS_IUSRS 兜底读（不授写）
icacls 'D:\g22\_newshop\server\server_gmsecret' /inheritance:r `
  /grant:r 'SYSTEM:(OI)(CI)F' 'Administrators:(OI)(CI)F' `
           'IIS APPPOOL\DefaultAppPool:(OI)(CI)R' 'IIS_IUSRS:(OI)(CI)R'

# 审计日志：只给池身份文件级修改权（关键：文件级，不是目录级）
if (-not (Test-Path 'D:\g22\_newshop\server\server_gmsecret\_gm_auth.log')) {
  New-Item -ItemType File -Path 'D:\g22\_newshop\server\server_gmsecret\_gm_auth.log' -Force | Out-Null
}
icacls 'D:\g22\_newshop\server\server_gmsecret\_gm_auth.log' /inheritance:r `
  /grant:r 'SYSTEM:F' 'Administrators:F' 'IIS APPPOOL\DefaultAppPool:(M)'

# 核对（按 SID，不看名字）
$p='D:\g22\_newshop\server\server_gmsecret'
(Get-Acl $p).Access | ForEach-Object {
  $sid = try { $_.IdentityReference.Translate([Security.Principal.SecurityIdentifier]).Value } catch { $_.IdentityReference.Value }
  "{0,-60} {1}" -f $sid, $_.FileSystemRights
}
```

期望：目录 ACE 含 `S-1-5-82-3006700770-…-4004696415`（Read/ReadAndExecute），**不含** `S-1-5-11`（Authenticated Users）与 `S-1-5-32-545`（Users）；日志文件 ACE 含该池 SID 的 `Modify`。

---

## 五、回滚后必须重做的验收

1. `verify.ps1`（只读层）—— 期望 GM 入口 503、玩家链路 200（下载链路走 `/updates` 与 `/Launcher`）。
2. `Get-FileHash` 对照 `rollback\at_<时间戳>\` 里的现场备份，确认备份完整可用。
3. 记录：回滚时间、触发原因、`rollback_<时间戳>.log` 全文、退出码，落到 `D:\G22_CENTER\07_Deploy\G22-372\EVIDENCE\`。
4. 若要重新前进：重新走 `apply.ps1 -Commit`（管理员），**不要**用旧页面顶回去。

---

## 六、明确禁止

- **禁止** `-Mode RestoreBefore` 的任何变体、手工 `copy *.BEFORE → 生产`、从 `G22-370\rollback\gm\` 或 Git 历史里回填旧页面。
- **禁止**在回滚脚本里写 `web.config`、`_master\Launcher*`、`_master\updates*`、不改 IIS 绑定。
- **禁止**启停 IIS / 应用池（回滚不需要）。
- **禁止**动数据库、动账号 `1111` 与角色「幽幽宝宝」。
- **禁止**把 `gm.pass`、`gm.allow.txt` 的内容写进日志、报告、Git。
- 停用桩只用于止血，**不是**修好状态；止血后要么前滚重部署，要么等幽幽定夺。
