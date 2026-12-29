# G22-463 AUCTION_COORDINATOR_REVIEW
## NPC.xml / Production.xml / ItemDropType.xml 三表读者矩阵（结论：**不批准整体同步**）

**任务性质**：只读调查。任务卡裁定"不批准整体同步"，本文件回答的核心问题是：**Coordinator / AuctionServer 是否真的读这三张表**。

---

## 1. 三表在各进程实例下的现状

### 1.1 `NPC.xml`

| 实例 | 大小 | SHA256 | mtime |
|---|---|---|---|
| `GameServer64_ch1` | 4,305,540 | `456B33A6…F796B5EE` | 2026-12-27 12:20:32 |
| `GameServer64_house` | 4,305,536 | `81F5067B…A3AFA6A019F` | 2026-12-27 12:56:02 |
| `AuctionServer` = `Coordinator64` | 4,193,470 | `6E97F1DD…C8C5F52D` | 2025-09-03 18:21:04 |
| `LoginServer64` | 4,307,088 | `C6053AE7…01BE5D50` | — |
| `NpcClient_ch1/ch2/ch3/house` | 4,303,984 | `D9192280…83D1F972` | 2026-12-15 20:46 |

### 1.2 `Production.xml`

| 实例 | 大小 | SHA256 | mtime |
|---|---|---|---|
| `GameServer64_ch1` / `GameServer64_house` / `LoginServer64` | 1,638,120 | `A78F7531…D5067191` | — |
| `AuctionServer` = `Coordinator64`，以及 `NpcClient` 四台 | 1,630,930 | `FB64290E…DA0CA1A` | 2025-08-25 16:04:27 |

### 1.3 `ItemDropType.xml`

| 实例 | 大小 | SHA256 | mtime |
|---|---|---|---|
| `GameServer64_ch1` / `GameServer64_house`，以及 `NpcClient` 四台 | 849,460 | `BB6B9E9B…FB07D997` | 2026-12-02 18:51:45 |
| `AuctionServer` = `Coordinator64` | 849,262 | `C34D7950…ED13FF3` | 2025-08-30 00:56:00 |
| `LoginServer64` | 795,418 | `5503F160…54113E237` | — |

### 1.4 附：拍卖专用表

| 表 | 覆盖 | 大小 / 哈希 |
|---|---|---|
| `MabiAuctionCategory.xml` | 全部进程同哈希 | 19,966 / `B27A893B…B5345DE`（2019-08-23） |
| `MabiAuctionSearchOption.xml` | 仅 GS 侧可见（工具按 >10KB 过滤未列出 Auction/Coordinator 侧） | 8,824 |

## 2. 二进制层"谁在读"——字符串证据

对 8 个进程目录的 DLL/EXE 做 UTF-16 与 ASCII 双编码的路径字符串检索（`BINARY_STRINGS_READERS.txt`）：

| 表 | 出现该表名的二进制 | 归属进程 | 判定 |
|---|---|---|---|
| `NPC.xml` | `GameSystemD64.dll`（`data/db/NPC.xml`）、`PleioneD.dll`（`npcdata/npcgroup/npc/NPC.xml`） | **仅 GameServer 两服与 NpcClient 四台** | **Coordinator / AuctionServer 侧无读取证据** |
| `ItemDropType.xml` | `StandardD64.dll`：`STD : CItemDropMgr::CItemDropMgr()` → `Loading ItemDropType` / `Failed while loading ItemDropType` | `StandardD64.dll` 在 **Coordinator64、AuctionServer、GS ch1/house、LoginServer64 全部存在** | **Coordinator 确实加载 ItemDropType（有管理器构造与加载日志串）** |
| `MabiAuctionCategory.xml` / `MabiAuctionSearchOption.xml` | `StandardD64.dll`：`code.standard.MabiAuctionMgr` + `data/db/MabiAuctionCategory.xml`、`data/db/MabiAuctionSearchOption.xml`；`Auction.exe` 含 `CMabiAuctionMgr` 符号；`Coordinator.exe` 含 `StartUp@CMabiAuctionMgr@core` | Auction + **Coordinator** | **两进程均涉拍卖表；Coordinator 显式调用 `StartUp`** |
| `Production.xml` | `PleioneD.dll`：`LoadProduction` / `data/db/Production`；`StandardD64.dll`：`CProductionMgr` | NpcClient（PleioneD）、其余（Standard） | 读取方不只 GS；Coordinator 侧有 `CProductionMgr` 管理器符号 |

## 3. 结论：为什么"不批准整体同步"是对的

1. **NPC.xml 同步是"低收益、有风险"**：`Coordinator` / `AuctionServer` 的二进制里没有 NPC.xml 路径串（只有 `StandardD64.dll` 存在，而 Standard 不含该串），说明这两个进程**不加载** NPC.xml；把 GS 侧 12-27 改动同步过去，收益为零。反过来，`GS ch1`(4,305,540) 与 `GS house`(4,305,536) **差 4 字节**，这才是需要单独审的议题（属 G22-431B 的延续），不能混在"三表同步"里做。
2. **ItemDropType.xml 同步会实质影响 Coordinator**：`CItemDropMgr` 在 `StandardD64.dll` 里且有明确的 `Loading ItemDropType` / 失败日志串，Coordinator 侧现役件（849,262 / 2025-08-30）比 GS 侧（849,460 / 2026-12-02）**旧 198 字节**。同步 = 改变 Coordinator 的掉落管理内存表 → 影响面未量化（Coordinator 是否把该表用于跨服掉落/活动掉落，本轮未证明）。
3. **拍卖两表**：`Coordinator.exe` 里有 `StartUp@CMabiAuctionMgr`，说明 Coordinator 也会初始化拍卖管理器；`MabiAuctionCategory/SearchOption` 全进程同哈希，目前**没有差异**，不构成"待同步"项。
4. **Production.xml**：Auction/Coordinator/NpcClient 一侧（1,630,930 / 2025-08-25）与 GS/Login 一侧（1,638,120）不同哈希，差 7,190 字节；`CProductionMgr` 在 Standard 中存在，但本轮**未证明** Coordinator 会读该文件（只证明了管理器类存在）。属"证据不足"，不能凭类名推断为"必须同步"。

> 一句话：三表里**只有 ItemDropType 有明确的 Coordinator 读取证据**，其余两张在 Coordinator 侧要么无读取证据（NPC.xml），要么只有管理器符号（Production）。在这种情况下做"整体同步" = 把无收益的和风险未量化的改动捆在一起推，不符合任务卡的保守口径。

## 4. 建议的下一步（待授权，不在本轮执行）

| 表 | 建议 | 前置条件 |
|---|---|---|
| `NPC.xml` | **不动**。GS ch1/house 的 4 字节差异单独立项（G22-431B 延续） | 先定位这 4 字节是什么字段 |
| `Production.xml` | **暂缓**。先查 Coordinator 是否在启动日志里出现 production 相关加载行 | 需要一次有日志的启动（本轮禁启停，故挂起） |
| `ItemDropType.xml` | **可评估单表同步**，但必须先量化"Coordinator 用该表做什么" | 需反汇编 `CItemDropMgr` 的调用方，证明 Coordinator 侧用途 |

## 5. 未做的事（边界声明）

- 未修改任何 `NPC.xml` / `Production.xml` / `ItemDropType.xml` / 拍卖表（7 个进程目录全部未触碰）。
- 未启停服务；未做"同步后观察"的实验。
- 未对 `StandardD64.dll` 做反汇编，仅做字符串定位；因此"Coordinator 会读 ItemDropType"依据的是**管理器构造函数 + 加载/失败日志串存在于 Coordinator 的 DLL 中**，属强旁证而非执行路径证明。
