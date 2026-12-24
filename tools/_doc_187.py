# -*- coding: utf-8 -*-
p = r"D:\g20s2\docs\G20魔改知识档案.md"

entry = """### 187. 修复：女仆伙伴卡（93881 空壳）导致玩家 888888 购买后拿不到伙伴（2026-12-05 22:05）

**现象**：玩家"柠檬"（账号 888888）在商城买"女仆伙伴"（订单 93440，24900 点券），背包得到物品"女仆伙伴角色卡"（classid 93881），双击使用只弹出未翻译通知 `script.event.item.item93757.1`，**伙伴没有发放**。

**根因（三层叠加）**

1. 商城 `product.salecode=10000011`（在售、24900）卖的 `classid=93881` 是**物品卡**，走 `BuyItem` 通道发道具，要玩家自己双击使用。
2. 93881 的服务端脚本 `data\\script\\Event\\Item\\item93881.mint`（1898 B，2019/8/23）是**空壳**，函数体只有 `player.ShowMessageView(["event.item.item93757.1"]);`，没有任何发放逻辑。同模板空壳共 10 个：93752/93753/93754/93757/93850/93880/93881/93882/93883/93967。
3. 该 key 在客户端与服务端 `local\\script\\event.china.txt` 里都不存在，所以客户端把 key 原文直接显示。物品 XML 里写的是 `pet_cardid="104_1002_730204"`，而 `104_1002_<race>` 物品卡通道在 CHG-090/091 已实测**全服 0 次成功**，不可用。

**决定性证据（发卡表 mabi_shop.dbo.shop_petcard）**

- cardid=887998：<受保护账号> / `104_4002_730201` / status=2 / game_petid=4506898162815824 / game_petname=女仆糯糯 / created 12-01 22:17:46 / used 12-01 22:19:15 —— **直发卡通道 730201 实测可领、可建宠**。
- cardid=887991：<受保护账号> / `104_4002_730204` / status=2 但 game_petid 为空、used 11-30 12:17:08 —— **730204 是死号**，领了也建不出宠物。
- `mabinogi.dbo.account_pet_ref`：888888 名下只有小马驹（petid 4504699139564277 / type 260017），**无任何 7302xx**，确认本次未发放。
- 事件日志：22:05:20 `successfully added {女仆伙伴角色卡(93881)} cash-item to inventory - order:(93440)`；22:05:30 `item {女仆伙伴角色卡(93881)} of 柠檬 used`；此后无任何伙伴创建/召唤记录。

**第二层坑：petrace 缺 730201**

`webshop.dbo.petrace` 当时只有 730204 / 730205 / 730206，**没有 730201**。`App_Code\\DataBase.cs` 的 `IsPetRace()` 就是查这张表（5 分钟静态缓存），`buy1.aspx.cs` 用它决定走 `BuyPetCard` 还是 `BuyItem`。所以**只把商品 classid 改成 730201 而不补 petrace，会变成走 BuyItem 发一个不存在的 730201 物品**，比现状更糟。必须同时补 petrace。

**处置（纯数据库操作，未重启服务端、未改任何游戏文件）**

备份目录 `D:\\g22\\_backup\\lemon_partner_fix_20261205\\`（before_product.txt / before_petrace.txt / before_account.txt / order_93440.txt / before_card_count.txt）。

单事务内执行 4 条，影响 4 行：

1. `INSERT INTO webshop.dbo.petrace (raceid, name) VALUES (730201, N'女仆伙伴')`
2. `UPDATE webshop.dbo.product SET classid = 730201 WHERE salecode = 10000011`（价格 24900 未动；100000032"伙伴卡[女仆]"本就是 730201 但 state=0 下架，未启用）
3. `INSERT INTO mabi_shop.dbo.shop_petcard (id, tid, [type], [status], created) VALUES ('888888', NEWID(), '104_4002_730201', 0, GETDATE())` → cardid=897991
4. `UPDATE mabinogi.dbo.account SET points = points + 24900 WHERE id = '888888'`（15900 → 40800，整单退款，等于这单免费）

**结果**

- 柠檬重新登录到角色选择界面即看到"女仆伙伴"卡，领取后 status 变 2 并写入 game_petid。
- 商城此后任何人买"女仆伙伴"都走 `104_4002_730201` 直发卡，不再发空壳物品。
- `IsPetRace` 静态缓存 5 分钟，最多 5 分钟后商城自动认新 petrace，**无需重启 IIS 或服务端**。

**规则（上架伙伴商品前必须自检）**

1. 伙伴商品 classid **必须**是 `petrace` 里存在的种族号，且必须是 7302xx 中实测能建宠的型号（730201 可用；730204 死号）。
2. 自检 SQL：`SELECT p.salecode, p.name, p.classid, p.state, (SELECT COUNT(*) FROM petrace t WHERE t.raceid = p.classid) AS inPetRace FROM product p WHERE p.type = 3` —— `inPetRace = 0` 的伙伴商品一律是错的。
3. 不要把伙伴做成"物品卡"（93881 这类 9xxxx + `/pet_card_item/` + `104_1002_`），该通道全服 0 成功。
"""

with open(p, "r", encoding="utf-8") as f:
    old = f.read()

new = old.rstrip("\n") + "\n\n" + entry
with open(p, "w", encoding="utf-8", newline="\n") as f:
    f.write(new)

lines = new.split("\n")
print("OK 新总行数:", len(lines))
print("末行:", repr(lines[-2]) if lines[-1] == "" else repr(lines[-1]))
