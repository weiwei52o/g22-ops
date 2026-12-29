# G22-463 EFFECTTOOL_INVESTIGATION
## `effecttool.mint::UpdateTool` 独立调查（结论：**可安全修复**，本轮按任务卡不出候选包）

**范围**：只读取证 + 三选一结论。任务卡明确本项**不产出候选修复包**，因此本文件只给结论、方案与验证清单。

---

## 1. 现状（生产原件）

| 项 | 值 |
|---|---|
| 文件 | `GameServer64_ch1\data\script\Zhengzong\itemnpc\effecttool.mint`（house 侧同名同哈希） |
| 大小 / SHA256 | 43,816 B / `0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084` |
| mtime | 2026-12-24（已被私服改动过的现役件） |
| 函数 | `//置换手册` 注释处 `server item UpdateTool(character me, character player, string _data, int _iskorea)`，字符偏移 17,158 |

## 2. 缺陷形态：先删后建，且失败不可知

`UpdateTool` 实际顺序：

```
player.RemoveItemCls(30000011);                       // ① 先扣掉置换手册（单参，不带数量）
... 清洗属性串（剥离 |117|/|123|/|124|/|125|/|137|/|153| 段）...
string _usedata = _damagedata + "," + _data;
item _item = player.AddItemEx("id:30000011", false);  // ② 再建新手册（无判空）
_mied = GetToolMied(_damagedata, _data, _iskorea);
_item.SetExtraDesc(_mied);
_item.SetString("SCORE", _usedata);
player.InventorySynchItem(_item);
return _item;
```

第 ② 步若因背包满失败，第 ① 步已扣掉的手册不回补 → **玩家丢材料**。与 G22-461 的 14 处同类，定级 **P1**。

## 3. 决定性证据：30000011 **不可堆叠**

从 `GameServer64_ch1\data\db\itemdb.xml`（44,076,995 B）取 30000011 定义行：

| 属性 | 值 | 含义 |
|---|---|---|
| `Bundle_Type` / `Bundle_Max` | **`0` / `0`** | **不叠放**：每次 `AddItemEx` 必然新建独立实例 |
| `Category` | `/item/usable/script_keep_bundle/not_holyfire/not_given/not_dropable/` | 可使用、不可交易 |
| `Inv_XSize/Inv_YSize` | `2` / `2` | 占 2×2 格 |
| `Par_BlockUseFlag` | `true` | 阻止某些使用路径 |

**这条证据排除了最大的风险项**：因为不可堆叠，`AddItemEx` 不会返回"已持有那一叠"的句柄，也就不存在"`SetExtraDesc`/`SetString("SCORE")` 把新数据写到老手册上"的篡改风险。（这是上一轮把本项判为"需额外 API 证据"的核心顾虑，现已被 itemdb 直接否掉。）

## 4. 调用链：需同时补调用方判空

唯一调用点在 `UpdateTool` 所在 NPC 脚本的第 34 行附近（偏移 1073 起的函数体）：

```
if (player.GetItemNoWithClassId(30000011) < 1){player.EndTalk(me, "");return;}   // 前置：必须持有手册
object_list cItemList = player.GetItemList(30000011);
int _size = cItemList.GetSize(); if (_size < 1){...return;}
item _item = (item)cItemList.GetValue(0);
if (!_item.IsValid()){...return;}
string _data = _item.GetString("SCORE") + "";
int _find = _data.Find(",");
if (_find < 0){_item = UpdateTool(me, player, _data, _iskorea);}   // ← 返回值直接覆盖 _item
```

- 调用点**已保证玩家持有手册**（`GetItemNoWithClassId < 1` 直接踢出），所以 `RemoveItemCls` 一定删得到东西；
- 但返回值覆盖 `_item` 后，后续代码**直接对 `_item` 继续操作**（`_item.SetString(...)`、`InventorySynchItem(_item)` 等），**没有 null 判断**；
- 因此修复必须**两处**：`UpdateTool` 内改为"先建后删 + 判空 + 失败提示保留原手册"，调用点加 `if (_item.IsNull()){ player.EndTalk(me, ""); return; }`。只改一处会留下空引用分支。

## 5. 结论（三选一）

**选「可安全修复」**，理由三条：

1. 目标道具 `Bundle_Type=0 / Bundle_Max=0` → 不存在合堆句柄歧义，`AddItemEx` 失败时不会污染已有实例；
2. `AddItemEx` 返回 `item` 可判空、`IsNull()` 判空范式在库内有 40 处以上先例（见 `P1_API_EVIDENCE.md` §2.1、§4）；
3. 与 `jinjienpc.mint:342-344` 是同一道具的同类写法，该处用 `GetItemNoWithClassId > 0` 前置拦截，本处已有等价前置（第 22 行），只需把"先删"改成"先建再删"。

**但本轮不出候选包**（遵守任务卡"本轮不做候选包"的约束），仅登记为下一批 P1 待授权项。

## 6. 拟采用的修复设计（供授权后执行）

```mint
// 建议形态（示意，未落地、未生成候选字节）
item _newtool = player.AddItemEx("id:30000011", false);
if (_newtool.IsNull())
{
    me.ShowTalkMessage(me, "背包已满\n无法使用置换手册");
    return _newtool;                       // 不扣原手册
}
int _removed = player.RemoveItemCls(30000011, 1);   // 两参形态，可判实扣数（先例 bryce.mint:566 等）
if (_removed < 1){ player.RemoveItemCls(30000011); ... 回收 _newtool ... return null; }
```

需注意的两点（在授权阶段必须复核）：
- **单参 `RemoveItemCls(30000011)` 究竟删 1 件还是全部**，本轮**未证明**；这是现存行为，若原来是"全删"，改成"删 1"会改变原有语义 → 授权前须先确认（或直接沿用原来的单参调用，只调整顺序）。
- 若采用"先建后删"，玩家在该瞬间可能短暂持有 2 件手册；因 `Par_BlockUseFlag=true` 且 30000011 只在本脚本内被计数，未见"持有上限"校验，风险可控但需实机确认。

## 7. 授权后需要的实机验证（3 项）

| 场景 | 操作 | 预期 |
|---|---|---|
| V1 正常 | 持有 1 件手册、背包留 2×2 空位，使用置换手册 | 手册被替换为新实例，`SCORE` 属性串正确写入，旧手册不残留 |
| V2 满包 | 背包塞满（无 2×2 空位），使用置换手册 | 提示"背包已满"，**原手册仍在**，属性串不变 |
| V3 多件 | 持有 2 件手册，使用其中 1 件 | 只消耗 1 件，另一件属性不受影响（判定单参/两参删除语义） |

## 8. 关联记录

- 30000011 全库引用 10 处：`comDamage.mint:838`、`jinjienpc.mint:268/281/342/344`、`effecttool.mint:22/27/470/489`，详见 `evidence/EFFECTTOOL_SCAN.txt`。
- 本轮未改 `effecttool.mint`，生产原件哈希与 mtime 保持取证时状态。
