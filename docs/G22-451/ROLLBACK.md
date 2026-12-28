# G22-451 回滚方案

> 本轮（G22-451）**未执行任何写操作**，因此"本轮回滚"= 不适用（生产零写入，无需回滚）。
> 本文件同时提供**未来 ACL 收紧执行时的回滚步骤**，供批准后使用。

## 1. 本轮回滚：不适用

| 项 | 状态 |
|---|---|
| Production 文件内容写入 | 0（仅 Get-Acl / Get-ChildItem / Get-FileHash 读取） |
| ACL 变更（icacls / Set-Acl） | 0 |
| 服务启停 | 0 |
| BAT 执行 | 0 |
| 数据库写入 | 0（未执行 sqlcmd） |
| 云盘客户端启动 | 0 |
| 可验证旁证 | 5 项保护哈希 MATCH（E01）；生产根 34 文件/37 目录 ACL 与 G22-450 采集值一致（E03） |

若复核人要求"撤销本轮影响"：只需删除 `D:\G22_CENTER\07_Deploy\G22-451\`（本轮唯一写入位置）与仓库 `docs/G22-451/` 目录，生产不受影响。
注意：`work\ecloud\syncdiskRepoDB.db` 是**副本**（原库未改），删除副本不影响云盘客户端。

## 2. 未来执行 ACL 收紧时的回滚（设计）

### 2.1 前置备份（必须先做）

```text
icacls "D:\G22_CENTER\01_Server\Production" /save "D:\G22_CENTER\07_Deploy\G22-451\rollback\acl_Production_before.txt" /t /c
icacls "D:\g22\_db"     /save "D:\G22_CENTER\07_Deploy\G22-451\rollback\acl_db_before.txt"     /t /c
icacls "D:\g22\_attach" /save "D:\G22_CENTER\07_Deploy\G22-451\rollback\acl_attach_before.txt" /t /c
```

`/save` 输出为 UTF-16 文本，路径以相对形式记录；还原时须在同一盘符根下执行 `/restore`。

### 2.2 回滚步骤（按阶段）

| 阶段 | 回滚动作 |
|---|---|
| P1 删除 Everyone | `icacls "…\Production" /grant "Everyone:(OI)(CI)F" /t /c`（恢复旧显式 ACE）；或直接 `/restore` 备份文件 |
| P2 生产根断链 | `icacls "…\Production" /inheritance:e` 恢复继承（AU:Modify 立即回到全树）→ 再用 `/restore` 逐项还原 |
| P3 日志/缓存独立授权 | 对每个 T3/T2 目录 `icacls <dir> /inheritance:e`，再 `/restore` |
| P4 应用池授权 | `icacls <publish> /grant "IIS APPPOOL\G22Ranking:(OI)(CI)RX"` 或 `/restore` |
| P5 数据库目录 | `icacls "D:\g22\_db" /inheritance:e`；如 SQL 报无法打开文件，先还原 ACL 再启动 SQL，禁止在坏 ACL 上反复重启 |
| P6 身份变更 | 改回 `00_一键启动全部.bat`（登录会话启动），删除 `svc_g22` 的授权项 |

### 2.3 一键回滚（草案，需批准后生成实脚本）

```text
icacls "D:\G22_CENTER\01_Server\Production" /restore "D:\G22_CENTER\07_Deploy\G22-451\rollback\acl_Production_before.txt"
icacls "D:\g22\_db"     /restore "D:\G22_CENTER\07_Deploy\G22-451\rollback\acl_db_before.txt"
icacls "D:\g22\_attach" /restore "D:\G22_CENTER\07_Deploy\G22-451\rollback\acl_attach_before.txt"
```

### 2.4 回滚后验证（只读）

1. `icacls "…\Production" | findstr /i "Authenticated"` 应重新出现 `Authenticated Users:(OI)(CI)(M)` 等字样；
2. `_logs` 写入测试（创建并删除 `_logs\_acl_probe.tmp`，属**写入测试**，需批准）；
3. 单组件冷启动冒烟（`01_数据服_XMLDB.bat` → 13001 监听 → 停止）；
4. 5 项保护哈希复核（E01）。

## 3. 回滚禁忌

- 不对 `D:\` 卷根做 `/restore`（会波及全盘其他项目，非本任务范围）；
- 不在游戏进程运行中执行断链/还原（日志句柄竞争会产生假失败）；
- 不删除任何 `rollback\acl_*_before.txt`（回滚唯一依据）；
- 不用"重新打包/重装组件"代替 ACL 回滚。
