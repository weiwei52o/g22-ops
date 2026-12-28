# G22-451 风险评估（只读审计结论）

> 全部结论基于本目录 `evidence\` 与 `ACL_INVENTORY.csv` / `SERVICE_IDENTITY.csv` / `WRITE_DEPENDENCY_MATRIX.csv` 的实测数据；未采集到的一律标注 BLOCKED / NOT TESTED，不做推断式补全。

## 0. 风险总览

| 编号 | 风险 | 严重度 | 可能性 | 证据 | 状态 |
|---|---|---|---|---|---|
| R-01 | 任何已登录会话可删改生产整树（AU:Modify 继承自 `D:\`） | **高** | 已发生（12-23 批量清空） | E02；4,307 目录 0 断链 | 现存 |
| R-02 | 天翼云盘同步仓库绑定 `D:/G22_CENTER`，同步客户端曾在生产树内产生 18 个冲突文件 | **高** | 高 | ecloud `syncdiskRepoDB.db`（repoName=G22_CENTER，createTime 2026-12-23 13:51:30）+ 18 个"冲突文件"（12-27 19:38–20:01） | 现存（当前 `switchStatus=0`） |
| R-03 | `Everyone: FullControl` 显式 ACE 覆盖 868 目录 / 25,450 文件（ch1 数据树 + `_bak`） | **高** | 已存在 | E04/E08 | 现存 |
| R-04 | 服务身份 = 操作身份（youyou，Medium 完整性），ACL 收紧无法隔离"本人会话" | 中 | 高 | E05：12 进程全为登录会话子进程；无服务账号 | 结构性 |
| R-05 | 数据库目录 `D:\g22\_db`、`_attach` 同样继承 AU:Modify（可删 mdf/ldf） | **高** | 中 | E04 树外行；已有 MSSQL 显式 FC 但未去 AU | 现存 |
| R-06 | `server_gmsecret` ACL 不可读，权限未知 | 中 | 未知 | `Get-Acl` UnauthorizedOperation | BLOCKED |
| R-07 | `MessengerServer`、`Authenticator`、`publish`(CashShop) 无日志目录、无 `_logs` 产物 → 运行时写依赖未证实 | 中 | 中 | WRITE_DEPENDENCY_MATRIX 中 `Unknown` 行 | NOT TESTED |
| R-08 | 危险入口脚本仍在生产根（`清空日志.bat` 递归 `del /s /f /q`、`fix-launcher.bat`、`工具\删除服务.bat`、`Mabinogi_Server_Port_Rules.bat`） | 中 | 中 | G22-450 结论 + 本轮 `清空日志.bat` 全文复核 | 现存（未处置） |
| R-09 | 陈旧服务注册 `RCClient`/`RCServer` 指向已删除的 `D:\g22\server_yd` | 低 | 低 | E05 | 现存（无害但误导） |
| R-10 | 执行 ACL 变更本身可能打断日志/缓存写入 | 中 | 中 | T3 目录 26 处、`_logs` 38 文件 | 方案中已加前置与冒烟 |
| R-11 | `D:\` 卷根保持原状 → 新建/其他目录继续继承 AU:Modify | 中 | 高 | E02 `D:\` 8 条显式 ACE | 需裁决（选项 A/B） |

## 1. R-01 继承链风险（核心）

实测链条：`D:\`（8 条**显式** ACE，含 `Authenticated Users: Modify` + `AU: GENERIC_READ+WRITE+EXECUTE+DELETE (OI)(CI)`）→ `D:\G22_CENTER` → `01_Server` → `Production` → 全树，四层全部 `AreAccessRulesProtected=False`，4,307 个目录中**没有一处**断链。

含义：
- `Authenticated Users` 在任何本地/域会话中均成立（服务、计划任务、远程登录、同步客户端），**无需提权**即可写入、改名、删除；
- 该 ACE 不含 `WRITE_DAC`/`WRITE_OWNER`，因此普通会话**不能**改 ACL 自保，但也**不能**被普通会话"顺手修好"——收紧必须走管理员；
- 与 G22-450 的结论一致：这是 12-23 事件"能发生"的结构性前提，但**发起者仍 UNKNOWN**（USN/卷影不可用、回收站仅 `$I`、云盘 12-23 日志中 `G22_CENTER` 与删除语义共现行 **0 行**）。

## 2. R-02 同步客户端风险（本轮新增证据）

- `C:\Users\youyou\AppData\Roaming\ecloud\syncdiskDatabase\syncdiskRepoDB.db`（只读副本存 `work\ecloud\`）记录 1 条同步仓库：
  `repoName=G22_CENTER`、`localPath=D:/G22_CENTER`、`repoId=3350448`、`userId=36a8fe20…`、`createTime=2026-12-23 13:51:30`、`status=1`、**`syncStatus=0`、`switchStatus=0`**。
- 同一 `userId/repoId` 与 G22-434 归档的云索引库路径一致（`…\36a8fe20…\3350448\…`），可判定为**同一账号同一仓库**。
- 生产树内现存 **18 个"XXX的冲突文件"**（`GameServer64_ch1\data\db` 4、`GameServer64_house\data\db` 4、`GameServer64_ch1\cache\script_cache` 6、`_master\Launcher` 3、`wwwroot\web\china` 1），时间集中 **2026-12-27 19:38–20:01**，与 ecloud 日志最后活动 20:02:26 吻合。
- **判定**：该客户端确实对生产树执行过同步写入（冲突文件即其产物）；当前已关闭（`switchStatus=0`、无 ecloud 进程）。
- **不判定**：它是否在 12-23 发起删除 → 12-23 日志中 0 命中、云盘事件库无删除记录，**保持 BLOCKED**，不升级为结论。
- **建议**：把 `D:\G22_CENTER` 从云盘同步范围移除（需用户决定，本轮未动），否则任何 ACL 收紧都可能被同步客户端的"还原/删除传播"重新打开缺口。

## 3. R-03 Everyone 显式弱授权

`Everyone: FullControl (None/None)` 是**显式** ACE，即使将来在 Production 根断链也不会被清除，必须逐项 `/remove:g "Everyone"`。
分布：`GameServer64_ch1` 866 目录 + 24,918 文件；`_bak\script_junk_20261213` 2 目录 + 532 文件。
影响：`Everyone` 含匿名令牌与网络匿名会话，比 `Authenticated Users` 更宽；该树含 `NPC.xml`、`CollectionBook.xml`、`script\**` 等可直接改变游戏行为的配置。

## 4. R-04 身份未分离（结构性风险）

- 12 个游戏进程全部由登录会话启动，`whoami /groups` 显示 `BUILTIN\Administrators … Group used for deny only`、完整性 `Medium` → **非提升**。
- `Win32_Service` 中与 G22 相关的仅 `RCClient`/`RCServer`（Stopped，LocalSystem，路径已失效）。
- 结论：把 `Modify` 授予"服务账号"当前必然落到 `youyou` 本人；因此 P1–P5 的收益是**消除横向暴露**，不是**消除本人误操作**。这一点必须在验收口径里写清，不能宣称"已实现最小权限"。

## 5. R-05 数据库目录

`D:\g22\_db`、`D:\g22\_db\g22`、`D:\g22\_attach` 均继承 AU:Modify；`_db`/`_attach` 已显式授予 `NT SERVICE\MSSQL$SQLEXPRESS: FullControl`（先例正确），但 AU 未去除 → 任意会话可删除/覆盖 mdf、ldf、mdf 附加库。SQL 服务当前 `Running`，断链需单独窗口（先备份 + 断链后立即 `select 1`）。

## 6. R-08 危险入口（延续 G22-450，未处置）

`清空日志.bat` 全文已复核：`del /s /f /q *.log`、`*.mdmp`、`errorlog*.txt`、`exceptionlog*.txt`，并对 13 个组件日志目录逐一 `del /s /f /q`。该脚本在生产根、以交互会话执行，命中面覆盖整树日志。建议：移入 `05_Tools` 并加二次确认，或直接删除（**需批准，本轮未动**）。

## 7. 收紧动作自身风险（R-10）与缓解

| 风险 | 缓解 |
|---|---|
| 断链瞬间日志写入失败 | 停机窗口内执行；先 `/save` 备份；完成后立即跑 `_logs` 写测试与单组件冷启动冒烟 |
| 漏授某类目录导致缓存重建失败 | T3/T2 清单已按实测写证据逐条列出（26 + 4 条），执行前用清单逐项勾对 |
| 误删 Everyone 后某人工流程失效 | P1 只删 `Everyone`，不动 AU/Users；如失败可整树回滚（见 ROLLBACK.md） |
| 数据库断链导致 SQL 宕 | P5 单独窗口 + 备份 + 立即连接验证 + 保留回滚脚本 |

## 8. 明确不做的判定

- 不判定 12-23 发起者（保持 UNKNOWN/BLOCKED，与 G22-450 一致）；
- 不判定 `server_gmsecret` 权限（缺 READ_CONTROL）；
- 不判定 `MessengerServer`/`Authenticator`/`publish` 的运行时写入（无产物证据）；
- 不把"ACL 未收紧"当作已发生损坏的原因，只作为暴露面事实记录；
- 不宣称"CLI 只读即证明无副作用"——本轮以哈希基线（5 项 MATCH）+ 无写入操作为证，见 REPORT §7。
