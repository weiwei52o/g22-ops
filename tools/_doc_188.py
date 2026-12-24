# -*- coding: utf-8 -*-
p = r"D:\g20s2\docs\G20魔改知识档案.md"
entry = """
## 188. 修复：伙伴/宠物卡商品"买完只进保管箱、双击弹问号"—— 全量切直发卡通道（2026-12-05 22:50）

**现象**：商城买女仆伙伴卡，东西进保管箱，双击只弹一句 `script.event.item.item93757.1` 问号，伙伴出不来。

**根因**：商品 `classid` 填的是**物品ID**（93881/93882/93883/93967/93880/93754/93753/93757/94132/94135），`buy1.aspx.cs` 里 `IsPetRace(classid)` 查 `webshop.dbo.petrace` 不命中 → 走 `BuyItem` 发道具。而这些物品的 `.mint` 脚本全是 1898B 空壳（只有 `player.ShowMessageView(["event.item.itemXXXX.1"]);`），93851/94132/94135 连 `.mint` 都不存在。所以"买得到、用不了"。

**正解（已验证）**：`classid` 改成**种族号**且 `petrace` 里存在该种族 → `IsPetRace` 命中 → 走 `BuyPetCard` 写 `mabi_shop.dbo.shop_petcard`（type=`104_4002_<raceid>`, status=0）→ 游戏端 `ReadPetCard` 读取 → **角色选择界面卡册直接出现** → 玩家点选创建 → `PetCard_Begin/Commit` 写 game_petid、status 0→1→2。

**实测证据**：账号 <受保护账号> 买女仆卡（730201）后，在角色选择界面成功创建女仆，全链路通。此前"`shop_petcard` 无消费方"的判断是错的——消费方是一整套存储过程（ReadPetCard / PetCard_Begin_UsingTransaction / PetCard_Commit_UsingTransaction / CreatePetCard / Gift_AcceptPetCard 等），只是 DLL 里不出现表名。

**已改 10 个商品（全部 state=1 在售）**：
| salecode | 名称 | 原 classid(物品) | 现 classid(种族) |
|---|---|---|---|
| 10000011 | 女仆伙伴 | 93881 | 730201 |
| 10000012 | 执事伙伴 | 93882 | 730205 |
| 10000269 | 伙伴[拉姆] | 94132 | 730210 |
| 10000270 | 伙伴[雷姆] | 94135 | 730209 |
| 10000271 | 伙伴[威廉] | 93967 | 730208 |
| 10000272 | 伙伴[拉格琳] | 93880 | 730207 |
| 10000273 | 贸易伙伴 | 93883 | 730206 |
| 10000077 | 金宝箱 | 93754 | 370002 |
| 10000108 | 白羊 | 93753 | 205001 |
| 10000284 | 筋斗云 | 93757 | 490017 |

**petrace 新增 4 条**：730207 拉格琳伙伴、730208 威廉伙伴、730209 雷姆伙伴、730210 拉姆伙伴（原表只有 730201/730204/730205/730206）。

**退单**：订单 93441（<受保护账号>，女仆 24900）已退，points 1194→26094，credits 543743→518892（反向冲回消费积分，避免白送积分）。订单 93440（柠檬，女仆 24900）此前已退并补卡 897991。

**关键时间窗**：`IsPetRace` 有 **5 分钟静态缓存**。改完 product/petrace 后必须等 5 分钟再测试，否则仍走旧通道。

**遗留（重要）**：`type=3 AND state=1` 的宠物商品还有 200+ 个，`classid` 仍是物品ID，且抽查 `item91730.mint`/`item94001.mint`/`item91726.mint` 等**文件根本不存在** —— 意味着这些商品买完同样进保管箱、双击无反应，也是死的。理论上应全部切成种族号走直发卡，但需先用一个便宜的（白羊 4800 / 金宝箱 8070）验证"104_4002 通道对普通宠物种族是否可创建"，确认后再批量改。

**上架自检（新增规则）**：type=3 商品上架前必须满足 `EXISTS(SELECT 1 FROM webshop.dbo.petrace WHERE raceid=product.classid)`，否则玩家买完只能拿到空壳道具。
"""
with open(p, "a", encoding="utf-8", newline="\n") as f:
    f.write(entry)
print("OK, appended", len(entry), "chars")
