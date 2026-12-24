# G22-273｜内文 NPC 商店复用与 "_youyou" 移植准备（只读研究）

- 任务编号：G22-273
- 执行日期：2026-12-23
- 执行环境：`D:\g22\_newshop\server`（正式环境，**本轮零改动、零启停、未建测试服**）
- 证据等级：全篇 E1（静态证据）；实机（E3/E4）**未执行**
- 上一基线：Git `b09453b`（G22-272）

---

## 0. 结论速览

| 项 | 结论 |
| --- | --- |
| 「内文」真实身份 | `GeneralName="shangdian01/02/03"` 的三个商店 NPC，官方文本键 `xml.npcinfo.10033`＝内文 |
| 现役显示名 | 服务端 `NpcInfo.xml` 已改指 `10034`＝**娜儿**（官方原版指 10033 内文），所以游戏里看到的是"娜儿" |
| 现役可用性 | 三个 NPC 的 `<pos region="22">` 全部封存（不向玩家暴露），商店对玩家**不可达** |
| 商店实现方式 | **纯 mint 脚本自建商店**：`CreateShop(名字, true)` + `AddTab` + `AddItemEx` + `player.OpenNPCShop(me)`；不依赖 DB 商店表 |
| 商品配置位置 | 全部写在 `data\script\Zhengzong\shangdian.mint` 内，60 条激活（商城 55 + 点卷 5）、2 条注释 |
| 能否移植给 `_youyou` | **可以**，机制与官方 175 处 NPC 商店同构；但必须用独立商店名 + 独立脚本，禁止共用 `shangdian.mint` |
| 本轮正式环境改动 | **0**（只读研究，未改任何 NPC/脚本/商品/绑定） |

---

## 1. 内文 NPC 的真实身份（不以名字猜测）

### 1.1 三层对照

| 层 | 文件 | 关键内容 |
| --- | --- | --- |
| 显示名 | `data\db\NpcInfo.xml` | `<NpcInfo ID="7300/7301/7302" GeneralName="shangdian01/02/03" LocalName="_LT[xml.npcinfo.10034]" .../>`（现役＝10034 娜儿） |
| 官方母本 | `LoginServer64\data_2025原版\db\NpcInfo.xml`（1,078,050 B，2024-06-07） | 同样 ID 7300/7301/7302，但 `LocalName="_LT[xml.npcinfo.10033]"`（＝**内文**） |
| 语言表 | `data\local\xml\NpcInfo.china.txt` | `10033 内文`、`10034 娜儿` |
| NPC 实体 | `data\db\NPC.xml` | `<npc name="_shangdian01" localname="타르라크" feature="gfDramaIria">`、`<base race="4569" .../>`、`<pos region="22" x="13553" y="38399" dir="3.006073"/>` |
| 脚本绑定 | `data\db\NPCScriptLink_KOR.xml` | `<npc name="shangdian01" script="data/script/Zhengzong/shangdian.mint"/>`（02/03 同） |

三个实体的坐标：

| NPC | region | x | y | dir |
| --- | --- | --- | --- | --- |
| `_shangdian01` | 22 | 13553 | 38399 | 3.006073 |
| `_shangdian02` | 22 | 38000 | 39600 | 5.000000 |
| `_shangdian03` | 22 | 12586 | 14802 | 5.000000 |

### 1.2 身份判定依据（为什么"内文"就是这三个）

1. 官方母本 `NpcInfo.xml` 中，`GeneralName` 为 `shangdian01/02/03` 的三条记录，唯一文案键是 `xml.npcinfo.10033`；语言表 `10033`＝内文。二者一一对应，无需按名字猜。
2. 私服改动了这三条的文案键（10033→10034），并新增 `ID="7348" GeneralName="youyou" LocalName="幽幽"`；即官方"内文商店 NPC"被换成"娜儿"外观名，机制未变。
3. 全库 `NPC.xml` / `NPCScriptLink_KOR.xml` / 全部 db XML **无任何** `npcinfo.10033` 的其它引用；"内文女神"仅出现在剧情文本 `npc.china.txt`，与商店无关。
4. 历史台账一致：`CHG-20261129-026`「卖家自加的三个站街商店 NPC（娜儿模型卖货）」明确记 `_shangdian01/02/03` 及其 region 1/14/31 原坐标；`CHG-20261129-015` 曾整体删除；`CHG-20261215-023` 恢复 19 个功能 NPC（含 shangdian01-03）；`CHG-20261222-001/002` 两轮收紧后全部封存 `region=22`。

> **口径提醒**：用户在游戏里看到的"内文"是**官方原名**；现役服务端下发的是"娜儿"。报告统一用「内文（shangdian01-03）」指代，避免与 `_youyou` 混淆。

---

## 2. 完整商店调用链

### 2.1 链路

```text
客户端点击 NPC（内文/娜儿）
  → 服务端 NPC 实体 _shangdian01   （NPC.xml，<pos region="22">）
  → NPCScriptLink_KOR.xml 绑定 shangdian01 → data/script/Zhengzong/shangdian.mint
  → mint OnLogin：
        me.Echo(...)                                  // 冒烟日志
        switch(me.GetRegionId())                      // 按 NPC 所在 region 选商店名
            region 1  → Shop_Test001
            region 14 → Shop_Test002
            region 31 → Shop_Test003
            else      → ""（空串）
        npcshop = me.CreateShop(<名>, true)            // 引擎建商店实例
        npcshop.AddTab("[0]商城") / AddTab("[1]点卷")
  → mint OnChangeShopDay(character me, shop npcshop)：    // 引擎回调（每日刷新）
        npcshop.AddItemEx(tabname, `id:X count:N price:P`)  × 62 行（60 激活）
  → mint OnTalk：对话 + 按钮「商店」→
        player.OpenNPCShop(me)                         // 引擎打开商店 UI
  → 购买：扣款（price=金币）、发货、失败处理全部由服务端引擎（MintD64 / GameSystemD64）完成
```

### 2.2 涉及文件清单

| 文件 | 大小 | 编码 | SHA256（现役） | 角色 |
| --- | --- | --- | --- | --- |
| `data\db\NPC.xml` | 4,305,566 B | UTF-16 | `f9bdafc0a5cf7c9832ed014f0f1762273cb5379d04b992112d9e7fcff9e24aca` | NPC 实体与 region |
| `data\db\NpcInfo.xml` | 1,078,246 B | UTF-8 | `12f06f8f85a15d65d931cd984b5a4263af43419a336d52b7c974b49c393517b5` | 显示名映射 |
| `data\db\NPCScriptLink_KOR.xml` | 753,940 B | UTF-8 | `771c96f1de77098e447048eb0ae18fe2181ef2d0e37eb9b0d4ee8f902d65c444` | 脚本绑定（3,788 条） |
| `data\local\xml\NpcInfo.china.txt` | 71,648 B | UTF-16 | `06e8efec6dbeb44ed3c28737f31929d1b67b15d82299f9160b3ea498c73de3d0` | 中文名 |
| `data\script\Zhengzong\shangdian.mint` | 19,140 B | UTF-16 | `7f5e94ae6fe8e4ce2c7f8b2af76abed55acf6a81f4d02d21e83f6082c7127dbb` | **商店全部实现** |
| `data\db\itemdb.xml`（只读校验用） | 44,076,995 B | UTF-8 | — | 商品 ID 存在性与参考价 |

### 2.3 引擎 API 语义（以官方脚本为旁证）

全服 8,607 个 mint 中，`CreateShop` 共 361 处调用，三种写法：

| 写法 | 处数 | 样例 | 说明 |
| --- | --- | --- | --- |
| `CreateShop("名字", true)` | 175 | `me.CreateShop(`AbbNeagh_ailla`, true)`、内文 `Shop_Test001` | **主流**：脚本自建商店，商品由 `AddItemEx` 提供 |
| `CreateShop(["文本键"])` | 159 | `me.CreateShop(["npc.dunbarton.kristell.2"])` | 走 DB/包内商店定义（店名文案来自语言表） |
| 其它两参数形式 | 27 | — | 少见变体 |

结论：内文用的 `CreateShop(名, true)` 是**官方标准写法**，不是私服发明；第二参数 `true` 的精确语义未反汇编证实（强推断为"允许脚本自定义商品/跳过包内商店定义表"），标 UNKNOWN。

补充证据（历史）：`D-20261208-001` 记录 shena/shena2 共用 `CreateShop(`EmainMach_Shena`)` 时第二实例注册失败（良性噪音），且 `data\db` 与原始包均无 `Shop.xml` 商店定义表 → 说明 `CreateShop` 的名字是**实例标识**，不是必须存在的资源键。本轮复核：全 db XML 搜 `Shop_Test` **0 命中**，进一步印证内文商店纯脚本生成。

---

## 3. 商店商品清单（62 行 / 60 激活 / 2 注释）

货币：全部为 **金币**（`AddItemEx` 仅 3 个参数：id / count / price，无其它货币通道）。
限购：脚本内**无每日限购、无等级/职业限制、无库存**，只受金币与背包格限制。

### 3.1 `[0]商城` tab（L46–L102，55 激活 + 2 注释）

| 行 | 物品 ID | 每次数量 | 售价（金币） | 脚本注释 |
| --- | --- | --- | --- | --- |
| L46 | 40000019 | 1 | 100,000 | 蜜蜡翅膀 |
| L47 | 85033 | 1000 | 100,000 | 蜜蜡翅膀 |
| L48 | 85034 | 1000 | 100,000 | 地下城蜜蜡翅膀 |
| L49 | 85636 | 1 | 500,000 | 修理保护药水 |
| L50 | 63206 | 1 | 1,000 | 修理保护药水 |
| L51 | 85871 | 1 | 10,000 | 修理保护药水 |
| L52 | 51047 | 1 | 10,000 | 修理保护药水 |
| L53 | 85038 | 1 | 5,000,000 | 修理保护药水 |
| L54 | 91210 | 1 | 100,000 | 修理保护药水 |
| L55 | 85632 | 5 | 100,000 | 修理保护药水 |
| L56 | 91562 | 1 | 10,000 | 修理保护药水 |
| L57 | 63068 | 1 | 10,000 | 修理保护药水 |
| L58 | 63024 | 1 | 50,000 | 染色药水 |
| L59 | 63069 | 1 | 50,000 | 金属染色药水 |
| L60 | 63320 | 1 | 50,000 | 宠物染色药水 |
| L61 | 63730 | 1 | 50,000 | 乐器染色药水 |
| L62 | 63275 | 1 | 50,000 | moxing染色药水 |
| L63 | 63059 | 1 | 5,000 | 修理保护药水 |
| L64 | 85691 | 1 | 10,000,000 | 修理保护药水 |
| L65 | 92018 | 1 | 10,000,000 | 修理保护药水 |
| L66 | 85692 | 10 | 5,000,000 | 魔法释放保护药水 |
| L67 | 85699 | 1 | 1,000,000 | 组合卡复活卷 30日 |
| L68 | 91469 | 1 | 5,000,000 | 黑龙气息 可染冰龙 |
| L69 | 85104 | 1 | 5,000,000 | 忘却的秘药 |
| L70 | 85103 | 1 | 100,000 | 提升装备熟练度的生锈锤子 |
| L71 | 85566 | 10 | 100,000,000 | 高级鉴定工具 |
| L72 | 85567 | 10 | 150,000,000 | 格瑞德尼的鉴定工具 |
| L73 | 85574 | 1 | 2,000,000 | 复原之精灵药水 |
| L74 | 85644 | 1 | 100,000 | 角色名/聊天文字颜色变更药水 |
| L75 | 63396 | 1 | 100,000 | 角色名/聊天文字颜色变更药水 |
| L76 | 63397 | 1 | 1,000,000 | 角色名/聊天文字颜色变更药水 |
| L77 | 91077 | 5 | 100,000 | 世界频道号角 |
| L78 | 85665 | 5 | 1,000,000 | 集结号角 |
| L79 | 85664 | 1 | 500,000 | 强效精灵武器修复药 |
| L80 | 85645 | 1 | 5,000,000 | 铁匠改造 复原工具 |
| L81 | 85578 | 1 | 1,000,000 | 铁匠改造 复原工具 |
| L82 | 91412 | 1 | 10,000,000 | 铁匠改造 复原工具 |
| L83 | 85684 | 10 | 10,000,000 | 铁匠改造 复原工具 |
| L84 | 85685 | 100 | 10,000,000 | 铁匠改造 复原工具 |
| L85 | 92019 | 1 | 1,000,000 | 铁匠改造 复原工具 |
| L86 | 91177 | 1 | 1,000,000 | 铁匠改造 复原工具 |
| L87 | 85630 | 1 | 1,000,000 | 铁匠改造 复原工具 |
| L88 | 91761 | 1 | 250,000,000 | **已注释**（未生效） |
| L89 | 91751 | 1 | 250,000,000 | **已注释**（未生效） |
| L90 | 91074 | 1 | 500,000 | 铁匠改造 复原工具（实为战斗经验药水） |
| L91 | 86016 | 2 | 5,000,000 | 骑士团侦察卷 |
| L92 | 85993 | 10 | 500,000 | 修行完成指令书 |
| L93 | 85991 | 10 | 10,000 | 再会备忘录 |
| L94 | 85992 | 10 | 10,000 | 真言备忘录 |
| L95 | 94144 | 1 | 1,000,000 | 额外装备栏位服务 |
| L96 | 94145 | 1 | 1,000,000 | 额外装备栏位开启券 |
| L97 | 52351 | 1 | 4,000,000 | 农场扩建 Lv1 |
| L98 | 52352 | 1 | 4,000,000 | 农场扩建 Lv2 |
| L99 | 52353 | 1 | 4,000,000 | 农场扩建 Lv3 |
| L100 | 52350 | 1 | 10,000,000 | 迁移至新农场 |
| L101 | 93338 | 1 | 100,000,000 | 伙伴好感糖果 |
| L102 | 93339 | 1 | 100,000,000 | 伙伴压力舒缓糖果 |

### 3.2 `[1]点卷` tab（L105–L109，5 条，全部激活）

| 行 | 物品 ID | 数量 | 售价（金币） | 英文名 |
| --- | --- | --- | --- | --- |
| L105 | 92392 | 1 | 400,000,000 | Eweca's Crystal Ball |
| L106 | 92393 | 1 | 2,000,000,000 | Winter Queen's Crystal |
| L107 | 92394 | 1 | 2,000,000,000 | Carasek's Treasure Chest |
| L108 | 92395 | 1 | 2,000,000,000 | Blaze Wing Lucky Box |
| L109 | 92396 | 1 | 1,000,000,000 | Green Crystal Ball |

> 注意：`[1]点卷` 是 **tab 名**，价格字段仍是金币 `price`（不是点券 ID）。这一点已由 `AddItemEx` 仅接受 `id/count/price` 三参数证明；"点卷"只是卖家给该分页起的名字。

### 3.3 经济安全检查（E1）

| 检查 | 方法 | 结果 |
| --- | --- | --- |
| 商品 ID 是否都存在 | 62 个 ID 逐一在 `itemdb.xml`（38,102 条）比对 | **全部存在，0 缺失** |
| 是否存在"买低卖高"套利 | `脚本单价 vs itemdb Price_Sell × count` | **0 项套利**（62 条全部买入价 ≥ 回收价） |
| 售价是否低于官方 Price_Buy | 逐项比 | 多数高于 Price_Buy（脚本定价自定），无异常低价 |
| 是否有重复条目 | 同 ID 多次出现 | 无重复 ID |
| 是否含点券/充值/兑换码物品 | 人工核对名称 | 无点券发放、无 GM 物品、无兑换码 |

---

## 4. 可直接复用 vs 必须独立复制

| 项 | 判定 | 依据 |
| --- | --- | --- |
| `CreateShop(name, true)` / `AddTab` / `AddItemEx` / `OpenNPCShop` 调用模式 | **可直接复用** | 官方 175 处 NPC 脚本同写法；引擎 API 稳定 |
| `OnLogin` 建店 + `OnChangeShopDay` 填货 的两段式结构 | **可直接复用** | 内文脚本即此结构，能避开"重复 AddItemEx 叠加" |
| `OnTalk` 里 `ShowTalkMessage` → `player.OpenNPCShop(me)` 的按钮模式 | **可直接复用** | 内文与官方 NPC 一致 |
| `shangdian.mint` 文件本身 | **禁止共用** | 与内文是同一 NPC 的脚本，改动会直接影响内文 |
| 商店实例名 `Shop_Test001/002/003` | **禁止共用** | 按 region 分派，`_youyou` 在 region 14 会撞上 `Shop_Test002`，与内文共用同一实例 → 修改任一方影响另一方（任务明确禁止） |
| 62 条商品表 | **必须复制成独立副本** | 共享即"一方改动影响另一方" |
| `GetRegionId()` 分派逻辑 | **不适用于 `_youyou`** | `_youyou` 固定 region 14，应硬编码独立商店名，不按 region 分支 |
| 商品 ID 与价格数值 | **可选复制，但需用户拍板** | 本轮按任务要求不决定 `_youyou` 卖什么 |

---

## 5. `_youyou` 最小接入方案（本轮不执行，待确认）

### 5.1 现状

- `_youyou` 实体：`<npc name="_youyou">`，`race=10001`、`<pos region="14" x="35323" y="36930" dir="30.0"/>`，同属 `npcgroup name="PartnerCharacter" use="true"`（街面唯一保留的私服实体，D-20261221-031/032、CHG-20261222-002）。
- 脚本：`data\script\Zhengzong\enternpc\youyou.mint`（1,512 B，SHA256 `9e7581490911f8f962a2714b6a1c604f0997c1fd4685d98c1fbcdd404fe58208`），现有内容只有：`OnLogin`→Echo「幽幽登录了」+ `SetPulseInterval`；`OnTalk`→「骑士团回忆」对话 + 按钮「进入回忆」`player.Move(4038,4653,3599)` / 「离开」。**无任何商店代码**。
- 绑定已存在：`NPCScriptLink_KOR.xml` 中 `youyou → enternpc/youyou.mint`。

### 5.2 方案：单文件改（推荐）

**只改 1 个文件**：`data\script\Zhengzong\enternpc\youyou.mint`

1. `OnLogin` 末尾追加（照抄内文结构，去掉 region 分支）：
   ```text
   npcshop = me.CreateShop(`Shop_youyou`, true);
   if (npcshop)
   {
       npcshop.AddTab("[0]商城");
       npcshop.AddTab("[1]兑换");
   }
   else { me.Echo("幽幽商店创建失败"); }
   ```
2. 新增 `OnChangeShopDay(character me, shop npcshop)` 回调，用 `AddItemEx` 填独立商品表（数量与品类由用户拍板，第一阶段建议先接入内文中低价段，如 63024/63069/63320/63068/63059/63206/85871/51047）。
3. `OnTalk` 在现有「骑士团回忆」按钮旁增加一个按钮：`<button title='商店' keyword='@shop'>`，`@shop` 分支执行 `player.OpenNPCShop(me)`。

**不需要改**：`NPC.xml`（位置/外观/region 不动）、`NpcInfo.xml`（名字"幽幽"不动）、`NPCScriptLink_KOR.xml`（绑定已存在）、数据库（商店无 DB 实体）、客户端资源（商店 UI 与商品来自服务端下发）。

### 5.3 关键约束（写进未来实施卡）

1. 商店名必须 **`Shop_youyou`**（或其它唯一名），**禁止** `Shop_Test001/002/003`。
2. `CreateShop` 必须放 `OnLogin`；`AddItemEx` 必须放 `OnChangeShopDay`（与内文一致），**不要**在 `OnTalk` 里重复 AddItemEx，否则每次对话叠加商品。
3. 商品表必须写在 `youyou.mint` 内，**不引用 `shangdian.mint`**、不做跨文件 include。
4. 「进入回忆」传送逻辑与现有对话文本保持原样，不替换 NPC 身份、不挪坐标。
5. 实机验收需 `_youyou` 在 region 14 街面可点开 → 商店两 tab 出现 → 购买扣金币、发货正常 → 内文（若日后解封）商店不受影响。

---

## 6. 风险、备份与回滚

| 风险 | 影响 | 缓解 |
| --- | --- | --- |
| mint 语法错误 | `_youyou` 对话全失效（NPC 变哑） | 改前 `mem.ps1 backup`；语法按内文原样复制；改后静态括号/语句配对检查 |
| 商店名与现有实例冲突 | 第二个实例注册失败（D-20261208-001 同类） | 用唯一名 `Shop_youyou` |
| `AddItemEx` 放了不存在的物品 ID | 该项静默丢失 / 引擎告警 | 上线前用 itemdb 全量校验（本次 62 条已验证全存在） |
| 在 `OnTalk` 里填货 | 商品重复叠加 | 只放 `OnChangeShopDay` |
| 与内文共用商品表 | 未来改一方影响另一方 | 强制独立副本 |
| region 依赖 | 若照抄内文 `GetRegionId` 分支，region 14 会拿到 `Shop_Test002`（内文实例） | 方案已改为固定商店名，不用 region 分支 |

- **改前备份**：`mem.ps1 backup -Path '...\enternpc\youyou.mint'`，并记录原始 SHA256 `9e7581490911f8f962a2714b6a1c604f0997c1fd4685d98c1fbcdd404fe58208`（1,512 B）。
- **回滚**：用备份文件覆盖回 `youyou.mint`，服务端重载/重登 NPC 即恢复；不影响玩家数据与内文商店。

---

## 7. 已证实 vs 待实机验证

### 7.1 E1 已证实（静态）

1. 内文＝`GeneralName=shangdian01/02/03`，官方文案键 10033，现役已改为 10034（娜儿）。
2. 三个 NPC 全部 `region=22`，不向玩家暴露；`_youyou` 在 `region=14` 街面。
3. 商店由 `shangdian.mint` 完全脚本化实现：`CreateShop` + 2 tab + 62 行 `AddItemEx`（60 激活）+ `OpenNPCShop`；db 内 `Shop_Test` 0 命中。
4. 62 个商品 ID 全部存在于 itemdb（38,102 条），0 缺失、0 套利、无重复。
5. `CreateShop(name,true)` 是官方主流写法（175 处），内文不是私服发明。
6. `_youyou` 当前脚本无商店代码，绑定已存在，加商店只需改 1 个文件。

### 7.2 UNKNOWN / 待实机（不得当事实）

| 项 | 当前判断 | 需要什么证据 |
| --- | --- | --- |
| 内文商店现在到底能不能打开 | **强推断不能**：NPC 在 region 22，脚本按 region 1/14/31 取名，else 空串 → `CreateShop("")` 应失败（脚本自带 Echo「生成Test的商店失败」） | 开服后用 GM 把角色送进 region 22 或临时解封一个 `_shangdian`，点 NPC 看是否弹商店 / 看控制台 Echo |
| 绑定名 `shangdian01`（无下划线）与定义名 `_shangdian01`（有下划线）是否被引擎忽略匹配 | 未证实（G22-269 已登记 10 条同类 enternpc 绑定 UNKNOWN） | 实机点 NPC 是否执行脚本 OnTalk |
| `CreateShop` 第二参数 `true` 的精确语义 | 强推断"允许脚本自定义商品/跳过包内商店定义" | 反汇编 MintD64/GameSystemD64 的 CreateShop 实现 |
| `AddItemEx` 与包内商店定义的关系 | 内文全脚本提供商品，包内无对应定义也能用（E1 旁证：`Shop_Test` 0 命中且历史 shena 共用实例会注册失败） | 实机打开商店看商品是否完整 |

---

## 8. 本轮边界声明

- 正式环境**零改动**：未改 `NPC.xml` / `NpcInfo.xml` / `NPCScriptLink_KOR.xml` / `shangdian.mint` / `youyou.mint` / 任何商品与数据库。
- 未启停服务端（本轮开始时服务端未运行，仅有 GameViewer* 进程；当日 11:30–11:37 的历史日志为早前运行遗留，未介入）。
- 未建测试服/隔离环境，未触碰玩家数据与保护账号 <受保护账号>/<受保护账号2>。
- 未决定 `_youyou` 最终售卖商品，未接入商店；等用户确认方案后再执行。

---

## 9. 关联

- 历史：`CHG-20261129-026`（三站街商店 NPC 来历）、`CHG-20261129-015`（删除）、`CHG-20261215-023`（恢复 19 NPC）、`CHG-20261222-001/002`（两轮封存 r22）、`D-20261208-001`（shena 共用商店名注册失败＝已知噪音）、`D-20261221-031/032`（`_youyou` 入口落点）、`TODO-20261221-027`④（shangdian/questnpc else 需补默认帖）。
- 本轮任务卡：G22-273；上一任务 G22-272（Git `b09453b`）。
- 本轮台账：INV / TEST / D / TODO（见 03/06/08/09 与 19 交接摘要）。
