# G22-463 P1_API_EVIDENCE

**用途**：为本轮 P1 候选修复（`comReward.mint::RewardMessage`、`prop_event.mint::OnExchangeWishToGift`）提供 API 语义证据。
**性质**：只读取证，不修改任何生产文件。
**扫描口径**：`D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script` 全量 `.mint`，共 **8,608** 个文件，编码按 BOM 判定（UTF-8 BOM / UTF-16LE），大小写敏感检索。

---

## 1. 为什么需要这层证据

任务卡明确：**不得仅凭"别人接收了返回值"就推断 API 语义**。
因此本轮对每个要用到的 API 都取三类证据：
1. 返回类型可由**赋值接收的写法**证明（能赋值 ⇒ 有值返回）；
2. 目标参数在该 API 上**是否被接受**，要由同 API 的既有调用先例证明（不能拿别的 API 的先例替代）；
3. **失败态**如何表达（返回空句柄 / 返回数量 / 无返回值）要由库内既有**判空/比较**写法证明。

---

## 2. 逐 API 证据

### 2.1 `AddItemEx` —— 返回 `item` 句柄，可被判空

- 全库调用：**8,971** 处。
- 赋值接收写法广泛存在（返回 item 句柄的直接证据）：

| 文件 | 原文 |
|---|---|
| `Race191730.mint` | `item newItem;` / `newItem = _idAttacker.AddItemEx(itemString, true);` |
| `Race191731.mint` | 同上 |
| `DungeonLobbyRock.mint` 等 | `item x = ...AddItemEx(...)` 形态 |

- 判定：`AddItemEx` 返回 `item`，可赋给 `item` 变量，因而可用 `.IsNull()` 判空。**这一点成立。**

### 2.2 `lock:chest` 参数在 `AddItemEx` 上是否被接受 —— 有 3 处生产先例

| 文件 | 原文 |
|---|---|
| `puzzle_HalloweenBossEvent.mint:1110` | ``cChar.AddItemEx(`id:70028 lock:chest`, false);	// 열쇠 2개 지급`` |
| 同上 `:1114` | 同上 |
| 同上 `:1115` | ``cChar.AddItemEx(`id:70028 lock:chest`, false); // 열쇠 3개 지급`` |

- 判定：`lock:chest` 与 `id:` 同串传入 `AddItemEx` **有先例可用**，候选包把 `AddItemWithEffect("id:N lock:chest")` 改成 `AddItemEx("id:N lock:chest", bool)` 的路径成立。
- 同时注意：该先例的第二参为 **`false`**。本轮候选包对"钥匙类道具"沿用 `false`。

### 2.3 `rewardview:true` 参数在 `AddItemEx` 上是否被接受 —— 22 处生产先例

| 文件 | 原文（节选） |
|---|---|
| `item50100039.mint` | `player.AddItemEx("id:40000040 count:1 rewardview:true", true);` |
| `item50100041.mint` | `player.AddItemEx("id:50100943 count:10 rewardview:true", true);` |
| `item96242.mint` | ``player.AddItemEx(`id:63252 rewardview:true`, true);`` |

- 判定：`rewardview:true` 可直接作为 `AddItemEx` 命令串参数使用，且这些先例都带 `count:`，与候选包"按 count 发放许愿奖品"的写法一致。
- 另：`DoStript(... rewardview:true ...)` 形态在库内数量级 >1.4 万处（本轮正则计 14,564 处），说明 `rewardview` 是既有展示机制，候选包保留展示语义的方向没错。

### 2.4 `RemoveItemCls` —— 两参形态返回"实扣数量"(int)

| 文件 | 原文 |
|---|---|
| `bryce.mint:566` | `int iCouponRemoved = player.RemoveItemCls(52036, iCouponNum);` |
| `austeyn.mint:717` | 同上 |
| `Jocelin.mint:584` | 同上 |
| `bebhinn.mint:645` | 同上 |
| `730108_EventCastle.mint` | `if (me.RemoveItemCls(chestkey, 1) == 1) { ... }` |

- 判定：两参 `RemoveItemCls(classId, count)` **返回实际扣除数量**，可以直接比较。
- 候选包据此在 `RewardMessage` 分支②加 `int _removed = _player.RemoveItemCls(40000041, _needcount); if (_removed < _needcount) { 回收钥匙; return; }` —— 这不是新发明，而是与 `730108_EventCastle.mint` 同一种"扣到了才继续"写法。

### 2.5 `AddItemWithEffect` / `DoStript` / `RcvItemWithRewardView` —— 语句式调用，无判空可能

- 全库 `AddItemWithEffect` **446** 处、`RcvItemWithRewardView` **160** 处，均为语句式调用，失败态**在脚本层不可见**（无返回值可用、库内也无判空范式）。
- 这正是本轮 P1 两个缺陷的机制：`RewardMessage` 用 `AddItemWithEffect` 建钥匙、`OnExchangeWishToGift` 用 `DoStript`/`RcvItemWithRewardView` 发奖，**先扣后发且发失败不可知**。

---

## 3. 必须明示的"未证明项"（不得当成已证明）

| 编号 | 未证明的语义 | 现状 | 影响 |
|---|---|---|---|
| U1 | `AddItemEx` 第二参数（bool）的确切含义 | 只能看到既有先例：`lock:` 类用 `false`，`rewardview` 类用 `true`；无文档、无反汇编证据 | 候选包按先例取值；若语义不同，最坏是展示/锁定标志不符预期，不产生物品丢失 |
| U2 | 背包已满时 `AddItemEx` 是否返回空句柄（而不是静默丢弃） | 库内无"空位查询 API"（`FreeSlot`/`IsInventoryFull` 等 0 命中），全部靠 `AddItemEx + IsNull` 判空范式；但"满包必返空"未见显式证明 | 这是候选包的核心前提；**必须实机验证**（见 P1_CANDIDATE_APPLY.md §5） |
| U3 | `lock:chest` 落到 `AddItemEx` 后生成的实例与原 `AddItemWithEffect` 是否完全等价（同名、同锁标记、同堆叠规则） | 仅证明参数被接受，未证明产物等价 | 钥匙类道具是否有锁标记差异，需实机比对 |
| U4 | `rewardview:true` 经 `AddItemEx` 发放时的展示表现与 `DoStript(additemex(...rewardview:true))` 是否一致 | 仅证明参数可用 | 若展示不同，属体验差异，不产生物品错误；实机确认 |

> 结论口径：候选包的所有改动都建立在**生产既有先例**之上，不引入新 API、新参数；但 U1–U4 属"未能用静态证据闭环"的部分，正式部署前必须由实机验收判定，**不得在报告中写成已验证**。

---

## 4. 判空范式样本（候选包采用的写法来源）

- `comTotem.mint:498/505/514`、`item85047.mint:149`、`item85053.mint:78`：`item x = player.AddItemEx(...); if (x.IsNull()) { ... }` 型守卫，全库同类样本 40 处以上。
- 语言细节：字符串可用反引号 `` ` `` 或双引号作定界符，两种写法在库内混用；本地化文本用 `["event.prop_event.299"]` 方括号形态；提示接口常用 `ShowCaptionEx(str,"region",9000,0)` 与 `ShowCaption([...])`。

---

## 5. 证据文件

| 文件 | 内容 |
|---|---|
| `evidence/P1_API_EVIDENCE_table.md` | 本轮正则统计表（含调用数、赋值接收样本、lock/rewardview 先例原文） |
| `evidence/P1_API_EVIDENCE_raw.txt` | 逐 API 命中统计与 `jinjienpc.mint:330-360` 先例原文 |
| `evidence/EFFECTTOOL_SCAN.txt` | `effecttool.mint::UpdateTool` 全文与调用点、`30000011` 全库引用 |
