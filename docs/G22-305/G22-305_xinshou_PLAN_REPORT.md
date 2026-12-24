# G22-305 补充任务｜只读调查与实现方案（v1，正式环境写入 0）

- 日期：2026-12-24
- 环境：`D:\G22_CENTER\01_Server\Production`（ch1 现役运行中，house 未启动）
- 证据等级：E1 = 静态只读取证；E3 = 本机实测；INFERRED = 有证据的推断；UNKNOWN = 无证据不下结论
- 本轮动作：**只读**。未改任何正式文件，未启停任何进程，未连改数据库，未建测试服。
- 结论一句话：首次接待的两段式**不是缺脚本，而是同一脚本里两处各自为政**——第二段 L85 无条件重接 200804，客户端因此再弹一次任务说明；合并只需在 `xinshou.mint` 一个文件内做状态机收敛，无需新增脚本、无需改任务 XML。

---

## 一、先看日志与现有档案（本轮读取清单）

| 来源 | 取到的结论 |
|---|---|
| `06_Documentation\G22-294\01_xinshou现状与历史恢复记录.md` / `02_原版新手传送链.md` | 新手接待链（xinshou.mint）历史演进与恢复口径 |
| `04_Repository\g22-ops\docs\G22-303\G22-303B_REPORT.md` | 上一轮改名「莱恩」、运维脚本恢复、重启方案 A/B 仍待批 |
| `06_Documentation\G22-290\03_官服原版缺失与被覆盖清单.md` | 14 条脚本绑定缺失、43 项活动悬空、4 BOSS 房 |
| `06_Documentation\G22-284\G22-284-43项状态表.csv` | 43 项逐项：D41 / C1(g23_event) / E1(g19_clearevent 假阳性) |
| `06_Documentation\G22-283\G22-283-BOSS-ROOM-STATUS.csv` | 4 BOSS 房身份、入口条件、同族在位脚本 |
| `04_Repository\g22-ops\docs\G22-269_全项目魔改普查与官方差异总台账.md` | 「五个 UNKNOWN 系统」出处：技能 / 怪物 / 宠物 / 服务端 DLL / 数据库（商城 Web 后端为「部分」） |
| `06_Documentation\G22-290\05_暂缓处理与依赖风险清单.md` | S-1~S-10 暂缓项（入口 NPC、14 副本、图腾、功能 NPC、城堡） |
| 服务端现状 | 见第二节，全部为 E1 实读，哈希见第八节 |

---

## 二、首次对话：现状机制（代码级，E1）

### 2.1 对象与文件

| 项 | 值 |
|---|---|
| 脚本 | `GameServer64_ch1\data\script\Zhengzong\xinshou.mint`（house 同路径同哈希） |
| 大小 / 行数 | 149,764 B / 3,531 行，UTF-8 **BOM `EF BB BF`** |
| SHA256（两服一致） | `680839f9c8a11cdbbe894dba603cc974b79ffa9e9da1c6e4289f9d232ec3ec8f` |
| 绑定 | `data\db\NPCScriptLink_KOR.xml` → `<npc name="xinshou" script="data/script/Zhengzong/xinshou.mint" />` |
| NPC | 实体 `ID=7303`，`NpcInfo.xml` `LocalName="莱恩"`（G22-303B 改） |

### 2.2 任务定义（G22-305 本轮首次定位到）

| 文件 | 大小 / SHA256 | 关键内容 |
|---|---|---|
| `data\db\GameQuest\Tutorial\200804_Knight.xml` | 2,368 B / `8725cef9…4486b` | 名「[教程]骑士团的圣杯」；`processtype="process_completly"` `noquit="true"` `activeness="false"` `feature="gfTutorialRenewal2015"`；目标 ①`havekeyword(tutorial_knight_1)`「跟迪尔科内尔的接待员对话」②`havekeyword(tutorial_knight_2)`「使用物品栏里的骑士团传送石体验圣杯的能力」；奖励 exp 50000 / 50102001 / 50102003 / 50001002 / AP 50 |
| `data\db\GameQuest\Tutorial\200805_Knight2.xml` | 1,924 B / `8d660042…bd3be` | 名「[教程]圣杯的能力」，目标 `havekeyword(tutorial_knight_3)`，奖励 exp 50000 / 50100021 / AP 50 |

物品：`50000002` 名称键 `_LT[xml.itemdb.sq00597]` = **骑士团传送石**（客户端 `ItemDB.china.txt` 第 96259 行），itemdb.xml 该条目上方原有注释 `<!-- 圣杯教程物品 -->`。

### 2.3 OnTalk 现状五个分支（原文行号）

| 行 | 条件 | 动作 | 结果 |
|---|---|---|---|
| L40 | `HaveQuestTemplate(200804) && GetCompletedQuestObjectiveCount(200804)==0` | 四句文案 + `AddItemEx(50000002)`（去重 `<1`）+ `AddKeyword(tutorial_knight_1)` + `EndTalk` + `return` | **第一次对话只发书**，不接任务、不提训练内容 |
| L61-68 | 圣杯 30000002 >1 / >0 | 去重、删 30000001 | 清理 |
| L69-84 | `30000002 < 1` 且 `HaveKeyword(tutorial_knight_2)` | 补发圣杯（带 SCORE）+ return | 圣杯补发分支 |
| L81-85 | `30000002 < 1` 且 `HaveKeyword(tutorial_knight_1)` | 补书（去重）→ **`AddGameQuest(200804, 0)` 无条件执行** | **第二次对话在册任务被重接一次**，客户端再弹任务说明 |
| L87-91 | `HaveKeyword(tutorial_knight_2)` 且 `GetCumLevel()+GetLevel()>999` | 补 200805（`!HaveQuestTemplate && !IsQuestCompleted` 双重去重） | 幂等范式 |
| L93-116 | 服务菜单 → `_g22welfare=0` | `EndTalk("骑士团委托的事我已经交代完了，去使用传送石吧。")` | 菜单不可达 |

### 2.4 两段式成因（证据链）

1. 首谈 L40 条件成立 ⇒ 说明首次对话时 **200804 已在玩家任务列表、目标完成数 0**（若不在册则不会发书，与实测「第一次发书」矛盾）。
2. 首谈 `AddKeyword(tutorial_knight_1)` ⇒ 目标① 由 0 变 1（客户端表现为「任务进度更新／有新任务」）。
3. 二谈 L40 因完成数=1 失效 ⇒ 落到 L85，`AddGameQuest(200804,0)` 对**已在册**任务再执行一次 ⇒ 客户端再弹一次任务说明，这就是「第二次才正式接取」的观感。
4. 放入 200804 的动作**全库无脚本证据**（`data` 全树 `200804` 仅命中：xinshou、xiuanjiaoxue、comLotter/comGoldLotter、cokegirl2、features(注释日期)、itemdb/Race/…数值巧合、以及两个任务 XML 自身）。⇒ 放入点标记 **INFERRED（引擎按 `gfTutorialRenewal2015` 特性在角色创建时放行模板）**，未取证，列 PENDING-1。

### 2.5 现有缺陷（合并时必须一并解决）

| # | 缺陷 | 证据 |
|---|---|---|
| D1 | 任务可被重复接取（对已完成任务同样会重接） | L85 无 `!HaveQuestTemplate && !IsQuestCompleted` 守卫 |
| D2 | 首次对话不给任务说明，训练内容/目标/注意事项全缺 | L42-47 仅四句 |
| D3 | 「已接取未完成」状态没有引导话术，只有一句收尾 | L116 |
| D4 | **已完成 200804 的玩家仍走 L61-91**，可能被补书、被重接任务 | L40 失效后无 completed 分支 |
| D5 | NPC 自称「骑士团执事」，与被改名为「莱恩」矛盾 | L19-21 OnPulse 三句 |
| D6 | 新手引导断点：200805 门槛 `GetCumLevel()+GetLevel()>999`，新角色永远不达标 ⇒ 200804 完成后链断 | xinshou L89-90、xiuanjiaoxue L197-198 两处同条件（是否为官方设计：UNKNOWN，见第七节 PENDING-3） |

### 2.6 训练场链（配套，不改）

| 环节 | 脚本 | 行为 |
|---|---|---|
| 进本/教官 | `Zhengzong\dungeonnpc\xiuanjiaoxue.mint` L195-198 | 对话后 `AddKeyword(tutorial_knight_2)`（=目标②达成，200804 结算）；等级和 >999 时补 200805 |
| 离本补书 | `dungeon2\2309151KnightTutorial.mint` L272 | 无 `tutorial_knight_2` 且书<1 → 补书（允许重进，合理保留） |
| 圣杯二段 | `dungeon2\2309152KnightTutorial2.mint` | 使用 `tutorial_knight_3`，仅在 200805 在册时进入 |

---

## 三、合并方案（设计定稿，待批准后实施）

### 3.1 状态机 v2（以 keyword 为唯一「已接待」锚点）

| 状态 | 判定 | 处理 | 幂等保证 |
|---|---|---|---|
| S0 首次接待 | `!HaveKeyword(tutorial_knight_1)` | **一次说完**：欢迎+骑士团介绍 → 解释传送石用途 → 发书 → 接任务 → 训练内容/目标/注意事项 → `EndTalk` | 书 `数量<1` 才发；任务 `!在册 && !已完成` 才接；keyword 天然幂等 |
| S1 已接待未训练 | 有 k1、无 k2 | 后续引导：书丢了补一本（仍 `数量<1`）、确认任务在册（守卫同上）、提示「用传送石进训练场找教官」 | 不重复发、不重复接 |
| S2 训练完成 | 有 k2 | 保留圣杯补发分支（L69-80 原样）；若 200805 条件成立按原逻辑补 | 与原逻辑一致 |
| S3 教程完成 | `IsQuestCompleted(200804)` | **完成后对话**：肯定 + 指向敦巴伦卡沃尔 | 首判，先于其它分支 |
| S4 其他 | 服务菜单 | 维持 `_g22welfare=0` 现状（不恢复福利菜单） | 不动 |

顺序：S3 → S0 → S1 → 圣杯清理/补发 → 200805 → 菜单。删除 L85 的无条件 `AddGameQuest`。

### 3.2 补丁规格（单文件，三处替换）

- **改动文件**：`data\script\Zhengzong\xinshou.mint`（ch1 + house 两份同改，保持字节一致）
- **P1** L19-21：`骑士团执事：` → `莱恩：`（三句）
- **P2** L37-91：按 3.1 状态机重排；原文四句文案扩展为首次接待完整稿（见 3.3），韩语分支原样保留（`_iskorea` 判据不变）
- **P3** L116：`骑士团委托的事我已经交代完了，去使用传送石吧。` → `训练场那边还等着你，用完传送石再回来找我。`
- 代码草案见同目录 `G22-305_xinshou_ontalk_v2.snippet.txt`（**仅草案，未应用**）
- 编码：UTF-8 + BOM 必须保持（`comDamage.mint` 的教训，BOM 缺失会编译失败）

### 3.3 首次接待文案（中文正式稿，7 行）

```
<username/>, 可算把你盼来了<br/>
骑士团给新来的旅行者留了一处训练场，规矩是先在那儿把刀握稳，再谈别的<br/>
这枚传送石就是进训练场的凭据，收好，别弄丢了<br/>
用法不难：翻开物品栏点它，一个人就能进去，里头有教官等着<br/>
进去先跟教官说句话，他会教你怎么出手，也会告诉你圣杯是什么<br/>
练完出来，圣杯的事我再跟你细说
```

要点：不写「系统」「公告」字样，不塞数值，接任务与发书都在同一段对话里，读完即能动手。

### 3.4 幂等矩阵（合并后）

| 场景 | 书 50000002 | 任务 200804 | keyword k1 | 结果 |
|---|---|---|---|---|
| 首次对话 | 0→1（仅当 <1） | 不在册则接 1 次 | 写入 | 一次完成 |
| 重复点击同一对话 | 不变 | 不变 | 不变 | 无副作用 |
| 对话中断（发书后掉线） | 已在包内 | 已在册 | 已写入 | 重登后走 S1 引导，状态完整 |
| 删书后回来 | 补 1 本 | 不变 | 不变 | 合理补给 |
| 已完成 200804 | 不补 | 不重接 | — | S3 完成对话 |
| 高等级（等级和>999）完成训练 | — | — | — | 200805 按原逻辑补 1 次 |

顺序安全性：脚本在同一次 `OnTalk` 内顺序执行「接任务 → 发书 → 写 keyword」，任一步失败客户端重登后状态机仍可自愈（S0 会补齐缺失项），不会出现「有书无任务」。

---

## 四、缺失内容 A/B/C/D 分类（本轮口径：A 可恢复 / B 依证据重建 / C 原创兼容 / D 暂缓）

### 4.1 47 个缺失官方脚本 = 43 活动/事件 + 4 BOSS 房（逐项见附录 A、附录 B）

| 分组 | 数量 | 分类 | 理由（证据） |
|---|---|---|---|
| 41 项活动/事件/prop 脚本（`BasicEventList.xml` / `PropDB.xml` 悬空引用） | 41 | **D** | 活动 `IsCurrentEvent=false` 不初始化；prop 类在 world 3,877 文件与 db 中放置数 0，玩家不可触碰；全机无原件（G22-284） |
| `script\event\g19_clearevent.mint` | 1 | **A（结论：无需恢复）** | G22-284 判 E 类假阳性：缺失仅源于文件头注释示例，无调用点 |
| `script\event\g23_event.mint` | 1 | **C 候选 / 当前 D** | `ChapterInfoDesc.xml` generation 23 `startButton isUse=true scriptFunc=StartG23` 真实可达，缺则 G23 主线点不动；但 G23 全链（820101+ 任务、场景、BOSS）不全，单独补入口只会「点进去空转」→ 建议 D，待 G23 内容齐备再 C |
| BOSS 房 ①`Puzzle\boss\MaizPlain_Arneng.mint` | 1 | **B** | 入口链完整（`Dungeon_ruin.xml` L6349 + `ruin.xml` L103 道具 63190 + 关键字 g10_13 + 单人）；同族流程脚本 11,020 B 在位；缺的只是最终 BOSS 房 → 可依同族 BOSS 房范式重建，风险中，需实机 |
| BOSS 房 ②`Puzzle\boss\MaizPlain_Voight.mint` | 1 | **B** | 同上（L6283 / 63189 / g10_14 / 全员不带宠） |
| BOSS 房 ③`Puzzle\boss\Dunbarton_Rabbie_Andras.mint` | 1 | **B** | `DungeonDB2.xml` L10342 + 任务 290302 进度 1 + 单人；G9S2 任务链可能卡住 → 修复优先级高于 ①② |
| BOSS 房 ④`Puzzle\RP_boss\G2_37_Bangor_Bari_gfMainStream2012Part1.mint` | 1 | **D** | 官方已停用：`enter_dungeon.mint` L5619-5620 重制版赋值被注释，实走普通版（在位）；db 零外部引用，死配置，无需恢复 |

### 4.2 现役地下城：入口、奖励、任务衔接

| 对象 | 规模 | 分类 | 说明 |
|---|---|---|---|
| 14 个原创副本本体（2000001-7 / 2002001-7） | 14 + 30 文案 | **D** | 用户已冻结（S-2），入口与玩法按 G22-287 推进，本轮不动 |
| 780501 双柱协守 / 780502 失落遗迹 | 2 | **A** | 用户主线玩法、E3 已验、奖励已审（D-20261221-026/027），保留 |
| 副本入口 NPC（`_dai/_kanna/_kaour/_eirlys/_elsie/_logan/_yanmietaguanli/_relicenter/_relicnpc/_witchgate`） | 10 | **A** | 玩家在用，不封（S-1） |
| 82 文件影子任务面板隐藏包 | 82 | **A** | G22-291 已部署并核验，入口统一走 NPC |
| 新手训练场链（200804→200805→2309151/2309152） | 4 文件 | **A（本方案 P1-P3）+ D（200805 门槛）** | 脚本齐备，只差接待对话；200805 门槛判断见 PENDING-3 |

### 4.3 宠物与商城历史缺失

| 对象 | 分类 | 依据 / 阻塞 |
|---|---|---|
| 宠物表（`PetRaceDesc/PetSkillTable/PetRebirthTable/PetGenerationTable/PetAgeTable`） | **D** | G22-269 判 UNKNOWN「宠物表未比」；无纯净基线，先做只读普查（比对母本包与现役条目差）才能定 A/B |
| 客户端宠物/道具描述缺失（服务端有表、客户端包无） | **D** | 需等长补丁进 pack 且提版本（用户硬约束：禁止包尾追加），成本高、只影响描述显示 |
| 商城 Web 后端（`wwwroot\web` 150 文件） | **D** | 只做过关键词检索（CASHSHOP/Pon/2070 = 0 命中），未做全量差异 |
| 内文商店（`shangdian.mint` region 22 空串建店）/ youyou 独立商店 | **A（已落地）/ D（内文）** | youyou 店 G22-274 已接；内文店 region 22 建店判 UNKNOWN-①，需实机 |

### 4.4 五个 UNKNOWN 系统（出处：G22-269 台账「系统」表）

| 系统 | 分类 | 现状 |
|---|---|---|
| 技能 | **A（已有闭环）** | G22-247/248 全技能普查与修复已交付，本轮不重开 |
| 怪物 | **D** | 未扫 `db\Race.xml`、怪物 AI、spawn |
| 宠物 | **D** | 同上 4.3 |
| 服务端 DLL | **D** | 只做过字符串取证，未做字节级修改普查；且现役为官方二进制 + 私服补丁，动它风险最高 |
| 数据库 | **D** | 未做库表级魔改普查；账号 <受保护账号>/<受保护账号2> 任何修改须逐项授权 |

### 4.5 新手引导空白断点

| 断点 | 分类 | 说明 |
|---|---|---|
| 两段式接待（本次主目标） | **A** | 单文件脚本即可收敛，见第三节 |
| 200804 完成后无指引（D6） | **A（对话层）** | S3 完成对话补上 |
| 200805 门槛 >999 导致新手链断 | **D / UNKNOWN** | 两处同条件（xinshou L89、xiuanjiaoxue L197），疑似私服为老玩家跳过教程所加；是否为官方设计无原件可证，需用户拍板后再动 |
| 学完无「回村/去敦巴伦」的下一步提示 | **A** | 并入 S3 文案 |
| 教程结束后的装备/技能承接 | **A（已存在）** | 服务菜单「萌新装备/减战装备/技能激活」（`_g22welfare=0` 下当前不可达，属既有开关） |

---

## 五、可恢复（A）与可重建（B）项目清单

**A（可直接做，无需外部原件）**
1. 新手首次接待合并（`xinshou.mint`，本方案 P1-P3）
2. `g19_clearevent` 结论固化（判定无需恢复，仅台账登记）
3. 780501/780502、10 个入口 NPC、82 文件面板隐藏包 —— 维持现状，登记为 A 已闭环

**B（依证据重建，需实机验证）**
1. `Dunbarton_Rabbie_Andras.mint`（优先）
2. `MaizPlain_Arneng.mint`
3. `MaizPlain_Voight.mint`
（三项均需：官方 BOSS 房范式 + 同族流程脚本 `Dungeon\*.mint` + `DungeonDB` 层参 + 单人/不带宠限制条件的完整状态机；验收必须实机打穿，未打穿一律 PENDING）

**C（原创兼容）**
- 当前**无可立即执行的 C 项**。`g23_event.mint` 是唯一「真实可达但缺件」的入口，但 G23 内容链不全，按「不为凑数量造内容」原则置 D；若后续补齐 G23 场景/任务，再按 C 级九条要求设计（见第六节模板）。

**D（暂缓，附阻塞条件）**
- 42 项活动脚本：需活动真正开启才有价值，且无原件
- `G2_37_Bangor_Bari_gfMainStream2012Part1`：官方死配置
- 14 原创副本 + 30 文案：用户冻结决定
- 宠物表 / 数据库 / 服务端 DLL / 怪物 / 商城后端：缺纯净基线或普查未做
- 200805 等级门槛：设计意图未知

---

## 六、原创内容（C 级）设计模板与数值依据

本轮不产出新原创内容，仅固化模板，供后续 B 失败或 G23 解冻时套用：

1. 世界观：必须落在艾琳世界既有势力（骑士团/敦巴伦/塔拉/伊利亚）与既有 NPC 口中，不自造种族与地名
2. 数值：经验参照同段教程（200804/200805 均 exp 50,000、AP 50）；掉落只复用在位物品 ID；不新增可交易高价值物
3. 强度：不新增技能/属性增益；装备租借沿用现有「萌新装备」表
4. 资源：只复用在位 model/material/ani，禁止新美术资产
5. 人数：1–4 人，单人可通；所有 `PartyMember` 判定写成「全员/单人皆可」
6. 状态完整：进本/死亡/退出/重进/放弃五态全部有分支，任务与道具用「在册+完成」双判
7. 依赖检查：改动前跑 `Race/MonsterStatus2/DungeonDB/PropDB/itemdb` 引用核对
8. 标注：脚本头注释写明「G22 原创兼容实现，非官方原件」
9. 验收：静态（引用完整性）+ 实机（打穿）双 PASS 才可启用

---

## 七、实施、验收与回滚

### 7.1 统一重启清单（实施时执行）

| 阶段 | 动作 | 影响 |
|---|---|---|
| 1 | 备份 ch1+house `xinshou.mint` → `03_Project_Memory\_backups\20261224_G22-305\`，记 SHA256 | 无 |
| 2 | 改 ch1 一份 → 逐字节比对两份一致 | 无（未重启前不生效） |
| 3 | **只重启 CH1**（`91_频道诊断_带控制台日志.bat`），外围 8 服务不动；house 不启动 | 频道 1 短暂下线 |
| 4 | 实机：新角色首次对话一次完成、重复对话无副作用、S1/S3 文案、训练场可进、教官对话推进、圣杯补发 | 观察 ≥10 分钟 |
| 5 | 通过后补 house 同名文件（house 下次启动自动生效） | 无 |

失败判据（三条件同时成立）：`.code` 无新生成 + `.noti` 无推进 + 21020/11022 未监听 → 立即回滚并保留现场。

### 7.2 回滚

- 还原 `20261224_G22-305\xinshou.mint`（ch1/house 各一份），核对 SHA256 = `680839f9…ec3ec8f`，重启 CH1 即回滚完成
- 无法用「删 keyword」回滚已发书玩家：书 `no_hotkey/expiring`，服务端不回收；已在 D1 修复中避免多发

### 7.3 验收口径

| 项 | 判定方式 |
|---|---|
| 首次对话一次完成 | 实机（E3） |
| 不重复发书 / 不重复接取 | 实机：连续对话 3 次，比对背包数量与任务列表 |
| 完成后对话 | 实机：完成 200804 后回访 |
| 断线重登状态一致 | 实机：发书后立即断线重登 |
| 编译 | `.code` 生成 + 控制台无编译错误 |
| 普通狐狸/其他怪不误触发 | 继承 G22-302 验收，本轮回归 |

---

## 八、证据、哈希与基线

| 文件 | 大小 | SHA256 | 时间 |
|---|---|---|---|
| ch1 `xinshou.mint` | 149,764 | `680839f9c8a11cdbbe894dba603cc974b79ffa9e9da1c6e4289f9d232ec3ec8f` | 2026-12-24 00:15 |
| house `xinshou.mint` | 149,764 | 同上（字节一致） | 2026-12-24 00:15 |
| `200804_Knight.xml` | 2,368 | `8725cef9f7ede39f5e5e09abe742d572bbabe105a9276afc140eb2c6c1e4486b` | 2023-10-10 |
| `200805_Knight2.xml` | 1,924 | `8d660042046c2c8932d668d4aa1c93e846cb309e3fa21ae295a0e69d444bd3be` | 2023-10-19 |
| `xiuanjiaoxue.mint` | 12,702 | `4dc2d565dbe990625aa1fe762033ef91cb692d34f6f74a6ed6b952bbefc51153` | 2023-11-08 |
| `2309151KnightTutorial.mint` | 22,092 | `d8cd69e05ee11d4f97dc19da3f0dcd7694a2ff628fe39709d173ae62e96b756d` | 2026-12-24 10:06 |
| `2309152KnightTutorial2.mint` | 16,622 | `6afa6ceffc7269c2a615558cc0683ad03a17225cb111c4558a5f62ad4495b88c` | 2026-12-24 10:06 |

D 盘：已用 96.79 GB / 可用 105.51 GB。

---

## 九、PENDING（未取证 / 待拍板，不冒充结论）

| # | 项 | 现状 | 需要什么 |
|---|---|---|---|
| PENDING-1 | 200804 由谁放入玩家任务列表 | INFERRED（引擎按教程特性放行） | 只读 SQL 查角色任务表（需连接串）+ 新建角色实机观察 |
| PENDING-2 | `AddGameQuest` 对在册任务是否重置进度 | UNKNOWN | 反汇编 `MintD64/GameSystemD64` 或实机（本方案已用守卫规避，不再是阻塞） |
| PENDING-3 | 200805 门槛 >999 是否官方设计 | UNKNOWN | 无官方原件；需用户拍板「新手是否该接着学圣杯」 |
| PENDING-4 | `activeness="false"` 对脚本直接是否生效 | 强推断「不生效」（脚本直进，G22-290 已旁证） | 实机点开后看任务是否真在列表 |
| PENDING-5 | 3 个 B 级 BOSS 房是否真能打穿 | 未实机 | 修复后实机 |
| PENDING-6 | 宠物表 / 数据库 / DLL 三项普查 | 未做 | 单独任务书 |

---

## 附录 A：43 项活动/事件脚本逐项分类

43 项逐项表体见 **附录 C**（由 `G22-284-43项状态表.csv` 逐行生成，分类按本轮 A/B/C/D 口径重映射）。汇总：D 41 项、C 1 项（`g23_event.mint`，本轮仍置 D）、A 1 项（`g19_clearevent.mint` 假阳性，判定无需恢复）。

## 附录 B：4 个 BOSS 房逐项

| # | 缺失脚本 | 分类 | 关键证据 |
|---|---|---|---|
| B1 | `script\Puzzle\boss\MaizPlain_Arneng.mint` | B | Dungeon_ruin.xml L6349 / ruin.xml L103 道具 63190 + g10_13 + 单人 + 不带宠；同族流程 11,020 B 在位 |
| B2 | `script\Puzzle\boss\MaizPlain_Voight.mint` | B | L6283 / 63189 + g10_14 + 全员不带宠；同族流程 17,280 B 在位 |
| B3 | `script\Puzzle\boss\Dunbarton_Rabbie_Andras.mint` | B | DungeonDB2.xml L10342 / 63185 + 任务 290302 进度 1 + 单人；G9S2 可能卡链 |
| B4 | `script\Puzzle\RP_boss\G2_37_Bangor_Bari_gfMainStream2012Part1.mint` | D | enter_dungeon.mint L5619-5620 赋值被注释，官方停用，db 零引用 |

## 附录 C：43 项活动/事件脚本逐项分类（A/B/C/D）

| # | 缺失脚本 | 引用方 | 本轮分类 | 判定说明 |
|---|---|---|---|---|
| 1 | `script\Event\2018_taiwan_freeseason.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 2 | `script\Event\2019_Lunar_event.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 3 | `script\Event\2019_bingo_event.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 4 | `script\FieldEvent\commerce_party_event.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 5 | `script\Korea\NPC\Ceann\mercenary_prop_event.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 6 | `script\Korea\NPC\EmainMacha\ConcertHall\ConcertHallProp.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 7 | `script\Korea\NPC\Mainstream\C7\extra\g23_MNN_Portal.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 8 | `script\Korea\NPC\SliabMish\gbd_prop_event.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 9 | `script\Korea\NPC\Tara_Rath\arcana_prop_event.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 10 | `script\Korea\NPC\ToryRavine\tory_prop_event.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 11 | `script\Korea\NPC\Variable\DeactiveQuestboard.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 12 | `script\Korea\NPC\Variable\Event\2018_HalloweenEvent_CommonNpc.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 13 | `script\dungeon2\715500_CromBas.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 14 | `script\dungeon2\730343_MaterialGachaponDungeon.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 15 | `script\dungeon2\780630_G25_EP2_Queening.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 16 | `script\event\13th_anniversary_coin_event.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 17 | `script\event\2017_twilight__event.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 18 | `script\event\2017_usa9thanniversary_event.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 19 | `script\event\2018_Bubblepiece.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 20 | `script\event\2018_SummerPuppy.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 21 | `script\event\2018_dog_appreciation.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 22 | `script\event\2018_flora_cheerup.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 23 | `script\event\2018_giveaways.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 24 | `script\event\2018_halloween_event.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 25 | `script\event\2018_nov_ontime_usa.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 26 | `script\event\2018_spiritcare_ontime.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 27 | `script\event\2018_xmas_newyear_event.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 28 | `script\event\2019_svmerge_ev_usa.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 29 | `script\event\2019_valentinesday_usa.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 30 | `script\event\2019_winter_drawing_event.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 31 | `script\event\2022_halloween_event.mint` | PropDB.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 32 | `script\event\Springofsound_event.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 33 | `script\event\eweca_ladeca_flower_care.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 34 | `script\event\g19_clearevent.mint` | BasicEventList.xml | **A** | E 类假阳性：缺失仅源于文件头注释示例，无调用点 → 结论「无需恢复」 |
| 35 | `script\event\g21s3_ontime.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 36 | `script\event\g22_balloon_ontime.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 37 | `script\event\g22hottime_usa.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 38 | `script\event\g23_event.mint` | ChapterInfoDesc.xml | **C(本轮置D)** | ChapterInfoDesc generation23 开始按钮真实可达；G23 全链未齐，单独补入口会空转 |
| 39 | `script\event\give_everynaobless_event.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 40 | `script\event\give_everyontime_event.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 41 | `script\event\japan_13th_ontime.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 42 | `script\event\taiwan_13th_ontime.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |
| 43 | `script\event\taiwan_18y7m7d_ontime.mint` | BasicEventList.xml | **D** | 上游悬空引用/道具未放置，活动未启用，全机无原件 |

分类计数：**D 41 / C 1（g23_event，本轮置 D）/ A 1（g19_clearevent 无需恢复）**。与 G22-284 原判定 D41·C1·E1 一致，仅口径改名。
