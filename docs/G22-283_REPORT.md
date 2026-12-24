# G22-283｜官方地下城 BOSS 房缺失内容恢复（取证 + 恢复判定）

- 任务：G22-283（接续 G22-269 / G22-256 / G22-257）
- 日期：2026-12-23
- 环境：正式环境 `D:\G22_CENTER\01_Server\Production`（ch1 + house），启动前 0 进程，全程未启停服务
- 正式环境修改：**0 个服务端/客户端/数据库文件**；本轮只读 + 新增文档与临时抽取件
- 证据等级：**E1 静态**（文件/配置/调用链）；E3/E4 实机未做，不宣称运行通过
- 结论一句话：**四项里 1 项（G2 巴里 2012 重制版）官方脚本里已被注释、走普通版，无需恢复；其余 3 项确为真实可达缺口，但全机与外网均无字节级原件，按"不重写官方逻辑"红线不补，0 项恢复。**

---

## 一、结论摘要（先看这张表）

| # | 副本 | 缺失脚本 | 是否真实可达 | 是否有原件 | 本轮动作 |
|---|---|---|---|---|---|
| 1 | 麦兹平原遗迹·阿内 RP | `script\Puzzle\boss\MaizPlain_Arneng.mint` | 是（道具 63190 + 关键字 g10_13） | 无 | 不恢复 |
| 2 | 麦兹平原遗迹·沃伊特 RP | `script\Puzzle\boss\MaizPlain_Voight.mint` | 是（道具 63189 + 关键字 g10_14） | 无 | 不恢复 |
| 3 | 拉比·安德拉斯的秘密 | `script\Puzzle\boss\Dunbarton_Rabbie_Andras.mint` | 是（道具 63185 + 任务 290302 进度 1） | 无 | 不恢复 |
| 4 | G2 巴里 2012 重制版 | `script\Puzzle\RP_boss\G2_37_Bangor_Bari_gfMainStream2012Part1.mint` | **否**（官方入本脚本已注释，实际走普通版） | 无 | **无需恢复** |

相对 G22-256 / G22-257 的三条新增认定（本轮首次给出）：

1. **#4 不是"待恢复的缺失"，而是官方自己停用的死配置**：`script\Event\enter_dungeon.mint` L5619-5620 原文
   `_dungeon = //`G2_37_Bangor_Barri_Dungeon_gfMainStream2012Part1`;` / `` `G2_37_Bangor_Barri_Dungeon`;``
   —— 重制版被注释，实际进入普通版 `G2_37_Bangor_Barri_Dungeon`（其 BOSS 脚本 `G2_37_Bangor_Bari.mint` 7,668 B 在位）。该地下城在 db 内**零外部引用**。
2. **#1–#3 的可达性被证实到"玩家侧触发条件"级**：不再只是"db 里有引用"，而是有入口表 + 入本校验脚本 + 道具/任务条件三链齐全。
3. **压缩包内部补扫**：G22-257 只扫了官方 rar 与两个 data.pack；本轮把 D 盘 144 个压缩包（≥1 MB）全部列条目再检索，包含母本 251,251 条、服务端 data 备份 7z、第三方 `客户端data补丁.rar`，四项**全部 0 命中**。

---

## 二、口径与不做的事

- 复用 G22-256（script 层引用完整性：366 个唯一 BOSS 脚本缺 4）与 G22-257（11 类来源追溯、A 类原件 0）的既有结论，**不重复审计**。
- 不把"同名/同族/同地图"脚本当原件；不按函数名猜内容；不改 `DungeonDB*.xml` 指向其它 BOSS 脚本；不自写 BOSS 房逻辑（任务书禁令 + SKILL §29 反汇编/重写边界）。
- 未启停正式服务；未碰账号 <受保护账号> / <受保护账号2>；未建测试服。

---

## 三、逐项核实

### 3.1 麦兹平原遗迹·阿内 RP（`maizplain_dungeon_Arneng_RP`）

- 定义：`data\db\Dungeon_ruin.xml`（1,706,254 B，SHA256 `7585CC1D…A5942DB`）——**与 2019-08-23 官方发行包内同名文件字节级同哈希**，即该引用是官方原样，非私服改动。
- BOSS 节点：`<boss script="data/script/puzzle/boss/MaizPlain_Arneng.mint" value="1" />`（L6349）。
- 入口链（本轮新增）：
  - `data\db\Ruin\ruin.xml` L103 `<dungeon name="maizplain_dungeon_Arneng_RP" condition="item:63190" option="private" />`
  - `itemdb.xml` 63190 = **Arneng's Proposal Ring**（阿内的求婚戒指，`/item/dungeon_pass/quest_item/`）
  - `script\Event\enter_dungeon_ruin.mint` L129–146：需 `leader.HaveKeyword(g10_13)`、队伍 <2 人、未召唤宠物，否则拒绝入本
- 该地下城 10 条脚本引用中**仅 BOSS 房脚本缺失**，其余 9 条（Entrance_Puzzle / KeyChest_Monster / TimeOut_Chest_* / Transparent_* 等）全部在位。
- 同族在位但**不是原件**：`script\Dungeon\maizplain_dungeon_Arneng_RP.mint`（11,020 B，地下城侧流程脚本）、`Puzzle\boss\MaizPlain_Begin.mint`（25,254 B）等。

### 3.2 麦兹平原遗迹·沃伊特 RP（`maizplain_dungeon_Voight_RP`）

- 同一文件 `Dungeon_ruin.xml`（同哈希），BOSS 节点 L6283。
- 入口链：`ruin.xml` L101 `condition="item:63189"`；`itemdb.xml` 63189 = **Ilsa's Handkerchief**（伊尔莎的手帕）；`enter_dungeon_ruin.mint` L148–167 需 `HaveKeyword(g10_14)`、队伍成员均未召唤宠物。
- 与 3.1 结构同构（定义长度一致），10 条引用缺 1。

### 3.3 拉比地下城·安德拉斯的秘密（`Dunbarton_Rabbie_Andras_Dungeon`）

- 定义：`data\db\DungeonDB2.xml`（6,461,304 B，SHA256 `4F980FDE…78FF42D9`），BOSS 节点 L10342。
- 入口链：`script\Event\enter_dungeon.mint` L4104–4120：道具 **63185 = Arrow Accessory Of Elatha** + `leader.GetCompletedQuestObjectiveCount(290302)==1` → `_dungeon = Dunbarton_Rabbie_Andras_Dungeon`。
- 8 条脚本引用缺 1（其余 Entrance_Puzzle / KeyChest_* / SwitchDoor_* / EventProp_Fountain 全在位）。
- 同族在位：`script\Dungeon\Dunbarton_Rabbie_Andras_Dungeon.mint` 11,102 B（地下城侧）；`Puzzle\boss\LongaDesert_Andras.mint`（隆纳沙漠副本，不同副本）。
- 补充观察：`DungeonDB2.xml` 与官方母本差 66 行，**全部是现役把官方的坏路径修好了**（母本含 `elem ent/` 空格、`KeyChest_Monster.mint.mint` 双后缀、`Dunbarton_Rabbie_G15_Creepy_Skull` 少 `.mint` 后缀）；本轮涉及的 BOSS 引用行两侧完全一致，未被私服改动。

### 3.4 G2 巴里 2012 重制版（`G2_37_Bangor_Barri_Dungeon_gfMainStream2012Part1`）

- 定义：`data\db\DungeonDB.xml`（1,391,270 B，SHA256 `55B01CDE…8E8040AD`）——**与官方母本字节级同哈希**，BOSS 节点 L6511。
- **决定性证据**：`enter_dungeon.mint` L5607–5621，道具 74002（"来巴里打黄金魔像"）分支内，`IsFeatureEnable(gfMainStream2012Part1)` 为真时：
  ```text
  5619:  _dungeon = //`G2_37_Bangor_Barri_Dungeon_gfMainStream2012Part1`;
  5620:  `G2_37_Bangor_Barri_Dungeon`;
  ```
  → 重制版赋值被注释，实际给普通版。**官方自己就没启用这个地下城。**
- 交叉验证：该地下城名在 `data\db`、`data\script`、`data\world` 内**零外部引用**（唯一出现处是自身 `<dungeon>` 定义与其 boss 节点）。
- 判定：**死配置，缺失不产生任何玩家可见影响；不需要恢复，也不建议去"补"**（补了也不会被进入）。

---

## 四、来源复核（本轮补扫，全部只读）

| 来源 | 规模 | 四项命中 |
|---|---|---|
| 现役 ch1 `data\script` + house `data\script` | 8,672 文件级（两侧同源，四目标路径两侧均 False） | 0 |
| 2019-08-23 官方发行包 `D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01-03.rar` | 251,251 条目（SHA256 三卷见归档区 SHA256SUMS.txt） | 0 |
| 2016 G20 原始 data（包内 `MabiPacker\G20…原始data`） | 同族齐全、四项 0 | 0 |
| 服务端 data 备份 `g22_server_data_20261214.7z`（25,816 条）/ `GameServer64_ch1\data.zip`（26,318 条） | — | 仅命中地下城侧 `Dunbarton_Rabbie_Andras_Dungeon.mint` |
| 第三方 `07_Archives\客户端data补丁.rar`（62 条，含 data\db 与 gfx） | `.mint` 条目 0 | 0 |
| 客户端 13 个 pack（G22-256 已证） | `.mint` = 0 | 0 |
| 公开网络（本轮检索） | — | 无可信同版本来源 |
| 服务端日志 `_logs`（47 文件 / 7.9 MB） | 四名字 0 命中，无 script 加载失败记录 | — |

另：`D:\D盘` 全部 ≥1 MB 压缩包 **144 个**已逐个列条目检索（含 `G22_还原点_20261214_2318.zip` 4,987 条、`snapshot_2026-05-27` 等），四项 0 命中。

---

## 五、实际影响分级（E1 静态推断，未实机）

| 影响 | 副本 | 说明 |
|---|---|---|
| 真实缺口（玩家可触发） | #1 #2 #3 | 入口表 + 入本校验齐全；BOSS 房脚本缺失 → 静态推断为"可进入副本、最终 BOSS 房无脚本生成怪物、无法 `_this.Complete()`"。是否表现为"卡房/空房/直接通关"取决于引擎容错，**UNKNOWN，需实机**。 |
| 无影响 | #4 | 官方注释停用，实际走普通版。 |

关联完备性（说明"只差这一个文件"）：
- 怪物 Race：`Andras`(57/164/260)、`Voight`(7016)、`GoldenGolem`(15/17) 均在 `Race.xml`；`Arneng` 作为 Race 名 0 条（该 RP 的 BOSS 可能以其它 Race 生成，需原件才能确认，不做猜测）。
- 任务：`db\GameQuest\G9\290302_G9S2_Andras2.xml` 等在位；道具 63185/63189/63190 均在 itemdb 且为官方 `dungeon_pass/quest_item`。
- 服务端日志无该四项的加载失败记录（引擎在无人进本时不预加载）。

---

## 六、恢复执行情况：0 项，逐项阻碍

| 项 | 是否执行恢复 | 阻碍（具体） |
|---|---|---|
| #1 #2 #3 | 否 | 无字节级原件：官方发行件 / 2016 原始 data / 全部备份 / 全部压缩包 / 客户端 pack 均 0 命中；公开网络无可信同版本来源。顶替或自写＝重写官方逻辑，违反任务书 §三.1/§三.4 与 SKILL §29。 |
| #4 | 否（无需） | 官方入本脚本已注释，地下城零引用；补文件不产生任何效果。 |

**本轮 0 新增、0 覆盖、0 删除服务端文件**，无回滚需求。

---

## 七、若将来取得原件：最小恢复接口（不动任何 DB）

前提：拿到官方同版本服务端数据包，包内存在**精确同名路径**的单文件。

1. 逐字节抽出 3 个文件（不整包解到正式目录）：
   - `data\script\Puzzle\boss\MaizPlain_Arneng.mint`
   - `data\script\Puzzle\boss\MaizPlain_Voight.mint`
   - `data\script\Puzzle\boss\Dunbarton_Rabbie_Andras.mint`
2. 先落候选区（`D:\G22_CENTER\08_Original_Backups\_quarantine\`），登记来源包/版本/内部路径/大小/SHA256。
3. 结构与同族对照（函数集、`AllocateMonster` 数、`_this.Complete`），确认版本线匹配。
4. 两侧各放一份：`GameServer64_ch1\data\script\Puzzle\boss\` 与 `GameServer64_house\data\script\Puzzle\boss\`（两目录当前同源同缺，三 DB 两侧同哈希 `7585CC1D/55B01CDE/4F980FDE`）。
5. **无需改 `Dungeon_ruin.xml` / `DungeonDB2.xml`**——引用本就在位（与官方母本同哈希），补文件即生效。
6. 走"改动八件事" + `check`/`selfcheck` + 用户授权维护窗口重载（XMLDB → Coordinator → GameServer）做实机（E3/E4）。

---

## 八、替代方案（需用户拍板，本轮未执行）

| 方案 | 内容 | 风险 | 建议 |
|---|---|---|---|
| A 取外部整合包单文件 | 论坛/Gitea 类"G22 real SERVER"整包取单文件 | 来源不可信、可能二次改版、体量 GB 级 | 仅在用户明确授权下载时做，取到后仍只能判 C 级 |
| B 自制 BOSS 房脚本 | 参考 `MaizPlain_Begin.mint` 结构自写 | 属私服自制，必须与"恢复原版"严格区分；本任务书 §三.1 明确禁 | 另立任务，不在 G22-283 |
| C 保持现状 | 不补 | 3 个剧情副本 BOSS 房永远空 | 默认 |

---

## 九、验证与基线

| 项 | 值 |
|---|---|
| 服务端进程（开工/收工） | 0 / 0 |
| ch1 `Dungeon_ruin.xml` | 1,706,254 B `7585CC1D1E75D258172D662C68B6A6BC7D45DB05274D7045AD4712A53A5942DB`（= 官方母本） |
| ch1 `DungeonDB.xml` | 1,391,270 B `55B01CDEC652E74C883F41F4FF9176FD120005AD18BEFC9B7D491C578E8040AD`（= 官方母本） |
| ch1 `DungeonDB2.xml` | 6,461,304 B `4F980FDE6A786AA06F52CFF782A0ED8DD248BE6DB29D25BFC0A642C978FF42D9`（66 行＝修复官方坏路径） |
| `db\Ruin\ruin.xml` | 22,932 B `33E766A68AE1C2C29731807DD76142065DFA1FC76A4564801D82CC4A5BC86A88` |
| `enter_dungeon.mint` | 523,216 B `1C6289A69DEA0B95E6E03A51B6C068C3EEDC76255E6FE5D690E243968AAB7A5E` |
| `enter_dungeon_ruin.mint` | 14,538 B `99EFE1B3BEF1F9E7604047845FFCD2AEC1686ACD96C9906CED6D18C2614EC552` |
| house 侧三 DB | 与 ch1 同哈希（SAME） |
| `mem.ps1 check` / `selfcheck` | 见台账与交接摘要 |
| D 盘剩余（开工/收工） | 88.65 GB（G22-280 后口径）→ 87.04 GB（含 12-23 期间其它任务与临时文件，非本轮占用：本轮新增仅报告与临时抽取件 <40 MB） |

---

## 十、变更 / 回滚 / 空间（SKILL §53）

| 字段 | 内容 |
|---|---|
| 新增文件数与占用 | 文档 2 件（报告 + CSV，<40 KB）；临时抽取件 `05_Tools\G22_AUTONOMOUS\Temp\g283_src\` 8 个文件 9,869,050 B |
| 临时文件是否清理 | 收尾删除 `g283_src`（临时产物，纯只读抽取，来源为归档区 rar，可随时重抽） |
| 是否产生重复副本 | 是：抽取 8 个文件属临时产物，已删，不构成重复母本 |
| 是否替换旧版本 | 无 |
| 最终空间变化 | 增加 <40 KB（文档），D 盘可用 87.04 GB |

## 十一、回滚

本轮 0 服务端改动，无需回滚。文档类可删除。若误删文档，报告中所有结论均可用本文第九节哈希 + 第四/五节检索路径复现。

---

## 十二、下一步

1. 3 项真实缺口保持"保留缺失·不猜测修复"（沿用 TODO-20261223-011）。
2. 若用户要玩家体验闭环，需在 A/B 方案中拍板（A 需授权下载第三方整包；B 需另立"私服自制 BOSS 房"任务并明确标注非官方）。
3. 按任务书，下一任务 G22-284 处理 43 条官方活动/事件脚本，按价值与依赖分批恢复——注意：该 43 条同样属"无原件"（G22-256/257 已定），进入前应先做可达性判定（哪些活动当前被启用），避免重复本轮"死配置"发现。

---

## 附：产物

- `D:\G22_CENTER\06_Documentation\G22-283\G22-283-REPORT.md`（本文）
- `D:\G22_CENTER\06_Documentation\G22-283\G22-283-BOSS-ROOM-STATUS.csv`（4 项 × 12 列状态表）
- 仓库副本：`D:\G22_CENTER\04_Repository\g22-ops\docs\G22-283_REPORT.md`、`G22-283_BOSS房四项链_状态.csv`
