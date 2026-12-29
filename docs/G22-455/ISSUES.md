# G22-455 问题证据清单（ISSUES）

> 本轮只读取证，未写生产、未启停服务、未运行任何 BAT。所有判定建立在静态文件与进程状态之上；凡需要游戏内行为才能确认的，一律标 **NOT TESTED**，不折算为 PASS。
> 证据编号对应 `evidence\` 目录（E01–E14），执行时点见 `CHECK.log`。

## 判定口径

| 标记 | 含义 |
| --- | --- |
| PASS | 已由静态文件/哈希/进程状态直接证实 |
| FAIL | 已证实存在缺陷（本轮均为「待修」而非「已坏到不可用」） |
| BLOCKED | 取证路径受限（非管理员、无 python、服务未启动等），结论不可得 |
| NOT TESTED | 需要实机（游戏内）行为才能验证，本轮无服务进程，无法产生证据 |

---

## I-01 「进入回忆」入口：按钮已删，对话文案未删（FAIL，可修）

**事实**

- 现役 `youyou.mint` 全文 `@enter` 命中 **0**、`player.Move(` 命中 **0**、`title='进入回忆'` 命中 **0**；`OnTalk` 只剩两个按钮：`商店(@shop)` 与 `离开(@bye)`（`evidence\E10_enter_residue.txt`）。
- 同文件 L128–L129 仍保留入口叙事：
  - L128 `_desc += "这里是骑士团过往的一段回忆。<br/>";`
  - L129 `_desc += "踏入其中，便能见到留在回忆里的同伴，接受他们留下的历练。<br/>";`
  - L130 `_desc += "也可以看看我备着的一些日常用品。<br/>";`（这句与现有两个按钮自洽）
- 历史原版（1,512 B）确实存在该入口：`title='进入回忆' keyword='@enter'` + `player.Move(4038, 4653, 3599);`（`evidence\E09_youyou_original_1512B.txt`，SHA256 `9E758149…FE58208`）。

**结论**

入口本身在 G22-295B 已删除（与 `docs\G22-295\G22-295B_报告_20261223.md` §3.3 记载一致）；残留的是**文案**——玩家看不到入口按钮，却被提示「踏入其中」。属于文案与行为不一致，非功能破损。

**影响**：体验层。玩家点 NPC 会读到无法执行的引导语。

---

## I-02 NPC 名称「幽幽」为字面量，客户端语言表无此键（NOT TESTED，风险）

**事实**

- `data\db\NpcInfo.xml` L3962：`<NpcInfo ID="7348" GeneralName="youyou" LocalName="幽幽" DisplayNameType="all" Town="Variable" />`（字面量中文，非 `_LT[...]` 键）。
- 客户端 `data\local\xml\npcinfo.china.txt`（71,648 B / SHA256 `C9ACBFF1…D746D59`）**「幽幽」命中 0 次**；该表只有 `10033 内文`、`10034 娜儿` 等官方键（`evidence\E11_npc_appearance.txt`）。
- 两份既有文档结论相互冲突：
  - `docs\G22-322\知识_洛奇pack等长原地补丁与本地化名称表.md` §五：服务端 `NpcInfo` 写字面量中文**不会被客户端解析**，会回落到该 NPC 默认名（「本轮表现为『娜儿』」）。
  - `docs\G22-322B_根因取证与最小修复方案.md`：把 7348 当作「字面量已生效」的实例。

**结论**

静态只能证明「字面量 + 客户端无键」。**字面量究竟被解析成「幽幽」还是回落成别的名字（历史表现为「娜儿」），只能靠客户端截图判定 → NOT TESTED。**

**影响**：若回落，玩家看到的 NPC 名字不是「幽幽」，最差情况是沿用旧名「娜儿」——这正是任务卡要防的「错误显示为娜儿」。

---

## I-03 「娜儿」的真实来源：NpcInfo 7300–7302 残留（PASS，已封存，不建议动）

**事实**

| 对象 | 位置 | 内容 |
| --- | --- | --- |
| `NpcInfo 7300/7301/7302` | `NpcInfo.xml` L3914–L3916 | `LocalName="_LT[xml.npcinfo.10034]"` → 客户端 `10034 = 娜儿`，`DisplayNameType="all"` |
| `NpcInfo 7348` | L3962 | `LocalName="幽幽"`（见 I-02） |
| 实体 `_shangdian01/02/03` | `NPC.xml` L39068 / L39075 / L39082 | `localname="타르라크"`（塔拉克）、`race="4569"`、`pos region="22"` |
| 脚本绑定 | `NPCScriptLink_KOR.xml` L3784–L3786 | `shangdian01/02/03 → data/script/Zhengzong/shangdian.mint` |

**结论**

「娜儿」这三个字的**唯一**来源是语言键 `xml.npcinfo.10034`，绑定在 7300–7302（内文商店三兄弟）。三具实体已全部迁到 `region="22"`（不可达区域），玩家正常路径走不到，故**当前不会在游戏里看到「娜儿」在幽优的位置上**（与 G22-295B 处理一致）。它们是历史残留结构，不是幽幽 NPC 的属性。

**影响**：无即时影响；若日后有人「复活」7300–7302 或改 region，会立即带回「娜儿 + 塔拉克外观 + 老商店脚本」三合一。

---

## I-04 NPC 外观配置与娜儿无关（PASS，静态）

**事实**（`NPC.xml` L39205–L39217，ch1 与 house 逐字节同段）

```
<base race="10001" age="17" level="1" ap="7" title="" />
<scale height="1" fat="1.000000" upper="1.000000" lower="1.000000" />
<face id="3970" skincolor="19" eyetype="401" eyecolor="236" mouthtype="187" />
<hair id="3022" color="004070A0" />
<extra c1="00808080" c2="00808080" c3="00000000" />
<pos region="14" x="35323" y="36930" dir="30.0"/>
<items> 2200418(上衣) / 2400190(鞋) / 2120300(假发) </items>
```

- `race=10001` → `ClassName="HumanFemale"`、`Gender="1"`、`DefaultMesh="female_underwear_bss"`、`Framework="female_framework"`、`StringID="/pc/human/female/vehicle/"`，**不是娜儿族**。
- 娜儿族 race 全集为 `1 Nao_Default / 33 Nao_Summer / 35 Nao_Kimono / 41 Nao_Ferghus / 122 Nao_SuccubusKristell / 318 Nao_Soccer / 391 Nao_Hanbok` —— `_youyou` 未使用任何一个（`evidence\E11_npc_appearance.txt`）。
- 外观字段与 `_wushi`（L39192–L39204，region 22）完全同源，属克隆模板；`face id=3970` 在 NPC.xml 中共 7 处使用，非娜儿专属。
- 三件外观道具均有名称键：`2200418 → xml.itemdb.mainequip2527`、`2400190 → mainequip2818`、`2120300 → mainequip2493`（有键，别名不会显示 `?`）。

**结论**：外观配置本身不会把幽幽渲染成娜儿。若实机观感仍「像娜儿」，只可能来自名称回落（I-02）或玩家对同款时装的错觉 → **观感判定 NOT TESTED**。

---

## I-05 `40000019`（蜜蜡翅膀）名称键已具备，G22-295B 的排除理由失效（BLOCKED → 待 pack 取证）

**事实**

- 源 `shangdian.mint` `[0]商城` 有 `id:40000019 count:1 price:100000`（有效），现役无 → 这是 60 条有效商品中唯一缺失的一条（`evidence\E04_item_reconcile.csv`、`E06_shop_summary.txt`）。
- itemdb 中该件名称键为 `_LT[xml.itemdb.sq00443]`（非数字键），`Text_Name0="Skill Rank F Activation Coin"`。
- 客户端 `data\local\xml\ItemDB.china.txt`（8,593,132 B / SHA256 `7446FC66…89BE926`）L96105 已存在 `sq00443 → 全技能F级印章`；`_master\updates` 同名同哈希（`evidence\E05_itemdb_namekey.csv`、`E13_files_hashes.txt`）。
- **但客户端资源读取是 pack 优先、data 兜底**（`docs\G22-322` 知识文档），`package\470_SQ.pack`（433,536,262 B / 8,409 条目）内是否也带该条目、值是否一致，本轮**未验证**（本机无 python，pack 工具链不可用）。

**结论**：G22-295B「无名称键故移出」的理由在当前文件状态下已不成立；但能否直接上架取决于 pack 覆盖结果 → **BLOCKED（取证路径受限）**，不是 FAIL，也不是 PASS。

---

## I-06 「16 件测试商品」的真实性质（PASS，供拍板）

**事实**

- 16 件 = `[0]药水与恢复` 11 条（51001–51021 九档药水、51170 生命药水 500 点、63000 凤凰羽毛×5）+ `[1]便利与材料` 5 条（63056 远程铁匠铺修理券、60005 绷带×10、63002 木柴×100、60006 粗线团×10、52003 铁钉×10）。
- 全部为源脚本所无的新增项（`ONLY_IN_SHOP = 16`，`evidence\E04_item_reconcile.csv`）。
- 脚本内**不含「测试」「test」字样**，Tab 名 `[0]药水与恢复` / `[1]便利与材料` 已是中性命名；商品 ID 全部在 itemdb 中解析出中文名（`E05`）。
- 它们与 G22-295B 迁入的 `[2]内文商城`（54 条）、`[3]内文点卷`（5 条）并列，构成 4 个 Tab。

**结论**：所谓「测试商品」其实是**幽幽自营的便民货架**（药水 + 基础材料），没有测试痕迹需要清理；真正的「测试状态」体现在文案（I-01）、名称（I-02）与 Tab 语义（I-07），而不是这 16 件。

---

## I-07 `[3]内文点卷` 命名与结算方式不一致（FAIL，文案/语义级）

**事实**

- Tab 名 `[3]内文点卷`，其 5 件单价为 400,000,000 / 2,000,000,000 / 2,000,000,000 / 2,000,000,000 / 1,000,000,000（`E03`、`E08` L112–L116）。
- `AddItemEx` 仅有 `id/count/price` 三个参数，**无货币字段**；`docs\G22-273` 已定性「货币全部为金币，『点卷』只是 tab 名」（`evidence\E12_script_source.txt`）。
- 因此「点卷」字样会让玩家以为需要点券，实际按金币扣款。实际扣款行为本身 **NOT TESTED**（无服务进程）。

**影响**：期望管理问题。玩家可能因凑不到 4–20 亿金币而认为商店坏了。

---

## I-08 `92393/92394/92395` 单价触达 int32 上限（NOT TESTED）

三条商品单价 `2,000,000,000`（`E07_price_sanity.csv`，`NearInt32Max=YES`）。若服务端金币上限低于该值，或扣款计算整型溢出，将无法成交或计算异常。金币上限未取证 → **NOT TESTED**。同时全部 75 件 `Price_Sell` 均为 0，**无买进卖回套利**（`Arbitrage=YES` 共 0 条）。

---

## I-09 `shangdian.mint` 存在 6 个不同版本（PASS，治理风险）

`evidence\E12_script_source.txt` / `E14_backup_inventory.txt`：

| 版本 | 位置 | 大小 | AddItemEx 出现次数 | 是否被加载 |
| --- | --- | --- | --- | --- |
| 现役 | `GameServer64_ch1` / `_house` / `Coordinator64` / `AuctionServer` / `D:\g22\_newshop\server\...` | 19,140 | 63 | **是**（`shangdian01-03` 绑定） |
| 惰性副本 | `LoginServer64\data\script\Zhengzong` | 71,768 | 320 | 否（LoginServer 不加载脚本） |
| 历史母本 | `LoginServer64\data_2025原版\script\Zhengzong` | 71,188 | 317 | 否 |
| 旁证 | `_bak\revert_20261214\Shena.mint.bak_20261214_shop` | 115,900 | — | 否（Shena 备份，非幽幽商店） |

**风险**：若日后有人把 LoginServer 的 320 条版本误拷进 GameServer，内文商店商品会被整体换掉（59→320 条），且与 `youyou.mint` 的独立配置冲突。属运维混淆风险，当前**无实际影响**。

---

## I-10 当前无法做任何实机验证（BLOCKED）

`evidence\E01_env_boundary.txt`：服务进程 `NO_SERVER_PROCESS`，相关端口全 `NONE_LISTENING`；执行者为**非管理员**。因此「商店能否打开 / 商品是否可见 / 购买是否成功 / 金币是否扣对 / 名字是否显示幽幽」全部 **NOT TESTED**，本轮不得以静态检查替代。

---

## 附：本轮未采信的历史说法

| 说法 | 出处 | 本轮处理 |
| --- | --- | --- |
| 「7348 字面量已生效」 | `docs\G22-322B` | 与 `docs\G22-322` §五 冲突 → 标 NOT TESTED，不采信任一方 |
| 「移出 40000019 因无名称键」 | `docs\G22-295\G22-295B` | 当前键已存在，但 pack 覆盖未验 → BLOCKED |
| 「内文商店 = 娜儿」 | `docs\G22-273` | 7300–7302 确为 10034 娜儿，但实体已迁 region 22 → 不可达，不改 |
