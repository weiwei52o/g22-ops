# G22-452｜ACL 加固最终实施方案（可执行 · 可回滚）

- 依据：G22-451 实测（`ACL_INVENTORY.csv` 124 行 / `WRITE_DEPENDENCY_MATRIX.csv` 33 行 / `evidence\E01–E09`）+ G22-452 现场复核（`evidence\E04_acl_live.txt`、`E06_p3_targets.txt`、`E07_everyone_scope.txt`、`E09_entries.txt`）
- 裁决落地：①只处理 `D:\G22_CENTER\01_Server\Production`，**禁止改 `D:\` 卷根**；②P6 专用账号**暂缓**，继续 `00_一键启动全部.bat`；③云盘只准备解绑步骤（另见 `CLOUD_UNBIND_PLAN.md`）；④`server_gmsecret` 继续 **BLOCKED**
- 性质：**方案与命令草案，本轮不执行任何 `icacls` 写操作**
- 逐对象矩阵：`ACL_PHASE_MATRIX.csv`（35 行：P1×3、P2×2、P3×23、P4×2、P5×3、P6×1、P0×1）

---

## 1. 设计原则（回应"不得统一授予 Modify"）

| 类别 | 目标权限 | 理由（证据） |
|---|---|---|
| 入口（20 BAT + 3 PS1 + 根） | 仅 `Administrators`/`SYSTEM` 全权；`Users` 只读执行 | G22-450/451：入口在运行时无写入证据；12-23 事件暴露的正是"入口可被任意会话改写" |
| 程序（exe/dll、`data\world|color|local|locale|script`） | `Users` RX，仅管理员可改 | 全树扫描未发现运行时写入 |
| 日志（`_logs`、各 `Log`/`BLOG`/`IPAUTHLOG`、`__DumpEventLog`） | 仅 `Administrators`/`SYSTEM` 全权 + `youyou` 修改（含 DELETE_CHILD） | 已证写入：`_logs` 38 文件最新 12-27 19:28:06；`BLOG` 8,861 文件；脚本会 `*.log → *.log.old`（需 DELETE） |
| 缓存（`cache`、`cache\script_cache`） | 同上（`youyou` 修改） | `ch1` 26,887 / `house` 53,738 文件，持续生成 |
| 运行时配置（`data\db` 的 `NpcInfo.xml`/`NPC.xml`/`CollectionBook.xml` 等） | 同上（`youyou` 修改） | `NpcInfo.xml` 12-27 14:57:55 被重写（进程+人工共同改写） |
| 数据库（`D:\g22\_db`、`_db\g22`、`_attach`） | 仅 `MSSQL$SQLEXPRESS` + `Administrators`/`SYSTEM` | 已有 MSSQL 显式 ACE 先例；SQL 以 `NT Service\MSSQL$SQLEXPRESS` 运行 |
| 发布门户（`publish`、`wwwroot`） | 管理员全权 + 应用池/匿名只读 | `netsh http show servicestate`：`G22Ranking`/`G22Web`/`DefaultAppPool` 注册在 `18085`；`publish` 有 32 个 apppool 显式 ACE |
| 敏感目录（`server_gmsecret`） | **BLOCKED**，不动 | 非提升会话 `Get-Acl` 抛 `UnauthorizedOperation` |

**关键红线**：不给 `Authenticated Users` 任何写权限（含 `Modify`、`DELETE`、`DELETE_CHILD`）；不用 `Everyone` 兜底；不把 `Administrators` 之外的写权限扩散到整棵 `Production`。

## 2. 目标 ACL 常量

```
BA  = BUILTIN\Administrators
SY  = NT AUTHORITY\SYSTEM
BU  = BUILTIN\Users
UY  = DESKTOP-IAI62H7\youyou            ← 当前唯一运行时写身份（服务身份=操作身份）
SQL = NT SERVICE\MSSQL$SQLEXPRESS
AP  = IIS APPPOOL\G22Ranking
```

> 说明：P6 暂缓意味着**没有服务账号**，因此"运行时写"只能显式授予 `youyou`（比 `Authenticated Users:Modify` 收窄到单一身份，这是当前约束下能做到的最小权限；P6 落地后再改为 `svc_g22`）。

---

## 3. 分阶段设计

### P1｜Everyone 显式弱授权清理（可在线，风险最低，建议先做）

- **前置条件**：`Production` 顶层仍 71 项、SDDL 与 `E04` 一致；云盘同步保持关闭（`syncStatus=0`）
- **修改对象（3 项，实测）**
  | ID | 对象 | 规模 |
  |---|---|---|
  | P1-01 | `GameServer64_ch1\data` | 866 目录 / 24,918 文件（`Everyone:FullControl`，`E07` 复算一致） |
  | P1-02 | `_bak\script_junk_20261213\Event - 副本` | 归档副本 |
  | P1-03 | `_bak\script_junk_20261213\Event修改后` | 归档副本 |
- **命令**：`icacls "<目标>" /remove:g "Everyone" /T /C`
- **修改后验证**：`icacls "<目标>" /T /C` 输出中 `Everyone` 命中 **0**；目录/文件计数不变；`Get-Acl` 显示剩余 ACE 与 P1 前一致（仅少 Everyone）
- **开服前检查**：可在线执行；执行后确认游戏日志仍在写（`_logs` 最新时间推进）
- **回滚**：`icacls "<目标>" /save "<备份>\<ID>.acl" /T` → `icacls "<父目录>" /restore "<备份>\<ID>.acl"`
- **失败停止**：任一子树仍命中 `Everyone` → 停止，不进入 P2

### P2｜Production 根断链 + 入口收敛（需停机窗口，必须与 P3 同窗口）

- **前置条件**：P1 验证通过；12 个游戏进程 = 0；`18085`/`21020`/`11031` 等端口未监听；已生成 ACL 备份
- **对象**：`Production` 根；根下 23 个入口件（20 `.bat` + 3 `.ps1`，指纹见 `E09`）
- **命令**
  ```
  icacls "D:\G22_CENTER\01_Server\Production" /inheritance:r ^
         /grant:r "BUILTIN\Administrators:(OI)(CI)F" "NT AUTHORITY\SYSTEM:(OI)(CI)F" "BUILTIN\Users:(OI)(CI)RX"
  # 入口件逐个（23 个）
  icacls "<file>" /inheritance:r /grant:r "BUILTIN\Administrators:F" "NT AUTHORITY\SYSTEM:F" "BUILTIN\Users:RX"
  ```
- **修改后验证**：`AreAccessRulesProtected=True`；ACE 身份集合 ⊆ {Administrators, SYSTEM, Users}；`Authenticated Users` 命中 0；23 个入口件 SHA256 与 `E09` 一致
- **开服前检查**：断链后**不要立刻开服**——必须先完成 P3，否则日志/缓存不可写
- **回滚**：`icacls "D:\G22_CENTER\01_Server\Production" /restore "<备份>\P2-01.acl"`（`/save` 时带 `/T`，恢复含子项）
- **失败停止**：窗口内无法完成 P3 → 整段回滚 P2；入口件哈希不符 → 立即停止并上报（可能已有未授权改写）

### P3｜日志 / 缓存 / 运行时数据独立授权（与 P2 同窗口，逐目录）

- **前置条件**：P2 已生效；游戏进程 0；每目录已 `icacls /save`
- **对象（23 项，`E06` 实测文件数与最新写入时间）**
  `_logs`(38) · `__DumpEventLog`(10) · `GameServer64_ch1\Log`(10) · `GameServer64_ch1\cache`(72,718) · `…\cache\script_cache`(26,887) · `GameServer64_ch1\data\db`(12,185) · `GameServer64_house\Log`(8) · `…\cache`(53,738) · `…\cache\script_cache`(53,738) · `GameServer64_house\data\db`(12,173) · `LoginServer64\Log`(8) · `LoginServer64\BLOG`(8,861) · `LoginServer64\IPAUTHLOG`(2) · `NpcClient_ch1\Log`(8) · `NpcClient_ch2\Log`(75) · `NpcClient_ch3\Log`(76) · `NpcClient_house\Log`(0) · `Coordinator64\log`(0) · `AuctionServer\Log`(0) · `DB_XMLServer\log`(0) · `aura\log`(0) · `Redis-x64-3.2.100`(18) · （`NpcClient_house\Log`、`Coordinator64\log` 等空目录同样断链，避免后续恢复继承）
  > `MessengerServer\Log`、`Authenticator\Log` 目录不存在 → 本轮不创建（不扩大改造范围），其日志写入仍未证实（`WRITE_DEPENDENCY_MATRIX.csv` 标 Unknown）
- **命令（逐目录）**
  ```
  icacls "<目录>" /inheritance:r /grant:r "BUILTIN\Administrators:(OI)(CI)F" ^
         "NT AUTHORITY\SYSTEM:(OI)(CI)F" "DESKTOP-IAI62H7\youyou:(OI)(CI)M" /T /C
  ```
- **修改后验证**：`Protected=True`；身份集合 ⊆ {Administrators, SYSTEM, youyou}；写入抽检（建临时文件→删除）成功；文件计数不减
- **开服前检查**：无锁文件；进程 0；写入抽检必须由 `youyou` 交互会话执行（与真实运行身份一致）
- **回滚**：逐目录 `/restore`
- **失败停止**：抽检失败 → 立即 restore 该目录，停止后续 P3 项

### P4｜IIS 应用池权限核实（可在在线窗口做，需站点回归）

- **前置条件**：`netsh http show servicestate` 仍见 `G22Ranking`/`G22Web`/`DefaultAppPool`；`applicationHost.config` 读取仍 **BLOCKED**（配置侧只能旁证）
- **对象**：`publish`（32 个 apppool 显式 ACE）、`wwwroot`
- **命令**
  ```
  icacls "...\publish" /inheritance:r /grant:r "BUILTIN\Administrators:(OI)(CI)F" "NT AUTHORITY\SYSTEM:(OI)(CI)F" "IIS APPPOOL\G22Ranking:(OI)(CI)RX" /T /C
  icacls "...\wwwroot" /inheritance:r /grant:r "BUILTIN\Administrators:(OI)(CI)F" "NT AUTHORITY\SYSTEM:(OI)(CI)F" "BUILTIN\Users:(OI)(CI)RX" /T /C
  ```
- **修改后验证**：apppool ACE 仍在；HTTP `18085` 探测非 5xx；静态资源 200
- **开服前检查**：`w3wp` 未运行时无法端到端验证 → 首次访问需观察 `500.19`/`401`/`403`
- **回滚**：逐目录 `/restore`
- **失败停止**：5xx 或 apppool 读不到 → restore

### P5｜SQL 数据目录独立治理（单独停机窗口）

- **前置条件**：`MSSQL$SQLEXPRESS` 已停止（文件占用）；无 `sqlservr` 进程；已备份 ACL
- **对象**：`D:\g22\_db`、`D:\g22\_db\g22`、`D:\g22\_attach`
- **命令**
  ```
  icacls "D:\g22\_db" /inheritance:r /grant:r "NT SERVICE\MSSQL$SQLEXPRESS:(OI)(CI)F" "BUILTIN\Administrators:(OI)(CI)F" "NT AUTHORITY\SYSTEM:(OI)(CI)F" /T /C
  ```
- **修改后验证**：SQL 服务启动成功；数据库可 `SELECT`；`DBCC CHECKDB`（或至少 master 加载成功）
- **开服前检查**：SQL 启动后再启动游戏服（`01_数据服_XMLDB.bat` 依赖 13001）
- **回滚**：`/restore` 后重启 SQL 验证
- **失败停止**：SQL 起不来或库不可访问 → 立即 restore

### P6｜专用账号（**DEFERRED**，按裁决不实施）

- 现状：12 个进程全部以 `youyou` 交互令牌运行，`Win32_Service` 中只有陈旧的 `RCClient/RCServer`（指向已不存在的 `D:\g22\server_yd`）
- 裁决：**暂不实施**，不得改造成 Windows 服务，继续 `00_一键启动全部.bat`
- 影响：ACL 侧无法做到"服务身份最小权限"，只能收到"单用户身份 + 管理员独占入口"这一层

---

## 4. 执行顺序与窗口

| 顺序 | 阶段 | 窗口要求 | 单次预计耗时 |
|---|---|---|---|
| 1 | P1（Everyone 清理） | 可在线 | 数分钟（25,450 文件） |
| 2 | P2 → P3（断链 + 授权） | **停机同窗口**，不可拆 | 数分钟–十余分钟（继承重算） |
| 3 | P4（IIS） | 可在线 | 数分钟 |
| 4 | P5（SQL） | **单独停机** | 数分钟 |
| — | P6 | 暂缓 | — |

**硬约束**：P2 与 P3 必须同窗口完成；若 P3 中断，立即 restore P2 备份恢复原继承（否则日志写不进去，服务起不来）。

## 5. 与现有启动方式的关系

- **不改任何启动脚本**：`00_一键启动全部.bat`、`_start_all.ps1`、`_bind_affinity.ps1`、`01–09` 系列 BAT 全部保持原样（`E09` 已登记 23 个入口件指纹，改前改后可校验）。
- **不引入服务/看门狗**：与既有运维偏好一致；掉线仍手动重跑启动脚本。
- **不影响绑核**：`_bind_affinity.ps1` 在启动末尾执行，ACL 变更不触碰其逻辑。

## 6. 未决与风险

| 项 | 状态 | 说明 |
|---|---|---|
| `server_gmsecret` ACL | **BLOCKED** | 非提升会话无 `READ_CONTROL`；按裁决不申请提权 |
| 应用池身份（配置侧） | **BLOCKED** | `applicationHost.config` 读取被拒，只能 ACL 旁证 |
| 运行时令牌 | **NOT TESTED** | 进程未运行，无法取实际令牌 |
| `MessengerServer`/`Authenticator`/`publish` 写入 | **NOT TESTED** | 无日志产物；P4 只做只读授权，不加写 |
| P2 断链对同步客户端的影响 | 已知风险 | 若云盘同步被重新开启，写入会因 ACL 失败而报错（不是数据损坏）；解绑见 `CLOUD_UNBIND_PLAN.md` |
| 回滚完整性 | 机制已备 | 每阶段 `/save`+`/restore`；备份目录 `work\acl_backup\`（实施时生成） |

## 7. 实施前必须满足的 5 个前置

1. 幽幽**单独批准**该阶段（P1/P2+P3/P4/P5 分批批准）。
2. 游戏进程 0、端口未监听（P2/P3/P5）。
3. ACL 备份落盘并核对文件非空。
4. 云盘同步保持关闭，且解绑完成或有明确"不启动客户端"承诺。
5. 明确回滚负责人与时点（一旦失败立即执行对应 `/restore`）。
