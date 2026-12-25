# G22 GM 后台 v2（379 候选包）维护窗口部署手册

- 适用包：`<DEPLOY-ROOT>\G22-379\payload\gm\`（三页）+ `apply_379.ps1` / `rollback_379.ps1` / `check_379.ps1`
- 前置状态：377+378 已上线（`RechargeAdmin.aspx` 200、`_gm_auth.log` 已在写）；379 未部署
- 本手册**只描述步骤**，执行需幽幽在维护窗口内明确批准后逐条进行

## 0. 一句话结论

三页替换 + 新建一个受最小权限约束的状态目录，不改数据库、不改口令、不改白名单、不改 `web.config`、不改启动器与 `updates`；回滚为“三页还原 + 可选清状态目录”，全程可逆。

## 1. 部署前检查（任一 FAIL 即停）

| # | 检查 | 通过标准 | 采集方式 |
|---|---|---|---|
| 1 | 管理员会话 | `IsAdmin=True` | `apply_379.ps1` 自带门禁 |
| 2 | 实际应用池 | 站点 `mabinogi-web` 根应用 = `DefaultAppPool`，身份 = `ApplicationPoolIdentity` | `appcmd list site mabinogi-web` + `applicationHost.config` 的 `applicationPoolDefaults` |
| 3 | 三页生产哈希 | 等于基线 `7895EE5C…` / `4F7A2D3D…` / `589DB609…` | `Get-FileHash` |
| 4 | 候选包哈希 | 等于 `1FB1F854…` / `6DC589E5…` / `081C776F…` | `Get-FileHash` |
| 5 | 密钥目录 ACL | `DefaultAppPool:(R)` 可读，目录层无写权限 | `icacls`（管理员） |
| 6 | 审计日志可写 | `_gm_auth.log` 为 `DefaultAppPool:(M)`，且 mtime 随请求增长 | `icacls` + 一次只读 GET 后看 mtime |
| 7 | 服务状态留档 | 记录 `W3SVC`、`w3pids`、站点 state（**不启停**） | `Get-Service W3SVC`、`Get-Process w3wp` |
| 8 | 五个 `.bak_*` 在位 | 五个文件哈希与 G22-380 复核值一致 | `Get-FileHash`（只读，不移动） |
| 9 | 磁盘余量 | `D:` ≥ 200 MB 可用 | `Get-PSDrive D` |

## 2. 备份

1. `apply_379.ps1 -Commit` 会自动把三页复制到 `07_Deploy\G22-379\backup\<stamp>\<name>.BAK` 并校验哈希 = 基线。**不要手工另建备份替代它**。
2. 建议同时记录 `_gm_auth.log` 的 `Length + SHA256 + mtime`（本目录 `EVIDENCE\07-authlog-baseline.txt` 已有基线）。
3. 不备份 `gm.pass`、不复制密钥目录内容。

## 3. 执行部署（管理员，维护窗口）

```powershell
# 1) 先 DRY-RUN 看门禁与计划
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\apply_379.ps1
# 2) 确认 DRY-RUN 无 FAIL 后再落盘
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\apply_379.ps1 -Commit
```

`apply_379.ps1 -Commit` 会依次：

1. 校验 IsAdmin、应用池、三页基线、候选哈希；
2. 备份三页到 `backup\<stamp>`；
3. 新建 `<JUNCTION-SERVER>\server_gmsecret\_gmfail\`，断开继承并按最小权限授权（`SYSTEM/Administrators F`、`IIS APPPOOL\DefaultAppPool (OI)(CI)M`、`IIS_IUSRS RX`）；预建空 `state.tsv` 并单独授权 `DefaultAppPool:M`；
4. 覆盖三页并**写后逐一校验 SHA256 = 候选值**，不一致即 FAIL；
5. 打印实测 ACL。

**不做**：不回收应用池、不重启站点、不改 `web.config`、不轮换 `gm.pass`、不移动五个 `.bak_*`。

## 4. 部署后验证（无副作用）

按 `VERIFY_PLAN.md` 执行：只做**不带参数**的 GET。**禁止**任何登录 POST、充值、重置、加物品、查库的业务动作。

- `/gm/default.aspx`、`/gm/dl.aspx` 期望 200；`/gm/dlzip.aspx` 无 Cookie 期望 403 `no auth`；
- 每次 GET 后看 `_gm_auth.log` 是否追加（`no-cookie` / `deny-ip` 事件），证明审计链路在写；
- 需要验证锁定生效时，**不要**在生产故意连错 5 次；用 `work\xproc` 跨进程夹具或沙箱证明即可（已做）。

## 5. 失败停止条件

出现以下任一情况：立刻停止后续步骤，保留现场（页面、日志、哈希、icacls 输出），**不自行整体回滚**，先报幽幽：

- 应用池身份不是 `DefaultAppPool` / 不是 `ApplicationPoolIdentity`；
- `apply -Commit` 任一前置或写后校验 FAIL；
- 三页出现 500，或 `dlzip` 在合法 IP 下被误拒；
- `_gm_auth.log` 不可写且备用路径也失败；
- 生产文件哈希出现无法解释的漂移。

## 6. 回滚

见 `ROLLBACK_PLAN.md`。要点：`rollback_379.ps1 -Last -Commit` 还原三页；追加 `-RemoveState` 才清状态目录（会先备份 `state.tsv`）。

## 7. 时间与影响面估计

- 落盘动作本身 < 5 秒（三个小文件 + 一个目录）；
- 未回收应用池，因此**不会**造成站点短暂不可用；ASP.NET 会在下一次请求时按新文件重新编译页面；
- 回滚窗口 = 直到下一次有人手工清理 `backup\` 目录，期间随时可回。
