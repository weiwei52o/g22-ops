# G22-357A｜三项修改失败路径分析

本文件只做静态失败路径推演，全部引用行号均指 **staged 文件**（`07_Deploy\G22-357\staged\{ch1|house}\Zhengzong\...`，双服同哈希）。危险程度口径：`PASS`＝该路径已闭合或不存在；`WARNING`＝存在残留风险但本轮不修（不在授权范围）；`BLOCK`＝会阻断部署。

语义前提（不是本轮推测，是 G22-317 已成文的取证）：

| 语义 | 证据 |
| --- | --- |
| `AddItemEx` 背包不足时返回**空 item**，`IsNull()` 为真，不抛异常、不进邮箱 | `06_Documentation\G22-317\G22-317_报告.md` §2 对照表；官方 `Korea\NPC\Tara_Rath\Sinead.mint:2221-2226` |
| 单参 `RemoveItemCls(id)` = 清空该类**全部**实例；双参 `RemoveItemCls(id,n)` = 移除 n 个 | `G22-317_报告.md` §2；`dungeon2\comTotem.mint:498,504`、`Event\Item\item50100022.mint:20` |
| `DestroyItem(item)` 删除**指定实例**，且有布尔返回值 | 全树 `data\script` 实测 387 处 / 166 文件；返回值被用作条件的有 `monster_event.mint:149,291,410`、`pc_event.mint:19159`、`portal_condition.mint:1485` |
| `GetItemList(id)` + `(item)GetValue(i)` + `IsValid()` 是取已有实例的标准写法 | `G22-317_报告.md` §2；`Zhengzong\blackmarket.mint:360-363` |

---

## A. tailormgr.mint::OnExchange

改后关键行：L348 校验材料 1、**L349（已修）校验材料 2**、L351/L352 扣两种材料、L354 发成品、L356 `EndTalk("Finish")`。

| 编号 | 失败路径 | 控制流 | 材料 | 成品 | 级别 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 材料 1 不足 | L348 `EndTalk` + `return`，L351/L352/L354 都不执行 | 不扣 | 不发 | PASS |
| A-2 | 材料 2 不足、材料 1 充足 | L349（修后）`EndTalk` + `return` | 不扣 | 不发 | PASS |
| A-3 | 两种都足 | 正常扣两笔、发 `_kindid` 个成品 | 扣 | 发 | PASS |
| A-4 | `_kindid` 越界（非 1/2/5/10） | L343 `_kindid<1 || >10` 直接 `return`（静默） | 不扣 | 不发 | PASS |
| A-5 | 需求量算成负数 | `_needitemcount = 50 - _level*2`；`_level` 上限 9（L237 `_level>9` 拒绝升级、L63 仅 `<10` 显示升级按钮），故最小 32 > 0 | — | — | PASS |
| A-6 | **两种材料都够但背包满** | L354 `player.AddItemEx(...)` **返回值被丢弃**，材料已在 L351/L352 扣掉 → **扣料不发货** | 已扣 | 丢失 | **WARNING**（既有缺陷，318 P1-121，本轮不修） |

**A-6 的可达性与影响边界（必须写清，避免被当成新引入的问题）**

- 该缺陷在 G22-357 之前就存在，357 未改 L354，也未改变其可达条件：无论修前修后，「两种材料都够」都是主路径。
- 修前反而更**容易**走到 L354：L349 用材料 1 误判材料 2，材料 2 不足也会落到 L354，那时是「材料 2 不足也发成品」。所以本次 A 修复**降低**了 L354 的暴露面，没有放大它。
- 修前「材料 2 不足」时 L352 `RemoveItemCls(_needitemid2, _usecount2)` 在数量不足下的实际行为**未取证**（是清空可用量、还是整笔失败），属 UNKNOWN；此路径在修后已不可达，故不再追。

结论：A 项 **PASS**，附带 A-6 的 **WARNING**（残留、需单独立项，不构成对本包的阻断）。

---

## B. effecttool.mint::UpdateTool（安全置换）

改后结构：调用点 L34-40 → 函数 L474 起 → 旧件守卫 L478-484 → 建新件 L503 → 判空 L504-510 → 写属性/SCORE/同步 L511-514 → 销毁旧件 L515。

| 编号 | 失败路径 | 控制流 | 旧手册 | 新手册 | 级别 |
| --- | --- | --- | --- | --- | --- |
| B-1 | 背包满，`AddItemEx` 返回空 | L504 `IsNull()` → `EndTalk` 提示「背包空间不足…旧手册已保留」→ `return`；调用点 L38 再 `return` | **保留**（销毁在 L515，未执行） | 无 | PASS |
| B-2 | 传入的旧手册对象无效 | L478 `!_olditem.IsValid()` → `EndTalk` → 返回该无效对象；调用点 L39 `!IsValid()` → `return` | 原样（本就无效） | 无 | PASS（依赖 L38 + L39 两道守卫，二者缺一即会带无效对象继续走菜单） |
| B-3 | 属性写入「失败」 | `SetExtraDesc`/`SetString` 无返回值语义，不能失败；若引擎侧静默未生效，新件 SCORE 不含逗号 → 下次对话再进 `UpdateTool` 再置换一次 | 每次都被销毁 | 每次重建 | WARNING（不会增殖、不会丢失，只会重复置换一次/次对话，需实机观察） |
| B-4 | `InventorySynchItem` 失败 | 无返回值；服务端 SCORE 已写入，仅客户端显示可能滞后 | 已销毁 | 存在但显示旧 | WARNING（不可观测，属表现层） |
| B-5 | `DestroyItem` 返回 false | **返回值未判**（L515 直接调用）。官方同族写法是 `if (x.DestroyItem(y)){...}`（`monster_event.mint:149`），说明会失败 | **残留** | 已建 | WARNING（方向安全：多一件而非少一件；但旧件仍是旧格式，玩家再对话会再置换，理论上可攒出多本功能相同的手册） |
| B-6 | 身上有多本旧手册 | 只 `GetValue(0)` 取一本，只销毁这一本实例，其余不动 | 其余保留 | 1 本 | PASS（原码单参 `RemoveItemCls(30000011)` 会全清，这是本次修正的核心） |
| B-7 | 重复领取 | 升级成功后新件 SCORE 含逗号，`_find >= 0`，不再进入 `UpdateTool` | — | — | PASS |
| B-8 | 签名变更漏改调用点 | 全树 `data\script` 实测 `UpdateTool` 仅 2 处命中：定义（effecttool.mint:474）与调用（:34），无 `extern` 引用 | — | — | PASS |

补充：B-1/B-2 的 `EndTalk` 发生在函数内部，调用点只做 `return`，**不会二次 `EndTalk`**，不会出现重复关闭对话的表现问题。

结论：B 项 **PASS**，附带 B-3/B-4/B-5 三条 **WARNING**。其中 B-5 是本项最值得注意的一条：销毁失败时是「多一件」而不是「少一件」，不构成数据丢失，但也不再是严格的「恰好一本」。

---

## C. xinshou.mint 圣杯补发（S2 段 L91-107）

| 编号 | 失败路径 | 控制流 | 状态副作用 | 级别 |
| --- | --- | --- | --- | --- |
| C-1 | 背包满，`AddItemEx` 返回空 | L95 `IsNull()` → L97 文案 → L98 `EndTalk` → L99 `return` | 不写 `SCORE`、不 `InventorySynchItem`、不发 keyword、不接任务 | PASS |
| C-2 | 失败后是否还继续走后续业务 | `return` 在 `OnTalk` 顶层，S1（L109）、200805 补发（L119）、服务菜单（L125+）全部不执行 | — | PASS |
| C-3 | 重复触发 | 门外条件 `GetItemNoWithClassId(30000002) < 1`；成功后计数 ≥1，条件不成立 → 不再进入 | 失败时计数仍 0，下次可重试（设计如此，不产生多件） | PASS |
| C-4 | 玩家已有多件圣杯 | 条件 `< 1` 直接排除，不会叠加 | — | PASS |
| C-5 | `AddItemEx(..., true)` 第二参数语义 | 未取证（`true` 与 `false` 在官方脚本中并存）；只影响发放行为细节，不影响 `IsNull()` 判定的有效性 | — | WARNING（信息缺口，非缺陷） |

结论：C 项 **PASS**，附 C-5 一条 WARNING（语义未知，不影响本次修法正确性）。

---

## 汇总

| 项 | 结论 | WARNING 条数 | BLOCK |
| --- | --- | --- | --- |
| A tailormgr | PASS | 1（L354 扣料不发货，既有 P1，本轮不修） | 0 |
| B effecttool | PASS | 3（B-3 重复置换 / B-4 同步不可观测 / B-5 销毁返回值未判） | 0 |
| C xinshou | PASS | 1（C-5 第二参数语义未知） | 0 |
| apply/rollback 脚本 | PASS | 1（写入阶段无自动回滚，需 rollback.ps1） | 0 |

**总判定：无 BLOCK，静态层面允许部署；五条 WARNING 均为既有残余或不可观测项，不构成本包阻断，但需在部署后实机观察项中逐条盯。**
