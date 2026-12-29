# A 段｜R2 候选交易原子性补充复核

- 复核对象：`D:\G22_CENTER\07_Deploy\G22-464\candidate_r2\{ch1,house}\{comReward,prop_event}.mint`
- R2 哈希：`comReward` 42,672 B `A413A33A30E0CFD741993D4E6758025E22EFB4B8CBA1640D91AA2F316698D3CF`；`prop_event` 341,916 B `013217EC1BFC47E4847B4D7DE5D1F1EFCABE75280C7D6D9995EDED5AB60845ED`（ch1 与 house 逐字节同）。
- 对照基线：生产 `comReward` 40,581 B / `prop_event` 338,270 B（哈希见 `REPORT.md`）。
- 复核方式：只读打开候选件与生产原件，按 BOM 解码（`comReward` UTF-8 BOM+CRLF，`prop_event` UTF-16LE BOM+CRLF），逐行比对；不改任何候选件。
- 口径声明：本节所有「等价」结论只在**可静态证明**的范围内成立。凡涉及运行期展示、运行期返回值含义、运行期物品堆放的结果，一律标 BLOCKED/NOTE，不写 PASS。

## 一、comReward.mint::RewardMessage

函数位置：生产 1086-1110，R2 1086-1149（`server void RewardMessage(character _player, int _needcount, int _keyid)`）。

### 1.1 原件语义（两条路径）

```
1089: if (_player.GetItemNoWithClassId(_keyid) > 0)      // 路径一：已持有该类钥匙
1091:     _player.RemoveItemCls(_keyid);                    //   单参 → 删除该类全部数量
1092:     _player.AddItemWithEffect("id:"+..+" lock:chest");//   不判返回，失败即丢钥匙
1099: if (_player.GetItemNoWithClassId(40000041) < _needcount) → 提示并 return
1105: _player.RemoveItemCls(40000041, _needcount);         // 路径二：先扣矿
1106: _player.AddItemWithEffect("id:"+..+" lock:chest");   // 后建钥匙，不判返回
```

原件缺陷（G22-461 已认定）：路径二「先扣后建」，建钥匙失败（背包满）时矿石已扣、钥匙未得，且无任何补偿。这正是 14 处「背包满先扣后发」之一。

### 1.2 R2 改动与状态转移

路径一（已持钥匙，R2 1091-1110）：

| 步骤 | R2 代码 | 成功 | 失败/异常 |
|---|---|---|---|
| 删 1 把旧钥匙 | `int _oldremoved = _player.RemoveItemCls(_keyid, 1)` | `>0` → 继续 | `=0` → **不中止**，直接落入路径二 |
| 建锁版钥匙 | `item _newkey = _player.AddItemEx("id:"+_keyid+" lock:chest", false)` | 非空 → 结束该分支 | 空 → 补回无锁旧钥匙 `AddItemEx("id:"+_keyid, false)`；补回也失败仅提示；一律 return |

路径二（铸造，R2 1114-1149）：

| 步骤 | R2 代码 | 成功 | 失败/部分成功 |
|---|---|---|---|
| 前置校验 | `GetItemNoWithClassId(40000041) < _needcount` | 足够 → 继续 | 不足 → 提示 return（不扣任何材料） |
| 先建钥匙 | `item _castkey = _player.AddItemEx("id:"+_keyid+" lock:chest", false)` | 非空 → 继续 | 空 → 提示「背包已满 无法铸造钥匙」，**不扣矿**，return ✔ |
| 扣矿并核对 | `int _removed = _player.RemoveItemCls(40000041, _needcount)` | `= _needcount` → 提示「已消耗」 | `< _needcount` → 进入补偿 |
| 回收钥匙 | `int _keyremoved = _player.RemoveItemCls(_keyid, 1)` | `>0` → 补矿 | `=0` → 不补矿，提示「铸造异常」，玩家净得 1 把锁钥匙 |
| 补矿 | `_short = _needcount - _removed; AddItemEx("id:40000041 count:"+_short, false)` | — | **数量写反，见 DEF-1** |

### 1.3 DEF-1（否决项）：补矿数量方向错误

```
1128: int _removed = _player.RemoveItemCls(40000041, _needcount);   // 实际扣走 _removed 个
1129: if (_removed < _needcount)
1132:     int _keyremoved = _player.RemoveItemCls(_keyid, 1);          // 回收本次新建的钥匙
1135:     int _short = _needcount - _removed;                          // 这是「没扣到的差额」
1136:     if (_short > 0){item _oreback = _player.AddItemEx("id:40000041 count:"+ToString(_short), false);}
```

- 应补回的是**已扣走的 `_removed`**，现补的是**未能扣到的差额** `_needcount - _removed`。
- 极端情形 `_removed = 0`（一个都没扣到）：补回 `_needcount` 个 —— 玩家材料未减反增 N 枚。
- 一般情形 `0 < _removed < _needcount`：补回量偏大，净效果仍为「多发」。
- 该路径是否可达：前置校验已保证 `数量 ≥ _needcount`，静态上「部分扣除」属异常态，但代码为异常态设计的补偿本身方向错误，一旦可达即造成材料增发；按「异常路径也必须正确」的口径，本项否决 R2 的 `comReward`。

修订方向（R3，本轮仅为建议，未生成文件）：

```
int _removed = _player.RemoveItemCls(40000041, _needcount);
if (_removed < _needcount)
{
    int _keyremoved = _player.RemoveItemCls(_keyid, 1);
    if (_keyremoved > 0)
    {
        if (_removed > 0)                                  // 只补回真正扣走的部分
        {
            item _oreback = _player.AddItemEx("id:40000041 count:"+ToString(_removed), false);
            if (_oreback.IsNull()){ /* 见 BLOCKED-2 */ }
        }
        ... 提示并 return
    }
    ... 钥匙回收失败：不补矿（保留钥匙），提示并 return
}
```

### 1.4 DEF-2 与 NOTE：路径一与原件语义分叉

- 原件 `RemoveItemCls(_keyid)` 为**单参**，语义是「删除该类全部数量」；R2 改为 `RemoveItemCls(_keyid, 1)` 只删 1 把。若玩家异常持有 2 把该类钥匙，原件净结果 = 0 把无锁 + 1 把锁；R2 净结果 = 1 把无锁 + 1 把锁。**数量结果不同**（R2 让玩家多留 1 把）。
- `_oldremoved = 0` 时不中止，继续落入路径二，会再建 1 把锁钥匙；与原件「删掉再建」的意图不一致。
- R3 建议：先取 `int _oldcount = _player.GetItemNoWithClassId(_keyid); if (_oldcount > 0){ int _r = _player.RemoveItemCls(_keyid, _oldcount); if (_r < 1){ 中止; } ... }`，并按 `_oldcount` 决定是否需要「重建多把」。此项涉及玩法口径（是否允许多把钥匙），留待幽幽拍板。
- NOTE-1：`RemoveItemCls(_keyid, 1)` 删「哪一把」不可控；若玩家持 2 把且其中一把已带 `lock:chest` 状态，锁标记可能被删掉。静态不可证。

### 1.5 展示语义分叉（BLOCKED-4）
原件建钥匙用 `AddItemWithEffect(...)`，R2 用 `AddItemEx(..., false)`。全库 `AddItemWithEffect` 446 处、**0 处带赋值**（不可拿到返回值判空），因此「既要判空又要保持原展示」在现有 API 下无法同时满足，R2 选择可判空的 `AddItemEx`。二者展示是否一致**不可静态证明**。

## 二、prop_event.mint 四档兑换

R2 行号：扣签 3983 / 4078 / 4173 / 4268；发放 4061 / 4156 / 4251 / 4294；失败补签 4064 / 4159 / 4254 / 4297。生产对应行号：扣签 3983 / 4065 / 4147 / 4229；1-3 档 `DoStript("additemex(... rewardview:true)")` 在 4054 / 4136 / 4218；第 4 档 `RcvItemWithRewardView(me, giftId)` 在 4248。

### 2.1 四档结构（同一模板，四份一致）

| 档 | 事件条件 | 扣签 | 前置数量校验 | 发放 | 扣签不足 | 发放失败 |
|---|---|---|---|---|---|---|
| 1 | `newterm_event_2013_korea && locale != korea` | 30 | `GetItemNoWithClassId < 30` → 提示 return | `count` 变量（1/2/3/10/15/7…） | 补回 `_removed`，提示 return | 补回 30，提示 return |
| 2 | `newyear2008japan && gfAutumnEvent2013 && locale == usa` | 15 | `< 15` → 提示 return | 同上（`count` 变量） | 补回 `_removed` | 补回 15 |
| 3 | `else if gfAutumnEvent2013` | 30 | `< 30` → 提示 return | 同上（`count` 变量） | 补回 `_removed` | 补回 30 |
| 4 | `else` | 50 | `< 50` → 提示 return | 固定 1 件 | 补回 `_removed` | 补回 50，末尾 `ShowCaption(["event.prop_event.300"])` 保留 |

结论：四档的失败处理**结构一致**、补偿**方向正确**（补已扣数，不补差额；发放失败时整数补回，因为扣签成功意味着恰好扣了 N 张）。

### 2.2 数量语义（可证等价）

- 1-3 档：R2 与原件的 `giftId`/`count` 分支体逐行相同（概率门限、`Random(1000)`、`switch(dummycnt)` 全部保留），发放件数相同。
- 第 4 档：原件 `RcvItemWithRewardView(me, giftId)` 无数量参数 → 语义为 1 件；R2 写 `count:1` → 件数相同。
- 唯一差异在调用**接口**，不在件数。

### 2.3 展示语义（不可证等价，BLOCKED-5 / BLOCKED-6）

- 1-3 档：原件 `me.DoStript("additemex(id:… count:… rewardview:true)")`，R2 `me.AddItemEx("id:… count:… rewardview:true", true)`。
  - `DoStript` 原生签名为 `bool ICharacter::DoStript(const wstring&, bool, unsigned long)`（`StandardD64.dll`），**有返回值**，官方四处均未接收；返回值含义（语句执行成功 ≠ 物品创建成功）不可证。
  - 全库 `AddItemEx` 带 `rewardview` 且尾参 `true` 共 22 处（示例 `item50100039.mint`：`player.AddItemEx("id:85567 count:300 rewardview:true", true);`），`rewardview` 与尾参 `false` 共现 0 处 —— 只能证明「官方存在同型写法」，不能证明「奖励界面呈现完全一致」。
- 第 4 档：原件 `RcvItemWithRewardView` 无导出符号，仅以 UTF-16 内建名注册在 `GameSystemD64.dll`（1 次命中），参数语义只能由脚本调用点反推（`(me, giftId)`，无数量）。R2 改为 `AddItemEx("id:"+giftId+" count:1 rewardview:true", true)`，**展示是否等价无法静态证明**。

### 2.4 补偿失败（BLOCKED-1/2/3 仍成立）

补回钥匙、补回矿石、补回签，三处 `AddItemEx` 的返回值均未接收/未判空（`prop_event` 补签处连返回值都不接）。补回本身失败时无第二级兜底，玩家净损失。现有 API 无「放入指定空位 / 事务回滚」能力（全库无 `RemoveItem(`/`DeleteItem`/`SetItemCount`/`GetItemCount` 等实例级删除或计数 API），故标 BLOCKED，不编造方案。

## 三、AddItemEx 两个 bool 参数语义（BLOCKED-7）

| 证据 | 内容 | 能证明什么 |
|---|---|---|
| `StandardD64.dll` / `SkillD64.dll` 符号 | `?stdapi_AddItemEx@core@@YA_KPEAVICharacter@1@AEBV?$CStringT@_W…@@_N1@Z` → `unsigned __int64 (ICharacter*, const wstring&, bool, bool)` | 存在两个 bool 形参、返回句柄型数值 |
| 全库用法统计 | 尾参 `true` 4,550 处 / `false` 1,659 处；含 `rewardview` 22 处，其中 22 处尾参均为 `true`、0 处为 `false` | 「`rewardview` + 尾参 `true`」是官方既有搭配 |
| `puzzle_HalloweenBossEvent.mint` | `cChar.AddItemEx('id:70028 lock:chest', false)` | `AddItemEx` + `lock:chest` 组合在脚本层有先例 |

结论：两个 bool 的**具体语义（尤其第二个 bool 是「奖励界面」还是「特效/所有权标记」）静态不可证**；任何「等同 `RcvItemWithRewardView` 的展示」结论均无据。相关等价性一律 BLOCKED，待实机观察。

## 四、A 段裁定

| 项 | 裁定 |
|---|---|
| `comReward` R2 可部署性 | **否决**（DEF-1 补偿方向错误 + DEF-2 语义分叉未定），需 R3；R3 制作属新授权 |
| `prop_event` R2 可部署性 | **有条件**：数量/扣签/补偿结构可复核通过；展示等价未证（BLOCKED-5/6），补偿失败无兜底（BLOCKED-1/2/3）。是否接受展示替代需幽幽拍板 |
| 三条原 BLOCKED | 全部维持，编号与含义不变 |
| 新增 BLOCKED | BLOCKED-4（`comReward` 钥匙展示接口替换）、BLOCKED-5（`prop_event` 1-3 档 `DoStript`→`AddItemEx`）、BLOCKED-6（第 4 档 `RcvItemWithRewardView`→`AddItemEx`）、BLOCKED-7（`AddItemEx` 两个 bool 语义） |
