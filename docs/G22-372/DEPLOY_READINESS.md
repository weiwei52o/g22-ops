# G22-372 部署就绪判定（DEPLOY_READINESS）

更新时间：2026-12-25　结论：**技术上就绪，等授权；唯一硬前置是「管理员会话」**

---

## 一、就绪检查表

| # | 检查项 | 要求 | 实测 | 结论 |
|---|---|---|---|---|
| 1 | payload 4 件存在且可读 | 4/4 | 4/4 | PASS |
| 2 | 生产 4 件 = BEFORE（现场未漂移） | 不一致 0 件 | 0 件 | PASS |
| 3 | 生产件不含旧口令 | 0 处 | 0 处 | PASS |
| 4 | `gm.pass` 24B、无空白、≠旧口令 | 是 | 是 | PASS |
| 5 | `gm.allow.txt` = `127.0.0.1,::1,192.168.1.*` 且无 `10.*` | 是 | 是 | PASS |
| 6 | 密钥目录在 web 根之外 | 是 | `D:\g22\_newshop\server\server_gmsecret`（当前不存在，本次创建） | PASS |
| 7 | 应用池身份核对 | 属主 = `IIS APPPOOL\DefaultAppPool` | 一致 | PASS |
| 8 | 池 SID 可解析 | 是 | `S-1-5-82-3006700770-…-4004696415` | PASS |
| 9 | 编译 AFTER | 0 错误 | 0 | PASS |
| 10 | 编译 STUB（回滚可用性） | 0 错误 | 0 | PASS |
| 11 | 编译渲染块 `<% %>` | 0 错误 | 0（dl.aspx 58 块） | PASS |
| 12 | 静态断言 | 全 PASS | 120 PASS / 0 FAIL | PASS |
| 13 | apply DRY-RUN | exit 0、零写入 | exit 0 | PASS |
| 14 | rollback DRY-RUN | exit 0、零写入 | exit 0 | PASS |
| 15 | rollback RestoreBefore | 必须拒绝 | exit 5 | PASS |
| 16 | **当前会话管理员** | **必须是** | **IsAdmin=False** | **BLOCKED（需人工以管理员会话执行）** |
| 17 | 备份目录可写 | 是 | `rollback\at_<时间戳>` 可建 | PASS |

**唯一阻断项：#16。** 非管理员执行 `-Commit` 不会造成半截状态：脚本会完成写密钥与写页面、ACL 段记 PENDING，然后 **exit 4**（明确「ACL 未做」）。但这会把「口令文件继承权限未收紧」留在生产上，**不建议**这样跑。

---

## 二、执行顺序（批准后，管理员 PowerShell 7）

```powershell
cd D:\G22_CENTER\07_Deploy\G22-372

# 0) 再跑一遍只读判定（零写入）
pwsh -NoProfile -File apply.ps1

# 1) 真写（管理员会话）
pwsh -NoProfile -File apply.ps1 -Commit
#    期望 exit 0；若应用池不是 DefaultAppPool：-AppPool <池名>

# 2) 只读验收（默认零 POST）
pwsh -NoProfile -File verify.ps1
#    POST / 动作探测留到单独授权后再跑：
# pwsh -NoProfile -File verify.ps1 -AllowPost -AllowActionProbes

# 3) 人工登录四查（浏览器，不使用脚本）
#    新口令可登录 / 旧口令被拒 / 旧 Cookie 失效 / ?k= 入口不存在

# 4) 出错时的兜底（默认停用，不恢复旧口令）
pwsh -NoProfile -File rollback.ps1 -Mode Disable -Commit
```

---

## 三、退出码含义

| 码 | 含义 | 处置 |
|---|---|---|
| 0 | 成功（apply：写入 + ACL + 写后校验全过） | 进入 verify |
| 2 | 前置校验失败（缺件/漂移/密钥材料异常/白名单越界/payload 含旧口令/密钥目录在 wwwroot 内） | 查日志 `apply_<时间戳>.log`，**不要重试** |
| 3 | 写后校验失败（哈希不符 / gm.pass 长度异常 / 白名单异常 / 生产仍含旧口令） | 立即 `rollback.ps1 -Mode Disable -Commit` |
| 4 | 非管理员，ACL 未设置 | 换管理员会话重跑，或按 `ROLLBACK_PLAN.md §4` 手工补 ACL |
| 5 | ACL 已设但按 SID 核对不通过 | 看输出里的 ACE 清单；按 `ROLLBACK_PLAN.md §4` 修正后重跑 |
| 6 | 应用池身份核对失败 | **不要用 `-SkipIdentityCheck` 硬来**，先查清 `/gm` 实际跑在哪个池 |

---

## 四、影响面与窗口

- 变更文件：`web\gm\dl.aspx`、`dlzip.aspx`、`default.aspx`、`RechargeAdmin.aspx.cs`（4 件）。`RechargeAdmin.aspx`、`web.config`、`_master\Launcher*`、`_master\updates*` **不动**。
- 新增：`D:\g22\_newshop\server\server_gmsecret\{gm.pass, gm.allow.txt, _gm_auth.log}`。
- 站点**不需要**回收应用池：页面按文件变更自动重编译，口令每次请求读文件。
- GM 侧影响：旧口令与旧 Cookie 立即失效，**需要重新登录**；未做 IP 白名单扩围。
- 玩家侧影响：无（玩家下载走 `/updates`、`/Launcher`，与 `/gm/*` 无调用关系）。
- 建议窗口：无玩家活动的时段，且手边有浏览器可立刻做人工登录四查。

---

## 五、批准清单（逐项确认）

- [ ] 批准 `apply.ps1 -Commit` 在**管理员会话**执行
- [ ] 确认应用池名为 `DefaultAppPool`（若否，批准使用 `-AppPool <池名>`）
- [ ] 批准创建 `D:\g22\_newshop\server\server_gmsecret\`（口令全新随机、不复用旧值）
- [ ] 批准设 ACL：目录 `SYSTEM/Administrators=F`、池 `R`、`IIS_IUSRS` `R`；`_gm_auth.log` 仅池 `M`
- [ ] 批准部署后重新登录 `/gm`（旧口令/旧 Cookie 作废）
- [ ] 批准 `verify.ps1` 只读层执行；`-AllowPost` / `-AllowActionProbes` 是否另行授权
- [ ] 批准 `quarantine_bak.ps1 -Commit` 只复制五个 `.bak_*`（不删源）
- [ ] 公网 `/gm` 入口是否开放（当前只放本机与内网段）

---

## 六、不做的事（本轮已守住）

不启停 IIS/应用池、不改 `web.config`、不改 IIS 绑定、不改数据库、不碰受保护账号 `1111` 及角色「幽幽宝宝」、不动 `.bak_*`、不碰 NAS/Gitea/GitHub 配置、不强推、不改写 Git 历史。
