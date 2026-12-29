# B 段｜effecttool.mint::UpdateTool 修复候选件

- 目标文件：`data\script\Zhengzong\itemnpc\effecttool.mint`（ch1 / house 各一份，逐字节同）
- 生产基线：43,816 B，UTF-8 + BOM，CRLF，1,010 行，SHA256 `0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084`
- 候选件：45,267 B，UTF-8 + BOM，CRLF（裸 LF 0），1,053 行，SHA256 **`21EA82705704DCC83B2E7200E0BEA968DA51B644D57FC877CA5FC62001FA787C`**（ch1 与 house 逐字节同）
- 回滚件：`rollback\{ch1,house}\effecttool.mint` = 生产原件副本，SHA256 均为 `0B19F77C…75084`

## 一、现场缺陷（生产 468-495）

```
468: server item UpdateTool(character me, character player, string _data, int _iskorea)
470:     player.RemoveItemCls(30000011);          // 单参 = 删除该类全部数量，且不判返回
489:     item _item = player.AddItemEx("id:30000011", false);   // 不判空
491:     _item.SetExtraDesc(_mied);               // 建失败时对空句柄操作
494:     return _item;                            // 空句柄直接返回调用方
调用点 34: if (_find < 0){_item = UpdateTool(me, player, _data, _iskorea);}
后续 66-71: 把 _item 传入 AddEffect / WeaponEffect / NeedEffect / AddWord / SetupDamageWord / ShowDamageWord
```

两处风险：①删光（若玩家持有 2 本手册会一起删）且不看返回值；②新建失败后对空句柄 `SetExtraDesc`/`SetString`/`InventorySynchItem` 并返回给调用方继续使用。

## 二、候选设计

### 2.1 顺序重排：先算字符串，再动原手册

`_damagedata`、`_usedata`、`_mied` 全部是纯字符串运算（`Find/Left/Mid` 剥离 `|117| |123| |124| |125| |137| |153|` 段 + 拼接 + `GetToolMied`），无随机、无物品操作，因此整体前移到删除之前。这样一旦删除成功而新建失败，仍持有可重建的完整数据（`_usedata` 里的激活内容来自原 SCORE，不丢）。

### 2.2 显式删除 1 件并核对返回

```
int _oldremoved = player.RemoveItemCls(30000011, 1);   // 双参：只删 1 件
if (_oldremoved < 1) { player.EndTalk(me, "Error"); return 0; }
```
- 双参语义（数量）在 G22-464 已取证：`RemoveItemCls` 全库单参 2,900 / 双参 1,998，双参判返回 353 处。
- 删到 0 件即中止：不建新、不写 SCORE，手册原样保留。

### 2.3 新建失败用原 SCORE 重建

```
item _item = player.AddItemEx("id:30000011", false);
if (_item.IsNull())
{
    item _back = player.AddItemEx("id:30000011", false);
    if (_back.IsNull()) { player.EndTalk(me, "手册更新失败，请联系GM"); return 0; }
    _back.SetExtraDesc(_mied);
    _back.SetString("SCORE", _usedata);
    player.InventorySynchItem(_back);
    player.EndTalk(me, "手册更新失败，请重新打开");
    return 0;
}
_item.SetExtraDesc(_mied); _item.SetString("SCORE", _usedata); player.InventorySynchItem(_item);
return 1;
```

- 重建值 `_usedata = "0=:0:," + 剥离废弃段后的原 SCORE`：玩家已激活的内容全部保留，仅做格式升级；`_mied` 由 `_damagedata`/`_data`/`_iskorea` 确定性生成，无随机成分，因此重建件与「本次更新成功后本该得到的那本」描述内容一致（差别仅在「本次正要激活的那一项」没有生效，这正是失败应有的结果）。
- 重建成功时返回 0 并提示重新打开：更新未生效，但手册不丢。

### 2.4 空间论证（为什么先删后建不会因满包失败）

- `30000011`（Effect Tool）在 itemdb 为 `Bundle_Type=0 / Max=0`，2×2、不可堆叠；删除 1 件释放的**正是原手册占用的那块 2×2 连续空位**，重建必然能放回同一块区域。
- 若改为「先建后删」：满包时需要**额外一块 2×2**，恰恰是最常见的失败场景，故不可取（这也是 461 R-1 判断该处修复必须调序的原因）。

### 2.5 返回类型 `item` → `int` 与调用点保护

- mint 脚本层**没有 null 字面量先例**：全库 `return null;` 0 处、`x = null;` 0 处；`\bnull\b` 命中 3,164 处经抽样全部为注释或 `` `null` `` 字符串（颜色值）。因此「失败时返回空句柄」在脚本层无可靠写法，`server item` 函数无法表达失败。
- 全库 `server item` 函数仅 2 个：`effecttool.mint:468 UpdateTool`、`Zhengzong\itemnpc\gmpanel.mint:304 onCreateRelic`（后者 `return _item;` 同样不判空）。故把 `UpdateTool` 改为 `server int`（1 成功 / 0 失败），并在函数内先 `EndTalk` 再返回，避免空句柄外流。
- 调用点改为：`if (UpdateTool(...) < 1){return;}`，成功后**不用返回值**，而是重新 `GetItemList(30000011)` 取句柄，按「SCORE 含逗号」（= 新版格式）挑出刚更新的那本，并逐项 `IsNull` / `IsValid` 校验；一个都挑不到则 `EndTalk` + `return`。

所用语法构造均有全库先例（`evidence\EFFECTTOOL_SYNTAX_PRECEDENT.csv`）：裸 `item` 声明 2,329、`continue` 54、`break` 3,107、`(item)list.GetValue(` 554、`object_list x = player.GetItemList(` 167、`EndTalk(me` 10,928、`server int` 定义 282。

## 三、变更范围（严格 2 处，函数外字节不动）

| 区域 | 生产位置 | 候选位置 | 变化 |
|---|---|---|---|
| 调用点 | 34 行（1 行） | 34-54 行（21 行） | 增加返回值判断 + 重新取句柄 + 空句柄保护 |
| `UpdateTool` | 468-495 行（28 行） | 488-538 行（51 行） | 返回类型改 int；字符串运算前移；双参删 1 并核对；新建判空 + 原 SCORE 重建；所有失败 `EndTalk` + `return 0` |

字节级证据（`evidence\EFFECTTOOL_BUILD_STATS.csv`）：

| 项 | ch1 | house |
|---|---|---|
| 前缀（第 1 行至调用点前）逐字节相等 | True | True |
| 中间段（调用点后至函数前）逐字节相等 | True | True |
| 尾部（函数后至文件末，22,729 字符 / 24,275 字节）逐字节相等 | True | True |
| 尾部 UTF-8 字节 SHA256 | `F27463CC49DEF3A91AFF58F89C0A036925B15D34B9A6832F8EAA5BA55256BAD5` | 同 |
| 新函数花括号净配平 | 0 | 0 |
| 编码 / BOM / 换行 | UTF-8 / EF BB BF / CRLF（裸 LF 0，原件亦 0） | 同 |

二进制对照：`AddItemEx` 返回 `unsigned __int64 (ICharacter*, const wstring&, bool, bool)`；`RemoveItemCls` 返回 `unsigned long (ICharacter*, id, count, bool, bool, const wstring&)` —— 两者均有可判定的返回量，候选件据此判空/判数量。

## 四、未覆盖项与风险

| 编号 | 内容 |
|---|---|
| TODO-1（待授权） | **满包实机验证**：背包无空位时更新手册，须验证「手册不被删丢」「重建后激活内容完整」「不再出现空句柄异常」。本任务禁止启停/进游戏，故未执行。 |
| EF-NOTE-1 | 若玩家异常持有 ≥2 本手册（该道具 `not_given`/`not_dropable`，正常不可交易），重新取句柄时按「SCORE 含逗号」挑第一本，可能挑到另一本已更新的手册而非本次新建件；原件用返回值更精确。该状态属异常态，风险接受并记录。 |
| EF-NOTE-2 | 删除后新建成功但 `SetString` 等写属性失败，脚本层无回滚 API，维持 BLOCKED 级风险（与 461 R-1 同口径）。 |
| EF-NOTE-3 | 重建成功仅提示「手册更新失败，请重新打开」，未加 GM 侧日志；如需审计可后续追加 `player.SayToAll` 或 GM 通知（会改变玩家侧可见文本，待拍板）。 |

## 五、交付件

- `candidate\ch1\effecttool.mint`、`candidate\house\effecttool.mint`
- `rollback\ch1\effecttool.mint`、`rollback\house\effecttool.mint`
- `diffs\effecttool.mint.diff`（LF 临时副本生成，仅用于阅读；字节保真以 SHA256 为准）
- `evidence\EFFECTTOOL_BUILD_STATS.csv`、`EFFECTTOOL_OLD_UpdateTool.txt`、`EFFECTTOOL_NEW_UpdateTool.txt`、`EFFECTTOOL_CALLSITE.txt`、`EFFECTTOOL_SYNTAX_PRECEDENT.csv`
- `tools\build_effecttool.ps1`、`tools\make_effecttool_evidence.ps1`
