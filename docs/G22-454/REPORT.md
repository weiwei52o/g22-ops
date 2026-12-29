# G22-454｜正式服务器 BAT 缺失调查与恢复准备

- 任务：G22-454（承接 G22-416 / 447 / 450 / 451 / 453 的只读取证结论）
- 性质：**只读调查 + 恢复方案设计**。不含部署、不含 BAT 执行、不含启停、不含 ACL/库/计划任务修改、不含任何恢复动作
- 执行环境：`DESKTOP-IAI62H7\youyou`，**非管理员**（`IsInRole(Administrator)=False`，见 `evidence/E12_runtime_state.txt`）
- 扫描根：`D:\G22_CENTER\01_Server\Production`（唯一允许检查的正式目录）；为判定 Junction 依赖，**只读**查看了其 8 个 Junction 的目标树 `D:\g22\_newshop\server`
- 交付目录：`D:\G22_CENTER\07_Deploy\G22-454\`
- 采集时间：2026-12-29 09:0x–09:2x

---

## 0. 结论摘要（先看这段）

1. **正式环境当前没有"缺 BAT 导致开不了服"的缺口。** 生产根 20 支入口 BAT 全在位，且与仓库 `04_Repository\g22-ops\server_root` 的 20 支**逐支 SHA256 完全相同（20/20 MATCH）**；`00_一键启动全部.bat → _start_all.ps1 → _start_login.ps1 / _bind_affinity.ps1` 静态调用链闭合，链上被调用的 10 个 EXE **全部存在**（`E06`）。
2. **相对云盘 12-23 16:01 索引，Production 根缺失 13 个文件条目，其中 BAT 只有 1 支**：`10_频道进度监视.bat`（云索引 200 B）。该件已于 **G22-330 主动退役（MIGRATED）**，仓库里位于 `server_root\_deprecated\`，另有 3 处历史副本 → **恢复需求 = 0**（详见 §3、§6）。
3. **缺失原因不是"现在还在丢"，而是 12-23 21:05 的大规模清空事件**（G22-447/450 已定论）。本轮补到一条直接时间证据：**生产根 20 支 BAT 的 mtime 全部是 2026-12-23 22:20:24（18 支）与 22:36:00（2 支）**——清空后约 1 小时 15 分整批回填（`E01`/`BAT_INVENTORY.csv`）。也就是说这些入口是"事件后被补回来的"，不是"一直没掉过"。
4. **引用关系层面 0 支硬缺失**：把生产根全部 BAT/PS1 的脚本文本解析后逐一验存在性，**没有任何一处调用指向不存在的 BAT**。但有 **1 处文案指向错误**：`05b_商城_Redis_CashShop.bat:25` 打印 `To stop, run 09_StopAll.bat`，实际文件名是 `09_停止全部服务端.bat`（全库 `09_StopAll.bat` 命中 0）；**1 个桌面快捷方式**指向不存在的 `D:\G22_PROJECT_MEMORY\tools\push_loop.ps1`（与 BAT 无关）。
5. **一个结构性单点依赖（本轮新发现，必须记）**：Production 内有 **8 个 Junction 指向 `D:\g22\_newshop\server`**（`NpcClient_ch3` 的 4 个子目录、`wwwroot\web` 的 `img / Launcher / updates / book\china`）。目标树现 71 项、49 支 BAT、根 20 支与生产**全部同哈希**，当前不构成缺口；但**一旦外部树被移走/改名/清理，NpcClient_ch3 与客户端更新（`updates`、`Launcher`）会立即失效**，而生产目录内没有这些内容的实体副本。
6. **"现在能不能启动 / 登录 / 游玩"——一律 NOT TESTED，不给 PASS。** 采集时刻服务端**全停**：10 类服务进程 0 个、11 个端口全 CLOSED（`E12`）。任务卡明令禁止启停，故只能判"静态依赖齐全"，不能判"能起来"。
7. **恢复动作建议 = 0 项（BAT 层面）**。可选的只有两项低风险文书/文案修正（改 `05b` 提示行、修/删失效桌面快捷方式），**均需另行授权**；不建议恢复 `10_频道进度监视.bat`（已退役、且云索引 200 B 的原件在现存任何副本中都找不到对应字节）。
8. **本轮生产零写入、零启停、零 BAT 执行**：未改/未建/未删 Production 任何文件，未运行任何 BAT/CMD，未启停任何服务，未动 ACL/数据库/计划任务/云盘，未触碰 `1111` / `123123`，未建测试服或隔离实例。

---

## 1. 范围、方法与口径

| 项 | 内容 |
|---|---|
| 检查目录 | `D:\G22_CENTER\01_Server\Production`（含子目录，`-Force`，遇权限目录跳过） |
| 只读额外读取 | ① 8 个 Junction 的目标树（判可达性与内容存在性）；② 05/03/04 的备份与仓库副本（判可恢复性）；③ 云索引快照（G22-450 已落盘的 CSV） |
| 文件清单 | `.bat` **49 支**（`.cmd` 0 支）；根 20 + 子目录 29；全部逐支 SHA256（`BAT_INVENTORY.csv`） |
| 引用解析 | 对根 23 个脚本（20 BAT + 3 PS1）正则抽取 `.bat/.cmd/.ps1/.exe` 引用，再逐项 `Test-Path`；对全子树做 `09_StopAll` 关键字扫描（`E04`/`E13`） |
| 历史口径 | 云盘索引 12-23 16:01 快照（80 条 Production 根级文件条目）↔ 现盘逐条存在性（沿用 G22-450 `E02/E03`，本轮**只复用其落盘数据，不重跑云索引查询**） |
| 可恢复口径 | 同名 + 同 SHA256 才算"可恢复原件"；同名不同哈希只能算"历史版本/备份件"；字节数与哈希都对不上的算"无法确认来源" |
| 只读保证 | 全程 `Get-ChildItem / Get-Content / Get-FileHash / Get-Acl / Test-Path / Get-ScheduledTask / sc query / Get-Process`；产物只写 `07_Deploy\G22-454` |

> 口径提醒：**"云索引里有、现盘没有" ≠ "被删" ≠ "现在缺"。** 本轮对每一项都给出证据来源与判定类别，证据不足一律 `BLOCKED` / `NOT TESTED`。

---

## 2. 现状盘点

### 2.1 生产根规模

| 项 | 值 | 证据 |
|---|---|---|
| 根顶层对象 | **71 项**（37 目录 + 34 文件） | `E01_prod_root_71.txt` |
| 根 BAT | **20 支**（合计 22,554 B） | `E01` / `BAT_INVENTORY.csv` |
| 根 PS1 | **3 支**（`_bind_affinity.ps1` 6,321 / `_start_all.ps1` 6,202 / `_start_login.ps1` 3,385） | `E01` |
| 全子树 BAT | **49 支**（根 20 + 子 29）；`.cmd` **0** | `E02_prod_bat_inventory.tsv` |
| 子目录 BAT 分布 | `_master\updates` 2（trash 旧件）、`LoginServer64 / GameServer64_ch1 / GameServer64_house / Coordinator64 / AuctionServer` 各 1 支「清空日志.bat」、`NpcClient_ch1/2/3/house` 各 3 支（client_dev、清空日志、[Development]ClientDevUpdate）、`Authenticator` install/uninstall 2、`RCSWork(Server)`/`RCSWork(Client)` install 各 1、`Redis-x64-3.2.100\start.bat`、`publish\start.bat`、`_logs\_probe_ch1.bat`、`网关\moint.bat`、`工具\删除服务.bat`、`wwwroot\web\fix-launcher.bat` | `E02` |

> 与 G22-453 的"51 支"对账：**51 = 49 + 2**。多出的 2 支是 `wwwroot\web\updates` 这个 **Junction**（指向 `D:\g22\_newshop\server\_master\updates`）里的 `启动_直连.bat` / `reset_client.bat`，它们与 `_master\updates\_trash_bat_20261130_102721\` 下的**同一批文件**，G22-453 递归时按两条路径各计一次。本轮去重口径为 **49**（`E03_junctions.txt` 第 7 行可证该 Junction 指向）。

### 2.2 生产根 20 支入口（全量，SHA256 见 `BAT_INVENTORY.csv`）

| # | 文件 | B | 作用 / 端口 | 优先级 | 仓库同哈希 |
|---|---|---|---|---|---|
| 1 | `00_一键启动全部.bat` | 239 | 开服总入口 → `_start_all.ps1` | P0 | ✅ |
| 2 | `01_数据服_XMLDB.bat` | 342 | 数据服 XMLDB :13001 | P0 | ✅ |
| 3 | `02_消息服_Messenger.bat` | 368 | 消息服 :8002 | P0 | ✅ |
| 4 | `03_认证服_Authenticator.bat` | 367 | 认证服 :15001 | P1 | ✅ |
| 5 | `04_登录服_LoginServer.bat` | 426 | 登录服 :21000 | P1 | ✅ |
| 6 | `04b_拍卖行_Auction.bat` | 479 | 拍卖行 :11700 | P0（协调服前置） | ✅ |
| 7 | `05_协调服_Coordinator.bat` | 399 | 协调服 :11110 | P0 | ✅ |
| 8 | `05b_商城_Redis_CashShop.bat` | 959 | Redis :8379 + CashShop :7189 | P3 | ✅ |
| 9 | `06_主频道_CH1.bat` | 479 | 主线 CH1 :21020/11022 | P0 | ✅ |
| 10 | `07_房屋服_HOUSE.bat` | 467 | 房屋服 :11031/11033 | P2 | ✅ |
| 11 | `08_NPC客端_CH1.bat` | 337 | NPC 客端 CH1 | P2 | ✅ |
| 12 | `08b_NPC客端_HOUSE.bat` | 354 | NPC 房客端（默认不启） | P3 | ✅ |
| 13 | `08c_NPC客端_CH2.bat` | 348 | NPC 客端 CH2 | P2 | ✅ |
| 14 | `08d_NPC客端_CH3.bat` | 348 | NPC 客端 CH3 | P2 | ✅ |
| 15 | `09_停止全部服务端.bat` | 384 | 停服总入口（taskkill 10 个进程） | P1 运维 | ✅ |
| 16 | `91_频道诊断_带控制台日志.bat` | 204 | CH1 前台诊断（退出即停服） | P3 工具 | ✅ |
| 17 | `93_diag_inner.bat` | 299 | 诊断执行体 | P3 工具 | ✅ |
| 18 | `99_绑定CPU核心.bat` | 210 | 按端口重绑核 | P3 | ✅ |
| 19 | `清空日志.bat` | 3,981 | 日志清理（**含删除动作**） | P3 危险 | ✅ |
| 20 | `Mabinogi_Server_Port_Rules.bat` | 6,230 | 30 条 `netsh advfirewall add`（一次性） | P3 危险 | ✅ |

`REPO_MATCH=True` 计 **20/20**（`E07_prod_vs_repo_hash.tsv`）；同名同哈希的其它副本全库共 **65 处**（每支 3–6 处，多在 `server_root`、`07_Deploy\G22-396/_verify`、`G22-397/_verify`、`03_Project_Memory\_backups`，见 `E11_recover_sources_20bat.tsv`）。

---

## 3. 缺失判定（三个独立口径，逐条给证据）

### 3.1 口径 A：相对云索引快照（12-23 16:01）

| 项 | 值 | 证据 |
|---|---|---|
| 云索引 Production 根级文件条目 | **80** | G22-450 `E02_cloud_root_index_47.csv`（80 行） |
| 其中 `.bat`（去重） | **21** | 同上 |
| 现盘根级 `.bat` | **20** | `E01` |
| 缺失 `.bat` | **1**：`10_频道进度监视.bat`（云索引 200 B） | G22-450 `E03` 第 1 行 |
| 缺失条目总数（根级） | **13**：1 × .bat + 9 × .zip + 2 × `.ps1.bak_*` + 1 × `Redis-x64-3.2.100.zip` | G22-450 `E03` |

结论：**BAT 层面缺口 = 1 支，且该 1 支是退役件**；13 项里其余 12 项是归档 ZIP 与 PS1 临时备份，均不在任何启动链上（`00/_start_all.ps1` 不引用 zip 或 .bak）。

### 3.2 口径 B：相对引用关系（"有没有被谁调用但文件不在"）

| 项 | 值 | 证据 |
|---|---|---|
| 根脚本解析出的 `.bat/.cmd/.ps1` 引用条目 | 9 条（去噪后） | `E04_refs_bat_ps1.txt` |
| 其中指向**不存在**文件 | **0** | 逐条 `Test-Path` |
| 指向**名称不符**（文案错） | **1**：`05b:25` → `09_StopAll.bat`（实际 `09_停止全部服务端.bat`，全库该名命中 0） | `E13_stop_refs.txt` |
| 根脚本引用 EXE | 13 个（去重），**全部存在**（`XMLDB / MabiMessengerServer / Authenticator_Console / LoginServer2 / Auction / Coordinator / GameServer(x64) / ClientD / redis-server / MabinogiCashShop`，另 `powershell.exe` 属系统件） | `E06_entry_exe_check.tsv` |
| 伪缺失排除 | `91_频道诊断...bat` 里的 `%~dp093_diag_inner.bat` 是 `%~dp0` + `93_diag_inner.bat` 的拼接（`dp0` 后直接跟数字 93），**不是**引用 `dp093_diag_inner.bat`；正则初扫会误报，已排除 | `E05_root_script_contents.txt` |

补充（非 BAT，但属"引用缺件"）：桌面快捷方式 `启动充值推送.lnk` → `D:\G22_PROJECT_MEMORY\tools\push_loop.ps1`，该文件**不存在**（`E08_shortcuts.txt`）。

### 3.3 口径 C：相对仓库与备份（"现役件有没有权威副本"）

| 项 | 值 | 证据 |
|---|---|---|
| 仓库 `server_root` 根 BAT | 20 支，与生产 **20/20 同哈希** | `E07` |
| 同名同哈希副本 | 65 处（20 支均 ≥3 处） | `E11` |
| 08_Original_Backups 里 `G22-330_repo_server_root_before\server_root` | 20 支，但**只有 3 支与现役同哈希**（`09_停止全部服务端`、`清空日志`、`Mabinogi_Server_Port_Rules`），其余 17 支是**迁移前旧版**（字节数均小于现役，如 `00` 227 vs 239） | §6 表 |
| 外部树 `D:\g22\_newshop\server` 根 BAT | 20 支，与生产 **20/20 同哈希** | §5.3 |

结论：现役 20 支的"原件"在仓库中**完全可复现**（同哈希），不依赖任何来源不明的文件。

---

## 4. 缺失原因与证据链

| 时间 | 事件 | 证据 |
|---|---|---|
| 2026-12-23 16:01 | 云盘建立索引快照，Production 根有 80 个文件条目（含 21 支 BAT） | G22-450 `E02` |
| 2026-12-23 21:05 | Production 根被大规模清空（47 项），发起者 **UNKNOWN**（四条排除线：无 `$R` 载荷、云盘 0 条 delete 事件、四根递归 0 命中、目标位全空；`fsutil usn readjournal` 非管理员 `Access is denied` → BLOCKED） | G22-447 `REPORT.md` |
| 2026-12-23 22:20:24 | **20 支 BAT 中的 18 支整批出现（mtime 一致）**；22:36:00 另 2 支（91 / 93） | 本轮 `E01` / `BAT_INVENTORY.csv` |
| 事后 | `10_频道进度监视.bat` **未回填**，但它在 11-30 已由 G22-330 `git mv` 退役到 `_deprecated`，不属"该补未补" | G22-330 归档 `08_Original_Backups\G22-330_repo_server_root_before`、仓库 `_deprecated` |

**判定分级**

- **已证实**：清空发生过；BAT 在 22:20 整批回填；现役 20 支与仓库同哈希；`10_频道进度监视` 属退役件。
- **推测（不给结论）**：回填的具体执行者与方式（手工复制 / 云盘恢复 / 脚本）——无直接日志，`BLOCKED`。
- **无法确认**：`10_频道进度监视.bat` 的**云索引原件**（200 B）与现存 4 个副本均不对应（现存 176 B ×3 同哈希 `2B33BFC7…`，178 B ×1 `F85594D6…`）→ 原件字节已不可得，只能"功能性重写"，而重写属于"擅自重写"，本轮不做。

---

## 5. 启动依赖关系与影响

### 5.1 实际启动链（以 `_start_all.ps1` 为唯一事实源）

```
00_一键启动全部.bat
  └─ powershell -File _start_all.ps1
       1) XMLDB.exe(13001)                       ── 等 13001
       2) _start_login.ps1 → LoginServer2.exe(21000) ── 最多重试 3 次；须先于协调服
       3) MabiMessengerServer.exe(8002)          ── 等 8002
       4) Authenticator_Console.exe(15001)       ── 等 15001
       5) Auction.exe(11700)                     ── 等 11700；须先于协调服
       6) Coordinator.exe(11110)                 ── 等 11110
       7) redis-server.exe(8379) + MabinogiCashShop.exe(7189)
       8) GameServer(x64).exe CH1(21020/11022)   ── 冷启动 8–10 分钟，不等端口
       9) GameServer(x64).exe HOUSE(11031/11033)
      10) 等 21020 且 11031 后：ClientD.exe ×3（ch1/ch2/ch3，各 6 s 间隔）
      11) _bind_affinity.ps1 按端口重绑核
```

关键前置约束（脚本注释里的历史修正，均已在位）：登录服必须早于协调服（否则协调服自杀）；拍卖行必须早于协调服；`setting:"file://…"` 必须单串传参（数组传参会把参数拆坏）。

### 5.2 逐项影响表（缺一支会怎样）

| 缺失项 | 优先级 | 缺了之后的具体后果 | 判定依据 |
|---|---|---|---|
| `00_一键启动全部.bat` | **P0 阻断启动** | 无统一开服入口；只能逐个双击 01→08d（人工排序易错，且顺序错会触发协调服自杀） | 脚本调用链 |
| `01_数据服_XMLDB.bat` | **P0** | 数据服不启 → 登录服首访库被拖住、21000 不开 → 全线不可登录 | `_start_login.ps1` 注释 CHG-20261208-006 |
| `02_消息服_Messenger.bat` | **P0** | 消息服不启，客户端登录后消息/好友链异常 | 启动顺序 + 端口 8002 |
| `04b_拍卖行_Auction.bat` | **P0** | 11700 不起 → 协调服启动即主动连 11700 失败 → 频道服连不上协调服而退出 | CHG-20261130-046 注释 |
| `05_协调服_Coordinator.bat` | **P0** | 频道服无法注册 → CH1/HOUSE 全退 | 启动顺序 |
| `06_主频道_CH1.bat` | **P0** | 无主线频道 → 能登录但进不去游戏 | 端口 21020 |
| `03_认证服_Authenticator.bat` | P1 影响登录 | 认证 15001 缺失 → 登录/认证流程失败 | 端口 15001 |
| `04_登录服_LoginServer.bat` | P1 影响登录 | 21000 不开 → 无法登录（且 NPC 客端全部无法连） | 端口 21000 |
| `09_停止全部服务端.bat` | P1 运维 | 无法"正常停服"，只能 taskkill 手工杀（易残留、易脏库） | 脚本内容 |
| `07_房屋服_HOUSE.bat` | P2 游戏功能 | 房屋频道 11031/11033 不可用 | 端口 |
| `08/08c/08d` | P2 游戏功能 | 对应 NPC 客端不起 → 对应区域 NPC 行为缺失（ch1/ch2/ch3 按账号分组） | CHG-20261206-031 注释 |
| `05b_商城…` | P3 | 商城网页/充值后端不可用，不影响开服与登录 | 端口 7189/8379 |
| `08b_NPC客端_HOUSE` | P3 | 默认 `$ENABLE_HOUSE_NPC=$false`，本就不启 | 脚本内开关 |
| `91/93/99` | P3 工具 | 诊断/绑核能力缺失，不影响启动 | 工具属性 |
| `清空日志.bat` / `Mabinogi_Server_Port_Rules.bat` | P3 危险 | 缺失不影响运行；**存在则误双击风险高**（删除日志 / 30 条防火墙规则） | 脚本内容 |
| `10_频道进度监视.bat`（已退役） | **P9 无影响** | 该功能已迁到 `调度器\g22_watchdog` 之外的计划任务/监控链，生产根无引用 | G22-330 |

### 5.3 Junction 单点依赖（新发现）

| Junction（Production 内） | 目标 | 目标可达 | 目标若消失的后果 |
|---|---|---|---|
| `NpcClient_ch3\{BlackCipher,ChinaIA,package,System}` | `D:\g22\_newshop\server\NpcClient_ch1\*` | ✅ | NPC ch3 客端起不来（资源缺失） |
| `wwwroot\web\updates` | `…\_master\updates` | ✅ | **客户端在线更新全断**（启动器拉不到补丁清单/文件） |
| `wwwroot\web\Launcher` | `…\_master\Launcher` | ✅ | 启动器自更新断 |
| `wwwroot\web\img`、`wwwroot\web\book\china` | `…\wwwroot\web\*` | ✅ | 网页图片/中国区页面 404 |

目标树现状（只读核对）：顶层 71 项、49 支 BAT、`.cmd` 0；根 20 支与生产 **20/20 同哈希**。**当前不构成缺口**，但它意味着"生产目录不完整自持"——这是恢复方案里必须写进风险的一条。

### 5.4 其它运维入口核对

| 入口 | 结论 | 证据 |
|---|---|---|
| 计划任务（G22* 共 10 条） | **0 条指向 `.bat`**：6 条 ps1、4 条 cmd（`run_backup.cmd`、`run_selfcheck.cmd`、`run_weekly.cmd`、`run_daily.cmd`），4 个 cmd 均存在 | `E10_g22_tasks_actions.tsv` |
| Windows 服务 | 遗留 `RCServer` 服务存在（STATE=1 STOPPED）；`工具\删除服务.bat` 会 `sc delete` 它及另外 3 个名字 → **误执行风险**，本轮不动 | `E09_services_raw.txt` / `E12` |
| 快捷方式 | Production 内 **0 个 `.lnk`**；桌面/开始菜单 33 个，其中 1 个失效（`push_loop.ps1`） | `E08_shortcuts.txt` |
| 回收站线索 | **BLOCKED**：`D:\$Recycle.Bin\S-1-5-18` 与 `C:\$Recycle.Bin\S-1-5-18` 均 `Access denied`（非管理员） | `E12` 同批采集 |

---

## 6. 可恢复原件清单、来源与哈希匹配

### 6.1 现役 20 支（全部可复现，无需恢复）

| 来源 | 支数 | 与现役哈希关系 | 定性 |
|---|---|---|---|
| `04_Repository\g22-ops\server_root`（Gitea 权威） | 20 | **20/20 完全相同** | **原件（权威副本）** |
| 同名同哈希散点（`G22-396/_verify`、`G22-397/_verify`、`03_Project_Memory\_backups` 等） | 65 处 | 全部相同 | **备份件（同哈希）** |
| `D:\g22\_newshop\server`（Junction 目标树） | 20 | **20/20 相同** | 备份件（同哈希，非独立介质） |
| `08_Original_Backups\G22-330_repo_server_root_before` | 20（另有 1 支退役件） | 仅 **3/20** 同哈希 | **历史版本（备份件，不可当原件回灌）** |

> 结论：任何一支现役 BAT 即使明天被误删，都能从 Gitea 仓库以**字节级同哈希**方式取回，恢复风险 = 低。**风险不在"找不回来"，而在"被悄悄改过"**——`AuthenticatedUsers:Modify` 权限使任何人可改写入口（G22-450 §6），故恢复时必须**比对哈希**而不是"看它在不在"。

### 6.2 退役件 `10_频道进度监视.bat`（唯一"缺失 BAT"）

| 来源 | 字节 | SHA256(前16) | 定性 |
|---|---|---|---|
| 云索引 12-23 16:01 | **200** | 无哈希（索引不含内容摘要） | **无法确认来源**（与下方任一副本都不等长） |
| `04_Repository\…\server_root\_deprecated\` | 176 | `2B33BFC7C3A421EC` | 退役时版本（备份件） |
| `08_Original_Backups\G22-330_repo_server_root_before\server_root\` | 176 | `2B33BFC7C3A421EC` | 同上（同哈希） |
| `08_Original_Backups\pre_migration_configs\` | 176 | `2B33BFC7C3A421EC` | 同上（同哈希） |
| `03_Project_Memory\_backups\20261130_npchouse_test\bat_pause_fix\` | 178 | `F85594D61AC0E9FC` | **另一版本**（含 pause 修正） |
| 生产根 | — | — | 不在位（已退役） |

**判定**：云索引记录的 200 B 原件在现存副本中**找不到对应字节**→ 若要"字节级还原原件"= **不可得（BLOCKED）**；若要"功能等价"，176 B 退役版即原始逻辑，但该功能已由其他链承担，**不建议恢复**（恢复=擅自新增未授权文件）。

---

## 7. 最小修复方案（本轮只出方案，不执行）

### 7.1 恢复优先级（按"缺了会怎样"排）

| 级别 | 项 | 结论 |
|---|---|---|
| **P0 阻断启动** | 00 / 01 / 02 / 04b / 05 / 06 | **无缺失**，无需动作 |
| **P1 影响登录** | 03 / 04（+ 09 运维） | 无缺失 |
| **P2 影响游戏功能** | 07 / 08 / 08c / 08d | 无缺失 |
| **P3 非关键工具** | 05b / 08b / 91 / 93 / 99 / 清空日志 / 端口规则 | 无缺失 |
| **P9 无影响** | 10_频道进度监视 | 缺失，退役件，**不建议恢复** |
| **文档/文案缺陷** | `05b:25` 提示错误名、桌面 `push_loop.ps1` 快捷方式失效 | 建议修（**需授权**） |

### 7.2 若获授权，最小修复步骤（两步，均为"改文案/改快捷方式"，不碰服务）

**FIX-1：`05b_商城_Redis_CashShop.bat` 第 25 行提示名纠正**

1. 备份：`Copy-Item` 到 `D:\G22_CENTER\08_Original_Backups\G22-454_before\05b_商城_Redis_CashShop.bat`（新建目录属写入，**须授权**）。
2. 记录改前 SHA256：`3821271A2A0CB317A9AA61D5E24DA3545EC55914399C8311A5BF018107963554`。
3. 仅把 `09_StopAll.bat` 改为 `09_停止全部服务端.bat`（**只改 echo 文案，不动逻辑**）。
4. 校验：`Get-FileHash` 记录新哈希；`Select-String` 确认全库再无名不符引用。
5. 同步：同步到 `04_Repository\g22-ops\server_root`，`git commit` + 新 tag（不改历史）。

**FIX-2：失效桌面快捷方式**

1. 确认 `push_loop.ps1` 是否被迁走：全盘搜同名（本轮只查了目标路径，未全盘搜）→ 若找到，改指向；若找不到，**删除快捷方式**（属用户桌面文件删除，**必须逐项授权**）。
2. 记录删除前 `.lnk` 的 SHA256 与内容（`TargetPath` / `Arguments` 已取证于 `E08`）。

### 7.3 明确不做（本轮与未授权前）

不恢复 `10_频道进度监视.bat`；不改 20 支现役 BAT；不修 ACL；不删 `工具\删除服务.bat` / `网关\moint.bat` / `清空日志.bat` / 端口规则 BAT；不动 Junction；不动外部树 `D:\g22\_newshop\server`。

---

## 8. 逐项回滚方案

| 动作 | 回滚方式 | 校验 |
|---|---|---|
| FIX-1 改 `05b` | 用 `08_Original_Backups\G22-454_before\05b…bat` 覆盖回原字节，`Get-FileHash` 必须回到 `3821271A…` | 哈希等于改前值 + `git revert` 仓库侧 |
| FIX-2 改/删快捷方式 | 按 `E08` 记录的 TargetPath / Arguments 重建 `.lnk` | 重建后 `.lnk` 指向与原目标一致 |
| 任何误恢复的退役件 | `Remove-Item -LiteralPath <文件>`（仅限本轮新增的、经授权的文件） | 生产根回到 71 项、根 BAT 回到 20 支 |
| 仓库侧 | **普通 `git revert`**，不使用 `reset --hard` / `push --force` / `tag -f` | 三端 main 一致、旧 tag 不动 |

---

## 9. 未做 / 未测（NOT TESTED / BLOCKED 清单）

| 项 | 状态 | 原因 |
|---|---|---|
| 实际启动服务、能否登录、能否游玩 | **NOT TESTED** | 任务卡禁止启停；采集时进程 0、端口 0（`E12`） |
| 运行期端口连通性、客户端实连 | **NOT TESTED** | 同上 |
| 回收站内是否曾有这些 BAT | **BLOCKED** | 非管理员，`$Recycle.Bin\S-1-5-18` Access denied |
| 12-23 21:05 清空的发起者 | **BLOCKED**（沿用 G22-447） | `usn readjournal` 需管理员 |
| 母本 RAR / ZIP 归档内部是否含对应 BAT | **NOT TESTED** | 需解 9 GB 多卷归档，本轮判定"无必要"（现役件已 20/20 同哈希可复现），未做 |
| 云索引原件（200 B）的字节级还原 | **BLOCKED** | 索引不含内容摘要，现存副本均不等长 |
| 外部树 `D:\g22\_newshop\server` 是否为"另一套在跑的服务端" | **NOT TESTED** | 读取权限内只能看文件；进程为 0，无法判定其用途 |

---

## 10. 门禁与 Git 回执

见 `CHECK.log`：`CHECK RUN`（51 断言）、`SELFCHECK RUN`、`SEAL`、`GIT RECEIPT` 四段，均记录真实执行时点、HEAD 与退出码。三端（本地 / Gitea / GitHub）与 GitHub API 旁证同值，细节以日志末段为准。

## 11. 边界声明

本轮**只读**：未部署、未执行任何 BAT/CMD、未启停服务、未写/删/改 Production 任何文件、未改 ACL/数据库/计划任务、未启动或登录天翼云盘、未建测试服或隔离实例、未触碰 `1111` / `123123`、未进入 G22-455 或任何恢复实施。
