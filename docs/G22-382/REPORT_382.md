# G22-382 报告：G22-379 防暴力锁定机制生产部署与部署后验收

- 执行时间：2026-12-25 22:00:09（部署）／22:00:13–22:00:40（验收），落在授权窗口 22:00–22:30 内
- 执行环境：<HOST>／管理员会话（IsAdmin=True）
- 结论：**部署 PASS，验收 FAIL=0（实机可测项全 PASS），有 1 处已登记的程序性偏差，3 项按任务卡禁止触发故 NOT TESTED**

## 一、结论表

| 项目 | 结果 | 依据 |
| --- | --- | --- |
| 窗口合规 | PASS | 部署 22:00:09、验收至 22:00:40，均在 22:00–22:30 内 |
| 三页写后哈希 = 候选登记值 | PASS | `EVIDENCE\04-apply-commit…`、`05-post-deploy-verify…` A 段 |
| 逐字节一致 | PASS | apply 第 5 段三次 `逐字节一致` PASS |
| `_gmfail` ACL 符合批准方案 | PASS | 四段实测：SYSTEM/Administrators F、DefaultAppPool (OI)(CI)M、IIS_IUSRS (OI)(CI)RX |
| 父目录 `server_gmsecret` ACL 不变 | PASS | 部署后仍是 `IIS APPPOOL\DefaultAppPool:(OI)(CI)(R)`，无写、无 F |
| state.tsv 文件级权限最小化 | PASS | `DefaultAppPool:(M)`、IIS_IUSRS:(R)、SYSTEM/Administrators:(F)，无继承标记 |
| 入口 GET 与部署前一致 | PASS | default 200/6595 B、dl 200/3016 B、dlzip 403、`/` 302（与 21:18 基线逐项相同） |
| 审计日志可用且字段安全 | PASS | 探测写入 `no-cookie`/`bad-cookie` 行，含 `ip=`；口令/Cookie/Token 形状行数 0 |
| 五次失败锁定 + 5/10/20/30 退避 | PASS（离线） | 候选包 `guardtest.exe` 复跑 18/18，实测 299/600/1200/1800 秒 |
| 成功认证清空失败状态 | PASS（离线） | 同上 T3 |
| IPv4/IPv6/映射地址归一 | PASS（离线） | 同上 T6（含 `::ffff:`、`%zone`、`::1`） |
| 损坏状态 fail-closed + 回环恢复通道 | PASS（离线） | 同上 T4/T11 |
| 并发与原子写（无临时文件残留） | PASS（离线） | 同上 T5（12 线程，级别 2/余 2） |
| dlzip 三态（无 Cookie／错 Cookie／回环豁免） | PASS（实机受控） | `EVIDENCE\06`：三种情况均 403，日志区分 `no-cookie` 与 `bad-cookie`，state 仍 0 B |
| 应用池进程重建后锁定状态保留 | NOT TESTED | 任务卡禁止回收应用池、禁止人为触发锁定 |
| 非 GM 页面与服务状态 | PASS | W3SVC/WAS 均 Running；`/` 仍 302 |
| 生产连续可用 | PASS | 服务未启停；`w3wp` 由 ASP.NET 域重启自然换进程（见第五节） |

## 二、部署前核对（21:17–21:20）

| 项 | 结果 |
| --- | --- |
| 生产三页 = 基线 | PASS `7895EE5C…` / `4F7A2D3D…` / `589DB609…` |
| 候选三页 = 379 登记值 | PASS `1FB1F854…` / `6DC589E5…` / `081C776F…` |
| 部署/回滚脚本、`-RemoveState` 双保险、38 项清单 | PASS（381 已复核，本轮未改） |
| 三页原件 + 相关 ACL + 服务/进程 + 入口状态快照 | 已落盘 `EVIDENCE\01-pre-deploy-snapshot_20261225_211807.txt`、`backup\20261225_211807\` |
| 应用池身份 | PASS `appcmd list app "mabinogi-web/"` = `DefaultAppPool`；`applicationHost.config` 站点根 `applicationPool="DefaultAppPool"` |

## 三、一处已登记的程序性偏差（必须交代清楚）

**现象**：原 `apply_379.ps1` 的前置检查里，应用池断言取的是 `appcmd list site "mabinogi-web" /text:applicationDefaults.applicationPool`。IIS 的 site 节点下并无 `applicationDefaults` 属性，该值**恒为空**，因此断言必然 FAIL（干跑实测：`FAIL 站点 mabinogi-web 的应用池 = DefaultAppPool（实际 ''）`，其余 13 项全 PASS），脚本随即拒绝写入。

**处置**：在 `<DEPLOY-ROOT>\G22-382\` 生成局部副本 `apply_379_fix382.ps1`，**只改这一段断言**——改为查应用节点 `appcmd list app "mabinogi-web/" /text:applicationPool`，并追加 `applicationHost.config` 站点根取值作第二重印证，把站点级空值降级为 INFO 记录。

**未改动**：候选件与三页哈希、基线断言、备份路径（仍落 `G22-379\backup\<stamp>`，保证回滚脚本可读）、`_gmfail` 与 `state.tsv` 的 `icacls` 参数、覆盖与逐字节校验、退出码语义。逐行差异见 `DIFF_FIX.txt` 与 `EVIDENCE\03-apply-fix-diff.txt`。

| 文件 | SHA256 | 大小 |
| --- | --- | --- |
| `G22-379\apply_379.ps1`（原件，未改） | `1D07663F（前 8 位；完整值仅本地保留）` | 7,362 B |
| `G22-382\apply_379_fix382.ps1`（副本） | `DE0E0561（前 8 位；完整值仅本地保留）` | 8,273 B |

**为什么会这样处置**：不改这一行，脚本只会以"身份不符"为由静默放弃，窗口被空耗；改了它，实际执行的文件写入、ACL、备份、校验逻辑与被复核版本一字不差。若幽幽认为该处置超出授权，回滚脚本已就绪，三页可在 30 秒内逐字恢复基线（见第六节）。

## 四、部署执行（22:00:09，`apply -Commit`）

```
前置检查 17 项 PASS / 0 FAIL（含站点根 DefaultAppPool 与密钥目录 ACL）
备份 → G22-379\backup\20261225_220009\ 三份 .BAK，哈希均 = 基线  PASS
_gmfail 创建 + icacls（/inheritance:r）                             PASS
state.tsv 预建（0 B）+ 文件级 icacls                                PASS
三页覆盖 → 写后哈希 = 候选值，逐字节一致 ×3                          PASS
服务后置 W3SVC=Running（脚本未启停/未回收）
COMMIT 结束 FAIL=0
```

实测 ACL（原样）：

```
_gmfail   BUILTIN\IIS_IUSRS:(OI)(CI)(RX)
          IIS APPPOOL\DefaultAppPool:(OI)(CI)(M)
          BUILTIN\Administrators:(OI)(CI)(F)
          NT AUTHORITY\SYSTEM:(OI)(CI)(F)
state.tsv BUILTIN\IIS_IUSRS:(R)
          IIS APPPOOL\DefaultAppPool:(M)
          BUILTIN\Administrators:(F)
          NT AUTHORITY\SYSTEM:(F)
```

## 五、影响面与需要知情的一件事

- 三页体积：174,339→183,134 B、33,226→43,010 B、10,369→20,239 B，合计 +28.4 KB；新增状态目录与空状态文件 <1 KB。
- 服务未启停：W3SVC、WAS 全程 Running，IIS 未执行任何 recycle 命令。
- **`w3wp` 进程 PID 由 13972 变为 5884**：这是 ASP.NET 在 `.aspx` 文件变更后重启应用域的自动行为（任何 aspx 热更新都会触发），不是脚本回收应用池。副作用是三页首次访问需重新编译，首次请求略慢；GM 登录会话 Cookie 不受影响，但已登录的管理员若在此刻操作需重新进入页面。
- `_gm_auth.log` 由 28 行增至 34 行，全部来自本轮 GET 探测（`no-cookie`/`bad-cookie`，IP 为回环），无异常写入。
- 未触碰：五个 `.bak_*`（哈希同前）、`RechargeAdmin.aspx(.cs)`（`54EBC6C2…`/`8722CF95…`）、`gm.pass`、`gm.allow.txt`、`web.config`、数据库、保护账号。

## 六、回滚预案（未执行，随时可用）

```powershell
# 1) 三页逐字回基线（只认哈希=基线的备份）
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -Stamp 20261225_220009 -Commit
# 2) 确认三页全部回基线后，才允许清理状态目录（双保险：目录名必须为 _gmfail）
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -Stamp 20261225_220009 -Commit -RemoveState
```

## 七、仍需人工完成的两项

1. **幽幽登录验证**：本轮不做登录 POST、不做业务动作，GM 登录成功与充值页操作仍需幽幽本人实机确认。
2. **锁定实机验证（可选）**：若要在生产观察锁定，从局域网客户端连续输错 5 次即可看到 5 分钟锁定与 `lock` 审计行；本轮按任务卡未触发。

## 八、交付物

| 文件 | 说明 |
| --- | --- |
| `REPORT_382.md` | 本报告 |
| `apply_379_fix382.ps1` / `DIFF_FIX.txt` | 部署所用脚本副本与逐行差异 |
| `verify_382.ps1` / `backup_382.ps1` / `probe_apppool_admin.ps1` / `test_dlzip_382.ps1` / `make_fix_copy.ps1` | 验收、快照、探针、受控探测、副本生成脚本 |
| `EVIDENCE\01-pre-deploy-snapshot_20261225_211807.txt` | 部署前快照（三页哈希、ACL、服务/进程、入口 GET） |
| `EVIDENCE\02-apppool-probe.txt` | 应用池与应用节点只读取证 |
| `EVIDENCE\03-apply-fix-diff.txt` | 断言修正逐行差异 + 两版哈希 |
| `EVIDENCE\04-fix-dryrun.txt` | 修正版干跑（FAIL=0） |
| `EVIDENCE\05-post-deploy-verify_*.txt` | 部署后验收全量输出（每次重跑覆盖，故不入哈希清单） |
| `EVIDENCE\06-dlzip-controlled-probe.txt` | dlzip 三态受控探测 |
| `backup\20261225_211807\` | 部署前快照副本 + `PRE_SNAPSHOT.txt` |
| `SHA256SUMS.txt` | 稳定交付件哈希清单 |
| `CHECK_SELFCHECK.txt` / `GIT_STATUS.txt` | 台账双检与 Git 三面状态 |
