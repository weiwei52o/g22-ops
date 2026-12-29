# G22-456 CHANGELOG

- 变更对象：幽幽 NPC（`_youyou` / NpcInfo 7348 / `youyou.mint`）
- 变更性质：**纯文本字面修改 4 行**，不改结构、不改商品、不改价格、不改支付、不改客户端
- 变更时间：2026-12-29 11:11（+08:00）
- 变更前 SHA256：`8FC4DABAF3D5F507F7D43A09535681BC7D2821D32E9C79B5BED8BDCB878FFCF2`（13,896 B）
- 变更后 SHA256：`91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF`（13,880 B）

## 1. 涉及物理文件（2 个）

| # | 路径 | 改前哈希 | 改后哈希 |
|---|---|---|---|
| 1 | `D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint` | `8FC4DABA…FFCF2` | `91377D44…62FEF` |
| 2 | `D:\G22_CENTER\01_Server\Production\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint` | `8FC4DABA…FFCF2` | `91377D44…62FEF` |

> `D:\g22\_newshop\server\GameServer64_ch1\...\youyou.mint` 是 **Junction** 指向 `D:\G22_CENTER\01_Server\Production`（E01 §4），改 ch1 即同体，无需单独写第三次。

## 2. 逐行变更（4 行，全部在授权范围内）

```diff
@@ L16（AddTab 段）@@
-		npcshop.AddTab("[3]内文点卷");
+		npcshop.AddTab("[3]内文珍品");

@@ L111（[3] Tab 的 AddItemEx 段首，tabname 赋值）@@
-	tabname = "[3]内文点卷";
+	tabname = "[3]内文珍品";

@@ L128（OnTalk 第一行对话）@@
-	_desc += "这里是骑士团过往的一段回忆。<br/>";
+	_desc += "这里是骑士团留下的旧物间，我替他们看着。<br/>";

@@ L129（OnTalk 第二行对话）@@
-	_desc += "踏入其中，便能见到留在回忆里的同伴，接受他们留下的历练。<br/>";
+	_desc += "缺什么补给，跟我说一声就好。<br/>";
```

（diff 中的缩进为脚本输出的 Tab 前缀展示；实际文件 L16 为 2 个 Tab，L111/L128/L129 为 1 个 Tab，均保持原缩进不变。）

## 3. 未变更清单（逐项核验）

- 商品：75 条 `AddItemEx` 逐条 `-ceq` 一致（ID / 数量 / 价格全不动），未新增、未删除、未合并。
- 16 件便民商品：全部保留。
- `40000019`：未添加（任务卡要求）。
- `Tab` 数量：4 条不变，顺序不变。
- 结构：`OnLogin` / `OnChangeShopDay` / `OnTalk` 三段行号与分支不变；`@shop` / `@bye` 按钮与分支保留；`OpenNPCShop(me)` 保留；宠物拦截保留。
- 编码：UTF-16LE + BOM（`FF FE`）、CRLF、150 行、末尾空段保留。
- 客户端：未改任何 pack 或 data 文件（`470_SQ.pack` 仅只读探测，包 SHA256 仍 `126FE3C8…F016A`）。
- 服务：未启停、未加载（进程 0，端口 0）。

## 4. 生效条件

脚本在服务启动时加载 → **必须下次开服才生效**。本轮禁止启停，故：
- 「文件已改」= PASS（静态）；
- 「游戏内文案/Tab 名已变」= **NOT TESTED**。

## 5. 回滚

见 `ROLLBACK.md`：用备份目录 `D:\G22_CENTER\03_Project_Memory\_backups\g22_456_20261229_110903\` 的 `youyou_*.mint` 覆盖回现役即可，回滚后 SHA256 应回到 `8FC4DABA…FFCF2`。
