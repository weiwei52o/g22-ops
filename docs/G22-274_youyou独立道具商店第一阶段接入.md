# G22-274｜"_youyou" 独立道具商店第一阶段接入

- 任务编号：G22-274
- 执行日期：2026-12-23
- 前置：G22-273（内文商店复用研究，D-20261223-020）
- 修改范围：**仅 1 个文件** `GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint`
- 服务启停：**未启停**（正式服务在本轮全程未启动/未重启）
- 证据等级：E1 静态验证 PASS；E0 实机 **NOT RUN**

---

## 0. 结论速览

| 项 | 结果 |
|---|---|
| 接入方式 | 复用 G22-273 已验证官方 API：`CreateShop` / `AddTab` / `AddItemEx` / `OpenNPCShop` |
| 商店实例名 | `Shop_youyou`（**未**使用 `Shop_Test001/002/003`） |
| 商品来源 | **独立配置**，未引用 `shangdian.mint` 商品表 |
| 商品数量 | 16 项，分 2 个 tab（10 + 6） |
| 货币 | 全部金币，脚本内无限购、无库存 |
| 原有功能 | 骑士团回忆对话 + `player.Move(4038,4653,3599)` 传送**完整保留** |
| 文件变化 | 1,512 B → 5,192 B；SHA256 `9e758149…58208` → `338267d7…a3968` |
| 静态验证 | PASS |
| 实机验证 | NOT RUN（未开维护窗口） |

---

## 1. 边界与基线

- 唯一服务端：`D:\g22\_newshop\server`
- 目标频道：`GameServer64_ch1`
- Git 基线（改动前）：`dc6c285f5da0392254424871216db5b372311614`（G22-273），HEAD == origin/main，工作区干净
- 禁止重提五条红线本轮无触碰
- 未触碰：`NPC.xml`、`NpcInfo.xml`、`NPCScriptLink_KOR.xml`、数据库、客户端资源、玩家数据、保护账号（<受保护账号>/<受保护账号2>）

### 1.1 绑定关系（只读核实，未修改）

```
<data\db\NPCScriptLink_KOR.xml>
  <npc name="youyou" script="data/script/Zhengzong/enternpc/youyou.mint" />
```

绑定名 `youyou` → 脚本 `youyou.mint`，NPC 定义名 `_youyou`（`NpcInfo ID="7348" GeneralName="youyou" LocalName="幽幽"`）。
**下划线差异为引擎既有容忍行为**（本轮未改绑定，靠实机最终确认）。

---

## 2. 修改前状态（`youyou.mint` 40 行 / 1,512 B / UTF-16 LE BOM）

```
//NPC初始化
server void OnLogin(character me)
{
    me.Echo("幽幽登录了");
    me.SetPulseInterval(30, 40);
}
server void OnPulse(character me)
{
}
server void OnTalk(character me, character player, item giftItem)
{
    if (player.IsPet()) { player.EndTalk(me, ""); return; }
    string _desc = "";
    _desc += "这里是骑士团过往的一段回忆。<br/>";
    _desc += "踏入其中，便能见到留在回忆里的同伴，接受他们留下的历练。<br/>";
    _desc += "<button title=<进入回忆> keyword=<@enter> />";
    _desc += "<button title=<离开> keyword=<@bye> />";
    player.ShowTalkMessage(me, _desc);
    string _select = player.SelectInTalk();
    if (_select == `@enter`) { player.Move(4038, 4653, 3599); }
    else if (_select == `@bye`) { player.EndTalk(me, ""); return; }
    player.EndTalk(me, "");
}
```

- 哈希：`9e7581490911f8f962a2714b6a1c604f0997c1fd4685d98c1fbcdd404fe58208`
- 无任何商店代码，无 `OnChangeShopDay`

---

## 3. 最终改动（3 处，其余逐字保留）

### 3.1 `OnLogin` 增加建店（在第 6、7 行之间插入 18 行）

```
shop npcshop;
npcshop = me.CreateShop(`Shop_youyou`, true);
if (!npcshop.IsNull())
{
    me.Echo("生成幽幽商店成功");

    string  tabname = "[0]药水与恢复";
    npcshop.AddTab(tabname);

    tabname = "[1]便利与材料";
    npcshop.AddTab(tabname);
}
else
{
    me.Echo("生成幽幽商店失败");
}
```

- 写法与 `shangdian.mint` L34–L41 同构：`shop npcshop;` + `CreateShop(反引号名, true)` + `IsNull()` 判空 + `else` Echo 失败
- **与内文的关键差异**：内文按 `me.GetRegionId()` 分派 `Shop_Test001/002/003` 并 `else` 传空串；本店**固定单名**、无 region 分支，规避 G22-273 §7.2 的 UNKNOWN-①（region 22 下空串建店）
- `me.SetPulseInterval(30, 40)` 保持原位（移到建店之后，语义不变）

### 3.2 新增 `OnChangeShopDay`（回调签名照抄 `shangdian.mint`）

```
server void OnChangeShopDay(character me, shop npcshop)
{
    string  tabname = "[0]药水与恢复";
    ...16 行 AddItemEx...
    tabname = "[1]便利与材料";
    ...6 行 AddItemEx...
}
```

### 3.3 `OnTalk` 增加商店按钮与分支

| 位置 | 改动 |
|---|---|
| 描述文本 | 新增 1 行 `"也可以看看我备着的一些日常用品。<br/>"` |
| 按钮 | 新增 `<button title=<商店> keyword=<@shop> />`，位于「进入回忆」与「离开」之间 |
| 分支 | 新增 `else if (_select == `@shop`)` → `ShowTalkMessage` + `player.OpenNPCShop(me)` + `return` |
| 保留 | 宠物拦截、`@enter` 传送、`@bye` 结束、末尾 `EndTalk` 全部原样 |

---

## 4. 最终商品配置（16 项）

定价原则：`price >= Price_Buy` 且 `price > Price_Sell × count`（**无回收套利**）；全部金币支付；脚本内**无限购、无库存、无等级门槛**。

### 4.1 `[0]药水与恢复`（10 项）

| 商品 ID | 名称 | count | 售价 | ItemDB Price_Buy | Price_Sell | 净套利 |
|---|---|---|---|---|---|---|
| 51001 | 生命药水 10 点 | 1 | 1,000 | 500 | 0 | -1,000 |
| 51006 | 魔法药水 10 点 | 1 | 1,000 | 150 | 0 | -1,000 |
| 51011 | 体力药水 10 点 | 1 | 1,000 | 500 | 0 | -1,000 |
| 51021 | 生命魔法药水 10 点 | 1 | 1,500 | 250 | 0 | -1,500 |
| 51157 | 生命药水 50 点 | 1 | 2,000 | 100 | 0 | -2,000 |
| 51158 | 魔法药水 50 点 | 1 | 2,000 | 100 | 0 | -2,000 |
| 51159 | 体力药水 50 点 | 1 | 2,000 | 100 | 0 | -2,000 |
| 51170 | 生命药水 500 点 | 1 | 20,000 | 100 | 0 | -20,000 |
| 1139 | 凤凰羽毛 | 5 | 5,000 | 100 | 0 | -5,000 |
| 60005 | 绷带 | 10 | 3,000 | 500 | 0 | -3,000 |

### 4.2 `[1]便利与材料`（6 项）

| 商品 ID | 名称 | count | 售价 | Price_Buy | Price_Sell | 净套利 |
|---|---|---|---|---|---|---|
| 8113 | 远程铁匠铺修理券 | 1 | 10,000 | 100 | 0 | -10,000 |
| 85991 | 再会备忘录 | 1 | 10,000 | 10,000 | 0 | -10,000 |
| 85992 | 真言备忘录 | 1 | 10,000 | 10,000 | 0 | -10,000 |
| 63002 | 木柴 | 100 | 5,000 | 20 | 0 | -5,000 |
| 60006 | 粗线团 | 10 | 2,000 | 30 | 3 | -1,970 |
| 52003 | 铁钉 | 10 | 1,500 | 3 | 0 | -1,500 |

全部 16 项：**ItemDB 存在性 100% 命中，0 缺失，0 重复，0 套利**。

---

## 5. 候选筛选与排除

### 5.1 纳入依据（逐项核对）

1. `data\db\itemdb.xml`（38,102 条）中存在且 `DB_StoreType` 为普通可交易类型（ST=2；1139/8113 为 ST=1 的消耗品/券，仍属普通道具）
2. 中文名经 `Text_Name1 → _LT[xml.itemdb.N] → ItemDB.china.txt`（UTF-8 BOM，`N\t中文名`）二次映射核对，非凭 ID 猜名
3. 无任务专用标记、非 GM 工具、非兑换凭证、非点券商品
4. `price` 高于 `Price_Sell × count`，不存在"买低卖高"

### 5.2 明确排除

| 类别 | 举例 | 排除理由 |
|---|---|---|
| 内文高价鉴定工具 | 85566 / 85567 | 照搬会破坏经济平衡（G22-273 §3.3） |
| 内文点券页天价项 | 92392–92396 | 点券经济，第一阶段不开放 |
| 已注释的天价项 | 91761（250,000,000）/ 91751 | 内文自身已注释，非在售 |
| 染色药水 | 63024 / 63069 / 63320 / 63730 / 63275 | 内文各 50,000，价格档次未定 |
| 高度药水 / 战斗力弱化 | 51047 / 85871 / 63059 | 影响战斗表现，需另行评估 |
| 兼职专用布料 / "兼职用"系列 | 5250085–5250088 等 | 兼职流程专用，非通用商品 |

### 5.3 未纳入但可见的候选（后续可扩）

凤凰羽毛以外的复活类、51026/51027 复合药水、60023–60026 皮革（Sell=30，需逐个设价）、45127/45128 弓箭（Buy=1，单价过低无意义）、8157/8159/8160 其它修理券。**本轮不自行添加**（任务卡第二条限制）。

---

## 6. 静态验证（E1）—— PASS

| 检查项 | 方法 | 结果 |
|---|---|---|
| 文件编码 | 前 2 字节 | `FF FE` = UTF-16 LE BOM ✅ |
| 行尾 | 全文扫描 | CRLF，92 行 ✅ |
| 大括号平衡 | 计数 | `{`=10 / `}`=10 ✅ |
| 圆括号平衡 | 计数 | `(`=42 / `)`=42 ✅ |
| 商店实例名唯一 | 全文匹配 | `CreateShop(`Shop_youyou`, true)` 1 处 ✅ |
| 未使用测试商店 | 全文匹配 `Shop_Test` | **0 处** ✅ |
| 商店名冲突 | 全服 8,607 个 mint 扫描 | `Shop_youyou` 仅本文件 2 处（1 处代码 + 1 处注释） ✅ |
| 打开商店 | `OpenNPCShop` | 1 处，在 `@shop` 分支 ✅ |
| Tab 注册 | `AddTab` | 2 处（`[0]药水与恢复` / `[1]便利与材料`） ✅ |
| 商品行 | `AddItemEx` | 16 条，与清单逐项一致 ✅ |
| 商品存在性 | itemdb 反查 | 16/16 命中 ✅ |
| 价格套利 | `Price_Sell×count - price` | 16/16 ≤ 0 ✅ |
| 未引用内文商品表 | 全文匹配 `shangdian` | 0 处 ✅ |
| 原有传送保留 | 匹配 `Move(4038, 4653, 3599)` | 存在 ✅ |
| 宠物拦截保留 | 匹配 `player.IsPet()` | 存在 ✅ |
| 回滚可用 | 备份件哈希比对 | 与原哈希一致 ✅ |

### 6.1 脚本缓存失效证据（关键，避免"改了不生效"）

`GameServer64_ch1\cache\script_cache\mint@cache.xml` 中本脚本条目：

```
<script>data\script\zhengzong\enternpc\youyou.mint</script>
<lastwritten>317f6d3d01dd9157</lastwritten>
<cachedfile>EA03EFBC90A19AB1A360C43CBB2D79B4</cachedfile>
```

- `317f6d3d01dd9157` 按小端还原 = FILETIME `0x1DD9157317F6D3D` = 原文件 mtime `2026-12-21T14:25:56.9599805Z` **完全一致**
- 证明：**缓存键 = 脚本 mtime**，与内容哈希无关
- 新文件 mtime = `2026-12-23T04:59:35.1347360Z`（FILETIME `0x1DD929A6793E4A0`），与登记值不同 → 引擎启动时判定失效并重编译
- 结论：**无需手工删除缓存**；若实机仍显示旧行为，第一步删 `script_cache` 重试

---

## 7. 实机验证（E0）—— NOT RUN

未开维护窗口，以下全部 **NOT RUN**，不得视为通过：

| 编号 | 项目 | 状态 |
|---|---|---|
| V1 | `_youyou` 在 region 14 正常显示、可对话 | NOT RUN |
| V2 | 原「骑士团回忆」传送仍可用 | NOT RUN |
| V3 | 「商店」按钮可点击，商店面板正常打开 | NOT RUN |
| V4 | 两个 tab 与 16 项商品正确显示（名称/价格/图标） | NOT RUN |
| V5 | 用**非保护角色**购买 1 项低价商品（建议 51001 / 1,000 金币），确认扣款与到账 | NOT RUN |
| V6 | 购买后 `me.Echo` 无「生成幽幽商店失败」 | NOT RUN |
| V7 | 与内文商店互不影响（内文 region 22 封存，暂不可达，改为验证不与任何在售商店串货） | NOT RUN |

### 7.1 仍需实机确认的三项 UNKNOWN（承接 G22-273 §7.2）

1. `CreateShop(名, true)` 第二参数 `true` 的精确语义（官方主流写法为 true，175 处）
2. 绑定名 `youyou` 与定义名 `_youyou` 的下划线差异是否被引擎忽略（本轮未改绑定，若实机不出对话即为该问题）
3. `OnChangeShopDay` 新增回调是否与既有 8,607 个 mint 编译共存无冲突（签名已与 `shangdian.mint` 逐字符对齐）

---

## 8. 备份 / SHA256 / 回滚

### 8.1 备份

- 目录：`D:\G22_PROJECT_MEMORY\_backups\20261223_125918\`
- 文件：`youyou.mint`（1,512 B，UTF-16 LE BOM，mtime `2026-12-21T14:25:56Z`）
- SHA256：`9e7581490911f8f962a2714b6a1c604f0997c1fd4685d98c1fbcdd404fe58208`

### 8.2 改动后

- 大小：5,192 B
- SHA256：`338267d725d682a83a3ef777046ed0d4c8543c4e3818fce2272ebf4a5f0a3968`
- mtime：`2026-12-23T12:59:35+08:00`

### 8.3 回滚步骤（3 步，可完全复原）

```powershell
# 1) 回填原件
Copy-Item -LiteralPath "D:\G22_PROJECT_MEMORY\_backups\20261223_125918\youyou.mint" `
  -Destination "D:\g22\_newshop\server\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint" -Force
# 2) 校验哈希必须等于 9e758149...58208
(Get-FileHash "D:\g22\_newshop\server\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint" -Algorithm SHA256).Hash
# 3) 强制刷新 mtime（触发缓存重编译）
(Get-Item "D:\g22\_newshop\server\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint").LastWriteTime = Get-Date
```

回滚后 `mint@cache.xml` 的 `lastwritten` 与新 mtime 不符 → 引擎自动重编译旧脚本。备份件 mtime 已随 `Copy-Item` 保留，故第 3 步必须执行。

---

## 9. 未纳入范围 / 待决

1. **house 频道未改**：`GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint` 存在同源副本，仍为 1,512 B 旧版。本轮任务卡限定 ch1 单文件，**属扩大范围，未动**。若玩家可进入 house 频道并遇到 `_youyou`，该频道仍为无商店版本 → 是否镜像需另行决定。
2. **商品是否扩表**：16 项为第一阶段最小集，皮革/复合药水/其它修理券待评估。
3. **客户端 `ItemDB.china.txt` 被启动器整包重下覆盖**（BUG-20261223-002）未修，本轮商品中文名依赖该文件；若被覆盖后显示异常，属既有缺陷，不在本轮范围。
4. 实机 V1–V7 全部待开服执行。

---

## 10. 关联

- G22-273：内文 NPC 商店复用与移植准备（D-20261223-020）
- G22-271 / G22-272：记录书经验下调与核算（D-20261223-019）
- 决策：D-20261223-018（`_youyou` 保留并承担道具售卖）、D-20261223-020（接入方案）
- 本轮新增台账：CHG-20261223-015、TEST-20261223-022、TODO-20261223-026、D-20261223-021

---

（本报告由 G22 永久记忆体系 §2 改动八件事流程生成；静态 E1 PASS、实机 E0 NOT RUN，二者未混用。）
