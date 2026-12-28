# G22-451 ACL 目标方案（设计稿 · 未执行）

> 本文件是**方案设计**，不是执行记录。本轮严格只读：未执行任何 `icacls` 修改、未改任何 ACL、未启停服务、未写入 Production。
> 所有 `icacls` 命令均为**草案**，需单独批准后才可执行（建议按 P1→P6 顺序，每阶段独立审批 + 独立回滚点）。

---

## 1. 设计原则

1. **入口层只许管理员/SYSTEM 改**：Production 根与所有 `.bat` / `.ps1` / 可执行体，去掉 `Authenticated Users: Modify` 与 `Everyone: FullControl`，只保留 `Administrators: F`、`SYSTEM: F`、`Users: RX`。
2. **服务账号保留必要读写**：日志/缓存/运行时配置按目录独立授权 `Modify`（含 DELETE_CHILD），不给整树。
3. **日志与数据库目录独立授权**：`_logs`、各组件 `Log/BLOG/*LOG`、`cache\script_cache`、`D:\g22\_db`、`D:\g22\_attach` 各自成策，不靠父目录继承兜底。
4. **不再用 `Authenticated Users: Modify` 或 `Everyone: FullControl` 兜底**：二者是 2026-12-23 批量清空事件的**结构性前提**（G22-450 结论），也是当前最大暴露面。
5. **不扩大改造范围**：本轮方案只覆盖 `D:\G22_CENTER\01_Server\Production` 与其直接依赖的 `D:\g22\_db`/`_attach`；`D:\` 卷根不动（见 §7 选项 B）。

## 2. 目标 ACL 类（T0–T10）

| 类 | 语义 | 目标 ACE（保护继承 = 开启） | 覆盖对象（本清单行数） |
|---|---|---|---|
| T1_ADMIN_ENTRY | 入口层，仅管理员改 | `Administrators:(OI)(CI)F` + `SYSTEM:(OI)(CI)F` + `Users:(OI)(CI)RX`（无 AU/Everyone） | Production 根（1） |
| T2_SERVICE_RW_DATA | 运行时被改写的配置/数据（`data\db`、`Redis` 工作目录） | T1 三项 + `<服务账号>:(OI)(CI)M` | 4 |
| T3_LOG_RW | 日志/缓存/转储（写入、改名、删除） | T1 三项 + `<服务账号>:(OI)(CI)M`（在日志目录自身断链后单独授予） | 26 |
| T4_ADMIN_PUBLISH_RW | 发布门户 `_master\Launcher`、`_master\updates`（仅发布工具写） | T1 三项（发布以管理员身份执行） | 3 |
| T5_APPPOOL_RX | Web 内容（IIS 只读） | T1 三项 + `IIS APPPOOL\G22Ranking:(OI)(CI)RX` | 5 |
| T6_SERVICE_RX | 程序与只读数据（exe/dll/data\world 等） | T1 三项（`Users` 的 RX 已覆盖服务读取） | 60 |
| T7_BLOCKED | `server_gmsecret`：当前 ACL 不可读 | 待授权后单独评估 | 1 |
| T8_ADMIN_ARCHIVE | 归档/工具/陈旧目录（无运行时写入） | T1 三项 | 16 |
| T9_REMOVE_WEAK_ACE | 现存 `Everyone: FullControl` 显式授权 | 删除该显式 ACE（868 目录 / 25,450 文件） | 2（聚合行） |
| T10_DB_SERVICE_RW | SQL 数据目录（树外） | `Administrators:F` + `SYSTEM:F` + `NT SERVICE\MSSQL$SQLEXPRESS:(OI)(CI)F`（去 AU） | 3 |
| T0_ANCESTOR_UNCHANGED | 上级目录（`D:\`、`D:\G22_CENTER`、`01_Server`） | **本轮不改**，仅登记 | 3 |

`<服务账号>` 现阶段只能填 `DESKTOP-IAI62H7\youyou`（交互式启动者），这是**权宜值**；真正的最小权限要求专用账号（见 §6 P6）。

## 3. 逐类 改前 / 改后 ACL 对照

### 3.1 现状（实测，全部 `AreAccessRulesProtected=False`，全部 ACE 均为继承）

| 位置 | 现状 ACE（继承） | 后果 |
|---|---|---|
| `D:\`（源头） | `Administrators:F`、`SYSTEM:F`、**`Authenticated Users: Modify`**、**`AU: GENERIC_READ+WRITE+EXECUTE+DELETE (OI)(CI)`**、`Users: RX`、`Users: GENERIC_READ+EXECUTE (OI)(CI)` —— 8 条，全部**显式** | 整个 D 盘任何已登录会话可删改；新建目录自动继承 |
| `D:\G22_CENTER`、`01_Server`、`Production` | 同上 8 条（继承） | 生产整树暴露 |
| `Production` 37 个顶层目录 + 34 个顶层文件 | 同上（继承） | 同上 |
| `GameServer64_ch1\*`（866 目录 / 24,918 文件） | 继承 8 条 **+ 显式 `Everyone: FullControl (None/None)`** | 连"未登录的匿名令牌"理论路径也被放开；显式 ACE 断链也删不掉 |
| `_bak\script_junk_20261213\{Event - 副本, Event修改后}`（2 目录 / 532 文件） | 同上 + 显式 `Everyone: FC` | 同上 |
| `排行榜服务器代码\MabinogiRankingWeb\publish\**`（32 目录） | 继承 8 条 + 显式 `IIS APPPOOL\G22Ranking: RX` | 应用池授权本身正确，但叠加了 AU 可写 |
| `D:\g22\_db`、`_db\g22`、`_attach` | 继承 8 条 + 显式 `NT SERVICE\MSSQL$SQLEXPRESS: FullControl` | SQL 身份正确，但 AU 仍可删 mdf/ldf |
| `Production\server_gmsecret` | **`Get-Acl` 返回 UnauthorizedOperation** | BLOCKED，未采集 |
| 子树保护标记 | 4,307 个目录中 **0 个** `AreAccessRulesProtected=True` | 没有任何一处断链 |

### 3.2 改后（目标）

| 位置 | 目标 ACE | 与现状差异 |
|---|---|---|
| `Production`（T1） | `Administrators:(OI)(CI)F`；`SYSTEM:(OI)(CI)F`；`Users:(OI)(CI)RX` | 删除 AU 两条（本目录 Modify + 子对象 GENERIC_ALL） |
| `GameServer64_ch1` 全树（T9） | 删除 `Everyone` 显式 ACE（866 目录 / 24,918 文件），其余按 T3/T6 分类 | 去掉 Explicit Everyone |
| `_bak` 两目录（T9） | 删除 `Everyone` 显式 ACE（532 文件） | 同上 |
| `GameServer64_ch1\cache\script_cache` 等 26 个日志/缓存目录（T3） | 自身断链 + `Administrators:(OI)(CI)F` + `SYSTEM:(OI)(CI)F` + `youyou:(OI)(CI)M` | 由"整树 AU 可写"收窄为"该目录服务账号可写" |
| `GameServer64_*\data\db`（T2） | 同上（`Modify` 仅限该目录） | 同上 |
| `wwwroot`、`排行榜…\publish`（T5） | T1 三项 + `IIS APPPOOL\G22Ranking:(OI)(CI)RX` | 保留应用池只读，去掉 AU |
| `D:\g22\_db`、`_attach`（T10） | `Administrators:F` + `SYSTEM:F` + `MSSQL$SQLEXPRESS:(OI)(CI)F` | 去掉 AU 两条 |
| `D:\`（T0） | 不动 | **残留**：新建在 D 盘的其他目录仍继承 AU:Modify（见 §7） |

## 4. icacls 命令草案（**未执行**）

```text
# 0) 备份（先做，产物写 07_Deploy\G22-451\rollback\）
icacls "D:\G22_CENTER\01_Server\Production" /save "D:\G22_CENTER\07_Deploy\G22-451\rollback\acl_Production_before.txt" /t /c
icacls "D:\g22\_db"  /save "D:\G22_CENTER\07_Deploy\G22-451\rollback\acl_db_before.txt"  /t /c
icacls "D:\g22\_attach" /save "D:\G22_CENTER\07_Deploy\G22-451\rollback\acl_attach_before.txt" /t /c

# 1) P1 去 Everyone 显式弱授权（仅删除 Everyone，不触碰其他主体；可逆）
icacls "D:\G22_CENTER\01_Server\Production" /remove:g "Everyone" /t /c /l
icacls "D:\G22_CENTER\01_Server\Production\_bak" /remove:g "Everyone" /t /c /l

# 2) P2 生产根断链 + 重建入口层（T1）
icacls "D:\G22_CENTER\01_Server\Production" /inheritance:r
icacls "D:\G22_CENTER\01_Server\Production" /grant:r "BUILTIN\Administrators:(OI)(CI)F"
icacls "D:\G22_CENTER\01_Server\Production" /grant:r "NT AUTHORITY\SYSTEM:(OI)(CI)F"
icacls "D:\G22_CENTER\01_Server\Production" /grant:r "BUILTIN\Users:(OI)(CI)RX"

# 3) P3 日志/缓存/运行时配置独立授权（T3/T2，逐目录，示例）
icacls "D:\G22_CENTER\01_Server\Production\_logs" /inheritance:r
icacls "D:\G22_CENTER\01_Server\Production\_logs" /grant:r "BUILTIN\Administrators:(OI)(CI)F" "NT AUTHORITY\SYSTEM:(OI)(CI)F" "DESKTOP-IAI62H7\youyou:(OI)(CI)M"

# 4) P4 Web 侧（T5）
icacls "D:\G22_CENTER\01_Server\Production\排行榜服务器代码\MabinogiRankingWeb\publish" /grant:r "IIS APPPOOL\G22Ranking:(OI)(CI)RX"

# 5) P5 数据库目录（T10，树外，需单独批准）
icacls "D:\g22\_db" /inheritance:r
icacls "D:\g22\_db" /grant:r "BUILTIN\Administrators:(OI)(CI)F" "NT AUTHORITY\SYSTEM:(OI)(CI)F" "NT SERVICE\MSSQL$SQLEXPRESS:(OI)(CI)F"

# 6) 校验（只读，可与备份逐行比对）
icacls "D:\G22_CENTER\01_Server\Production" /t /c > "%TEMP%\acl_after.txt"
```

## 5. 目录级"独立授权"清单（T3/T2 具体路径）

写依赖已由 E06/`WRITE_DEPENDENCY_MATRIX.csv` 证实的目录（需 `M`）：

```
Production\_logs
Production\__DumpEventLog
Production\GameServer64_ch1\cache , \cache\script_cache , \Log , \Dump , \data\db
Production\GameServer64_house\cache , \cache\script_cache , \Log , \data\db
Production\LoginServer64\Log , \BLOG , \IPAUTHLOG , \INVALIDIPAUTHLOG , \IPCHECKLOG , \CharacterDBLog
Production\NpcClient_ch1\Log(+\Common) , NpcClient_ch2\Log(+\Common\Error\Default\Network\PacketCnt\CSAuthModule) , NpcClient_ch3\Log(＋同上) , NpcClient_house\Log
Production\Coordinator64\log , \Log
Production\AuctionServer\Log
Production\DB_XMLServer\log , \Log
Production\aura\log
Production\Redis-x64-3.2.100（dump.rdb 落盘，当前无新写入）
```
写依赖**未证实**（`Unknown`）的目录：`MessengerServer`、`Authenticator`、`publish`（CashShop）——**不得**先授予 `M`，需在窗口期内用 Procmon 实测后再定（见 RISK_ASSESSMENT R-07）。

## 6. 分阶段实施（每阶段独立审批 / 独立回滚）

| 阶段 | 内容 | 停机 | 风险 | 建议 |
|---|---|---|---|---|
| P1 | 删除 `Everyone` 显式 ACE（868 目录 + 25,450 文件） | 不需要（可在运行中做） | 低：无组件依赖 Everyone；但 **天翼云盘同步客户端**若在运行需先退出 | 首选先做，收益最大 |
| P2 | Production 根 `/inheritance:r` + T1 重建 | 建议停机窗口（防止日志写入瞬间失权） | 中：若漏授某类写权限，日志/缓存写失败 | 停机窗口内 10 分钟内完成并立即冒烟 |
| P3 | T3/T2 日志与缓存目录独立授权 | 同上 | 中 | 与 P2 同窗口 |
| P4 | T5 应用池授权复核 | 不需要 | 低 | 可独立 |
| P5 | `D:\g22\_db`、`_attach` 断链 + MSSQL 服务账号独占 | **需停 SQL 或至少停业务写入** | 中高：SQL 无法打开 mdf 会直接宕库 | 单独窗口 + 先做备份 + 立即 `select 1` |
| P6 | 专用服务账号 `svc_g22`（T2/T3 的 M、T6 的 RX），BAT 以该账号运行 | 需要改启动方式 | 高：与"只走 00_一键启动/不用服务/不用看门狗"的既定偏好冲突 | **暂不建议**，需用户裁决（见 §7） |
| P7 | 审计与防误删：文件系统 SACL（审核对象访问）+ 每日 ACL 指纹基线 + 变更告警 | 不需要 | 低 | 建议随 P2 一起落 |

## 7. 两个必须先裁决的结构性问题

**问题 1：继承源头在 `D:\` 卷根，不在 Production。**
实测 `D:\` 的 8 条 ACE 全部是**显式**（非继承），`Production` 只是继承者。因此有两种做法：

- **选项 A（本方案推荐）**：只在 `Production`（及其子目录）`/inheritance:r` 断链并重建。影响面可控、可回滚，但 `D:\` 其他目录（含 `D:\g22\_db` 之外的备份目录、临时目录）仍保留 AU:Modify。
- **选项 B（更强，但影响全盘）**：改 `D:\` 卷根 ACE，去掉 AU 的 Modify/子对象 GENERIC_ALL。一次性消除全盘暴露，但会影响所有依赖"普通用户可写 D 盘"的既有工具/脚本（含 G22 自身的 `05_Tools`、备份、天翼云盘同步目录），必须全盘回归测试，**不建议在无完整回归清单时执行**。

**问题 2：服务身份与操作身份是同一个人（youyou）。**
当前 12 个游戏进程全部由 `00_一键启动全部.bat` → `_start_all.ps1` 以**登录会话令牌**启动（`whoami /groups` 显示 Administrators 为 deny-only、完整性 Medium），**没有任何服务/专用账号**（`Win32_Service` 里只有两个指向已废弃 `D:\g22\server_yd` 的陈旧 RCS 服务，且 Stopped）。
后果：把 `Modify` 授给 `<服务账号>` 实质等于授给操作者本人，因此 P1–P5 能消除"**其他**已登录会话/同步客户端/远程会话"的横向暴露，但**无法**防住"操作者自己会话内的误操作"。
要真正实现最小权限，必须做 P6（专用账号 + 改启动方式），而这与既有偏好（只走 `00_一键启动`/编号 BAT、不要服务化/看门狗/自启）直接冲突 → **本轮只提方案，不动启动链**。

## 8. 可行性判定

| 判定项 | 结论 | 依据 |
|---|---|---|
| 能否在不改启动脚本的前提下收紧 ACL | **能**（P1–P5） | 12 个进程均以 youyou 运行，日志/缓存目录已按目录列出；`_start_all.ps1` 只依赖 `_logs` 与各组件工作目录 |
| 能否做到"入口只许管理员/SYSTEM 改" | **能** | 入口层无运行时写入证据（34 个顶层文件 12-24 的改写为人工维护） |
| 能否做到"日志与 DB 目录独立授权" | **能** | 日志目录已逐项采集；DB 已有 MSSQL 服务账号显式 ACE 先例 |
| 能否彻底防住同类事件（任何会话删改） | **部分**：其他会话可以防住；操作者本会话防不住 | 见 §7 问题 2 |
| 是否可在线执行 | P1/P4 可；P2/P3/P5 建议停机窗口 | 《清空日志.bat》等运行期删除操作会与断链瞬间竞争 |
| 是否需要管理员权限执行 | **需要**（当前进程为 Medium、Administrators deny-only） | `whoami /groups`；`server_gmsecret` 已因缺权 BLOCKED |

## 9. 执行前置条件（缺一不可）

1. 幽幽书面批准本方案与执行窗口；
2. 已生成 `rollback\acl_*_before.txt`（`icacls /save`）；
3. 天翼云盘客户端**已退出**（当前 `syncStatus=0/switchStatus=0`，仓库仍绑定 `D:/G22_CENTER`，见 RISK R-02）；
4. 12 个游戏进程已按 `09_停止全部服务端.bat` 正常停止（**本方案不代执行**）；
5. 执行者使用**提升**会话，并全程记录 `CHECK.log`；
6. 每阶段完成后立即冒烟：`_logs` 可写、`cache` 可重建、`BLOG`/`IPAUTHLOG` 可建目录、`select 1` 可连库。
