# G22-260 ｜ ItemDB 多服务进程实际加载路径核实与最小同步

- 日期：2026-12-23
- 承接：G22-259 报告 §9「E 类：itemdb 多副本未同步」与 `TODO-20261223-013`
- 验证等级：**E1（静态：配置 + 启动链 + 二进制代码常量与导入表）**
- 正式环境修改：**0 字节**（本轮纯只读；未启停服务，未改任何文件）
- 结论编号：`D-20261223-011`

---

## 一、结论先行

1. **AuctionServer 的 itemdb 不是"读自己那份 Pawn 副本"的证据并不成立，而是"读 ch1 那份修复版"**：Auction.exe 从 `ServerInfo.ini` 读取 `[PATH] ASSET`（指向 `GameServer64_ch1\data`），并把该路径作为资源查找路径注入 esl 虚拟文件系统（`CFileSystem::AddLookupPath`）；itemdb 本身以**相对路径常量** `data/db/ItemDB.xml` 经该文件系统加载。⇒ 命中 `GameServer64_ch1\data\db\itemdb.xml`（`94B0E7FC…58C021`，92392 = `Eweca's Cristal Ball`）。
2. **Coordinator64 同理**，`[PATH] ASSET` 亦指向 ch1，自有副本不参与运行链。
3. **B 类（已确认加载且仍是旧 Pawn）= 0** ⇒ **无可执行的最小同步项**，本轮正式环境修改 0 是正确结果，不是漏做。
4. **拍卖行"显示 Pawn"这一担忧需要拆开看**：拍卖行的物品名由**客户端** itemdb 渲染，服务端 itemdb 只决定记录有效性、分类、价格与堆叠；服务端根本不"显示"名字。因此即使服务端用 Pawn 占位，也不会表现为拍卖行里看到 "Pawn"。
5. 历史档案 `L13721` 中「日志亦证 Auction 只加载 ItemDB/Race/拍卖表」的表述**属于表述过头**：G22-061 报告自述为 E1（静态），当时并无原始日志文件留存。本轮以代码级证据替代，并在档案中更正措辞。

---

## 二、九份副本实测基线（本轮重算，与 G22-259 一致）

| # | 进程组件 | 相对路径 | 字节 | SHA256 | 92392 `Text_Name0` |
|---|---|---|---|---|---|
| 1 | GameServer ch1 | `GameServer64_ch1\data\db\itemdb.xml` | 44,076,995 | `94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021` | Eweca's Cristal Ball |
| 2 | GameServer house | `GameServer64_house\data\db\itemdb.xml` | 44,076,995 | `94B0E7FC…58C021`（与 #1 完全相同） | Eweca's Cristal Ball |
| 3 | AuctionServer | `AuctionServer\data\db\itemdb.xml` | 44,077,279 | `3E0C39F3525A5A8AEAB96FF91B1341A4703625D7010E7C95F915CFFCC2E837AD` | Pawn |
| 4 | Coordinator64 | `Coordinator64\data\db\itemdb.xml` | 44,077,279 | `3E0C39F3…E837AD`（与 #3 同） | Pawn |
| 5 | NpcClient_ch1 | `NpcClient_ch1\data\db\itemdb.xml` | 44,077,279 | `3E0C39F3…E837AD`（同） | Pawn |
| 6 | NpcClient_ch2 | `NpcClient_ch2\data\db\itemdb.xml` | 44,077,279 | `3E0C39F3…E837AD`（同） | Pawn |
| 7 | NpcClient_ch3 | `NpcClient_ch3\data\db\itemdb.xml` | 44,077,279 | `3E0C39F3…E837AD`（同） | Pawn |
| 8 | NpcClient_house | `NpcClient_house\data\db\itemdb.xml` | 44,077,372 | `8560211C81E4B728DEF78553A480FD837FC59E9CBA9E3BE93469CE4CB96965D6` | Pawn |
| 9 | publish（商城 Web） | `publish\itemdb.xml` | 44,077,372 | `8560211C…6965D6`（= 官方发行包原件） | Pawn |

> #8、#9 的 SHA256 与官方发行包内 `itemdb.xml` 原件**完全一致**，即这两份从未被任何私服修复动过。

---

## 三、加载关系取证（三层分离）

任务书要求区分：配置指定路径 / 程序解析路径 / 运行期实际读取路径。本轮三层的取证结果：

### 3.1 第一层：启动参数与工作目录（配置层）

启动脚本（`D:\g22\_newshop\server\*.bat`）全部采用「先切目录、再起进程」：

| 脚本 | 工作目录（`cd /d`） | 命令行 |
|---|---|---|
| `04b_拍卖行_Auction.bat` | `D:\g22\_newshop\server\AuctionServer` | `Auction.exe setting:"file://data/features.xml=Regular, China"` |
| `05_协调服_Coordinator.bat` | `...\Coordinator64` | `Coordinator.exe setting:"file://data/features.xml=Regular, China"` |
| `08_NPC客端_CH1.bat` | `...\NpcClient_ch1` | `ClientD.exe code:1215 ... render:no setting:"file://data/features.xml=Regular, China"` |
| `06_主频道_CH1.bat` | `...\GameServer64_ch1` | `GameServer(x64).exe setting:"file://data/features.xml=Regular, China"` |
| `07_房屋服_HOUSE.bat` | `...\GameServer64_house` | 同上 |

⇒ 进程 CWD = 各自目录；`data/features.xml` 是相对 CWD 的路径。

### 3.2 第二层：`ServerInfo.ini` 的资源根

| 进程 | `[PATH] ASSET` | 该路径是否存在 |
|---|---|---|
| AuctionServer | `D:\g22\_newshop\server\GameServer64_ch1\data` | 是 |
| Coordinator64 | `D:\g22\_newshop\server\GameServer64_ch1\data` | 是 |
| GameServer64_ch1 | `...\GameServer64_ch1\data`（自身） | 是 |
| GameServer64_house | `...\GameServer64_house\data`（自身） | 是 |
| LoginServer64 | `D:\mabinogi\dev\release\asset`（不存在，历史遗留） | 否 |

`ASSET` 是 `[PATH]` 段下的**唯一**一项，即每个进程只有一个资源根配置项。

### 3.3 第三层：程序代码里的实际解析方式（本轮核心证据）

**(a) 谁读 ASSET**
`Auction.exe` 导入 `KERNEL32!GetPrivateProfileStringW / GetPrivateProfileIntW`（PE 导入表实证），`ASSET` 出现在其 ini 键名常量表中（与 `LOCALE`、`WORKER_COUNT`、`PATH`、`DATABASE_PORT` 并列）。⇒ Auction 确实会去解析 `[PATH] ASSET`。

**(b) ASSET 被用来干什么**
`Auction.exe` 导入 `ESLD64.dll` 的下列符号（PE 导入表实证）：

```
?AddLookupPath@CFileSystem@esl@@QEAAXAEBV?$CStringT...@2@_N@Z            // 追加资源查找路径
?GetStartingDirectory@CFileSystem@esl@@QEBA?BV?$CStringT...@2@XZ         // 取起始目录
?MountAllPackageFilesImmediate@CFileSystem@esl@@QEAAX...@Z               // 挂载全部 pack
?EnableFileLoadingPolicy / ?SetFileLoadingPolicy                         // 文件加载策略
```

`AddLookupPath(path, bool)` 就是把一个磁盘目录注册进 esl 虚拟文件系统的查找表。`ASSET` 是 Auction 侧唯一的路径型 ini 项，其用途只能是注入该查找表。

**(c) itemdb 走哪个路径字符串**
`StandardD64.dll` 中存在 UTF-16 常量 **`data/db/ItemDB.xml`**（文件偏移 13,845,456，VA `0x180D355D0`），在 `.text` 中有 **7 处 `lea rdx,[rip+…]` 引用**（`0x1800B6052`、`0x1800B61AF`、`0x1800B6C6D`、`0x1800B9526`、`0x1800BB10D` 等）。同族常量还有 `data/db/SittingProp.xml`、`data/db/action`、`data/db/Coupon`、`data/db/GameQuest`、`data/db/SmartContent*_%s.xml` 等。

关键特征：
- 路径**不带盘符**、**不带 `%s` 根前缀拼接格式串**（全库检索 `%s` 且含 `data`/`.xml` 的格式串，无一是根路径拼接）；
- 数据读写统一走 `esl::CFileSystem::Load / LoadImmediate` + `esl::CFile::Open`（`StandardD64.dll` 导入表实证），即**虚拟文件系统按查找表解析相对路径**，不是 `fopen` 相对 CWD。

**(d) 结构旁证**
`AuctionServer` 全目录 766 个文件，`data\` 下**只有 `db`/`local`/`script` 三个子目录，没有 `world`**；`Coordinator64` 481 个文件；对照 `GameServer64_ch1` 89,236 个文件。⇒ Auction/Coordinator 在架构上就不是独立数据根，它们的 `world` 等大件必须由 `ASSET` 指向的 ch1 提供。若 `ASSET` 不参与解析，这两份配置既无用、其 data 残缺也无法启动。

### 3.4 推理链闭合

```
itemdb 用相对路径 data/db/ItemDB.xml（StandardD64 常量，7 处引用，无盘符）
        ↓ 经 esl 虚拟文件系统解析
解析根 = 查找表（AddLookupPath 注入）+ starting directory
        ↓ Auction.exe 读 [PATH] ASSET 并注入查找表
ASSET = D:\...\GameServer64_ch1\data
        ↓ 拼相对路径
D:\...\GameServer64_ch1\data\db\itemdb.xml  →  全修复版（92392 = Eweca's Cristal Ball）
```

⇒ **AuctionServer / Coordinator64 不读自身目录下的 Pawn 副本。**

---

## 四、残余不确定性（必须写清，不冒充实测）

1. `AddLookupPath` 的**查找顺序与 CWD 的相对优先级**未能静态定序：`GetPrivateProfileStringW` 与 `AddLookupPath` 的 IAT 引用点在 `.text` 中未定位到直接调用点（Linux 侧 `capstone` 线性扫描 78,995 条指令，0 命中，疑经内联 thunk 或间接 `call reg`）。因此「ch1 优先于 CWD」属**强推断**，不是定序实测。
2. **未取得运行期文件句柄 / 文件访问事件**：本轮实测服务端进程为空（`Get-Process` 无 Auction/Coordinator/GameServer/ClientD），任务书禁止启停服务，故 E0/E2 级验证未做。
3. 因此第 3.4 节的链路等级为 **E1（静态代码级）**，满足任务书「核查证据允许用……程序代码中的 ItemDB 加载逻辑」的取证口径，但不等于实机观测。

**开服时一次性确认的方法（下次有运行窗口再执行，本轮未做）：**
```powershell
# 服务起好后，查 Auction.exe 实际打开的文件句柄
Get-Process Auction | Select-Object -ExpandProperty Modules | Out-Null
# 用 Sysinternals handle64.exe（若已装）：
# handle64.exe -p <Auction PID> | Select-String itemdb
```
或 Procmon 过滤 `Process Name is Auction.exe` + `Path contains itemdb`。

---

## 五、A/B/C/D 分类表

| 类别 | 定义 | 本轮命中 | 说明 |
|---|---|---|---|
| **A** | 已确认在运行链上加载，且数据正确 | **2 项**：ch1、house | 均为 `94B0E7FC…`（itemfix+commentfix 全做），92392/92393–92396/93848/50100950/60010031 全部为客户端真值 |
| **B** | 已确认加载，但仍是旧 Pawn | **0 项** | 无同步项 |
| **C** | 不参与运行链 | **7 项**：AuctionServer、Coordinator64、NpcClient_ch1、NpcClient_ch2、NpcClient_ch3、NpcClient_house、publish | 逐项理由见下表 |
| **D** | 加载关系无法确定 | **0 项**（但有 1 条残余不确定性，见第四节） | — |

### C 类逐项理由

| 副本 | 理由 |
|---|---|
| `AuctionServer\data\db\itemdb.xml` | `[PATH] ASSET` → ch1\data；Auction 只有一个资源根配置项，且导入 `AddLookupPath` 注入该根。自有副本为发行包残留（`data\` 无 `world`，非独立数据根） |
| `Coordinator64\data\db\itemdb.xml` | 同上，`ASSET` → ch1；G22-061 已记载其不加载副本类数据表 |
| `NpcClient_ch1/ch2/ch3` | headless（`render:no` + `code:1215`），不显示道具、不制作、不持有物品；itemdb 仅可能用于 NPC 侧属性判断，不进入任何面向玩家的展示路径 |
| `NpcClient_house` | 组件被 `$ENABLE_HOUSE_NPC=false` 禁用，进程不启动 |
| `publish\itemdb.xml` | Web 商城（CashShop/Redis 侧）数据，不经任何服务端进程的 itemdb 加载链；且字节 = 官方原件 |

---

## 六、关于「拍卖行显示异常」的正解

任务书把「确认 AuctionServer 是否在用旧版 Pawn 导致拍卖行显示异常」列为重点。核实后需要纠正提问前提：

- **服务端 itemdb 不承载"显示"**。拍卖行界面上的物品名、图标、描述由**客户端** itemdb（`pack20250523.pack1` 内 UTF-16 版，39,708 ID）渲染。
- 服务端 itemdb 决定的是：物品记录是否存在、`Category`/`Attr_ActionFlag`/`Bundle_Max`/`Price_Buy` 等业务字段（登记、定价、堆叠、可否上架）。
- 因此**「服务端 92392 是 Pawn」不会让玩家在拍卖行看到 "Pawn"**。真正会出问题的是「登记失败 / 上架被拒 / 堆叠数不对」这类业务异常。
- 且 Auction 实际读的是 ch1 全修复版，业务字段已是客户端真值，这条风险也不成立。

若日后玩家反馈拍卖行异常，排查顺序应为：客户端 itemdb（是否被启动器覆盖，见 `BUG-20261223-002`）→ Auction 的 MySQL 拍卖表 → 服务端 itemdb 字段，而不是先怀疑 Pawn 占位。

---

## 七、修复建议

**无安全修复项（B = 0）**，理由：

1. 没有一份"被加载且仍是 Pawn"的副本；
2. 把 C 类副本（Auction/Coordinator/NpcClient×4/publish）改成修复版**零收益**（不被加载），且违反「不改不参与运行链的文件」；
3. 删除这些副本属破坏性操作，收益为 0，不做；
4. 唯一有意义的待办是第四节的**运行期一次性确认**，属观测不属修复。

⇒ `TODO-20261223-013` 定性为「已核实、无需同步」，转为观测项保留（下次开服顺手确认一次即可关闭）。

---

## 八、本轮统计

| 项 | 值 |
|---|---|
| 正式环境文件修改 | **0 字节 / 0 文件** |
| 服务启停 | 无（进程实测为空，未启未停） |
| 数据库改动 | 无 |
| 客户端 pack 改动 | 无 |
| 新增只读取证脚本 | `D:\RE_Tools\_out\g260_*.py`（9 个，仅本地，不入 hash 台账） |
| 新增交付 | 本报告 + `G22-260_itemdb副本分类_20261223.csv` |

---

## 九、方法论沉淀（下轮直接复用）

1. **判断洛奇组件读哪份数据，看三个锚点**：`bat` 的 `cd /d` 工作目录 → `ServerInfo.ini [PATH] ASSET` → 二进制里的路径常量是否带盘符。
2. **带盘符 = 绝对路径写死**（如 `D:\mabinogi\dev\release\asset`）；**不带盘符 + 虚拟文件系统导入 = 走查找表**，此时 ASSET 才有效。
3. `Auction.exe` / `Coordinator.exe` 只导入 `GetPrivateProfileStringW`，**不导入 `SetCurrentDirectoryW`** ⇒ 它们不会改 CWD，相对路径的根只能来自查找表注入，不能来自"运行时切目录"。
4. 不要把「目录里躺着某文件的旧版本」当成「运行时会读它」——`data\` 缺 `world` 这类结构残缺，反而是"该目录不是独立数据根"的强证据。
5. 静态反汇编定位 IAT 调用点有失败率（内联 thunk / 间接调用）；拿不到时按任务书归 D 或标注残余不确定性，**不要用推断冒充实测**。
