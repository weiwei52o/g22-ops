# G22-265 GM 面板 E0 实机验证与负 bundle 运行期根因捕获

- 任务号：G22-265
- 执行日期：2026-12-23
- 执行环境：DESKTOP-IAI62H7（Windows），正式环境 `D:\g22\_newshop\server`，DB `.\SQLEXPRESS / mabinogi`
- 基线：Git `8bb72fb`（[G22-264]），HEAD == origin/main，工作区干净
- **正式环境改动：0**（本轮全部只读取证，未启停服务、未改 DB、未改脚本/DLL、未改角色物品）

---

## 〇、结论先行

| 项 | 结果 |
|---|---|
| E0 测试 A（授权账号只读输出） | **未执行** —— 服务端全部未运行，无运行窗口；且必须由真人在客户端使用道具 |
| E0 测试 B（未授权账号被拒） | **未执行，且发现设计障碍** —— 全库仅幽幽宝宝持有 class 50002003 共 1 件，非授权账号没有该道具；任务书禁止发道具/改其他角色，故无法做对照 |
| E0 测试 C（高风险不可达） | **静态已证**（gmpanel 在 GameServer64_ch1 无挂载；新入口全文无 5 类高风险 API），运行期未验证 |
| T1 负 bundle 根因 | **静态已闭环到 DB 层**：DB 不设防、负值来自服务端内存；并查明「12-14 删除后又出现」的确切机制。C++ 具体函数仍未定位（需在线） |
| 过期回收核对 | **已完成**（字符串级证据支持"只扫背包、装备栏不入回收"） |

---

## 一、前置核对（已完成）

| 项 | 值 |
|---|---|
| GameServer64_ch1 / GameSystemD64 / Coordinator64 / NpcClient64 / LoginServer64 / AuctionServer / MessengerServer / redis-server | **全部 stopped** |
| 端口 21020 / 11022 / 11110 / 15001 / 8002 / 6379 / 11000 / 11001 | **全部无监听** |
| `gmpanel.mint` | 69,128 B，SHA256 `3C31A60A6A6C5B5B2BF921D55760D754CD2D880FEA257920EBFD2EB5D39FA806`（与 G22-264 一致） |
| `Event\Item\item50002003.mint` | 2,840 B，SHA256 `E8F2A81C5AEBA884CAD861B9AA369259156DADC2924BFDA956A40376E5A9D7E5`（与 G22-264 一致） |
| `account_meta` G22GM | `<受保护账号> / G22GM / b / true` 唯一一行 |
| 三件钱袋 | `bundle=0` 保持，其余字段未变（`update_time` 仍为 12-19/12-21/12-22） |
| 四件萌新套装 | 未动：pocket 5/6/7/8，`expiration=1766905360`，durability 49681~49841 |

> 结论：G22-264 的全部改动在磁盘与 DB 上**原样保持**，无漂移。

---

## 二、E0 未执行的原因与必须由你决策的两点

### 2.1 硬阻塞：没有运行窗口

任务书要求"利用一次正式服务器运行窗口"，并明令"不擅自启停服务""只在用户确认的正式服务器窗口操作"。实测服务端 8 个进程全部未运行、8 个端口无监听。**我没有启动任何服务**。

即使开服，E0 测试 A 也必须由**真人在客户端**使用 50002003 —— 本机是 QEMU 虚拟机、无独立显卡（SKILL §46.9 / 铁律 11），跑不了客户端，历史已实测 errorCode:(18)。

### 2.2 设计障碍：测试 B 物理上做不出来

```
SELECT class, COUNT(*) FROM CharItemSmall WHERE class=50002003  → 1
明细：id=4503599627935496（幽幽宝宝）itemID=22518867459900001 pocketid=72 bundle=1
SELECT COUNT(*) FROM CharItemLarge WHERE class=50002003         → 0
```

全库只有幽幽宝宝一件。非授权账号**手里没有这个道具**，就无从"使用相同道具被拒绝"。
而任务书同时禁止"修改其他角色物品"、禁止"擅自创建新账号"、禁止扩大 GM 授权。

→ 三条约束互斥。可选出路（需你选一个）：
- **方案 B1**：向一个既有非授权角色发放 1 件 50002003（属 `AddItemEx`，需你明确授权 + 记录实例ID），测完用 `CharItemDelete_Small` 走正规删除
- **方案 B2**：不做测试 B，改为"临时把 `<受保护账号>` 的 G22GM 行移出 → 用幽幽宝宝使用 → 观察到拒绝日志 → 立即恢复"（改的是授权数据，仍是写操作，需你授权；风险最小、不需发道具）
- **方案 B3**：接受测试 B 缺失，仅以代码路径 + 静态证据交付（最保守，但验收项不完整）

---

## 三、T1 负 bundle 根因：DB 层已闭环

### 3.1 新增关键证据：负值不止一个角色

| 角色 | 账号 | itemID | class | pocket | bundle | update_time |
|---|---|---|---|---|---|---|
| 幽幽宝宝 | <受保护账号> | 22518867450760180 | 2006 | 2 | 0（G22-264 已修，原 −15998） | 2026-12-22 21:54:33.847 |
| 幽幽宝宝 | <受保护账号> | 22518867451115776 | 2030 | 2 | 0（原 −15536） | 2026-12-19 22:27:22.760 |
| 幽幽宝宝 | <受保护账号> | 22518867453312172 | 2006 | 2 | 0（原 −29160） | 2026-12-21 18:51:03.880 |
| **柠檬** | **9001** | **22518867450731530** | **2101** | 2 | **−31721（未修，本轮禁改他人）** | **2026-12-05 23:09:18.730** |

- 四条全部 `price=9800`、`sellingprice=4900`、`flag=1` → **同一类"钱袋"物品**
- class 2006 / 2030 / 2101 都是钱袋系
- 柠檬那条比幽幽宝宝最早的一条还早 14 天

→ **这不是单角色数据异常，是钱袋类物品的通用扣减路径缺下限**。单角色异常假设**已被否定**。

### 3.2 DB 层完全不设防（存储过程全文已取回）

`CharItemUpdate_Small` / `CharItemSelfUpdate_Small` / `CharItemCheckedUpdate_Small` / `CharItemUpdate_Large` / `CharItemSelfUpdate_Large` 五个 sp（全文见 `D:\G22_DIAG\audit\g265_item_sp_body.txt`）：

- 参数 `@bundle smallint`，函数体内一律直接 `set [CharItemSmall].[bundle]=@bundle` / `[CharItemLarge].[bundle]=@bundle`
- **全文没有任何 `IF @bundle < 0` 校验、没有 RAISERROR、没有钳制**
- `CharItemSmall` 只有 2 个 DEFAULT 约束（`DF_CharItemSmall_itemLoc`、`DF_CharItemSmall_sellingprice`），**无 CHECK 约束**
- `bundle` 列类型 `smallint`，范围 −32768..32767，**无默认值**
- 全库唯一触发器 `trg_itemidpool_never_decrease`，只作用在 `itemidpool.count`，与物品行无关

→ **DB 把服务端传什么数就写什么数，负数一路通行**。根因必然在服务端 C++ 内存侧，DB 侧无需也无法修复。

### 3.3 「12-14 删了又回来」的真实机制（已查明）

`CharItemSelfUpdate_Small` / `_Large` 的结构是：

```
if exists (select * from [CharItemSmall] where itemID=@itemID and itemLoc=0)
    → UPDATE 整行
    if @@rowcount = 0 → 清 bank / 补 ItemSmallID / INSERT 整行（itemLoc=0）
else
    → 补 ItemSmallID / INSERT 整行
```

配合三条实测：

1. 三件钱袋在 `item_history01` / `item_history02` 里**零记录**（两表分别有 309,757 / 316,696 行，history 机制本身在工作）
2. `CharItemDelete_Small` 会做三件事：写 `item_history0x`（`storedtype=2`）→ `delete CharItemSmall` → `delete ItemSmallID`
3. 幽幽宝宝在 history 里最后一笔删除是 **2026-12-07 23:44**，之后 12-14 那次删除**没有留痕**

→ **12-14 的清理是直接 DELETE SQL，没走 `CharItemDelete_Small`**。而只要服务端进程里（或玩家在线内存里）还持有该物品对象，下一次自动存档 `CharItemSelfUpdate_*` 的 UPDATE 条件就匹配不到行，`@@rowcount=0` 分支会**把整行连同内存里的 bundle 值一起 INSERT 回来**。

**这就是"删了又回来"的确切机制**，也说明 G22-261/262 那批"直接删行"的手法在服务端在线时天然无效。

### 3.4 修复为什么现在能站住

`up_loadItem`（全文已取回）的加载源就是 `CharItemSmall where itemid=@itemID and itemLoc=0`。

→ 服务端下次启动时从 DB 读到的 `bundle` 是 **0**，不是负数。G22-264 的值修复在"服务端未运行期间改、启动时加载"这条路径上成立。

（前提：G22-264 改的时候服务端确实未运行 —— 实测确认，故成立。）

### 3.5 仍然缺的那一块（必须在线）

DB 层已排除，剩下的只能是 C++ 里"钱袋金额扣减"的那段。至今**没有**任何一条可直接引用的调用栈或函数地址。

可能落点（按证据推断，尚未证实）：
- 钱袋"取出/消费金额"时对 `bundle` 做减法，未判断"剩余 ≥ 扣除额"
- 钱袋与金币互换时重复扣
- 堆叠合并时对负值/零值条目继续减

**不得**在未坐实前改 DLL、注入钩子、动内存。任务书亦明令"需要安装调试钩子、修改进程或改变运行环境，立即停止，先提交方案等待批准"。

---

## 四、过期装备回收：核对结果

`GameSystemD64.dll`（23,561,216 B）字符串级证据：

| 字符串 | 偏移 | 含义 |
|---|---|---|
| `code.gameserver.Component_Inventory2Msg.8` + `{0} expiration elimination` | 0x16765272 | 过期消除消息挂在 **Inventory2Msg（背包组件）** |
| `code.gameserver.Component_Inventory2Msg.11` + `enchant scroll expiration elimination` | 0x16765646 | 附魔卷轴过期消除，同属背包组件 |
| `AdditionalEquipSystem - expiration time : {0}(dev)` | 0x15029984 | 额外装备栏（装饰装备位）有独立时效显示 |
| `extend decorative expiration success/fail` | 0x14650784 | 装饰品时效延长，属另一条业务 |
| `house expired! expirationTime` | 0x14656330 | 房屋时效，另一条业务 |

- `CharItemLarge` 的 `expiration` 由 `CharItemSelfUpdate_Large` 正常写入，**sp 内无任何"到期删除"动作**
- 表名字符串（`CharItemLarge` / `CharItemSmall`）在 GameSystemD64.dll 中 **0 命中** → 表访问经 sp 参数化，DLL 不含明文 SQL；`UPDATE`/`INSERT INTO`/`SELECT` 关键词 UTF-16 命中均为 0，可佐证

→ 与 G22-264 结论一致：**过期消除挂在背包组件，装备栏（pocket 5–8）不进这条扫描**。四件萌新套装本轮未脱装、未删除、未改 `expiration`。

---

## 五、E0 待执行清单（开服后按此逐步）

**准备**：确认窗口 → 记录开服时间 → 打开 GameServer 控制台日志抓取 → 记录 `myeasylog.log` / `UserNofify-Log.txt` 起始位置

**测试 A（授权）**
1. 幽幽宝宝登录，打开背包使用 `50002003`
2. 预期：屏幕出现 `[G22GM] 幽幽宝宝 Lv=… Cum=… | 只读模式`
3. 控制台/日志出现 `[G22GM][AUDIT][READONLY] item50002003 char=幽幽宝宝 lv=… cum=…`
4. 无 mint 编译/加载报错

**测试 C（高风险不可达，与 A 同时观察）**
1. 使用后背包/属性/任务/排行榜无任何变化
2. `SELECT COUNT(*) FROM CharItemSmall WHERE class=50002003` 仍为 1
3. 无 `_gmpanel` NPC 出现、无对话窗口

**测试 B**：取决于 §2.2 你选的方案

**若 A 不符合预期**：保留现场（截图/日志），**不现场改脚本**，回滚方式 = 删除 `item50002003.mint`（原状即不存在）

---

## 六、负 bundle 在线捕获方案（待批准，本轮未实施）

按任务书"只读捕获、不注入钩子、不改环境"的约束，可行手段只有两类：

| 方案 | 做法 | 是否改变环境 | 结论 |
|---|---|---|---|
| **P1 SQL Server 侧只读** | 建 Extended Events session 抓 `sp_statement_completed`，过滤 `CharItem*Update*` 且 `bundle<0` | 是（新增 XE 会话） | **需你批准**；不写库、不改服务端、会话用完即删 |
| **P2 服务端日志侧** | GameSystemD64 内已有日志串 `"item %s of %s bundle count changed by %s from count%s"` 与 `"Item Exchange : before id=… after bundle={4}"`，开服时把日志级别调到能输出，靠玩家自然操作触发 | 否（只调日志级别） | 优先级最高；不碰内存不碰 DLL |
| **P3 事后反查** | 每轮开服前后 `SELECT … WHERE bundle<0` 快照 diff，配合 `item_history` 定位时间窗，再用 P1/P2 缩小 | 否 | 可立即执行，长期有效 |
| P4 入内存钩子/调试器 | frida/CE 附加进程 | 是（改运行环境） | **当前禁止**，须单独提案 |

建议顺序：**P3（每轮自动 diff）→ P2（日志）→ 需要时再申请 P1**。

---

## 七、本轮零改动声明

- DB：**0 条 INSERT/UPDATE/DELETE**（本轮全部是 SELECT）
- 文件：**0 处写入**（未改 mint / DLL / ini / xml）
- 进程：**0 次启停**（服务端全程未运行，未启动）
- 角色数据：**0 处变更**（幽幽宝宝三件钱袋保持 bundle=0；柠檬那条 −31721 **未动**；四件萌新套装未动）
- 授权范围：未扩大（`G22GM` 仍只有 <受保护账号> 一行）

证据文件与 SHA256：

| 文件 | 大小 | SHA256 |
|---|---|---|
| `D:\G22_DIAG\audit\g265_sp_scan.txt` | — | 见下 |
| `D:\G22_DIAG\audit\g265_item_sp_body.txt` | — | 见下 |
| `D:\G22_DIAG\audit\g265_history.txt` | — | 见下 |
| `D:\G22_DIAG\audit\g265_dupcheck.txt` | — | 见下 |
| `D:\G22_DIAG\audit\g265_loaditem.txt` | — | 见下 |
| `D:\G22_DIAG\audit\g265_state.txt` | — | 见下 |
| `D:\G22_DIAG\audit\g265_neg_other.txt` | — | 见下 |

（SHA256 在台账 `TEST-20261223-013` 的 Evidence 字段登记）

---

## 八、诚实边界

- E0 **一条都没跑**。报告里没有任何"实机通过"的字样，也**不能**把静态结论当实机结论。
- T1 定位到"DB 不设防 + 服务端内存写入 + SelfUpdate 重建机制"，**没有**拿到 C++ 函数名、地址或调用栈。
- 测试 B 做不出来是约束冲突，不是我跳步。
- 过期回收结论是**字符串级**证据（E1），非反汇编级的完整数据流。
