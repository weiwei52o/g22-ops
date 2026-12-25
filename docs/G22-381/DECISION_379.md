# G22-379 最终部署决策材料（G22-381 出具）

- 依据：G22-380 的 11 项复核（FAIL=0）、G22-381 的部署前核对（FAIL=0）、G22-378 的 E3 已闭环
- 结论：**具备进入维护窗口部署的条件**；本文件不构成部署授权

## 一、部署的是什么

| 项 | 内容 |
|---|---|
| 替换文件 | `gm\default.aspx` 174,339 → 183,134 B、`gm\dl.aspx` 33,226 → 43,010 B、`gm\dlzip.aspx` 10,369 → 20,239 B（三页各内联同一份 8,120 字符锁定核心） |
| 新建目录 | `server_gmsecret\_gmfail\` + 空 `state.tsv` |
| 不改的东西 | `gm.pass`、`gm.allow.txt`、`web.config`、`App_Code`、Launcher、`updates`、数据库、五个 `.bak_*`、IIS 配置 |
| 口令 | 保持 `当前在用口令（不记录明文）` 不变，不轮换、不重新生成 |

## 二、部署步骤（维护窗口，管理员会话）

```powershell
# 0) 只读预检（含管理员门禁、基线校验、候选校验）
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\apply_379.ps1
# 期望：DRY-RUN 全 PASS，无 FAIL

# 1) 落盘（自动备份三页 → 建状态目录与 ACL → 覆盖三页 → 写后逐字节校验）
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\apply_379.ps1 -Commit
```

`apply -Commit` 的内部顺序与产物：

1. 校验 `IsAdmin`、应用池 = `DefaultAppPool`、三页 = 基线、候选 = 登记哈希；
2. 备份三页到 `backup\<stamp>\<name>.BAK`（哈希=基线）；
3. 建 `_gmfail`：`/inheritance:r` + `SYSTEM/Administrators (OI)(CI)F` + `IIS APPPOOL\DefaultAppPool (OI)(CI)M` + `IIS_IUSRS (OI)(CI)RX`；预建空 `state.tsv` 并单独给 `DefaultAppPool:M`；
4. 覆盖三页，`Get-FileHash` + 逐字节比对，不一致即 FAIL 并停；
5. 打印实测 ACL。

不启停服务、不回收应用池（ASP.NET 下次请求自动重编译页面）。

## 三、回滚步骤

```powershell
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -List      # 只读
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -Last      # DRY-RUN
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -Last -Commit
# 需要一并清掉锁定状态（可选）：
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -Last -Commit -RemoveState
```

双重保险：① 只接受哈希=基线的备份；② `-RemoveState` 要求目录名恰为 `_gmfail` 且三页已全部回基线，否则拒绝；清理前自动备份 `state.tsv.bak_<时间戳>`。回滚**不会**恢复任何旧口令或旧认证入口（页面内无口令明文，`push.aspx` 早已移走）。

## 四、部署后验收（全部无副作用）

| # | 项目 | 期望 |
|---|---|---|
| 1 | `GET /gm/default.aspx` | 200，无 500 |
| 2 | `GET /gm/dl.aspx` | 200 |
| 3 | `GET /gm/dlzip.aspx`（无 Cookie） | 403 `no auth` |
| 4 | `GET /gm/RechargeAdmin.aspx` | 200（377 回归） |
| 5 | `GET /` | 302 |
| 6 | `GET /dl.ashx`（无指纹头） | 403 |
| 7 | `_gm_auth.log` | 行数与 mtime 增长，事件四段完整，无口令 |
| 8 | `_gmfail` ACL | 目录 `DefaultAppPool (OI)(CI)M`、`state.tsv` 文件级 M、继承已断 |
| 9 | 白名单 | 局域网 IP 放行；名单外拒绝（**不新增、不扩大**） |
| 10 | 登录 | 仅幽幽人工：一次错、一次对，读日志核对 `login-bad`/`login-ok` |

**禁止**：任何业务 POST（充值/重置/加物品）、故意连错 5 次触发锁定（会锁自己 IP）、连库做业务校验。锁定机制的等价证据已由单测 T1–T11 与跨进程夹具提供。

## 五、预期影响面

| 维度 | 影响 |
|---|---|
| 站点可用性 | 三页替换，不回收应用池 → 无整体中断；首个请求触发页面重编译，可能有一次性百毫秒级延迟 |
| 磁盘 | ＋约 40 KB（三页增量）+ 状态目录（`state.tsv` ≤200 行，几十 KB 上限）+ 备份约 230 KB |
| 安全面 | 三入口统一计数与锁定；状态损坏 fail-closed；回环豁免作恢复通道；密钥目录本层不增加写权限，仅在新建子目录内授权 |
| 口令 | 不变（`当前在用口令（不记录明文）`） |
| 数据库 | 不涉及 |
| 回滚成本 | 三个文件复制 + 可选删一个目录，秒级 |

## 六、风险与缓解

| 风险 | 缓解 |
|---|---|
| 状态目录 ACL 设错导致页面读不到状态 → fail-closed 全员拒绝 | `apply` 写后打印 ACL；验收第 8 项逐条比对；异常即按“失败处理”停手，不自行回滚 |
| 应用池回收后锁定丢失 | 已用跨进程夹具证明状态落盘、跨进程可读（`LOCKED remain=299` 进程间一致） |
| 管理员被自己锁在门外 | 回环 `<LOOPBACK>` 永久豁免；`clear_gm_fail.ps1 -ClearIp/-ResetAll` 可人工解锁（需管理员） |
| 回滚把状态目录留成孤儿 | `-RemoveState` 提供受控清理并先备份 |
| 磁盘/权限漂移 | `apply` 前置校验不通过即停，不做“带病继续” |

## 七、结论与待授权项

- **技术条件：满足。** 复核 11 项 PASS、离线校验 46 项 PASS、部署前核对 FAIL=0、E3 已闭环。
- **建议执行窗口**：任意低峰时段即可，全程 < 1 分钟，无需停服。
- **待幽幽决定**：① 是否部署、何时部署；② `dlzip` 的“带错 Cookie 才计数、无 Cookie 不计数”是否符合预期；③ `_gmfail` 子目录给 `DefaultAppPool` 修改权是否接受。
- **本文件不含部署授权**，实际执行需明确指令。
