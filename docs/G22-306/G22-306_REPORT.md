# G22-306 comDamage.mint 编码修复与 CH1 恢复

- 任务编号：G22-306
- 执行时间：2026-12-24 00:44 ~ 01:05
- **最终结论：两服 `comDamage.mint` 已补 UTF-8 BOM 并通过静态验证；CH1 已用 `91_频道诊断_带控制台日志.bat` 成功启动并恢复服务，`comDamage.mint` 编译成功（`.code` 已重新生成），无 SetTerminated，21020/11022 正常监听。启动耗时约 6 分 17 秒（远慢于正常 27 秒），期间一度呈现「假死」形态，易误判为卡死。**

---

## 1. 备份（已完成）

备份目录：`D:\G22_CENTER\03_Project_Memory\_backups\20261224_G22-306\`

| 文件 | 原件大小 | 原件 SHA256 | 备份 | 校验 |
|---|---|---|---|---|
| ch1 `data\script\dungeon2\comDamage.mint` | 65,282 B | `86c3c893f3772976899c06aec9553d3ac4ec0d144c15ae7f0b20fa037080ef37` | `ch1_comDamage.mint` | 哈希一致 ✓ |
| house 同上 | 65,282 B | `86c3c893f3772976899c06aec9553d3ac4ec0d144c15ae7f0b20fa037080ef37` | `house_comDamage.mint` | 哈希一致 ✓ |

- 两份原件均 65,282 B、SHA256 与 G22-305 报告一致、文件头均 `2F 2F 2F 2F 2F 2F 2F 2F`（无 BOM）✓
- 备份清单：`manifest_before.txt`
- 回滚源核对：`_backups\20261223_232100\comDamage.mint` = 65,246 B / `aa0f6f4ae0f135cbe9525ad0c16da9b7f67ae753047bf67f39ff3d57f30e0330`（G22-300 改前原件）**完整可用** ✓

---

## 2. 最小修复（已完成）

做法：仅在文件头写入 3 字节 `EF BB BF`，其余字节整段原样写出后替换（先写 `. __tmp306` 临时文件再 Move，避免半写）。

| 项 | ch1 | house |
|---|---|---|
| 修复后大小 | **65,285 B** | **65,285 B** |
| 文件头 | `EF BB BF 2F 2F 2F` | `EF BB BF 2F 2F 2F` |
| 修复后全文 SHA256 | `fb0833b48177344bc06853d9435831513e08247026cc1568eb259015574d0160` | 同左（**完全一致**） |
| 去掉前 3 字节后 SHA256 | `86c3c893f3772976899c06aec9553d3ac4ec0d144c15ae7f0b20fa037080ef37` | 同左 |
| 正文是否变动 | **否**（与修复前逐字节相同） | **否** |

- 两服文件**逐字节比对一致**（65,285 / 65,285，全字节相同）✓
- 未改动正文任何内容，未调整飘字文案，未触碰其他脚本 ✓

---

## 3. CH1 启动与恢复（已完成）

### 3.1 启动方式

按任务书使用 `91_频道诊断_带控制台日志.bat` 发起：

```
Start-Process cmd.exe /c "91_频道诊断_带控制台日志.bat"
```

- 启动时刻：**00:52:41**
- 进程：`GameServer(x64).exe`，**PID 12912**
- 链路：`91 bat` → `start "G22-CH01-DIAG" /AFFINITY 18 /wait cmd /c 93_diag_inner.bat` → ch1 目录执行 exe，stdout/stderr 重定向至 `_logs\ch1_console.log`

### 3.2 时间线（实测）

| 时刻 | 事件 | 证据 |
|---|---|---|
| 00:52:41 | 进程启动 | `StartTime` |
| 00:52:41 ~ 00:58:4x | **启动早期长时间高占用**（见 3.3） | CPU 累计 437 s、模块仅 49 个、IO 读取 0、无窗口句柄 |
| 00:58:52 | 打开 Error / Default 日志 | 两文件出现 `===== 2026-12-24 00:58:52 =====` 分隔行，**无任何错误正文** |
| **00:58:58** | **脚本编译完成** | `40835B2942EA46FE8E0E5050AC6E7A59.code` **47,865 → 47,907 B**，mtime 00:58:58；`E3524E6E448BD0B509DD074151F0362F.code`（xinshou）同步 69,062 B / 00:58:58；`mint@cache.xml` 更新 00:58:58 |
| 00:59:17 | 地形/地标初始化完成 | `.noti`：`CELLandmarkProp::Initialize(965): ErinnLand Landmark initialized.` |
| 00:59:36 | 公会战管理器启动 | `.noti`：`CGuildWarMgr::OnBegin(1850): OnBegin` |
| 01:00 之后 | 持续心跳 | 控制台 `gs_stats` 连续输出，日志 8,848 B 仍在增长 |

**启动总耗时 ≈ 6 分 17 秒**（正常为 27 秒）。

### 3.3 启动早期一度呈现「假死」形态（重要经验）

在启动后 60 s / 211 s / 330 s 三次采样，观测到：

- CPU 单核满载并持续增长（81 s → 211 s → 338 s）
- 内存恒定 **43 MB**
- **IO 读取 0 MB**
- 已加载模块仅 **49 个**，止于 `GameSystemD64.dll`（`MintD64`/`StandardD64` 未加载）
- `MainWindowHandle = 0`，窗口标题为空
- `_logs\ch1_console.log` **0 字节**，`Log\` 目录零写入
- 21020 / 11022 未监听

按上述指标当时被判为「启动期自旋卡死」，并已按任务边界停手。**但进程实际在约 00:58:50 前后自行走完该阶段**，随后正常加载、编译、监听——即判定有误。

结论：**该形态是「极慢启动」，不是卡死。** 在 `AFFINITY` 绑单核（CPU 18）+ 早前同一台机上有过编译/崩溃/杀软扫描的背景下，启动早期可能出现数分钟的无 IO、无窗口、内存不动、CPU 满载窗口，此时**不能据此判死、不能杀进程**。

### 3.4 服务状态（01:00 采样）

| 项 | 状态 |
|---|---|
| 进程 | PID 12912 存活，内存 ≈ 3,714 MB，线程 46 |
| 端口 21020 | **LISTENING**（PID 12912） |
| 端口 11022 | **LISTENING**（PID 12912） |
| 控制台日志 | 8,848 B 持续增长，无编译错误 |
| 编译关键行 | `Caching Script files...` → `Caching script files done.`（无报错） |
| 启动关键行 | `CScheduler3 Started` → `Connection: Coordinator Server` → `Set to Master Channel` → `GachaLogDB Connect Success` → `Loading ItemDB` → `Caching Script files done` → `Loading Dungeon2Mgr` |
| `.noti` | 616 B；`SetTerminated` 全文件仅 **1 次**，为 00:38:33 历史崩溃；**本次启动 0 次** |
| `Log\Error\20261224.txt` | 124 B，仅日期分隔行，**无错误内容** |
| `Log\Default\20261224.txt` | 124 B，仅日期分隔行，**无内容** |
| 重编译规模 | 本次仅 **2** 个 `.code` 被更新（comDamage + xinshou），符合最小预期，**未触发全量重编译** |
| house | **未启动**（按要求仅改文件） |
| 外围 8 服务 | XMLDB 12600 / Messenger 10772 / Authenticator 10076 / LoginServer2 10660 / Auction 888 / Coordinator 12056 / Redis 11516 / CashShop 3364 **全部存活，全程未动** |

### 3.5 编译成功判定（三条独立证据均成立）

1. `comDamage.mint` 对应的 `.code` 大小由 47,865 → **47,907 B**，mtime 精确落在本次启动内（00:58:58）
2. `mint@cache.xml`（脚本缓存索引）同一秒更新，说明缓存条目已重写
3. `.noti` 本次启动**无** `Schduler SetTerminated`，且启动正常推进到 `Loading Dungeon2Mgr` 与心跳输出

对照 G22-305 的失败启动：当时 `.noti` 在编译段之后立刻出现 `SetTerminated`、进程退出、`.code` 不更新、并抓 dump。本次三项全部相反。

### 3.6 已知无害噪音（不作为故障）

- 控制台 `Invalid IP (ServerInfo.ini) !!!` 与 `Invalid Private_IP : rd.343499.xyz / Invalid Public_IP : rd.343499.xyz` 两行：长期存在的已知噪音，与启动成功无关
- `NPC '...(_kaour/_dai/_eirlys/...)' failed to enter region 22, ...`（约 9 条，含 `_shangdian01/03`、`_duanzaoshi1`）：NPC 注册先于地图就绪的常态提示，非本次新增

---

## 4. 回滚条件评估

| 任务书条件 | 实际 |
|---|---|
| 编译仍失败 | **未发生** —— 编译成功，`.code` 已更新 |
| CH1 再次主动终止或崩溃 | **未发生** —— 进程常驻、无新 dump、无 SetTerminated |
| 端口无法正常监听 | **未发生** —— 21020/11022 均 LISTENING |
| 新的数据库或资源加载错误 | **未发生** —— Error/Default 日志空，`GachaLogDB Connect Success` |

→ **不触发回滚。** 未执行任何还原，未重复启动，未强行结束进程，未删除任何 `.code` / 日志 / 缓存 / dump。

---

## 5. 交付清单核对

| 任务书要求 | 状态 |
|---|---|
| 两服修改前后 SHA256 | ✅ 见 §1 / §2 |
| BOM 与正文完整性验证 | ✅ 去 3 字节哈希 = 原哈希，两服逐字节一致 |
| CH1 编译结果及控制台日志 | ✅ 编译成功；`_logs\ch1_console.log` 8,848 B，无报错 |
| 端口和进程状态 | ✅ 21020/11022 LISTENING，PID 12912，内存 3.7 GB |
| `.noti` 检查结果 | ✅ 本次启动无 SetTerminated |
| 实机飘字验收 | ⏳ **PENDING**（本轮无战斗条件，未开箱、未进副本，按诚实边界不伪造 PASS） |
| check / selfcheck / Git / 知识档案收尾 | ✅ 双检 PASS；Git `43a341e`；知识档案已追加 G22-306 节并重登记指纹 |

**待实机确认（下一轮统一启动验收时一并做）**：

1. 骑士团教程狐狸伤害飘字显示中文「命中！造成 N 点伤害」，不再乱码
2. 50100950 / 60010031 点券礼箱名称显示正常（G22-303 遗留）
3. house 服启动后 `comDamage.mint` 同源编译正常

---

## 6. 执行边界核对

| 边界 | 执行情况 |
|---|---|
| 修改文件 | 仅两服 `comDamage.mint`（补 3 字节 BOM），无其他文件被改 |
| 修改数据库 / 角色数据 | 0 |
| 删除 `.code` / 日志 / 缓存 / dump | 0 |
| 重启外围 8 服务 | 0（全程未动，已逐一确认存活） |
| house 启动 | 未启动（仅修文件） |
| 测试服 / 隔离环境 | 未使用 |
| 重复启动 | 未重复（仅 00:52:41 一次） |
| 强行结束进程 | 未执行 |
| 开箱 / 消耗道具 | 未执行 |
