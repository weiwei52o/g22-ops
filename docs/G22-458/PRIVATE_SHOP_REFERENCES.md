# G22-458 私服 NPC 商城实现调查与公开资料参考

## 第一部分：本服商城脚本实现（静态实证）

### 1.1 现役商城机制骨架（来源 E07 `youyou.mint` 原文）

```
shop npcshop;                                   // 商城对象
npcshop = me.CreateShop(`Shop_youyou`, true);   // 商店句柄，第二参 true=可购买
npcshop.AddTab("[0]药水与恢复");
npcshop.AddTab("[1]便利与材料");
npcshop.AddTab("[2]内文商城");
npcshop.AddTab("[3]内文珍品");

OnTalk(...):  ShowTalkMessage(...) + <button title='商店' keyword='@shop' />
OnChangeShopDay(character me, shop npcshop):
    tabname = "[0]药水与恢复";
    npcshop.AddItemEx(tabname, `id:XXXX count:N price:P`);
    ...
SetPulseInterval(30, 40);
```

要点：
- 商品必须在 `tabname` 已由 `AddTab` 声明的 Tab 内，`AddItemEx` 用 `tabname` 变量做分区。
- 商品行格式固定三段：`id:` 道具 ID、`count:` 每次购买数量、`price:` 单价。
- `OnChangeShopDay` 是商品刷新钩子（每日），改商品应改这一函数内的行。

### 1.2 现役 youyou.mint 基线（E07）

- 路径：`Production\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint`
- 大小 13,880 B / 151 行 / UTF-16LE+BOM / SHA256 `91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF`
- `AddTab` = 4，`AddItemEx` = 75（解析 75 条，未命中 0）
- ch1 与 house 的 `youyou.mint` **同哈希**（同一份文件两处部署）

### 1.3 全服商城脚本盘点（E09）

- 全 Prod 递归 mint 文件：23,727 个（含 `_bak` 与母本，仅作分母，不审计）
- 现役 `data\script\Zhengzong`（排除 `_bak`）：**235 个 mint**，其中 53 个含商城调用
- 定义 `AddTab` 的商城脚本：**21 条**，逐条含 SHA256（节选）：

| 服 | 脚本 | AddTab | AddItemEx | SHA256 前缀 |
|---|---|---|---|---|
| ch1/house | `enternpc\youyou.mint` | 4 | 75 | 91377D44 |
| ch1/house | `shangdian.mint` | 2 | 63 | 7F5E94AE |
| ch1/house | `blackmarket.mint` | 8 | 26 | 66ED5D10 |
| ch1/house | `jinjienpc.mint` | 5 | 185 | 8DF46965 |
| ch1/house | `perishnpc.mint` | 2 | 30 | F5C906FA |
| ch1/house | `questnpc.mint` | 2 | 16 | 733C3607 |
| ch1/house | `itemnpc\gmpanel.mint` | 1 | 16 | 3C31A60A / 12CAFF51（两端不同） |
| LoginServer64 | `shangdian.mint` | 11 | 320 | 1CFE6EE8 |
| LoginServer64 | `blackmarket.mint` | 7 | 146 | B8A77725 |
| LoginServer64 | `jinjienpc.mint` | 5 | 157 | DB3D146D |
| AuctionServer / Coordinator64 | `shangdian.mint` / `blackmarket.mint` | 2/8 | 63/26 | 与 ch1 同哈希 |

- 另有 32 个脚本只出现 `AddItemEx` 无 `AddTab`（合计 325 次），属随包官方 NPC 商店，本轮不逐条审计（E09 已如实记录计数）。

### 1.4 与"上架"直接相关的实现结论

1. 幽幽商城是**脚本驱动、无需改 itemdb、无需改客户端**：只要 ID 在 itemdb 中存在且资源存在，加一行 `AddItemEx` 即可出售。
2. 因此"能不能卖 40000019"这个问题的真正答案是：**能卖（脚本会接受），但卖出来的不是蜜蜡翅膀**——是本轮必须区分"可卖"与"是它"的原因。
3. 上架的风险点不在商城机制，而在**选错 ID**（40000019 就是这个坑）与**选到过期/限交易/任务道具版本**。

---

## 第二部分：公开资料参考（仅机制对照，不采纳任何他服 ItemID）

| 来源 | 时间 | 关键内容 | 用于核对什么 |
|---|---|---|---|
| 17173《洛奇》游戏介绍——扇着翅膀回家去 | 2005-01-22 | 女神翅膀 1000G、只能回最近村庄；蜜蜡翅膀可任选旅行手册地点、单次、仅本人、不能去未去过、**一周内（现实）失效** | 区分女神翅膀/蜜蜡翅膀；核对 expire 量级 |
| 新浪游戏《G1 天天送礼更改物品一览》 | 2005-09-05 | 周五礼物即"蜜蜡翅膀"，同机制描述 | 解释 63042"天天送礼 蜜蜡翅膀"名称来源 |
| GameFAQs Mabinogi 版 | 2008-11-20 | `Beeswax Wings` 允许传送到自选城镇，**必须至少去过一次** | 与本服文本 23131 一致；与 85101（40316 可去未去过）差异明确 |

**边界声明**：公开资料未提供可用的数值化 ItemID，本报告**不使用**任何"某服 ID=X"作为证据；本服 ID 结论 100% 来自本服 itemdb 与客户端文本表（E03/E04/E13）。未登录任何私服后台，未下载他服数据包。

一致性判定：名称（Beeswax Wings↔蜜蜡翅膀）PASS；机制（选点/单次/仅本人/不能去未去过）PASS；门槛差异（优质版可去未去过）PASS；实际传送效果 NOT TESTED（未进游戏）。
