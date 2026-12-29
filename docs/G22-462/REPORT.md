# G22-462｜剩余问题全面复核与下一批修复准备（只读调查）

- 任务书：`看日志 / G22-462｜剩余问题全面复核与下一批修复准备`（附件 md，681 字符）
- 任务性质：**只读调查、证据补齐、候选方案准备**；未经幽幽再次授权不修改正式服
- 执行环境：`DESKTOP-IAI62H7`（Windows / PowerShell 7.x）/ 项目根 `D:\G22_CENTER`
- 执行时间：2026-12-29 18:50 ~ 20:0x（本地）
- 本轮对正式服：**零写入、零启停**（见 §6 合规与零写入证明）
- 服务端现状态：**未运行**（无 GameServer/NpcClient/Login 进程，11xxx–21xxx 无监听，见 §1.3）

> 口径纪律：本报告把「已确认存在 / 已确认修复 / 已部署未实机验证 / 候选修复未部署 / 证据不足」五种状态分开写；任何一项没有原始证据就不写成结论。本轮**没有**产生任何游戏内证据，因此所有需要登录游戏的行为一律标 `NOT TESTED`，不以静态检查替代。

---

## §0 结论速览

| 编号 | 事项 | 本轮结论 | 状态口径 |
|---|---|---|---|
| ① | G22-461 部署状态证据 | 12 个目标文件实测仍为 R-3 部署后哈希；备份 12 份在位；服务当前未运行；三项实机验收无证据 | **已部署 / NOT VERIFIED（无实机证据）** |
| ① | FieldQuestServer.xml（G419-05） | 两服仍为原哈希，未部署，尾分号仍在 | **候选未部署** |
| ② | `comReward.mint::RewardMessage` | API 语义缺口已补：可用 `AddItemEx` + `IsNull` 安全改写 | **已确认存在 / 可修（方案已备）** |
| ② | `prop_event.mint::OnExchangeWishToGift` | 4 个分支全部「先扣后发」，发奖走 `DoStript` 命令串；`rewardview` 在 API 侧有 53 例可用先例 | **已确认存在 / 可修（方案已备，需实机）** |
| ② | `effecttool.mint::UpdateTool` | 先删后加 + `AddItemEx` 返回值未判空 → 满包时道具丢失 + 空引用 | **已确认存在 / 可修（P2）** |
| ③ | G419-05 野外首领序列 | zone1/zone2 尾分号确认存在；两服 + AU 三份同哈希；全部脚本文件名存在 | **已确认存在（P2，低风险，待批准）** |
| ③ | G419-06 itemdb 四版本 | 四版本仍在（A/B/C 同 ID 集 38,102；D 少 11 个 ID）；8 个保护 ID 四版齐全 | **已确认存在（口径待授权，未修）** |
| ③ | G419-07 Auction 三表 | 「三表」= `NPC.xml`/`Production.xml`/`ItemDropType.xml`，AU 与 Coordinator 仍是 2025 旧版，与 GameServer 不同哈希 | **已确认存在（P3，未修）** |
| ④ | 9 个 NPC `failed to enter region 22` | 台账 `TEST-20261227-020` 有明确名单与结构反证；当前日志中已无该字样（需开服重采） | **已确认存在（推断未实机复核）** |
| ④ | DungeonDB 缺失 6 组脚本 | 本轮全量重核：DB1 83 引用缺 1、DB2 316 引用缺 0、DB3 648 引用缺 5 | **已确认存在 / 母本缺失 BLOCKED** |
| ⑤ | 下一批修复建议 | 见 `NEXT_FIX_PLAN.md`（P0 无 / P1 三项 P1 + 实机验收 / P2 三项 / P3 四项） | 方案态 |

**不重复立项**：G419-01（780320）、G419-02（萨温 731015）、G419-04（G2_37 变体）三项已在 G22-431F 完成「不值得恢复/零收益」裁定，本轮不再列为缺陷；G22-461 已部署的 14 处修复、G22-431F-1 的 house `NPC.xml` 6 条悬空引用修复均视为已完成项（见 §5）。

---

## §1 G22-461 部署状态证据补齐

### 1.1 事实链（只引用已有原始件，不补写）

| 环节 | 证据（既有，未改动） |
|---|---|
| 部署前基线 | `G22-461R-3\logs\predeploy_r3.log`（PASS=54 FAIL=0） |
| 实际执行 | `G22-461R-3\logs\apply_actual.log`（12 行 PATCHED，exit 0） |
| 部署后校验 | `G22-461R-3\logs\postdeploy_r3.log`、`postdeploy_r2_check.log`、`postdeploy_after_start.log` |
| 备份 | `Production\_bak\G22-461R-1_20261229_171145\`（本轮实测 **12 个文件**在位） |
| 字节级对照 | `G22-461R-3\evidence\BEFORE_HASHES.csv` / `AFTER_HASHES.csv` / `OVERWRITTEN_FILES.csv` |
| 实机验收 | `G22-461R-3\evidence\INGAME_ACCEPTANCE_STATUS.csv`（A1/A2/A3 全 `BLOCKED`，Actual=`NOT TESTED`） |

### 1.2 本轮实测：12/12 仍是部署后字节

以 `AFTER_HASHES.csv` 的 `AfterSHA256` 为期望值，逐文件重算（证据：`evidence\LIVE_DEPLOY_STATE.csv`）：

| 结果 | 数量 |
|---|---|
| `DEPLOYED_AS_R3`（当前哈希 = R-3 部署后哈希） | **12** |
| `REVERTED_TO_ORIG` | 0 |
| `UNEXPECTED_HASH` | 0 |
| `FILE_MISSING` | 0 |

→ **文件层面「已部署」是确定的，可复核的**；不是候选态。

### 1.3 服务运行状态（只读实测）

| 检查项 | 实测结果（证据：`evidence\PROBE_RUNTIME_STATE.txt`、`evidence\PROBE_SHUTDOWN.txt`） |
|---|---|
| 服务端进程（GameServer/NpcClient/LoginServer/Coordinator/Auction/Redis/Mabi 关键字） | **0 个**（`Get-Process` 全表 200 进程，命中关键字的均为 `GameViewer*` 远程桌面软件） |
| 端口 11000–21999 段内监听 | 2 个，但**均非 G22**：`:::18085`（owner pid 4 = System）、`127.0.0.1:15819`（owner = `GameViewerServer`，远程桌面）；G22 端口 13001/21000/15001/21020/11031/8002/7189 全 `NOLISTEN` |
| `Production\_logs` 当前日志（`CH1.log`/`HOUSE.log`/`LoginServer.log`/`AuctionServer.log`/`Coordinator.log`） | **5 个全部 NOT_EXISTS**；目录里 13 个 `*.log.old`，最新仍是 `2026-12-27 19:28` |
| 生产树今日（12-29）被写文件 | 51 个；最新 `LoginServer64\BLOG\20261229\blog.mabinogi.2026122918`（**18:44:29**）、`NpcClient_ch3\Log\Common\npc00320261229.noti`（**18:37:16**）、`npc00220261229.noti`（18:37:13） |
| 崩溃痕迹 | 生产树内 dmp 仅 1 个：`GameServer64_ch1\Dump\mabi_cngame.dmp`（**2026-12-24 00:38:40**），今日无新 dmp |
| Windows 应用日志（今日 16:00 后的 Error/Critical） | **0 条** |

**本轮开始时点的事实认定（重要，不许含糊）**：服务在今天**有过运行**（NpcClient 日志写到 18:37、LoginServer BLOG 写到 18:44:29），随后在 **18:44–18:50 之间**停止；停止**无 dmp、无 Windows 错误事件**，形态更像正常退出而非崩溃。**本轮全程未执行任何启动/停止动作**（未运行 `00_一键启动全部.bat`、`09_停止全部服务端.bat`，仅执行只读 PowerShell 命令）。停止的直接原因**未取证**，本报告不臆断，列入 `BLOCKED_ITEMS.md`。

结论口径：**「已部署 + 服务当前未运行（本轮取证前即已停止）+ 实机验收无证据」**。R-3 的那次启动回执仍是 R-3 的原始件（`logs\start_all_console.log.snapshot`、`service_status_after_start.log`），本轮不重写、不复用为「当前运行」证据。

### 1.4 三种状态分开写（本轮核心纠偏）

| 状态 | 具体内容 |
|---|---|
| **实际部署态** | ch1/house 各 6 个 `.mint`（peelspecial / tailormgr / jinjienpc / comTotem / Skill50063 / duanzaoshi）= R-1 候选包字节，12/12 实测一致 |
| **候选态（未部署）** | `FieldQuestServer.xml`（zone1/zone2 尾分号移除）——两服与 AU 三份仍为原哈希 `B37DBC9E…DF704B`，17,312 B，mtime 2024-08-11；G22-461 的 `PENDING CONFIRMATION` 状态未变 |
| **仅文档结论、无实机** | 三项实机验收 A1/A2/A3 = `BLOCKED / NOT TESTED`；不得表述为「已验证」 |

### 1.5 Git 侧状态

- 仓库：`D:\G22_CENTER\04_Repository\g22-ops`（分支 `main`），远端 `origin`=`http://192.168.1.2:3000/wenwen/g22-ops.git`，`github`=`https://github.com/weiwei52o/g22-ops.git`
- 本轮开始时 `main` HEAD = `93c591f`（G22-461 补入 logs）
- 仓库工作区有 1 个与本任务无关的未跟踪脏文件：`tools/watch_ch01 的冲突文件 2026-12-27 19：37：14.557948.ps1` —— 本轮**不纳入提交、不删除**
- 本轮提交与推送回执见 `logs\push_gitea.txt`、`logs\push_github.txt`、`logs\final_three_end.txt`（§7）

---

## §2 三项剩余 P1 深入调查

### 2.0 API 语义结论（本轮新增的硬证据，直接决定三项能不能修）

扫描范围：`GameServer64_ch1\data\script` 全量 **8,608** 个 `.mint`（house 侧 9,145 个，同口径结果一致）。
统计脚本与原始输出：`evidence\PROBE_API_STATS.txt`（**大小写敏感**口径，避免把 `DoStript('additemex…')` 命令串误计成 API 调用）。

| API | 带点号的调用数 | 捕获返回值数 | 占比 | 判读 |
|---|---|---|---|---|
| `AddItemWithEffect` | 446 | **0** | 0% | **void 语义**，全库零接收 → 不能用它判满包 |
| `AddItemEx` | 9,139 | **2,896** | 31.69% | **返回 item**，可 `IsNull()` 判空 |
| `AddItem` | 28,559 | 0 | 0% | void 语义 |
| `DoStript` | 21,437 | 0 | 0% | void 语义（只执行命令串） |
| `RcvItemWithRewardView` | 160 | 0 | 0% | void 语义（无返回值可用） |
| `RcvItem` | 1,033 | 1 | 0.1% | 基本 void |
| `RemoveItemCls` | 4,824 | **4** | 0.08% | **返回 int（实扣数量）**，例：`int iCouponRemoved = player.RemoveItemCls(52036, iCouponNum);`（bryce.mint:566 / austeyn.mint:717 / Jocelin.mint:584 / bebhinn.mint:645） |
| `AddItemCls` | 45 | 0 | 0% | void |

补充结论：

1. **空位查询类 API 全库 0 命中**：`FreeSlot`/`EmptySlot`/`EmptyInventory`/`InventorySlot`/`GetItemCount`/`CanAddItem`/`IsInventoryFull`/`GetFreeItemCount` 全为 0 → 这套脚本语言**没有「先查空格」的写法**，标准范式只能是 **Add → `IsNull` 判空**（与 G22-461 的 14 处修复同构）。
2. **`AddItemEx` + `IsNull` 守卫在库内是成熟范式**：同一文件内 3 行内出现 `AddItemEx` 赋值 + `变量.IsNull()` 的样本有 **44 处**，例如：
   - `comTotem.mint:498`：`if (_crystal.IsNull()){player.ShowCaptionEx("背包已满","region",5000,0);return;}`
   - `comTotem.mint:505`：`if (_newtotem.IsNull()){…return;}`（G22-461 已修件，可作范式样板）
   - `item85047.mint:149`：`if (!newItem.IsNull())`（正向路径）
3. **`rewardview:true` 不是命令串专属**：全库 `rewardview` 17,115 处，其中 `DoStript` 命令串 15,028 处、**直接写在 `AddItemEx(...)` 参数串里 53 处**，例：
   - `item50100039.mint:23`：`player.AddItemEx("id:40000040 count:1 rewardview:true", true);`
   - 说明把 `DoStript('additemex(... rewardview:true)')` 改写成 `AddItemEx("... rewardview:true", true)` **不会丢失奖励展示效果**，同时获得可判空的返回值。
4. `AddItemEx` 第二参数布尔：8,858 处双参调用中 `true` 4,503 / `false` 1,597；**该布尔语义仍为 UNKNOWN**（未取证），改写时按同文件上下文就近取值即可，不得臆测其含义。

### 2.1 `dungeon2\comReward.mint::RewardMessage`（40,581 B，UTF-8 BOM，mtime 2024-07-30）

源件摘录：`evidence\SRC_comReward_RewardMessage.txt`（含 sha256 与字符偏移）。

签名：`server void RewardMessage(character _player, int _needcount, int _keyid)`；调用点 **15 处**，全部在各副本结算尾巴（偏移 5837/8386/13368/15303/17236/19427/22010/24307/26604/28900/31195/33185/35317/36972），并伴随 `AddSaodangData` 与 `ActivityReward(_chest)`。

两个分支的真实行为：

| 分支 | 代码形态 | 满包行为判读 |
|---|---|---|
| ① 已持有该钥匙（`GetItemNoWithClassId(_keyid) > 0`） | `RemoveItemCls(_keyid)` → `AddItemWithEffect("id:"+_keyid+" lock:chest")` | 先删 1 把腾出 1 格，再加回 1 把 → **净占格 0，风险低**；但若 `lock:chest` 重建失败，则原有钥匙被删、新钥匙未给（净损失 1 把），只因 `AddItemWithEffect` 无返回值而**无法察觉** |
| ② 材料铸造 | 先 `GetItemNoWithClassId(40000041) < _needcount` 预检 + 提示 → `RemoveItemCls(40000041, _needcount)` → `AddItemWithEffect("id:"+key+" lock:chest")` → 成功提示 | **缺陷确定**：扣星辰矿石后若背包满导致建钥匙失败 → 材料已扣、钥匙未给；且若矿石是可堆叠物且未被扣空，扣材料**不腾出格**，满包时必失败 |

`AddItemWithEffect` 的返回值问题本轮已定性（§2.0：446 调用 0 捕获 = void），因此**不能**在该函数上判空；正确做法是换成 `AddItemEx`。

**安全修复方案（候选，未实施）**

```text
（分支②，改后顺序：先发后扣）
1. item _newkey = _player.AddItemEx("id:"+ToString(_keyid)+" lock:chest", true);
2. if (_newkey.IsNull()) { _player.ShowCaptionEx("背包已满", "region", 5000, 0); return; }
3. int _removed = _player.RemoveItemCls(40000041, _needcount);
   if (_removed < _needcount) { /* 材料不足的兜底：按实际扣减回滚提示，或依赖既有预检 */ }
4. ShowCaptionEx 成功提示
（分支①同理：先 AddItemEx 得新钥匙，成功后再 RemoveItemCls 旧钥匙；失败则不动旧钥匙）
```

- 风险点：①「先发后扣」改变了「先校验材料再发」的既有顺序，但在预检（`<_needcount` 直接 return）已存在的前提下，材料不足路径仍被前置拦住；②`lock:chest` 在 `AddItemEx` 上位串可用（305 处 `AddItemEx` 带 `lock:` 先例，如 `puzzle_HalloweenBossEvent.mint` L1110/1114/1115、`730108_EventCastle.mint` L931/932、`730117_AgainEventCastle.mint` L1167/1171）；③第二参布尔官能未取证，需按同文件语义就近值。
- 结论：**可修（方案已备）**；需一次实机：满包 + 有足够矿石时点结算，验证「材料不减、钥匙不给、有提示」。

### 2.2 `Event\prop_event.mint::OnExchangeWishToGift`（338,270 B，UTF-16LE BOM，mtime 2023-10-20）

源件摘录：`evidence\SRC_prop_event_OnExchangeWishToGift.txt`（含 sha256 与字符偏移 107,718）。全库仅 1 处定义、本文件内 1 处。

签名：`OnExchangeWishToGift(character me, int _itemClassId)`；入口硬校验 `if (_itemClassId != 51070) return;`（许愿签，2018-04-16 防改包注释）。

四个分支（**全部同一形态：先 `RemoveItemCls` 扣签 → 抽奖 → 发奖**）：

| 分支 | 条件 | 扣减 | 发奖方式 | 奖池 |
|---|---|---|---|---|
| A | `IsCurrentEvent("newterm_event_2013_korea") && GetLocale()!="korea"` | 51070 × **30** | `me.DoStript("additemex(id:X count:N rewardview:true)")` | 1% 41117 蛋包 / 1% 41008 背带包 / 5% 85077×3 / 9% 91582×2 / 17% 60022×10 / 17% 60026×10 / 50% 走 `Random(5)`：50275×15、51126×7、51131×7、51134×7、51138×10 |
| B | `IsCurrentEvent("newyear2008japan") && IsFeatureEnable("gfAutumnEvent2013") && GetLocale()=="usa"` | 51070 × **15** | 同上 | 同上 |
| C | `IsFeatureEnable("gfAutumnEvent2013")`（韩国秋天树） | 51070 × **30** | 同上 | 同上 |
| D | `else`（默认） | 51070 × **50** | `me.RcvItemWithRewardView(me, giftId)`（`91050` 福袋 / `12039` 御守 / `51071` 御神签） | 三分支 |

**缺陷确定**：四分支都是「先扣后发」，而发奖分别走 `DoStript`（void，0 捕获）与 `RcvItemWithRewardView`（void，0 捕获）→ 满包时**30/15/50 张许愿签被扣，奖励拿不到，且服务端无感知**。

**安全修复方案（候选，未实施）**：把发奖统一换成可判空的 `AddItemEx`，并把扣签移到发奖成功之后：

```text
item _gift = me.AddItemEx("id:"+giftId+" count:"+ToString(count)+" rewardview:true", true);
if (_gift.IsNull()) { me.ShowCaption(["event.prop_event.299"]); return; }   // 背包已满类提示，不扣签
int _rm = me.RemoveItemCls(_itemClassId, 30);
if (_rm < 30) { /* 理论上被前置 <30 校验拦住；保留返回值校验以兜底 */ return; }
```

- 支撑证据：`AddItemEx(... rewardview:true)` 有 53 处先例（§2.0-③），奖励展示不丢；`RemoveItemCls` 有 int 返回值 4 例先例，可核实「实际扣了多少」。
- 剩余不确定：`DoStript("additemex(...)")` 与 `AddItemEx(...)` 在「奖励视图/日志/统计」上的差异未取证 → 需一次实机对照（发 1 次、看展示与包内数量）。
- 结论：**可修（方案已备，需实机验证 1 次）**。

### 2.3 `Zhengzong\itemnpc\effecttool.mint::UpdateTool`（43,816 B，UTF-8 BOM，mtime 2026-12-24）

源件摘录：`evidence\SRC_effecttool_UpdateTool.txt`（含 sha256 与字符偏移 17,158）。

结构（置换手册 `30000011`）：

```text
server item UpdateTool(character me, character player, string _data, int _iskorea)
{
    player.RemoveItemCls(30000011);                 // ① 先删旧手册
    ... 字符串清洗（|117||123||124||125||137||153| 剥离）...
    item _item = player.AddItemEx("id:30000011", false);   // ② 再加新手册（未判空）
    string _mied = GetToolMied(_damagedata, _data, _iskorea);
    _item.SetExtraDesc(_mied);                              // ③ 未判空直接解引用
    _item.SetString("SCORE", _usedata);                     // ④ 同上
    player.InventorySynchItem(_item);
    return _item;
}
```

- 调用点仅 1 处：`effecttool.mint:34` `if (_find < 0){_item = UpdateTool(me, player, _data, _iskorea);}`（`_data` 已在调用前从旧手册读出，**删除旧件后不再需要旧引用**）。
- **同 ID 替换风险**：旧件先被删、新件再加，若玩家包里还有别的同 ID 堆叠，`RemoveItemCls(30000011)` 删的是其中 1 个，`AddItemEx` 可能**并入既有堆叠**并返回那个堆叠指针 → `SetString("SCORE")` 会写到「第一个」实例上，语义可能与预期错位。这条属**未取证**的同 ID 行为，必须实机或二进制确认，本轮不写成结论。
- **确定缺陷**：`AddItemEx` 之后无 `IsNull` 判空，紧接着 `SetExtraDesc/SetString/InventorySynchItem` 全解引用 → 一旦创建失败（满包/并发），脚本抛异常，且旧手册已被删 → **道具丢失 + 交互中断**。
- 最小安全修复（候选）：
  ```text
  item _item = player.AddItemEx("id:30000011", false);
  if (_item.IsNull()) { player.AddItemCls("id:30000011",1); return null; }   // 或先 Add 成功后再 Remove 旧件
  ```
  首选序为「先 Add 新件 → 判空 → 成功后再删旧件」，但需先确认同 ID 并入堆叠的实际行为（否则可能删掉刚建的那一个）。
- 结论：**已确认存在（缺判空）/ 修复方案部分依赖同 ID 语义取证 → 本轮标 CONDITIONAL**，建议排在 P2。

---

## §3 G419-05 / 06 / 07 独立复核

### 3.1 G419-05　`FieldQuestServer.xml` 野外首领 `Sequence` 尾分号

现状实测（本轮，两服 + AU 三份同哈希）：

| 位置 | 字节 | mtime | SHA256 |
|---|---|---|---|
| `GameServer64_ch1\data\db\FieldQuestServer.xml` | 17,312 | 2024-08-11 00:41:50 | `B37DBC9E758B16FEE75DDC773421475C9C72AA0F0CF86493E00AB2F851DF704B` |
| `GameServer64_house\data\db\FieldQuestServer.xml` | 17,312 | 同上 | 同上 |
| `AuctionServer\data\db\FieldQuestServer.xml` | 17,312 | 2024-08-11 00:41 | 同上 |

缺陷形态（仅 2 条，确有）：

- L31 `<QuestZone ID="1" … ScriptFileName="Raid_Fianna.mint" Sequence="Raid_Fianna_seq1.mint;" />`
- L32 `<QuestZone ID="2" … ScriptFileName="Raid_Gemini.mint" Sequence="Raid_Gemini_seq1.mint;" />`
- 对照：ID=3/4/5/38/40/41/43/93/95/97/99/101/103/105/107/109/111/133/135 共 19 条的 `Sequence` **均无尾分号**。

影响面（本轮新增）：`FieldQuestServer.xml` 引用的 `ScriptFileName` 与 `Sequence` 唯一文件名**全部实测存在**（0 MISS，含 `Raid_Fianna_seq1.mint`、`Raid_Gemini_seq1.mint` 本体在 `data\script\FieldQuest\`）→ 所以问题不是「文件缺」，而是「值多了 1 个字符 `;`」。若引擎按值直取文件名，会去找 `Raid_Fianna_seq1.mint;` → 找不到 → 序列脚本加载失败（BOSS 出场序列失效）；若引擎做了裁剪则无影响。**引擎是否裁剪未取证**，因此：
- 状态：**已确认存在（格式不一致确定）/ 实际影响 NOT TESTED**；
- 修复：删 2 个分号，文件从 17,312 → 17,310 B，纯文本改动、可逆、需重启 CH1/HOUSE 生效；
- 与 461 的关系：G22-461 已把它从 P1 部署包**分离挂起**（`PENDING CONFIRMATION`），本轮不改，仅提请裁定。

### 3.2 G419-06　itemdb 四版本

本轮实测（`evidence` 内哈希全表；ID 统计口径：`<Mabi_Item … ID="n"` 正则解析）：

| 组 | 路径 | 字节 | mtime | 条目数 | 唯一 ID | SHA256 |
|---|---|---|---|---|---|---|
| A（V1） | `GameServer64_ch1` / `GameServer64_house` `data\db\itemdb.xml` | 44,076,995 | 2026-12-14 23:55:52 | 40,402 | **38,102** | `94B0E7FC…5F58C021` |
| B（V2） | `AuctionServer`、`Coordinator64`、`NpcClient_ch1/2/3` `data\db\itemdb.xml` | 44,077,279 | 2026-12-14 23:55:56 | 40,402 | 38,102 | `3E0C39F3…C2E837AD` |
| C（V3） | `NpcClient_house\data\db`、`LoginServer64\data_2025原版\db` | 44,077,372 | 2025-08-30 00:53:25 | 40,402 | 38,102 | `8560211C81E4B728DEF78553A480FD837FC59E9CBA9E3BE93469CE4CB96965D6` |
| D（V4） | `LoginServer64\data\db\itemdb.xml` | 44,068,867 | 2024-08-05 18:10:35 | 40,391 | **38,091** | `308502D6…4837C2C2` |

关键判读：

1. A/B/C 三者**唯一 ID 集完全一致**（38,102；40,402 条目含 2,300 处重复 ID），差异只在 LICENSE/注释类文本 → 「四版本」实质是 **3 个 ID 等价版本 + 1 个旧版登录服表**。
2. D 少 11 个 ID，已复核到具体形态：`50100041`、`50100051` 等 Box 系列在 D 中 **不存在**（A 中 Y）→ 与 G22-419/422 记载一致。
3. **8 个保护 ID（50100950、60010031、92392–92396、93848）在 A/B/C/D 四版中全部存在**（逐个 Y）→ G22-422 的「不得按 V2 覆盖删掉私服自制代币」结论仍然成立，任何统一动作必须先过这 8 个白名单。
4. `100010` / `100013` 在四版均存在（Y）→ 422 提的「是否注入 V4 值(999/0、0/0)」仍是**需要授权**的口径选择，不是缺失问题。

结论：**已确认存在（多版本并存）/ 未修 / 等待口径授权**；本轮不改任何 itemdb，不重复做 422 已完成的试点与回滚。

### 3.3 G419-07　Auction 三表

G22-419 `GAPS_419.md` 原文口径：G419-07 = 「Auction 的 `NPC.xml`/`Production.xml`/`ItemDropType.xml` 落后 GameServer」。本轮逐表对照（`evidence` 清单）：

| 表 | GameServer ch1 | Auction / Coordinator | 差异 |
|---|---|---|---|
| `NPC.xml` | 4,305,540 B / 2026-12-27 12:20 / `456B33A6…F796B5EE` | 4,193,470 B / 2025-09-03 18:21 / `6E97F1DD…C5F52D`（AU 与 Coordinator 同哈希） | AU 落后，且缺 house 侧 431F-1 的 6 条悬空引用清理（house 4,305,536 / `81F5067B…`） |
| `Production.xml` | 1,638,120 B / 2026-12-15 12:01 / `A78F7531…5067191` | 1,630,930 B / 2025-08-25 16:04 / `FB64290E…DA0CA1A` | AU 落后 |
| `ItemDropType.xml` | 849,460 B / 2026-12-02 18:51 / `BB6B9E9B…FB07D997` | 849,262 B / 2025-08-30 00:56 / `C34D7950…D13FF3` | AU 落后 |

补充：`GameServer64_ch1` 与 `house` 的 `NPC.xml` 相差 4 B，是 G22-431F-1「house 删 6 条悬空装备引用」的**预期结果**，属**已确认修复**，不再当缺陷。

结论：**已确认存在（AU 三表旧版）/ 未修 / 影响限于拍卖行侧的展示与匹配**；修需覆盖 3 个文件 + 重启 AU（Coordinator 是否同用待确认，因其与 AU 同哈希）。

---

## §4 其他历史待处理问题（只列有证据的）

### 4.1 9 个 NPC `failed to enter region 22`

- 证据来源（既有台账原文，本轮只读取）：`03_Project_Memory\19_交接摘要.md` 条目 `TEST-20261227-020`：「CONFIRMED 两处运行期异常：region22 站街NPC 落位 9/21 失败 …… 失败 9 个：`_kaour`/`_dai`/`_eirlys`/`_kanna`/`_elsie`/`_logan`（均 x=39600 列）与 `_shangdian01`/`_shangdian03`/`_duanzaoshi1`；结构性反证（`_duanzaoshi1` vs 2、`_shangdian01` vs 02 仅坐标不同）指向坐标不可行走，属推断未实机复核」。
- 本轮复采结果：`Production\_logs\NpcClient_ch1/2/3.log.old`（2026-12-27 19:28 三份，合计 ~3.4 MB）中 **`region` 字样 0 命中**；三份日志里 `failed` 行 22,838 / 22,766 / 22,902 条**全部是 `Login Failed. : 7`**（NpcClient 反复重连同一行形态）。→ **本轮的日志无法复现 region22 字样**，只能引用 12-27 台账结论；要做运行期复核必须等下一次开服（本轮禁止启停）。
- 影响面：仅 region 22（恶魔猫不可见区）内站街 NPC 落位，玩家不可达区 → 对正常冒险**无直接阻断**；但 `_shangdian01/03`（内文商店）与 `_duanzaoshi1` 落位失败会连带商店/强化 NPC 不可用（`G22-273/274` 已记录 region22 建店空串风险）。
- 状态：**已确认存在（推断未实机复核）**；禁止跨城盲迁坐标（会造成真实可见性问题）。

### 4.2 DungeonDB 缺失脚本：本轮全量重核

方法：解析 `DungeonDB*.xml` 中所有 `*.mint` 引用，与 `data\script` 全树文件名索引比对（`evidence\PROBE_DUNGEONDB_MISSING.txt`）。

| 文件 | 引用数 | 缺失 |
|---|---|---|
| `DungeonDB.xml` | 83 | **1** → `G2_37_Bangor_Bari_gfMainStream2012Part1.mint` |
| `DungeonDB2.xml` | 316 | 0 |
| `DungeonDB3.xml` | 648 | **5** → `701018_AbbNeaghTest.mint`、`701019_SkathaTest.mint`、`701020_BelfastTest.mint`、`731015_Samhain_ShipBattle.mint`、`780320_G21_Nightmare_of_Llywelyn.mint` |

与 G22-419 的「6 组」完全一致（未新增、未减少）。注意 `DungeonDB3.xml` 在 2026-12-19 已由 G22048/G22050 更新到 284,540 B（旧 262,918 B），**但缺失件未变** → 说明那两次改动没有碰这 5 条。
三项裁定沿用 G22-431F（不重复立项）：780320 不值得恢复、731015 零入口、G2_37 变体零收益。

### 4.3 其他已确认、未修的存量（不新增立项，仅登记现状）

| 项 | 现状证据 | 状态 |
|---|---|---|
| G419-11 `Transparent_4Switch` 12 处断链 | G22-388 已出候选包，**至今未部署**（台账/交接摘要口径） | 候选未部署 |
| G419-09 配方 `ProductItemId="0"` 1 条 | G22-419 计数（857 配方中 1 条） | 已确认存在（P4） |
| G419-10 `dungeon2` 25 件无引用脚本 | G22-419 判定「多为 `puzzle_*` 运行时拼名」→ 证据不足 | 证据不足，不立项 |
| G419-12 `db\NPC - 副本.xml` 残留 | G22-419：4,307,088 B 手工副本 | 已确认存在（目录卫生，P4） |
| NpcClient 97 件资源加载失败 | `G22-431\EVIDENCE\E13_npcclient_fileload_failed_431.txt`（97 行清单：`scene_prop_*`/`dg_*door*`/`prop_Iria_*` 等） | 已确认存在（客户端资源侧噪音，未修） |
| G22-434 启动器更新失败 | `07_Deploy\G22-434\`（A/B/C 三份分析 + 交付说明 + MANIFEST） | 报告级完成，修复未实施 |

---

## §5 已修复 / 已裁定 / 不立项（防止重复列入）

| 项 | 依据 | 状态 |
|---|---|---|
| G22-461 14 处「背包满先扣后发」 | `G22-461\FIX_ITEMS.md`、`G22-461R-1` 载荷、R-3 部署回执 | **已部署**（实机 NOT TESTED） |
| house `NPC.xml` 6 条悬空装备引用 | `G22-431-final\REPORT_431F-1_house_fix.md` | **已修复 / NOT VERIFIED** |
| G419-01 780320 卢埃林的噩梦 | `REPORT_431F-3`：入口被注释、脚本缺失、不挂任务板 | 已裁定「不值得恢复」 |
| G419-02 萨温 731015 | `REPORT_431F-4`：脚本缺 + 零入口 + 文本键错 | 已裁定「当前未开放」 |
| G419-04 `G2_37` 变体 boss 脚本 | `REPORT_431F-2`：可安全改一行但零收益 | 已裁定「不改」 |
| G22-422 itemdb 单副本试点 | 已完整回滚，ch2 回滚后 `3E0C39F3…C837AD` | 已回滚（无残留） |
| G22-422 Auction 两表新增 | `MabiAuctionCategory.xml` / `MabiAuctionSearchOption.xml` 已在 AU `data\db`（19,966 / 8,824 B，哈希与 421 候选一致） | **已部署**（与 G419-07 的三表不是同一批，勿混） |
| `Login Failed. : 7` 大量日志 | 属 NpcClient 重连噪音，未观察到功能影响证据 | 噪音，不立项（按既定偏好） |

---

## §6 边界合规与零写入证明

| 禁止项 | 本轮执行 |
|---|---|
| 不启动/停止/重启正式服 | ✅ 未执行任何启停；`00_一键启动全部.bat`、`09_停止全部服务端.bat` 均未运行 |
| 不运行 BAT/CMD 启停脚本 | ✅ 全程仅只读 PowerShell 命令 |
| 不修改正式服文件/数据库/配置/账号 | ✅ 生产树本轮（≥18:50）**零写入**：今日 51 个被改文件全部落在 16:51（R-3 部署）、17:15（启动生成 `script_cache`）、18:28–18:44（服务运行期的 NpcClient `.noti`/`.cri` 与 LoginServer BLOG），**最新 18:44:29 早于本轮取证开始** |
| 不部署/回滚/覆盖补丁 | ✅ 未写入任何 `data\script`、`data\db` |
| 不建测试服/隔离服 | ✅ 无 |
| 不碰保护账号 1111/123123 | ✅ 无任何账号/DB 操作 |
| 不改 youyou.mint / shangdian.mint / 商城 | ✅ 未打开、未写入 |
| 不用 Git force/reset/rebase/amend | ✅ 仅普通 `add/commit/push`（见 §7） |

本轮写入位置**仅**：`D:\G22_CENTER\07_Deploy\G22-462\`（交付目录）与 `D:\G22_CENTER\04_Repository\g22-ops\docs\G22-462\`（镜像文档）。

---

## §7 交付与提交

### 7.1 交付清单

| 文件 | 内容 |
|---|---|
| `REPORT.md` | 本文件 |
| `OPEN_ISSUES.csv` | 剩余问题总表（状态/证据/影响/风险/是否停服/是否需实机） |
| `NEXT_FIX_PLAN.md` | 下一批修复建议（P0–P3，含 9 项必填要素） |
| `BLOCKED_ITEMS.md` | 无法安全处理事项与缺失证据 |
| `EVIDENCE_MANIFEST.csv` | 证据文件清单 + SHA256 |
| `SHA256SUMS.txt` | 交付物与证据的哈希总表 |
| `CHECK.log` / `tools\check.ps1` | 门禁检查（只读，PHP 无写入） |
| `tools\selfcheck.ps1` + 自检日志 | 交付完备性自检 |
| `evidence\*` | 原始探针输出与源码摘录（见清单） |
| `logs\push_*.txt`、`logs\final_three_end.txt` | 推送回执与三端 main 核对 |

### 7.2 提交与推送

普通新增提交，依次推送 Gitea（`origin`）与 GitHub（`github`），不做任何历史改写。回执与三端核对结果见 `logs\final_three_end.txt`。

---

## §8 停止点

本轮**到此停止**：不开始下一批修复、不部署、不启停服务。等待幽幽复核以下三项裁定：

1. 三项 P1（RewardMessage / OnExchangeWishToGift / UpdateTool）是否批准进入候选包制作；
2. G419-05 两处尾分号是否批准删除（删 2 字符，需重启双服）；
3. G419-06 itemdb 基准口径（「V2 系为准 + V1 只补官方缺口」）与 G419-07 AU 三表同步是否批准。

---

## 附录 A　与既有报告的口径修正

| 项 | 既有表述 | 本轮实测 | 说明 |
|---|---|---|---|
| `AddItemWithEffect` 调用数 | G22-461 记 448 处 / 0 接收 | **446 处 / 0 接收**（ch1 与 house 同为 446；带对象点号口径） | 差额 2 处来自「是否要求方法前有点号」的统计口径，**结论不变：void 语义** |
| `AddItem`、`AddItemEx` 调用数 | 历史混用大小写不敏感统计（会把 `DoStript('additemex…')` 命令串计入） | 大小写敏感：`AddItem` 28,559 / `AddItemEx` 9,139（`DoStript` 内的 `additemex` 命令串 18,742 行单独计数） | 本轮所有统计统一改为大小写敏感 |
| itemdb 唯一 ID | G22-419 记 38,101（422 已勘误为 38,102） | **38,102**（A/B/C）；38,091（D） | 与 422 一致 |
