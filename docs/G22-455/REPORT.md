# G22-455 幽幽 NPC 商店恢复与功能修复 · 调查报告

- 任务：G22-455｜幽幽 NPC 商店恢复与功能修复（本轮为只读核对 + 修改准备）
- 执行环境：Windows 本机 `DESKTOP-IAI62H7`，用户 `youyou`，**非管理员**，PowerShell 7.6.4
- 执行时点：2026-12-29 10:0x–10:2x（+08:00），逐项精确时点见 `CHECK.log`
- 交付目录：`D:\G22_CENTER\07_Deploy\G22-455\`
- 仓库镜像：`D:\G22_CENTER\04_Repository\g22-ops\docs\G22-455\`
- tag：`g22-455-final`（新 tag，未移动任何既有 tag）

## 1. 边界声明（本轮做了什么、没做什么）

**只做**：读文件、算哈希、解析脚本、扫 itemdb/客户端语言表、查进程与端口、写交付目录与本仓库文档。

**没做（且未授权不做）**

| 禁止项 | 状态 |
| --- | --- |
| 写生产目录任何文件 | 未发生（`Production` 今日零文件改写，见 CHECK 断言） |
| 启停任何服务 / 运行任何 BAT | 未发生（服务进程 0，端口 0 监听） |
| 改 ACL / 数据库 | 未发生 |
| 触碰账号 `1111` / `123123` | 未发生（未连库、未登录、未读写任何账号数据） |
| 启动/解绑天翼云盘 | 未发生（云盘进程 0） |
| 删除/移动任何既有 NPC 或脚本 | 未发生 |
| 改 Git 历史（force/amend/rebase/reset --hard）、移动既有 tag | 未发生 |
| 启动测试服/隔离服 | 未发生 |

## 2. 一页结论

幽幽商店**目前处于「功能已搭好、文案与命名尚未收尾、且一项商品被排除」的状态**，静态层面可证：

1. **脚本身份干净**：`youyou.mint` 是幽幽 NPC 唯一脚本，由 `NPCScriptLink_KOR.xml` 显式绑定；它已从「进入回忆」的传送壳子改造成独立商店（`Shop_youyou` 实例 + 4 个 Tab + 75 条商品），与 `shangdian.mint` 完全解耦。
2. **商品账对得上**：源 `shangdian.mint` 62 行 `AddItemEx` → 60 条有效（55 商城 + 5 点卷）；现役迁入 59 条，**只差 `40000019`（蜜蜡翅膀）**；另有 16 条幽幽自营便民品（药水 11 + 材料 5）——就是任务卡说的「16 件测试商品」。
3. **「进入回忆」入口按钮已删干净**（`@enter`、`player.Move` 均 0 命中），但**对话正文还留着「踏入其中…」的引导语**，这是唯一可指认的残留，需改两行文本。
4. **外观配置不是娜儿**：`race=10001`（HumanFemale），未使用任何娜儿族 race；「娜儿」三个字的唯一来源是 `NpcInfo 7300–7302 → 语言键 10034`，而这三个实体已被迁到不可达的 `region=22`，玩家走不到。
5. **「幽幽」这个名字是字面量**，客户端 `npcinfo.china.txt` 里没有「幽幽」键，能否显示为「幽幽」**必须实机看**——两种历史文档口径互相冲突，本轮不采信任一方，标 NOT TESTED。

**无法在本轮产生的结论**（服务端零进程）：商店能否打开、商品是否逐项可见、购买是否成功、金币是否扣对、名字到底显示什么 —— 全部 **NOT TESTED**，不以静态检查冒充。

## 3. 第 1 项：NPC 对话 / 商店脚本 / `shangdian.mint` 来源

### 3.1 幽幽 NPC 的身份链（PASS）

| 环节 | 文件 | 内容 |
| --- | --- | --- |
| 名称与显示 | `data\db\NpcInfo.xml` L3962 | `<NpcInfo ID="7348" GeneralName="youyou" LocalName="幽幽" DisplayNameType="all" Town="Variable" />` |
| 实体与外观 | `data\db\NPC.xml` L39205–L39217 | `_youyou`，race 10001，region 14，坐标 (35323, 36930) |
| 脚本绑定 | `data\db\NPCScriptLink_KOR.xml` L3805 | `<npc name="youyou" script="data/script/Zhengzong/enternpc/youyou.mint" />` |
| 脚本本体 | `…\data\script\Zhengzong\enternpc\youyou.mint` | 13,896 B / 150 行 / UTF-16LE+BOM / CRLF / SHA256 `8FC4DABA…FFCF2`（ch1 = house = `_newshop` 三处同哈希） |

### 3.2 `youyou.mint` 演进链（PASS）

| 阶段 | 文件 | 大小 | 特征 |
| --- | --- | --- | --- |
| 原版（G22-244/274 期） | `_backups\20261223_125918\youyou.mint` | 1,512 B | 只有对话 + `@enter` → `player.Move(4038,4653,3599)` + `@bye`，无商店 |
| 现役（G22-295B 起） | `Production\…\youyou.mint` | 13,896 B | `OnLogin` 建 `Shop_youyou` + 4 `AddTab`；`OnChangeShopDay` 75 条 `AddItemEx`；`OnTalk` 只剩 `@shop` / `@bye` |

即：**幽幽商店是从「进入回忆」传送 NPC 改造而来**，不是新建 NPC。历史备份证明入口删除动作真实发生（`evidence\E09` vs `E10`）。

### 3.3 `shangdian.mint` 来源判定（PASS）

同名文件 4 类，只有一类被加载：

| 版本 | 位置 | 大小 | AddItemEx 出现 | 被加载？ |
| --- | --- | --- | --- | --- |
| **现役（唯一生效）** | `GameServer64_ch1`、`GameServer64_house`、`Coordinator64`、`AuctionServer`、`D:\g22\_newshop\server\…` | 19,140 B / SHA `7F5E94AE…127DBB` | 63（62 行 + 1 处函数名） | **是**（`shangdian01/02/03` 绑定，`NPCScriptLink_KOR.xml` L3784–3786） |
| 惰性副本 | `LoginServer64\data\script\Zhengzong` | 71,768 B / SHA `1CFE6EE8…680A8D` | 320 | 否（LoginServer 不加载 NPC 脚本） |
| 历史母本 | `LoginServer64\data_2025原版\script\Zhengzong` | 71,188 B / SHA `BE8664E4…FF528B` | 317 | 否 |
| 旁证 | `_bak\revert_20261214\Shena.mint.bak_20261214_shop` | 115,900 B（2019-08-23） | — | 否（Shena 备份，非幽幽商店） |

**结论**：幽幽商店的「原始 62 条」来自现役 19,140 B 版本；LoginServer 里那两个 320/317 条的大文件与本任务无关，不作为基线，但作为治理风险登记（`ISSUES.md` I-09）。

### 3.4 商店实现方式（PASS，静态）

- `OnLogin`：`me.CreateShop(\`Shop_youyou\`, true)` → 成功打印「生成幽幽商店成功」，失败打印「生成幽幽商店失败」；随后 `AddTab` ×4：`[0]药水与恢复`、`[1]便利与材料`、`[2]内文商城`、`[3]内文点卷`。
- `OnChangeShopDay(me, npcshop)`：按 Tab 逐条 `AddItemEx`，共 75 条（11 / 5 / 54 / 5）。
- `OnTalk`：`@shop` → `player.OpenNPCShop(me)`；`@bye` → `EndTalk`；宠物对话直接 `EndTalk` 拦截。
- `data\db` 全库检索 `Shop_youyou` / `Shop_Test` → **0 命中**，证明商店**纯脚本运行期构建**，不落数据库静态表（`evidence\E12_script_source.txt`）。

## 4. 第 2 项：商品核对（60 条有效 / 16 件测试品 / 1 条缺口）

逐项表见 **`SHOP_STATE.md`**（由脚本机械生成：现役 75 行 + 源 62 行两张全表，未手写数字）。

### 4.1 数字落点

| 说法 | 实测 | 证据 |
| --- | --- | --- |
| 原始 62 条 `AddItemEx` | 62 行（57 + 5），其中注释 2 行（`91751`/`91761` 白龙/黑龙召唤卷轴封印纸） | `E02_source_additemex.csv` |
| 60 条有效（55 商城 + 5 点卷） | 60 / 55 / 5 ✅ | `E02`、`E06_shop_summary.txt` |
| 现存 16 件测试商品 | 16 条，全在 `[0]药水与恢复`(11) + `[1]便利与材料`(5) ✅ | `E03`、`E04` |
| 现役总数 | 75 条，全部生效（0 注释） | `E03` |
| 对账 | MATCH 59 / ONLY_IN_SHOP 16 / MISSING_IN_SHOP 1 / COMMENTED_BOTH 2 | `E04_item_reconcile.csv` |

### 4.2 唯一缺口 `40000019`

- 源：`[0]商城` `id:40000019 count:1 price:100000`（有效），名称键 `_LT[xml.itemdb.sq00443]`。
- 现役：无此条（G22-295B 以「无名称键」为由移出）。
- 本轮新证据：客户端 `data\local\xml\ItemDB.china.txt` L96105 已有 `sq00443 → 全技能F级印章`，`_master\updates` 同文件同哈希。
- **但客户端 pack 优先**：`470_SQ.pack` 内该条目是否包含未验证 → 恢复上架前必须先取证（`FIX_PLAN` F-02）。

### 4.3 16 件便民品的性质

全部为源脚本所无的新增项：9 档药水（51001–51021）+ 生命药水 500 点（51170）+ 凤凰羽毛×5（63000）+ 远程铁匠铺修理券（63056）+ 绷带×10（60005）+ 木柴×100（63002）+ 粗线团×10（60006）+ 铁钉×10（52003）。脚本与 Tab 名**均无「测试」字样**，是幽幽自营的便民货架，非需要清理的残渣（详见 `ISSUES.md` I-06）。

## 5. 第 3 项：「进入回忆」入口

- 现役脚本：`@enter` 0 命中、`player.Move(` 0 命中、`title='进入回忆'` 0 命中；按钮只有 `商店`、`离开`。
- 历史原版确有：`<button title='进入回忆' keyword='@enter' />` + `player.Move(4038, 4653, 3599);`。
- **残留**：L128–L129 文案仍写「这里是骑士团过往的一段回忆。踏入其中，便能见到留在回忆里的同伴，接受他们留下的历练。」——按钮没了，话还在。
- 判定：**入口删除动作 PASS（静态可证）；文案一致性 FAIL（可修，两行替换）；实机是否真无入口 NOT TESTED**（需开服）。

## 6. 第 4 项：NPC 外观与「娜儿」

### 6.1 外观配置（PASS，静态）

`race=10001 HumanFemale`、`face 3970`、`hair 3022 (004070A0)`、装备 3 件（2200418 上衣 / 2400190 鞋 / 2120300 假发，均有名称键）。**未使用任何娜儿族 race**（1/33/35/41/122/318/391）。外观字段与 `_wushi` 同源（克隆模板），`face 3970` 全库 7 处共用，非娜儿专属。

### 6.2 「娜儿」真正来源（PASS）

| 键 | 位置 | 值 |
| --- | --- | --- |
| `NpcInfo 7300/7301/7302` | `NpcInfo.xml` L3914–3916 | `_LT[xml.npcinfo.10034]` → 客户端 `10034 = 娜儿` |
| 对应实体 | `NPC.xml` L39068/39075/39082 | `_shangdian01/02/03`，race 4569，`localname="타르라크"`，**`region=22`（不可达）** |

即：娜儿是**内文商店三兄弟的历史残留**，不是幽幽的属性；它们被封在 region 22，玩家正常路径接触不到。若进行「复活」类操作会立即带回「娜儿 + 塔拉克外观 + 老商店脚本」，故建议保持封存不动。

### 6.3 名字风险（NOT TESTED）

`NpcInfo 7348 LocalName="幽幽"` 是**字面量**，客户端 `npcinfo.china.txt`（71,648 B，SHA `C9ACBFF1…`）中「幽幽」命中 **0**。两份历史文档口径冲突（`G22-322` §五 说字面量不被解析、会回落默认名；`G22-322B` 说 7348 已生效）→ 只能靠进游戏看头顶名字。**本轮不盲改**：服务端单独改键无法造出「幽幽」，只能借到别的既有名字，比现状更糟（详见 `FIX_PLAN` F-04 决策树）。

## 7. 第 5 项：商品 ID / 价格 / 点券 / 库存 / 购买逻辑

| 检查点 | 静态结论 | 证据 | 判定 |
| --- | --- | --- | --- |
| 商品 ID 是否存在于 itemdb | 75/75 命中 | `E05_itemdb_namekey.csv` | PASS |
| 中文名是否可解析 | 74/75 有数字键并有中文名；`40000019` 用非数字键 `sq00443`（未上架，不构成显示问题） | `E05`、`E06` | PASS |
| 价格字段 | 每行 `price` 均为正整数；`[2]` 1 万–1.5 亿，`[3]` 4 亿–20 亿 | `E03`、`E07` | PASS |
| 套利（买进卖回 NPC） | 75 件 `Price_Sell` 全为 0 → 套利项 **0** | `E07_price_sanity.csv` | PASS |
| int32 上限 | `92393/92394/92395` 单价 2,000,000,000，触顶 | `E07` | NOT TESTED（金币上限未取证） |
| 点券扣除通道 | `AddItemEx` 仅 `id/count/price`，**无货币参数**；「点卷」只是 Tab 名，实际按金币结算（与 G22-273 一致） | `E08`、`E12` | PASS（脚本层）/ 实际扣款 NOT TESTED |
| 库存与限购 | 无 stock/limit 字段 → 脚本层不限次、不记库存 | `E08`、`E12` | PASS（脚本层）/ 引擎行为 NOT TESTED |
| 购买闭环 | `@shop` → `OpenNPCShop(me)`；点击购买由引擎处理 | `E08` L137–L142 | 代码路径 PASS / 成交结果 **NOT TESTED** |

## 8. 判定汇总

| 判定 | 条目 |
| --- | --- |
| **PASS（静态可证）** | 脚本绑定链；`youyou.mint` 三处同哈希；4 Tab / 75 商品结构；60 条有效商品口径；16 件便民品归属；`@enter`/`Move` 已删除；外观非娜儿族；娜儿来源=7300–7302；商品 ID 全部在库；无套利；商店纯脚本、无库表；生产零写入；服务未启停 |
| **FAIL（已证实、待修）** | ①对话文案残留「踏入其中」（可修，F-01）；②`[3]内文点卷` 名实不符（金币结算，F-07，可选） |
| **BLOCKED（取证路径受限）** | `40000019` 上架可行性——需 `470_SQ.pack` 条目核验，本机无 python、pack 工具链不可用（F-02） |
| **NOT TESTED（需实机）** | 商店能否打开 / 4 Tab 顺序 / 75 商品逐项可见 / 购买是否成功 / 金币是否按 `count×price` 扣除 / 点卷档能否成交 / NPC 头顶名字是否为「幽幽」 / 「进入回忆」实机确无入口 |

> 本报告**不含任何运行类 PASS**。凡涉及「打开、看到、买到、扣钱、显示」的结论，一律 NOT TESTED。

## 9. 最小修改与回滚

- 修改清单：`FIX_PLAN.md`（F-01 ~ F-08，全部 **NOT IMPLEMENTED**）
- 逐项回滚：`ROLLBACK.md`（R-00 ~ R-08，含既有备份哈希与「三处同哈希同步」要求）
- 备份现状：`evidence\E14_backup_inventory.txt`（8 份 `youyou*.mint` 历史备份 + 6 份 `shangdian.mint` 版本，全部带哈希）

## 10. 双检结果

| 检查 | 断言数 | 结果 | 退出码 |
| --- | --- | --- | --- |
| `scripts\check.ps1` | 65 | 65 PASS / 0 FAIL（`CHECK RESULT = PASS`） | 0 |
| `scripts\selfcheck.ps1` | 25 | 25 PASS / 0 FAIL（`SELFCHECK RESULT = PASS`） | 0 |

逐项输出与执行时点见 `CHECK.log`。该日志按时间顺序保留了**首轮失败记录**（`[55] FAIL` 因 check 脚本自身正则误判，`[65] FAIL` 因哈希表尚未重算）与随后的修正，最终两检 PASS、退出码 0；失败段未被删除或改写。

## 11. 交付物清单

| 类别 | 文件 |
| --- | --- |
| 文档 5 件 | `REPORT.md`、`SHOP_STATE.md`、`ISSUES.md`、`FIX_PLAN.md`、`ROLLBACK.md` |
| 证据 14 件 | `evidence\E01`~`E14`（见 `SHA256SUMS.txt`） |
| 脚本 4 支 | `scripts\analyze_shop.ps1`、`collect_evidence.ps1`、`gen_shop_state.ps1`、`check.ps1`、`selfcheck.ps1`、`regen_sha256.ps1`（共 6 支） |
| 校验 | `CHECK.log`、`SHA256SUMS.txt` |

## 12. 待幽幽拍板（本轮不自行决定）

1. **F-01 文案**：是否按 `FIX_PLAN` 给的替换文本改掉「踏入其中」两行（建议改）。
2. **F-02 第 60 条**：是否授权先做 `470_SQ.pack` 条目核验；核验通过后是否恢复上架 `40000019`。
3. **F-03 16 件便民品**：保留（建议）/ 合并进 `[2]内文商城` / 删除。
4. **F-04 名字**：是否安排一次开服窗口看头顶名字；若显示非「幽幽」，是否授权做客户端 pack 等长补丁（另立任务）。
5. **F-07 Tab 改名**：`[3]内文点卷` 是否改为「内文稀世」之类的金币语义名。
6. **F-08 20 亿档**：是否在拿到金币上限证据后调整这三件价格。

以上全部为「准备」状态，实际写入生产、启停服务需另行授权。
