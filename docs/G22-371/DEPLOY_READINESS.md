# G22-371 部署就绪判定（DEPLOY_READINESS）

**判定：暂缓（BLOCKED on R1）。**

理由一句话：370 的候选页与包本身是干净的（17/17 哈希匹配、17 项前置复算 PASS），但 370 的 ACL 步骤只授 `IIS_IUSRS`，而本机该组 **0 成员**、`/gm` 实际跑在 `IIS APPPOOL\DefaultAppPool` 上——按现状部署会读不到 `gm.pass`，GM 入口全线锁死，同时 `gm.allow.txt` 读不到会让 IP 白名单静默失效。修完 ACL 口径即可授权。

---

## 一、就绪检查表

| # | 检查项 | 期望 | 实测 | 结论 |
|---|---|---|---|---|
| 1 | 生产 4 件与 BEFORE 逐字节一致 | 一致 | 4/4 一致 | PASS |
| 2 | payload 4 件存在且非空 | 存在 | 31,314 / 8,701 / 171,555 / 25,746 B | PASS |
| 3 | payload 与 370 HASHES 记录一致 | 全匹配 | 17/17，漂移 0 | PASS |
| 4 | `gm.pass` 长度 24B 无换行 | 24 | 24 | PASS |
| 5 | `gm.allow.txt` = `127.0.0.1,::1,192.168.1.*` | 完全一致 | 一致，无 `10.*` | PASS |
| 6 | 口令目录在 web 根之外 | 是 | 两个候选均在 `wwwroot` 之外 | PASS |
| 7 | 两个候选口令目录当前都不存在 | 不存在 | 均不存在（apply 会创建首选） | PASS |
| 8 | `/gm` 无独立 `web.config`（继承根应用） | 无 | 无 | PASS |
| 9 | 应用池身份可确定 | 可 | `IIS APPPOOL\DefaultAppPool`（三条旁证） | PASS |
| 10 | ACL 方案覆盖该身份 | 必须 | **不覆盖**（只授空组 IIS_IUSRS） | **FAIL（R1）** |
| 11 | 审计日志可写 | 可写 | 只给读 → 写失败被吞 | **FAIL（R3）** |
| 12 | 白名单读不到时的行为 | 应 fail-closed | **fail-open** | FAIL（R2，与 R1 同源） |
| 13 | `verify.ps1` 无业务 POST | 无 | 有 2 处无 token POST（L76-77） | WARN（R4） |
| 14 | 回滚不重引旧口令 | 优先满足 | C 档会重引，已设计 A/B 档规避 | PASS（有条件） |
| 15 | 仓库 370 副本与本地一致 | 一致 | 16 文件 0 差异 | PASS |
| 16 | 页面级回归（编译/断言/DRY-RUN） | PASS | 370 已做：编译 0 错、断言 57/57、双 DRY-RUN PASS | PASS |
| 17 | 生产写入 / 服务启停 / 数据库 | 0 | 0 / 0 / 0 | PASS |

**总判定：10 项 P1 阻断差 1 项（ACL）；其余为 P2/P3。**

---

## 二、三项前置条件（批准即可开工）

### R1（阻断）修订 ACL 目标身份

在 `G22-370\apply.ps1` 第 88-97 行的 ACL 段，把授权对象由 `IIS_IUSRS` 改为实际工作身份，并补文件级写权限。改动只有这一处，不动 payload、不动其他逻辑：

```powershell
# 原（L91）
& icacls $Sec /inheritance:r /grant:r 'SYSTEM:(OI)(CI)F' 'Administrators:(OI)(CI)F' 'IIS_IUSRS:(OI)(CI)R'

# 改
& icacls $Sec /inheritance:r /grant:r `
    'SYSTEM:(OI)(CI)F' `
    'Administrators:(OI)(CI)F' `
    'IIS APPPOOL\DefaultAppPool:(OI)(CI)R' `
    'IIS_IUSRS:(OI)(CI)R'
```

改完 `apply.ps1` 的哈希会变，需同步更新 370 的 `HASHES.txt` 与 `docs/G22-370` 副本——**属"改部署脚本"，需单独批准**。若不想动 370 包，替代路径是：部署后立即执行同一组 `icacls`（见 R1-alt），窗口约 1 分钟，GM 在这 1 分钟内不可用。

**R1-alt（不改 370 包的手工补丁，需管理员会话）**

```powershell
$Sec='D:\g22\_newshop\server\server_gmsecret'
& icacls $Sec /inheritance:r /grant:r 'SYSTEM:(OI)(CI)F' 'Administrators:(OI)(CI)F' 'IIS APPPOOL\DefaultAppPool:(OI)(CI)R'
& icacls $Sec
```

### R2（与 R1 同源）白名单 fail-open

R1 修好、`gm.allow.txt` 可读后，白名单即按内容生效。建议后续版本把默认行为改成 fail-closed（文件缺失 → 只放行 `127.0.0.1/::1`），但那要改 payload，属新包（v3），**本轮不提**。

### R3 审计日志

```powershell
New-Item -ItemType File -Path "$Sec\_gm_auth.log" -Force | Out-Null
& icacls "$Sec\_gm_auth.log" /grant 'IIS APPPOOL\DefaultAppPool:(M)'
```

### R4（纪律）verify.ps1 的 POST

`verify.ps1` L76-77 会 POST `a=reset`（预期 403，被 CSRF 门禁挡在业务逻辑前）。两种处理：
- 先加 `param([switch]$NoPost)` 跳过这两项；
- 或者部署后由幽幽单独授权执行这两项。

---

## 三、批准后的执行顺序（不改服务、不改数据库）

1. **确认池身份**（部署当天重取，30 秒）：读 `Temporary ASP.NET Files\root` 属主，应为 `IIS APPPOOL\DefaultAppPool`。若不是，按新身份替换 R1 里的名字再继续。
2. **备份现场**：apply 会自动做 `rollback\at_<时间戳>\gm\`。建议同时手工复制一份 4 件到 `07_Deploy\G22-371\backup-<时间戳>\`（可选）。
3. **执行 apply**（管理员会话，含 ACL 修订）：
   `pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-370\apply.ps1 -Commit`
   退出码：`0` 全成功 / `2` 前置不过未写 / `3` 写后校验失败（立即回滚）/ `4` 写成功但 ACL 未设（**必须补 R1-alt**）。
4. **验证**：按 `VERIFY_PLAN.md` 的 A（离线）→ B（只读 GET）顺序。任一 FAIL 立即按 `ROLLBACK_PLAN.md` B 档处理。
5. **登录确认**（人工，浏览器）：新口令进 `/gm/default.aspx`，确认能出面板；旧口令确认失败。
6. **收尾**：把本次 apply 日志、verify 输出、`icacls` 输出落到 `07_Deploy\G22-372\EVIDENCE\`（下一编号），写台账、更新知识档案、提交。

**不影响项（已核实不动的对象）**：`web.config`、`secrets\appsettings.config`、`Launcher*`（三通道）、`updates*`（玩家下载链路）、数据库、游戏进程。页面是动态编译，换文件后首次请求自动重编译，**不需要回收应用池、不需要重启站点**。

---

## 四、影响面与窗口

| 项目 | 说明 |
|---|---|
| 玩家影响 | 无。`/gm` 是管理页，玩家链路（`dl.ashx`、`Launcher*`、`updates*`）不经过它 |
| GM 影响 | 部署后旧 Cookie 全部失效，需用新口令重新登录一次；页面上"发版命令带 -WebSession"的自述需重取一次会话 |
| 停机需求 | 无（动态编译） |
| 建议窗口 | 无人发版时（`gm_ops_log` 末条 2026-12-05、`_push_log` 末条 2026-12-04，近期无发版活动） |
| 回退时间 | B 档（半回退 369）约 1 分钟；C 档（整体回退）约 1 分钟 + 需即时网络收敛 |

---

## 五、批准清单（逐项打勾）

- [ ] 批准 R1 修订（改 370 的 `apply.ps1` ACL 段，或批准部署后立即执行 R1-alt）
- [ ] 批准 R3（预创建 `_gm_auth.log` 并给该文件写权限）
- [ ] 明确 R4 处理方式（加 `-NoPost` / 单独授权跑那两项）
- [ ] 明确是否同时处理五个含旧口令的 `.bak_*`（生产写，单独授权）
- [ ] 明确公网 GM 入口策略（当前白名单只放本机 + `192.168.1.*`；要开须给出口 IP）
- [ ] 确认口令目录最终取 `D:\g22\_newshop\server\server_gmsecret`
