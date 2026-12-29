# G22-463｜P1 候选修复制作与历史遗留问题取证 —— 交付总报告

**任务性质**：只读调查 + 候选修复包制作。
**执行环境**：`client:582478:4316053213289242`（Windows / PowerShell 7.6.4 Core / Bash 禁用）。
**交付目录**：`D:\G22_CENTER\07_Deploy\G22-463\`。
**完成时间**：2026-12-29。
**是否改动生产**：**否**。4 个目标生产文件 SHA256 与本轮取证起点一致（`P1_CANDIDATE_MANIFEST.csv` 中 `RollbackEqualsProduction = True` ×4）。未启停任何服务，未进游戏，未跑任何 BAT/CMD。

---

## 0. 六项结论速览

| 项 | 内容 | 结论 |
|---|---|---|
| ① | `comReward.mint::RewardMessage` + `prop_event.mint::OnExchangeWishToGift` 候选包 | **已产出 4 个候选件 + 4 个回滚件 + 4 个 diff**，哈希固定，函数外字节完全一致 |
| ② | `effecttool.mint::UpdateTool` | **可安全修复**（决定性证据：30000011 `Bundle_Type=0` 不可堆叠）；按任务卡本轮**不出候选包** |
| ③ | G419-05 `Sequence` 尾分号 | **官方原始写法**（G20 母本 100/140 行同形态），**不批准删除**，只登记证据 |
| ④ | ItemDB D 版缺 11 个 ID | D 缺 **`50100041–50100051` 连续 11 个 Box**，**全库零外部引用**；**不批准整表同步** |
| ⑤ | Auction/Coordinator 三表 | **不批准整体同步**；仅 `ItemDropType` 有 Coordinator 读取证据，`NPC.xml` 无 |
| ⑥ | 18:44–18:50 意外停止 | 形态=**整套服务一次性终止**；**触发者 UNKNOWN**（审计缺失），不写"已查明原因" |

---

## 1. P1 候选修复包（①②之一）

### 1.1 缺陷机制

两个函数都是"**先扣材料、后发物品**"，且发物品用的接口**失败态在脚本层不可见**：

- `RewardMessage`（`comReward.mint`，40,581 B）：用 `AddItemWithEffect("id:N lock:chest")` 建钥匙，该 API 无返回值可用 → 背包满时静默失败，而材料（星辰矿石 40000041）已被扣。
- `OnExchangeWishToGift`（`prop_event.mint`，338,270 B）：四档许愿签（30/15/30/50 张）先 `RemoveItemCls` 扣签，再用 `DoStript`/`RcvItemWithRewardView` 发奖，同样失败不可知。

### 1.2 修复方案（行级最小改动）

| 件 | 改动 | 说明 |
|---|---|---|
| `comReward.mint` | 分支①（已持钥匙）保留"先删旧钥匙"，改为 `item _newkey = AddItemEx("id:N lock:chest", false)`；`IsNull()` 时**先补回不加锁旧钥匙**再提示"背包已满\n无法转换钥匙"并 return | 不残留"无钥匙"状态 |
| 同上 | 分支② 改为**先建钥匙再扣材料**：`AddItemEx` 失败直接提示"背包已满\n无法铸造钥匙"return；成功后 `int _removed = RemoveItemCls(40000041, _needcount)`，若 `_removed < _needcount` 则回收钥匙并 return | 做到"不扣材料不给钥匙" |
| 同上 | `int _iskorea` / `string _temp1,_temp2` 两条声明上移到函数首 | 满足编译期顺序 |
| `prop_event.mint` | 四分支统一改为**先发奖、判空、再扣签**：`item _gift = me.AddItemEx("id:… count:… rewardview:true", true)` → `if(_gift.IsNull()){ ShowCaption(["event.prop_event.299/300"]); return; }` → `RemoveItemCls(_itemClassId, N)` | 保留 `rewardview:true` 展示语义 |
| 同上 | 4 条"删除道具"注释改写为 `// 아이템 삭제는 아래에서 선물 지급 성공 후에 처리한다.` | 注释与代码顺序对齐 |

### 1.3 候选件与哈希

| 逻辑件 | 原件 | 候选件 | 字节 |
|---|---|---|---|
| `comReward.mint`（ch1 = house） | `9DF69DEF…CEBD03AE` | **`B587E702220DFDB4073ADF7BD6E20ECBBA115EEDEB61313988B8A159A6E11B45`** | 40,581 → 41,487 |
| `prop_event.mint`（ch1 = house） | `AEB15E7E…B611C526` | **`FE7F81EFA5921F105AEE47FEDE2F214060501FFBA8FCB2B2CEA025241A72C539`** | 338,270 → 339,304 |

- 编码：`comReward` = UTF-8 BOM + CRLF（CRLF 1,186 / 裸 LF 0）；`prop_event` = UTF-16LE BOM + CRLF（CRLF 6,350 / 裸 LF 0）。
- 强校验：`PrefixSame=True`、`SuffixSame=True`（函数外字节完全一致）；目标 API 残留计数 `LeftAddItemWithEffect=0`、`LeftDoStript=0`、`LeftRcvItemWithRewardView=0`。
- 回滚件 4 份，哈希等于生产原件；差异文件 4 份（`git diff --no-index --unified=6`，`prop_event` 经 UTF-8 临时件转换，字节以 SHA256 为准）。

### 1.4 API 语义证据（重点：不靠"别人接收了返回值"推断）

| API | 证据 | 结论 |
|---|---|---|
| `AddItemEx` | 全库 8,971 处调用；存在 `item newItem; newItem = _idAttacker.AddItemEx(...)`（`Race191730.mint` 等） | 返回 `item`，可 `.IsNull()` 判空 |
| `AddItemEx` + `lock:chest` | 3 处生产先例，全在 `puzzle_HalloweenBossEvent.mint:1110/1114/1115`（``cChar.AddItemEx(`id:70028 lock:chest`, false)``） | 参数被接受；沿用第二参 `false` |
| `AddItemEx` + `rewardview:true` | 22 处先例（`item50100039.mint:23`、`item50100041.mint`、`item96242.mint`） | 展示语义可直接用于 `AddItemEx` |
| `RemoveItemCls`（两参） | `bryce.mint:566`、`austeyn.mint:717`、`Jocelin.mint:584`、`bebhinn.mint:645` 均为 `int iCouponRemoved = player.RemoveItemCls(52036, iCouponNum);`；`730108_EventCastle.mint` 有 `if (me.RemoveItemCls(chestkey,1) == 1)` | 两参返回**实扣数量** |
| `AddItemWithEffect` / `DoStript` / `RcvItemWithRewardView` | 454 / 21,202 / 160 处，全部语句式调用，库内**无判空范式** | 这正是缺陷成因 |

**未证明项已单列**（U1–U4：bool 参数语义、满包是否必返空、`lock:chest` 产物等价性、`rewardview` 展示一致性），全部标注为"需实机验证"，未写成已验证。

---

## 2. `effecttool.mint::UpdateTool`（②）

- 现状：`RemoveItemCls(30000011)` 在 `AddItemEx("id:30000011", false)` **之前**，全链无判空 → 满包即丢手册。
- **决定性证据**：`itemdb.xml` 中 30000011 为 **`Bundle_Type="0" Bundle_Max="0"`（不可堆叠）** → 不存在"合堆句柄"歧义，`SetExtraDesc`/`SetString("SCORE")` 不会写到别的实例上。
- 结论：**可安全修复**。但需**两处**改（`UpdateTool` 内先建后删 + 判空；调用点 `_item = UpdateTool(...)` 后加判空），且单参 `RemoveItemCls` 删除数量语义须先定。
- 按任务卡"本轮不做候选包"的约束，**未生成任何 `effecttool` 候选字节**，仅登记为下一批 P1 待授权项（详见 `EFFECTTOOL_INVESTIGATION.md`）。

## 3. G419-05 尾分号（③）

| 证据 | 内容 |
|---|---|
| 现役 | ch1/house/Auction/Coordinator 四份同哈希 17,312 B `B37DBC9E…DF704B`；Login 17,298 B；2025 原版 14,286 B —— 全部含 L31/L32 两处尾分号 |
| **官方母本** | `MabiPacker\G20服务端原始data\db\fieldquestserver.xml`（2016-05-09，89,372 B）**100/140 行** `Sequence` 带尾分号 |
| 旁证 | 生产全树 59,603 个 XML 中 444 个含 `;"`；同文件本身 21 行属性值以 `;` 结尾（`Position`/`Day`/`Time`） |
| 日志 | 全部服务端日志检索 `FieldQuest` **0 命中** |
| 结论 | 尾分号是**官方写法**，引擎长期接受；**不批准删除**，G419-05 关闭为"非缺陷" |

## 4. ItemDB 11 个缺失 ID（④）

| 版本 | 字节 | 实例 | 唯一 ID |
|---|---|---|---|
| A `GameServer64_ch1` | 44,076,995 | 40,401 | 38,101 |
| B `Coordinator64` | 44,077,279 | 40,401 | 38,101 |
| C `NpcClient_house` | 44,077,372 | 40,401 | 38,101 |
| D `LoginServer64` | 44,068,867 | 40,390 | 38,090 |

- D **缺 11 个 = 连续 `50100041–50100051`**，D 多 0 个。
- 11 个 ID 均为 `Text_Name0="Box"`、`Bundle_Type="1" Bundle_Max="50000"`、`Attr_Type="1001"`、`Price_Buy="1000"`，多数 `File_InvImage="SQbox_X2Y2_blue_000"`。
- **引用检索：除自身 itemdb 定义行（A 组 L38992–39002）外，ch1/house 的 `data\script` 与 ch1 `data\db` 中 0 引用；7 个 sqlite 库文本内 0 命中。**
- 保护 ID `50100950/60010031/92392/92393/92394/92395/92396/93848` **四版全部存在**（`ITEMDB_PROTECTED_IDS.csv` 全 True）。
- 结论：**不批准整表同步**；若日后确需补，只补这 11 行，且需先说明用途（当前无任何脚本引用它们）。

## 5. Auction/Coordinator 三表（⑤）

| 表 | Coordinator 侧读取证据 | 结论 |
|---|---|---|
| `NPC.xml` | **无**（路径串只在 `GameSystemD64.dll` 与 `PleioneD.dll`） | 不做同步；GS ch1/house 的 4 字节差异单独立项 |
| `ItemDropType.xml` | **有**（`StandardD64.dll` 的 `CItemDropMgr` + `Loading ItemDropType` 串，Coordinator 目录内存在该 DLL） | 可评估单表同步，但先量化用途 |
| `Production.xml` | 仅 `CProductionMgr` 类符号，未证明读取 | 暂缓 |
| `MabiAuctionCategory/SearchOption` | 有（`code.standard.MabiAuctionMgr`、`Coordinator.exe` 的 `StartUp@CMabiAuctionMgr`） | 目前全进程同哈希，无差异，不构成待同步项 |

结论：**不批准整体同步**（理由见 `AUCTION_COORDINATOR_REVIEW.md` §3）。

## 6. 18:44–18:50 停止时间线（⑥）

| 类别 | 事实 |
|---|---|
| 停止时刻 | **18:44:29** 三条同秒事件：`Game Server [2] disconnected`、`Game Server [1] disconnected`（Coordinator provider）、`Connection closed from Coordi Server`（MabiEventLog） |
| 停止前 | 18:42:49 仍在正常结算声望；18:31/18:32 定时副本正常 end |
| 窗口内写文件 | 仅 4 个常规日志（NpcClient `.cri`/`.noti`、Login `blog`） |
| 崩溃产物 | 无；生产树唯一 `.dmp` 为 `GameServer64_ch1\Dump\mabi_cngame.dmp`（2026-12-24 00:38:40），**不在窗口** |
| 关机/重启 | 当日全天 System 41/1074/6005/6006/6008/42/109 **全 0** |
| 审计 | 4104 无、计划任务无、4688 **未开启/无权限** |
| 启停脚本 | 全部 BAT mtime = 2026-12-23 22:20:24，未被改动 |
| 当前 | 复查时全部服务进程**未运行** |
| 判读 | 形态=整套服务被一次性终止（高置信）；触发者 **UNKNOWN**（不得写"已查明"） |

## 7. 交付物清单

| 文件 | 内容 |
|---|---|
| `REPORT.md` | 本报告 |
| `P1_CANDIDATE_MANIFEST.csv` | 4 候选件/回滚件哈希 + 生产现值 + 是否等于回滚件 |
| `P1_API_EVIDENCE.md` | API 语义证据与未证明项 |
| `P1_CANDIDATE_APPLY.md` | 部署/回滚步骤与实机验收清单（未执行） |
| `EFFECTTOOL_INVESTIGATION.md` | UpdateTool 结论与方案 |
| `G419-05_ENGINE_EVIDENCE.md` | 尾分号引擎行为取证 |
| `AUCTION_COORDINATOR_REVIEW.md` | 三表读者矩阵 |
| `SERVER_STOP_TIMELINE.md` | 停止时间线（事实/推测分离） |
| `BLOCKED_ITEMS.md` | 待授权、待实机验证、证据缺口、口径差异、红线 |
| `candidate\ch1|house\` | 4 个候选件 |
| `rollback\ch1|house\` | 4 个回滚件 |
| `diffs\` | 4 个 unified diff |
| `evidence\` | 16 份原始证据（清单见 `EVIDENCE_MANIFEST.csv`） |
| `SHA256SUMS.txt` | 全目录哈希总表 |
| `tools\` | 本轮取证与构建脚本（内部使用） |

## 8. 边界遵守与停止点

- ✅ 未启停/重启正式服，未运行 BAT/CMD，未部署任何候选件。
- ✅ 未修改生产文件、数据库、商城、`youyou.mint`、保护账号。
- ✅ 未新建/移动 tag，未使用 force / amend / rebase / reset。
- ✅ 未修改 `check.ps1` / `selfcheck.ps1` 等既有脚本。
- ✅ 未删除或修改 G419-05 尾分号、未同步 ItemDB、未同步三表。
- ✅ 未建测试服/隔离服。

**本任务到此停止，等待幽幽复核。** 需授权项见 `BLOCKED_ITEMS.md` §A。
