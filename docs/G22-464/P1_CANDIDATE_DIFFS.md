# 候选件差异说明（G22-464 修订件 R2）

生成时间：2026-12-29
原则：**不覆盖 G22-463 原始候选件**，R2 另建 `candidate_r2\` 目录；G22-463 目录本轮只读。

## 1. 差异文件清单

| 文件 | 方向 | 字节 | 行数 |
| --- | --- | --- | --- |
| `diffs\comReward.prod_to_r2.diff` | 生产原件 → R2 | 3,924 | 76 |
| `diffs\comReward.v1_to_r2.diff` | G22-463 v1 → R2 | 3,681 | 73 |
| `diffs\prop_event.prod_to_r2.diff` | 生产原件 → R2 | 5,492 | 135 |
| `diffs\prop_event.v1_to_r2.diff` | G22-463 v1 → R2 | 5,465 | 132 |

生成方式（`tools\make_diffs.ps1`）：先把 UTF-16LE/BOM 原件解码为 UTF-8/LF 临时副本（`tools\_tmp\`），再用 `git diff --no-index` 比对，最后把头部统一改写为 `a/PRODUCTION|a/R1-463` → `b/R2`。临时副本仅用于生成 diff，不参与候选件字节构成。

## 2. `comReward.mint`（RewardMessage）关键改动

1. 分支①（已持钥匙）：
   - `_player.RemoveItemCls(_keyid)` → `int _oldremoved = _player.RemoveItemCls(_keyid, 1)`，并只在 `_oldremoved > 0` 时转换。
   - `AddItemWithEffect("id:… lock:chest")` → `item _newkey = AddItemEx("id:… lock:chest", false)` + `IsNull()` 判断。
   - 新建失败时 `item _oldback = AddItemEx("id:…"）` 补回原钥匙，并**单独核对** `_oldback.IsNull()`（失败给"请联系GM"文案），随后 `return`。
2. 分支②（铸造新钥匙）顺序保持官方"先建后扣"，但：
   - `AddItemWithEffect` → `AddItemEx` + `IsNull()` 判断，失败即 `return`，**不扣矿石**（这是 461 的核心修复，R2 保留）。
   - `RemoveItemCls(40000041, _needcount)` 改为接收 `int _removed`。
   - 新增部分扣除处理：回收本次新建的 1 把钥匙（双参、核对 `_keyremoved > 0`）→ 按差额 `_short` 用 `AddItemEx("id:40000041 count:"+_short)` 补矿 → 提示"材料已退回"；回收失败则不补矿并提示异常。
3. 全函数补上 `_iskorea` 双语文案（与文件内既有写法一致），`ShowCaptionEx` 与官方同签名。

## 3. `prop_event.mint`（OnExchangeWishToGift）关键改动

四档（30 / 15 / 30 / 50）统一为同一三段式：

1. 前置：`if (GetItemNoWithClassId(51070) < N) { ShowCaption(299); return; }`（保留官方）。
2. 扣减：`int _removed = me.RemoveItemCls(_itemClassId, N);`；`_removed < N` 时把已扣部分 `AddItemEx("id:51070 count:"+_removed)` 补回、提示 `.299`、`return`（**不发放**）。
3. 发放：`item _gift = me.AddItemEx(`id:`+giftId+` count:`+count+` rewardview:true`, true);`；`_gift.IsNull()` 时按 N 张签原数补回、提示 `.299`、`return`。
4. 第 4 档保留尾部 `ShowCaption(["event.prop_event.300"])`。

改动只落在 4 个删签块 + 4 个发放块（1-3 档原为 `DoStript`、第 4 档原为 `RcvItemWithRewardView`），其余随机/掉落表/`dummycnt` 等逻辑一字未动。

## 4. 与 v1 的差异要点（为什么必须再改一版）

| 点 | v1（G22-463） | R2 |
| --- | --- | --- |
| 扣矿部分成功 | 只回收钥匙，已扣矿石被吞 | 回收钥匙 + 按差额补矿 |
| 钥匙回收 | 单参、不判返回 | 双参 `…,1` + 判断 `_keyremoved > 0` |
| 旧钥匙删/补 | 单参删、补回不判空 | 双参删 1、补回单独判空 |
| 许愿签顺序 | 先发后扣（不检查扣减结果） | 先扣（检查实扣）后发（检查发放） |
| 四档发放 API | 2 档 `DoStript` 混用 | 四档统一 `AddItemEx` + `IsNull()` |

## 5. 复核步骤（可复跑）

```powershell
# 1) 重新生成 R2 候选件（从生产原件出发）
& 'D:\G22_CENTER\07_Deploy\G22-464\tools\build_r2.ps1'
# 2) 核验哈希 / 编码 / 函数外字节一致性
& 'D:\G22_CENTER\07_Deploy\G22-464\tools\verify_v2.ps1'
# 3) 重新生成 4 份 diff
& 'D:\G22_CENTER\07_Deploy\G22-464\tools\make_diffs.ps1'
```

预期：`comReward` 42,672 B `A413A33A…98D3CF`；`prop_event` 341,916 B `013217EC…0845ED`；ch1 与 house 两份逐字节相同。

## 6. 编码与换行保真

| 文件 | 编码 | BOM | CRLF | 裸 LF |
| --- | --- | --- | --- | --- |
| `comReward.mint`（R2） | UTF-8 | `EF BB BF` | 1,205 | 0 |
| `prop_event.mint`（R2） | UTF-16LE | `FF FE` | 6,382 | 0 |

生产原件对应值分别为 UTF-8+`EF BB BF`+1,166 CRLF+0 裸 LF、UTF-16LE+`FF FE`+6,330 CRLF+0 裸 LF；行数增量全部来自新增的判断/补偿语句，无换行风格变化。
