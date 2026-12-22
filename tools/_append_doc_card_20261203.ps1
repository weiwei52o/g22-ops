$ErrorActionPreference='Stop'
$p = 'D:\g20s2\docs\G20魔改知识档案.md'
$enc = New-Object System.Text.UTF8Encoding($true)
$txt = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$add = @'

---

## 政策再更正：注册只送 1 张角色卡（2026-12-03 18:45）

> 上一节「注册默认不送任何东西」已被服主口径取代：新号必须至少能建一个角色。

**口径**：注册只发 **1 张角色卡**（`mabi_shop.dbo.shop_charactercard`，type=`100_1002`，即商城「角色卡[人类]」的 classid），点券 / 积分 / 宠物卡 / 会员依旧一律不送，其余礼物仍由服主手工发。

**实现**：`Register\Register.aspx` 注册事务里，在 INSERT account 与空白 `Shop_premiumpack` 之后追加：

```sql
INSERT INTO [mabi_shop].dbo.shop_charactercard (id, tid, type, status, created)
VALUES (@id, NEWID(), '100_1002', 0, GETDATE())
```

- `cardid` 是 **IDENTITY 列**，不用也不能手填；`tid` 用 `NEWID()`；`status=0` 表示未使用。
- 发卡也可以直接调现成过程：`mabi_shop.dbo.CreateCharacterCard @account, @type`（内部就是上面这条 INSERT；`CreateDefaultCard` 插的是 `100_3001`，与现有数据里的 `100_3011/3016` 不是一回事，别混）。
- 卡被建角消耗后 `status` 变 2，并回填 `game_characterid / game_charactername / game_server`，`used` 记时间。

**重要事实（D-20261203-005）**：卡 type **不绑定种族**。把 `shop_charactercard(status=2)` 与 `mabinogi.dbo.character` 按 `game_charactername` 关联统计，`100_1002 / 100_1011 / 100_1021 / 100_3011 / 100_3016` 五种 type 都建出过 8001/8002/9001/9002/10001/10002 各族的角色。所以每号 1 张卡就够，玩家想建人类/精灵/巨人自己选，不必按种族发三张。

**type 含义**：`'100_' + product.classid`（见 `webshop.dbo.Web_BuyCharacterCard`）。`1002=角色卡[人类]`、`1011=[精灵]`、`1021=[巨人]`，各 8400 点券；`3011/3016` 是历史卡种，当前商品表里已查不到对应 classid。

**实测（zztest1801）**：POST `/Register/Register.aspx` → 注册成功；`account` points=0 credits=0；`shop_charactercard` 恰 1 行 `type=100_1002 status=0 cardid=2432951`；`shop_petcard=0`；`Shop_premiumpack` 无任何会员日期。测试数据已清，账号总数 202。

**回滚**：`D:\G22_PROJECT_MEMORY\_backups\20261203_184421\Register.aspx`（零赠送版本）。
**未验证**：新号带 1 张卡在客户端实机建角（TODO-20261203-010）。
'@
[System.IO.File]::WriteAllText($p, $txt + $add, $enc)
$bytes=[System.IO.File]::ReadAllBytes($p)
Write-Output ("doc size: " + $bytes.Length + " BOM:" + ($bytes[0] -eq 0xEF))
