# effecttool.mint::UpdateTool 最终复核（只读取证，不生成候选件）

生成时间：2026-12-29
对象：`D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Zhengzong\itemnpc\effecttool.mint`（43,816 B，`0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084`，UTF-8 BOM + CRLF，1,010 行）
证据：`evidence\EFFECTTOOL_CALLSITE.txt`、`evidence\SRC_UpdateTool_raw.txt`、`evidence\REMOVEITEMCLS_SEMANTICS.txt`

## 结论（三选一）

**有条件修复（CONDITIONAL）**，不建议直接判"可安全修复"，也不需要"暂缓"。

理由摘要：这条链的三个关键前提里，有两个已被实测坐实（同尺寸原位替换必然可容纳、原手册状态可由 `SCORE` 串确定性重建），第三个（`AddItemEx` 在背包满时是否真的返回空句柄）仍属未证前提——整个 461 家族修复都压在它上面，必须实机确认后才好下发。

---

## 1. 现行实现（逐行证据）

定义：`effecttool.mint:468-495`

```
468: server item UpdateTool(character me, character player, string _data, int _iskorea)
469: {
470: 	player.RemoveItemCls(30000011);                 // 单参删除，返回值不接收
...
489: 	item _item = player.AddItemEx("id:30000011", false);   // 不判空
490: 	string _mied = GetToolMied(_damagedata, _data, _iskorea);
491: 	_item.SetExtraDesc(_mied);                      // 空句柄直接调用
492: 	_item.SetString("SCORE", _usedata);
493: 	player.InventorySynchItem(_item);
494: 	return _item;
495: }
```

调用点：`effecttool.mint:34`（全库唯一调用）

```
 22: 	if (player.GetItemNoWithClassId(30000011) < 1){player.EndTalk(me, "");return;}
 27: 	object_list cItemList = player.GetItemList(30000011);
 28: 	int _size = cItemList.GetSize();if (_size < 1){player.EndTalk(me, "Error");return;}
 29: 	item _item = (item)cItemList.GetValue(0);
 30: 	if (!_item.IsValid()){player.EndTalk(me, "Error");return;}
 32: 	string _data = _item.GetString("SCORE") + "";
 33: 	int _find = _data.Find(",");
 34: 	if (_find < 0){_item = UpdateTool(me, player, _data, _iskorea);}   // 赋值后不判空
 66: 		if (_select == `@addgo`){_open = AddEffect(me, player, _item);}   // 直接把可能为空的 _item 传下去
```

`AddEffect` / `WeaponEffect` / `AddWord` / `SetupDamageWord` 等下游都会对传入的 `_item` 调 `GetString("SCORE")`（如 `:113`、`:147`），空句柄进入即触达未定义行为。

## 2. 问题清单

| 编号 | 问题 | 位置 | 影响 |
| --- | --- | --- | --- |
| E1 | 手册先删、后建，新建不判空 | `:470` + `:489` | 满包/创建失败时手册凭空消失，且随后对空句柄 `SetExtraDesc/SetString/InventorySynchItem` |
| E2 | 删除用**单参** | `:470` | 若单参语义为"全部删除"，玩家持 2 本手册时一次更新吞掉多本（`Bundle_Type=0/Max=0` 不可堆叠，持多本合法） |
| E3 | 调用点不判空 | `:34` | 失败继续执行，`_item` 为空仍进对话循环（`:66-71`） |
| E4 | 无失败恢复 | 全函数 | 手册是新道具（30000011 为"特效手册"，带玩家累积的 `SCORE` 数据），丢失即等于丢失玩家进度 |
| E5 | 失败无用户可见提示 | 全函数 | 玩家只感到"手册没了" |

## 3. 空间语义（任务卡要求的三问）

`30000011` 属性（`evidence\ITEMDB_KEY_PROPS.csv`）：`Bundle_Type=0`、`Bundle_Max=0`、`Inv_XSize=2`、`Inv_YSize=2` → **不可堆叠、占 2×2**。

**Q1 先建后删是否需要额外 2×2？**
是。先建时必须先有 2×2 空位，原手册仍占着它的 2×2 → 满包场景下必然失败。所以"先建后删"不可取，本结论明确。

**Q2 背包只有原手册占位时的替换行为？**
先删后建，删除本身释放的正是那块 2×2，同尺寸原位可容纳 → 即使背包除此之外全满，也能成功放入。不需要任何额外空位。这是本函数"先删后建"顺序唯一站得住的理由。

**Q3 失败时能否可靠保留原手册？**
当前**不能**（删了之后没有任何补回代码）。但可修：原手册的展示描述由 `GetToolMied(_damagedata, _data, _iskorea)` 从 `SCORE` 串确定性生成（纯字符串解析 + 条件拼接，无随机、无外部状态），因此"用原 `_data` 重建一本等价手册"在数据上是完备的——只需 `AddItemEx("id:30000011")` + `SetString("SCORE", 原_data)` + `SetExtraDesc(重算值)`。

## 4. `RemoveItemCls` 单参语义（任务卡第一问）

- 生产脚本内单参调用 **2,900** 处、双参 **1,998** 处；双参中接收/判断返回值 **353** 处。
- 原生签名（`SkillD64.dll` / `StandardD64.dll`）：`?stdapi_RemoveItemCls@core@@YAKPEAVICharacter@1@KK_N1AEBV?$CStringT...` → 形参含 `count`，返回 `unsigned long`。**脚本侧 count 缺省值无法静态证明**。
- 官方注释里单参用法多写作"전에 받은 보물상자 열쇠를 모두 제거한다"（把之前的宝箱钥匙**全部**移除，如 `701009_CastleEp1Alchemist.mint`、`701010/701011/701012/701013/701017`、`730000/730006/730007`），偏向"删除该类全部"；但注释证明的是作者意图，不是运行时语义。
- 结论：单参语义**未证**，任何依赖它的写法都不能算安全。修复必须改双参显式数量。

## 5. 修复条件（若幽幽批准，后续单独出候选件）

1. `:470` 改 `int _old = player.RemoveItemCls(30000011, 1);`，并核对 `_old == 1` 才继续（解决 E2）。
2. `:489` 后判 `_item.IsNull()`；为空则用原 `_data` 重建一本（`AddItemEx` + `SetString("SCORE", _data)` + `SetExtraDesc(GetToolMied(...))`），重建也失败则 `EndTalk` 并给"请联系GM"文案（解决 E1/E4/E5）。
3. `:491-493` 前加 `_item.IsNull()` 保护，绝不对空句柄调方法。
4. 调用点 `:34` 之后判 `_item.IsNull()`，为空直接 `EndTalk`（解决 E3）。
5. 实机验证项：满包（其余格全占）时更新手册，确认①手册不丢；②不新增物品；③`SCORE` 数据不丢。

## 6. 未证前提（必须保留，不得写成已证）

| 编号 | 未证项 | 为何关键 | 如何证实 |
| --- | --- | --- | --- |
| U1 | `AddItemEx` 在无空位时返回空句柄（而非抛错/静默失败） | 所有 `IsNull()` 判空逻辑成立的前提 | 实机满包触发一次，看提示与物品状态 |
| U2 | `AddItemEx` 第二参数 `false/true` 的确切含义 | `UpdateTool` 用 `false`、`jinjienpc:344` 用 `true`，语义未知，改动时不能乱换 | 反汇编 `StandardD64` 或实机对比表现 |
| U3 | 单参 `RemoveItemCls` 的删除数量 | E2 的严重度评估依赖它 | 实机持 2 本手册触发一次更新 |

本轮不生成候选件；上述内容仅供幽幽决定是否立项。
