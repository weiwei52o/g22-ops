# G22-306B ｜ G22 全项目审计 · 集中修复 · 缺失内容重建 · 原创开发路线图

- 任务书：《G22-306：全项目审计、集中修复与缺失内容重建总任务》（用户 2026-12-24 下发）
- 本轮编号说明：任务书号 **G22-306** 当日已被「comDamage.mint 补 BOM 修复」占用（Git `43a341e`/`a79c5d0`），按项目已有的字母后缀惯例（如 G22-303B），本轮文档与台账统一记为 **G22-306B**，不改动任务书原编号。
- 执行环境：正式服务器 `DESKTOP-IAI62H7`（`D:\G22_CENTER`），全程 **只读盘点 + 文档产出**，未启动/停止/重启任何服务，未改任何游戏脚本、配置、数据库与玩家数据。
- 证据等级：本报告全部结论标 E0（实机）/E1（静态文件与日志）/E2（推断）/UNKNOWN。**未实机验证的一律写 PENDING，不写 PASS。**

---

## 一、当前真实状态总报告（交付 1）

### 1.1 运行态

| 项 | 实测值 | 证据 |
|---|---|---|
| 频道服/外围服进程 | **0 个**（无 GameServer64_ch1 / LoginServer64 / Coordinator / XMLDB / Messenger / Authenticator / Auction / Redis / CashShop） | `Get-Process` 过滤，2026-12-24 11:2x |
| 21020 / 11022 端口 | 无 LISTENING | `Get-NetTCPConnection -State Listen` |
| 服务最后一次活动 | 今早 **09:18:42**（`LoginServer64\banlist.xml` 最后写入）；`GameServer64_ch1\Dump` 最后活动 00:38:40 | 文件 mtime |
| SQL Server | `MSSQL$SQLEXPRESS` = Running / Automatic；`SQLAgent$SQLEXPRESS` = Stopped / Disabled | `Get-Service` |
| Gitea | 可达，`GET /api/v1/version` → **HTTP 200 `{"version":"28.5.0"}`** | 直连 192.168.1.2:3000 |
| 天翼云盘客户端 | 运行中：eCloud ×3 + ECloudAssistant ×1；账号 `18092731311@189.cn` | `Get-Process` + `%APPDATA%\ecloud` 配置 |
| D 盘 | 已用 **96.79 GB**，可用 **105.51 GB** | `Get-PSDrive D` |

### 1.2 体量与文件账

| 目录 | 体量 | 文件数 |
|---|---|---|
| `D:\G22_CENTER` | 61.42 GB | 305,212 |
| ├ `01_Server` | 31.55 GB | 274,605 |
| │　├ `…\GameServer64_ch1\data` | 2.12 GB | 25,078 |
| │　├ 　　　`\data\script` | **0.14 GB** | **8,676** |
| │　└ 　　　`\data\db` | 0.50 GB | 12,180 |
| ├ `02_Client` | 10.32 GB | 1,730 |
| ├ `03_Project_Memory` | 2.75 GB | 13,613 |
| ├ `04_Repository`（Git 工作区） | 0.02 GB | **1,745（全部已跟踪）** |
| ├ `05_Tools` | 4.87 GB | 2,293 |
| ├ `06_Documentation` | 0.13 GB | 111 |
| ├ `07_Archives` | 6.47 GB | 569 |
| └ `08_Original_Backups` | 5.15 GB | 10,503 |
| `D:\G22_ORIGINAL_ARCHIVE`（原版母本） | 8.30 GB | 7（Server 三卷 rar 8.49 GB + Client 说明） |
| `D:\g22`（SQL 实例数据 + junction 壳） | 10.91 GB | 53 |
| `D:\g20s2`（知识档案所在） | 0.03 GB | 54 |

### 1.3 台账规模（`_registry\events.jsonl`）

事件总数 **2,488**：`CHG` 562 / `TEST` 487 / `TODO` 451 / `D`(decision) 351 / `REV` 300 / `BUG` 160 / `FAIL` 105 / `INV` 36 / `FIX` 21 / `SKILL` 15。
`09_待办与后续计划.md` 中「状态＝待办/待授权/待批准/PENDING/待实施/待调查/暂缓」的条目共 **210 行** —— 这是本轮「未完成清单」的母集。

### 1.4 Git / Gitea

- 本地仓库 `D:\G22_CENTER\04_Repository\g22-ops`：`main...origin/main` 已对齐，工作区干净，HEAD = **`3f5c151`**（`[G22-305]`），跟踪文件 1,745，远程推送正常。
- 仓库目录：`config / deploy / docs / launcher / root / server_root / templates / tools / wwwroot`。
- `.gitignore` 明确排除 `data/`、`**/data/`、二进制、`*.log`、`**/secrets/` —— 这是「服务端脚本与 XML 未纳管」的结构性原因（见第七节）。

### 1.5 关键文件当前哈希（ch1 与 house 逐字节一致，E1）

| 文件（`data\` 下） | 大小 | SHA256 前 16 |
|---|---|---|
| `script\Zhengzong\xinshou.mint` | 151,298 | `1827ba03a7225247` |
| `script\dungeon2\comDamage.mint` | 65,366 | `714d08c797b94179` |
| `script\dungeon2\2309151KnightTutorial.mint` | 22,092 | `d8cd69e05ee11d4f` |
| `script\dungeon2\2309152KnightTutorial2.mint` | 16,622 | `6afa6ceffc7269c2` |
| `script\Event\Item\item50100950.mint` | 2,790 | `bbe0994716b10b85` |
| `script\Event\Item\item60010031.mint` | 2,790 | `a4e6912d68ae686f` |
| `db\NpcInfo.xml` | 1,078,206 | `44ddca4255752f5e` |
| `db\GameQuest\Tutorial\200804_Knight.xml` | 2,368 | `8725cef9f7ede39f` |
| `db\GameQuest\Tutorial\200805_Knight2.xml` | 1,924 | `8d660042046c2c89` |

`comDamage.mint` 与 `xinshou.mint` 首三字节均为 **`EF BB BF`**（BOM 在，编译前提成立）。

### 1.6 历史结论纠错（本轮以磁盘为准，纠正 3 处过期记录）

1. **`7-Zip` 路径**：知识档案记「`D:\Tools\7-Zip\7z.exe` 不存在」，实测 **True**（`C:\Program Files\7-Zip\7z.exe` 才是 False）。旧结论过期，已在第八节修正。
2. **`05_Tools\Scripts` 整棵缺失**（TODO-20261224-003）：已不成立，现有 `_tools` **12 个脚本**全部在位。
3. **「脚本里 22 处旧路径」**：实测去重后为 **21 条**，其中 3 条经 junction 真实可用、18 条指向不存在的写入目标（见第 4.2 节）。

---

## 二、现有故障与待验收事项统一清单（交付 2）

状态口径：`已完成` / `静态完成·待实机` / `待实施` / `待调查` / `暂缓`。

### 2.1 新手引导

| 项 | 状态 | 证据与说明 |
|---|---|---|
| G22-305 莱恩首次接待合并 | **静态完成·待实机** | `xinshou.mint` 双服 151,298 B / `1827ba03…`，S0–S3 状态机；8 项实机 PENDING |
| 200804 骑士团任务接取 | **静态完成·待实机** | `AddGameQuest(200804,0)` 仅在「!在册 && !已完成」守卫内，全文件 2 处 |
| 传送石 `50000002` 发放/丢失补发 | **静态完成·待实机** | S0 `数量<1` 才发；S2 圣杯补发原逻辑保留 |
| 重复点击/中途退出/重复接取 | **静态完成·待实机** | 以 `tutorial_knight_1/2` 关键字为唯一锚点，S3 先判 `IsQuestCompleted(200804)` 阻断重接 |
| 200805 等级门槛 999 | **待调查（未改）** | 门槛在 `xiuanjiaoxue.mint` 的 `GetCumLevel()+GetLevel()>999`；新角色永远接不到 200805「圣杯的能力」。是否官方设计无证据，按任务书**不擅自修改** |

### 2.2 战斗系统

| 项 | 状态 | 证据与说明 |
|---|---|---|
| G22-300 `comDamage.mint` BOM 修复 | **已完成（静态）** | 双服 65,366 B、BOM `EF BB BF`；台账 CHG-20261224-002；曾实机编译成功生成 `.code` |
| G22-302B 教程伤害飘字限制 | **静态完成·待实机** | dungeon 级 `TutorialDamageTip` 标记，双服一致（CHG-20261224-003） |
| 普通副本是否仍出教程飘字 | **待实机** | 需进入任一非教程 `dungeon2` 副本打怪确认；无实机证据不写 PASS |
| 其他战斗/技能/怪物异常 | **无证据** | 台账 `04`/`05` 中近期无未闭环战斗 BUG；G22-302 的「幽幽宝宝物品」已由 D-20261221-027 收口 |

### 2.3 奖励与道具

| 项 | 状态 | 证据与说明 |
|---|---|---|
| 礼箱 `50100950` = 10 Pon | **静态完成·待实机** | 脚本正文 `player.DoStript(\`additemex(id:2070 count:10 rewardview:true)\`)`，双服同哈希 |
| 礼箱 `60010031` = 50 Pon | **静态完成·待实机** | 同结构 `count:50`；CHG-20261224-?? 记录为 G22-304「house 礼箱 10000/1000→10/50」 |
| 圣杯判空保护 | **已完成（静态，5 处）** | `questnpc.mint:429`、`xinshou.mint:91`、`2309151KnightTutorial.mint:143`、`comDamage.mint:774`、`comTotem.mint:134` 均有 `< 1` 判空 |
| 记录书任务经验 150,000 | **静态完成·待实机** | CHG-20261223-014（DB 48 处 + 语言表 48 处×3 份 + 启动器清单）、TEST-20261223-019 静态 PASS、D-20261223-019 维持 15 万；界面显示与到账 PENDING |
| 服务端发放 / 客户端显示 / 缓存一致性 | **待实机** | 需启动器实际拉取 + 进游戏看记录书界面与背包到账 |
| 受保护实例 `22518867459901002`、`22518867454577152` | **红线（禁止消耗）** | 09 台账第 9,290 行明确：V1/V2 已消耗这两件幽幽宝宝实例，**任何再测试须用户单独同意** |

### 2.4 运维系统

见第三节专项（旧路径、计划任务、check/selfcheck）。

### 2.5 其他系统依赖（结论性）

- **共享资源不得因单点缺失删除**：本次抽查证明 `NPC.xml / NpcInfo.xml / quest.china.txt / ItemDB` 均为多点共享（如 `npcinfo.10047` 同时被 7303 与 7319 引用）。任何「某功能缺失→删共享资源」的动作一律不做。
- 宠物系统、商城后端、服务端 DLL 相关：仍为 UNKNOWN（G22-269 台账口径），本轮无新证据，不推进。

---

## 三、运维系统专项（交付 2 的 2.4 展开）

### 3.1 12 个运维脚本（G22-303B 恢复成果）—— 在位

`05_Tools\Scripts\_tools\`：`backup_db.ps1`、`daily_maintenance.ps1`、`db_index_maintenance.ps1`、`g22_db_backup.ps1`、`g22_preflight_check.ps1`、`g22_secrets.ps1`、`g22_secrets_admin.ps1`、`mem_sample.ps1`、`server_health.ps1`、`space_maint.ps1`、`开服自检.ps1`、`run_backup.cmd`（共 12）。

### 3.2 旧路径：21 条去重，3 可用 / 18 不可用 —— **这就是 0xFFFD0000 的根因**

| 旧路径 | 可用 | 说明 |
|---|---|---|
| `D:\g22\_newshop\server` | ✅ | **junction → `D:\G22_CENTER\01_Server\Production`**（G22-278 已落地） |
| `D:\g22\_newshop\server\wwwroot\web` | ✅ | 经 junction |
| `D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt` | ✅ | 经 junction |
| `D:\g22\_backups\db` / `…\db\<日期>\<库名>_<HHmmss>.bak` | ❌ | 备份根与日志落点都不存在 |
| `D:\g22\_logs` | ❌ | 不存在 |
| `D:\g22\_tools` 及其 6 个子路径（`g22_secrets.ps1`、`g22_preflight_check.ps1`、`health\maintenance.log`、`health\mem_sample.csv` …） | ❌ | 全部不存在 |
| `D:\g22\_secrets\g22.secrets.json` | ❌ | 不存在 → `backup_db.ps1` 取不到口令 |
| `D:\g22\_backup_g250_20261223`、`D:\g22\_backup\daily` | ❌ | 历史路径 |

结论（E1，硬证据）：脚本「找得到、跑不下去」。取口令与写日志两步必失败，因此**四个 G22 计划任务全部 0xFFFD0000**：

| 任务 | 上次运行 | 结果 | 下次 |
|---|---|---|---|
| `G22_数据库每日备份`（04:00） | 2026-12-24 04:00 | `0xFFFD0000` | 12-25 04:00 |
| `G22_每日维护`（05:00） | 2026-12-24 05:00 | `0xFFFD0000` | 12-25 05:00 |
| `G22_SPACE_MAINT`（04:30 `-Apply`） | 2026-12-24 04:30:30 | `0xFFFD0000` | 12-25 04:30 |
| `G22_内存采样` | 2026-12-23 23:51:51 | `0xFFFD0000`，任务已 Disabled | — |

- `G22_内存采样` 已按 TODO-20261223-052 关闭（不重建脚本），保持 Disabled。
- `G22_SPACE_MAINT` 的失败原因**与旧路径无关**（脚本内部全是 `D:\G22_CENTER`，输出目录 `03_Project_Memory\_logs\space_maint` 存在）→ 标 **待调查**，不进本轮批量修复。

### 3.3 两条合规修法（都需 A2 授权，本轮不动手）

- **方案 A（不改脚本，最小）**：建 4 个 junction —— `D:\g22\_logs`、`D:\g22\_backups`、`D:\g22\_tools`、`D:\g22\_secrets`，分别指向 `D:\G22_CENTER\05_Tools\Logs`、`D:\G22_CENTER\08_Original_Backups\_dbbackup`、`D:\G22_CENTER\05_Tools\Scripts\_tools`、`D:\G22_CENTER\08_Original_Backups\_secrets`。回滚＝`rmdir` 四个 junction（不碰数据）。
- **方案 B（归一）**：改 10 个脚本共 41 行路径常量，全部指向 `D:\G22_CENTER`。回滚＝逐文件按备份 SHA256 还原。
- 建议：**先 A 后 B**。A 当天可恢复备份/维护任务，B 作为下一轮技术债清理。理由：A 零脚本改动、回滚只删链接，符合「最小修改」。

### 3.4 check / selfcheck 现状

`check` = **PASS**（完整性 0 失败）。`selfcheck` 当前 **FAIL 2 项**，均为上表两个计划任务的历史失败（脚本健康段直接读「最近一次结果」）。这两项**只能等修好计划任务并跑过一次成功后自然转 PASS**，不得改基线掩盖。

---

## 四、47 个缺失脚本重新分类（交付 3）

### 4.1 复核方法（不以旧报告代替现状）

- 逐项按 `G22-284-43项状态表.csv` 的脚本路径，在 **ch1 与 house 两服 `data\` 下逐个 `Test-Path`**：**43/43 两服均不存在**（与旧结论一致，无人补过）。
- 4 个 BOSS 房脚本同样两服缺失（`G2_37_Bangor_Bari.mint` 普通版、`LongaDesert_Andras.mint` 在位，可作模板）。
- **官方原件可获得性实测**：
  - `GameServer64_ch1\data.zip`（276 MB / 26,318 条目）是**现役 data 的快照**（含 `data/script/Zhengzong/xinshou.mint`），逐个样本比对 6 个缺失名 **0 命中** → 不能当恢复源。
  - `D:\G22_ORIGINAL_ARCHIVE\Server`＝`server新商城.part01–03.rar`（8.49 GB，项目起点母本，**非官方原版**，见 SERVER-MASTER-IDENTITY.md）。
  - 客户端不含服务端脚本（Mabinogi 架构），客户端 pack 只能给「脚本名」不给正文。
  - 结论：**A 类（官方原件恢复）在本机现有资料下 0 项可行**；此前 G22-283 的「无原件」判断本轮再次被证实，不是"偷懒搁置"。

### 4.2 重分类结果（明细见 `G22-306B_47项重分类表.csv`）

| 类别 | 43 活动/事件 | 4 BOSS 房 | 合计 |
|---|---|---|---|
| A（官方原件恢复 / 或无需恢复） | 1（`g19_clearevent.mint`，假阳性→无需恢复） | 0 | **1** |
| B 依官方逻辑重建 | 3（候选，需先验证） | **3** | **6** |
| C 原创兼容补齐 | 1（`event\g23_event.mint`） | 0 | **1** |
| D 暂缓（写明原因） | 38 | 1（`G2_37_Bangor_Bari_gfMainStream2012Part1`） | **39** |

- 原表 `g19_clearevent.mint` 记 `E`（假阳性/无需恢复），本轮并入 **A 类但标注"无需恢复，0 工作量"**，取消 E 单列，统一到 A–D 四分类口径。**真正的"官方原件恢复"仍是 0 项**——A 类里没有一件是可恢复的实物。
- **B 类 3 个 BOSS 房（本轮新增判断，证据充分）**：
  - `MaizPlain_Arneng.mint`：`Dungeon_ruin.xml` 有 `<boss script="…/MaizPlain_Arneng.mint" value="1"/>` 唯一引用；同族 8 个 `MaizPlain_*` BOSS 房全部在位（`MaizPlain_Begin.mint` 25,254 B 等），**模板与怪物数据齐备**。
  - `MaizPlain_Voight.mint`：同上（`Dungeon_ruin.xml` 唯一引用）。
  - `Dunbarton_Rabbie_Andras.mint`：`DungeonDB2.xml` 两处（定义 + boss 节点）；同族 **`LongaDesert_Andras.mint` 17,800 B 在位**可作直系模板，且该本为三层结构，缺 BOSS 房会让 G9S2 任务链卡住。
  - 三者恢复形态一致：`<boss script>` 只认脚本路径，**补文件即接回**，无需改 DB。
- **B 类候选 3 个活动（需先验证再立项，不得直接写）**：
  `event\2022_halloween_event.mint`、`event\2018_halloween_event.mint`、`event\g22_balloon_ontime.mint`。
  立项前必须逐项验证：①`BasicEventList.xml` 条目 `IsCurrentEvent` 是否可安全置真；②对应道具是否在 `ItemDB` 与客户端文本表齐全；③是否需要在 world 放置触发体。三项任一不过即退回 D。
- **D 类典型原因**：上游 `IsCurrentEvent=false` 且无入口；prop 类在世界放置数 = 0；活动道具/倍率依赖已下线运营系统（`2018_*` 系列、`taiwan_*_ontime`、`japan_13th_ontime` 等）；`715500_CromBas` / `730343_MaterialGachaponDungeon` / `780630_G25_EP2_Queening` 属对应资料片未上线。

### 4.3 官方内容恢复计划（交付 4）

1. **第一批（可做，E1 范围）**：3 个 BOSS 房 B 类重建。产物＝3 个 mint + 双服部署包 + 回滚包；验收＝静态（语法/引用/`<boss script>` 命中）+ 实机（进本打最终 BOSS）。
2. **第二批（需验证）**：3 个活动 B 类候选，先出「可行性验证卡」，不直接写代码。
3. **不做**：`G2_37_Bangor_Bari_gfMainStream2012Part1`（官方注释停用、DB 零外部引用，补了也不可达）。
4. **G23 事件链**：`event\g23_event.mint` + `Korea\NPC\Mainstream\C7\extra\g23_MNN_Portal.mint` 双缺，且 G23 全链未齐 → 维持 **C（原创兼容）**，不冒充官方。

### 4.4 官方逻辑重建计划（交付 5）

原则：**只重建"入口存在、只缺最终段"的逻辑**（BOSS 房、活动触发），不重建整条资料片。

| 目标 | 缺口 | 重建依据 | 风险 |
|---|---|---|---|
| MaizPlain 阿内/沃伊特 RP | 最终 BOSS 房脚本 | 同族 8 个 BOSS 房 + `Dungeon_ruin.xml` boss 节点 | BOSS 血量/掉落需按同族比例设，避免经济通胀 |
| 安德拉斯的秘密 | 最终 BOSS 房脚本 | `LongaDesert_Andras.mint` 直系模板 + `DungeonDB2.xml` 三层结构 | 任务链卡点解除后可能暴露后续缺失 |
| 骑士团教程链 | 200805 门槛（999） | `xiuanjiaoxue.mint` 门槛表达式 | 放开会影响全服教程收益，需平衡裁定 |

### 4.5 原版母本与恢复源纪律

`D:\G22_ORIGINAL_ARCHIVE\Client` 保持**空目录 + 说明**（项目内无官方原版客户端整包），不得用私服发行快照或 pack 备份填充 —— 与既有偏好一致，本轮未改动。

---

## 五、原创内容与玩法开发路线图（交付 6、7）

### 5.1 现有可复用底座（E1 已核实存在）

- 原创副本：`780501_G22_TwinPillar.mint`／`780502_G22_LostRuins.mint`（台账 CHG 有记录），14 个原创副本已在 G22-290 审计中登记。
- 系统脚本：`collectionbook.mint`（收集图鉴）、`exploration_event.mint`（探索）、`hidden_book.mint`／`queer_book.mint`（隐藏书）、`comTotem.mint`（图腾）、`gmpanel.mint`／`disabled_panel.mint`（面板开关）。
- 战斗底座：`comDamage.mint`（伤害管线，含 `30000002` 圣杯分支 774 行）、`dungeon2\*` 282 个 boss 房脚本、`Puzzle\boss` 家族模板。
- 经济底座：礼箱脚本（`id:2070` Pon）、记录书 15 万经验表、`ExpTable` 4 副本同哈希。

### 5.2 路线图（P0 → P3，按"能落地"排序）

| 阶段 | 项目 | 玩法设计（1–4 人，单人可完成） | 依赖 | 风险/回滚 | 正式启用条件 |
|---|---|---|---|---|---|
| **P0** | 新手引导闭环 | 首次对话一次接取 → 传送石进训练场 → 圣杯 → 回村交任务 | `xinshou.mint`、200804/200805、`xiuanjiaoxue.mint` | 已有备份与回滚；风险＝200805 门槛 | 8 项实机验收全 PASS |
| **P0** | 3 个 BOSS 房重建（B） | 进本 → 打最终 BOSS → 掉落 | `Puzzle\boss` 模板、`Dungeon_ruin.xml` | 只加文件、不改 DB；回滚＝删 3 文件 | 实机进本击杀成功 |
| **P1** | 隐藏地下城 1 个（原创） | 线索→机关→隐藏房间→精英→宝箱 | 复用 `Entrance_Puzzle.mint` + 现有 boss 房 | 新增副本需 DB 定义，回滚＝删行+删文件 | DB 行可逆 + 单人通关实测 |
| **P1** | 收集图鉴扩表 | 图鉴条目 → 达成 → 收藏奖励 | `collectionbook.mint` + ItemDB | 奖励通胀风险，限量发放 | 经济观测 2 周无异常 |
| **P2** | 探索事件 + 隐藏宝藏 | 野外触发点 → 小事件 → 宝箱 | `exploration_event.mint`、world 放置 | 放置错位会卡地形 | 实机踩点通过（E3） |
| **P2** | 副本难度分层 | 同本 3 档（普通/困难/专家） | 现有 14 原创副本 | 难度参数需压测 | 单人/4 人各跑一遍 |
| **P3** | 宠物获取与辅助战斗 | 宠物 → 成长 → 副本助战 | **UNKNOWN：服务端宠物 DLL/表** | 未知面最大，禁止先动 | 先出"宠物系统可行性调查"再谈 |
| **P3** | 坐骑与移动玩法 | 坐骑 → 移速 → 限定场景 | 客户端资源 + 服务端状态 | 需客户端 pack 等长补丁 | 客户端实机 + 发布链验证 |

### 5.3 第一批建议实际开发的项目（交付 7，按性价比）

1. **3 个 BOSS 房 B 类重建**（本轮唯一"入口已在、只缺最后一环"的确定性缺口）；
2. **新手引导 8 项实机验收**（把已完成静态改动转成可用功能）；
3. **计划任务旧路径修复（方案 A junction）**（恢复备份能力，风险最低）；
4. **收集图鉴扩表**（复用成熟系统，单人可玩，无新 DB 结构）；
5. **隐藏地下城 1 个**（原创，但有成熟模板与可逆部署路径）。

> 明确不做：凭空造 43 个活动脚本充数；不因为"缺失"就删共享资源；不碰宠物/坐骑等 UNKNOWN 面直到调查完成。

---

## 六、Gitea 纳管范围与缺失清单（交付 8）

### 6.1 现状

- 已纳管 1,745 文件：运维脚本（`tools/`）、站点代码（`wwwroot/`）、启动脚本（`server_root/`）、配置副本（`config/`）、启动器清单（`launcher/`）、文档（`docs/`）。
- **未纳管的关键资产**：`01_Server\Production\...\data\script`（8,676 个 mint / 0.14 GB）、`data\db`（0.5 GB XML）、`NpcInfo.xml`、任务 XML —— 原因是 `.gitignore` 一刀切 `data/`。

### 6.2 建议（需授权后实施，本轮不动仓库）

1. `server_scripts/` **白名单目录**：只纳管「私服原创 + 已改动」的 mint。台账 `03` 中出现过的 mint 去重后 **72 个**（含 `xinshou.mint`、`comDamage.mint`、`2309151/2KnightTutorial.mint`、`780501/780502`、`dungeon2` 教程系列等），体积估计 < 3 MB，完全可入库。
2. `docs/MANIFEST_scripts_sha256.csv`：登记全部 8,676 个 mint 的 **路径 + SHA256 + 大小**（只存清单不存正文），用于"线上是否被改过"的比对基线。
3. `docs/EXCLUDED.md` 增补：`data/db`（0.5 GB XML）暂不入库的理由（体积 + 与官方母本混同），改用清单哈希 + 备份。
4. **Gitea 自身可恢复性**：Gitea 跑在飞牛 NAS（28.5.0），其数据（`gitea.db` + 仓库裸库）不在本机备份范围 → 列为**待实施**：在 NAS 侧加一份 Gitea 数据快照，或在本地保留 `git bundle` 全量导出（`git bundle create g22-ops.bundle --all`，约 20 MB 级，可放 `08_Original_Backups`）。

---

## 七、天翼云盘备份与同步规划（交付 9）

### 7.1 现状（读配置得出，E1）

- 客户端 eCloud 运行中，账号 `18092731311@189.cn`，家庭组「文文」。
- **自动备份已配置**：`localPath = D:\G22_CENTER` → 云上 `我的备份/G22_CENTER`，`enableAutoBackup=true`、`shouldFullSync=true`、`countMD5=true`、`isStartAuto=true`、`recycleDay=60`。
- 本地下载目录 `D:\天翼云盘` 现有 **10.13 GB / 6 文件**，仅 `G22_ARCHIVE`（2026-12-03 四卷发行快照，已按 CHG-20261223-026 外置）。
- 策略基线：D-20261223-023「只用单向自动备份文件夹，**永久禁用同步盘**」。

### 7.2 缺口

| 缺口 | 影响 | 建议 |
|---|---|---|
| `D:\G22_ORIGINAL_ARCHIVE`（8.30 GB 原版母本）未在备份列表 | 母本只有单点 | 加为第二个自动备份目录（单向） |
| `D:\g22\_db`（4.18 GB SQL 数据）+ `_dump`（5.82 GB）未覆盖 | 数据库无法从云恢复 | 用 `G22_数据库每日备份` 产出的 `.bak` 入云，而不是直传 mdf/ldf |
| Gitea 数据/裸库（NAS）未覆盖 | 版本库单点 | 见 6.2 第 4 条：本地 `git bundle` + 入云 |
| 首次全量上传是否完成**无法从本机判定** | 备份有效性未证实 | 需在客户端界面看「G22_CENTER 备份完成、文件数与容量匹配」；本机只能证明"已配置" |

### 7.3 规则（避免互相嵌套与误删）

1. 自动备份目录（`我的备份/G22_CENTER`、`我的备份/G22_ORIGINAL_ARCHIVE`）与同步盘**不得嵌套**，同步盘继续禁用。
2. 本地删除 ≠ 云端删除：`recycleDay=60` 内云端保留历史版本，删除动作一律走回收站。
3. 不重复制造多层完整备份（现有 `08_Original_Backups` 已 5.15 GB，新增备份一律增量/按类）。
4. 本轮**未删除、未上传、未改动任何云端或本地文件**。

---

## 八、正式环境批量修复清单（交付 10）

> 全部标「待授权」。本轮零改动。

| 优先级 | 项 | 方案 | 备份/回滚 | 授权级别 |
|---|---|---|---|---|
| **P0-1** | 计划任务 0xFFFD0000（备份/维护） | 方案 A：建 `D:\g22\_logs`、`_backups`、`_tools`、`_secrets` 四个 junction | 回滚＝删 4 个 junction，不动数据 | A2 逐项 |
| **P0-2** | 新手引导实机验收 | 按第八部分分批启动后跑 8 项 | 已有 `_backups\g305_xinshou_20261224_110225` | 启服由用户批准 |
| **P0-3** | 3 个 BOSS 房重建 | 依 `Puzzle\boss` 同族模板写 3 个 mint，双服同步 | 新增文件，回滚＝删文件 | A2 |
| **P1-1** | 旧路径归一（方案 B） | 改 10 个脚本 41 行路径 | 备份 + SHA256 逐文件还原 | A2（建议 A 稳定后再做） |
| **P1-2** | `G22_SPACE_MAINT` 失败 | 待调查：抓一次带 stdout 的手动 DryRun 定位 | 只读排查 | A1（只读） |
| **P1-3** | `server_scripts/` 入库 + 哈希清单 | 72 个改动 mint + 8,676 条清单 | 仅新增，不删 | A2 |
| **P1-4** | Gitea 自身备份 | `git bundle --all` 入 `08_Original_Backups` + 入云 | 只增不删 | A2 |
| **P2-1** | 云备份补目录 | 增 `G22_ORIGINAL_ARCHIVE` 与 `.bak` 目录 | 客户端设置可逆 | 需用户在客户端操作 |
| **P2-2** | `G20S2` / `D:\g22\` 旧路径误登记治理 | 见第九节 | 文档层修正 | A1 |

---

## 九、G20S2 旧路径误登记核实（任务书第一部分要求）

实测（`03_Project_Memory\*.md` 全量检索）：

| 模式 | 行命中 | 主要分布 | 判定 |
|---|---|---|---|
| `D:\g22\` | **626,966** | `07_文件版本与SHA256_历史存档.md` 624,247；`03` 928；`02` 789 | **历史路径，非误登记**：`07` 是历史哈希存档，记录的是当年真实路径，改它等于伪造历史 |
| `D:\g20s2` | 3,788 | `07` 3,587；`03` 96；`02` 43 | **G20S2 是另一项目**，其路径出现在跨项目经验条目中，属合法引用 |
| `G20S2` | 3,833 | 同上 | 同上 |

- 结论 1：**现役条款文件（SKILL/AGENTS/01/09/19）不存在把 G20S2 当 G22 路径用的误登记**；命中集中在历史存档与跨项目经验，属正常。
- 结论 2：`D:\g22` 仍作为「SQL 实例数据目录（`_db`/`_attach`）+ `_newshop\server` junction」存在，这是 AGENTS §1 登记的**不变量**（永不迁移、永不改名），不是残留垃圾。
- 结论 3：**唯一需要修正的是"口径"**：`05_Tools` 脚本里 18 条写入型旧路径（第 3.2 节），修法见 P0-1。
- 结论 4：知识档案 `D:\g20s2\docs\G20魔改知识档案.md` 是**用户指定的 G22 知识档案落点**（跨项目共用文档），属有意设计，不算误登记；但它不在 `D:\G22_CENTER` 内，需在备份规划中单独列出（见 7.2 建议补充）。

---

## 十、统一启动与实机验收清单（交付 11）

### 10.1 启动前必检（全部满足才允许启动）

1. 修改全部落盘：`xinshou.mint` / `comDamage.mint` / `NpcInfo.xml` / 礼箱两脚本 / 教程两脚本 —— 双服 SHA256 一致（本报告 1.5 表已核）。
2. 备份与回滚点：`_backups\g305_xinshou_20261224_110225`、`_backups\20261223_232100`、`_backups\20261224_G22-302`、`_backups\20261224_G22-303` 均在位。
3. 启动文件与顺序（**只用编号 BAT，按 SHA256 登记**，不用未经核实的一键脚本）：

| 顺序 | 脚本 | 说明 |
|---|---|---|
| 1 | `01_数据服_XMLDB.bat` | 数据服 |
| 2 | `02_消息服_Messenger.bat` | |
| 3 | `03_认证服_Authenticator.bat` | |
| 4 | `04_登录服_LoginServer.bat` | |
| 5 | `04b_拍卖行_Auction.bat` | |
| 6 | `05_协调服_Coordinator.bat` | |
| 7 | `05b_商城_Redis_CashShop.bat` | |
| 8 | `06_主频道_CH1.bat` | 频道 1 |
| 9 | `08_NPC客端_CH1.bat` | NPC 客端 |
| — | `07_房屋服_HOUSE.bat` / `08b` | **本轮不启动** |
| — | `00_一键启动全部.bat` | 仅在你明确同意整体启动时使用 |

4. 依赖与端口：`MSSQL$SQLEXPRESS` Running；21020/11022 及外围端口无占用（当前 0 监听）。
5. 编译前提：`comDamage.mint`、`xinshou.mint` 均带 BOM（已核）。

### 10.2 启动后 8–10 分钟观察项

`进程存活` → `端口 LISTENING` → `新 .code 生成`（`xinshou`/`comDamage`） → `.noti` 无新 `SetTerminated` → 控制台无编译错误 → 日志无数据库/资源加载错误。

### 10.3 实机验收清单（PENDING，需客户端那台独显电脑）

1. 新角色首谈莱恩：一次完成接待 + 200804 接取 + 拿到 `50000002`（**不允许**要点两次）。
2. 连点 2–3 次：不重复发书、不重复接任务。
3. 拿书后关闭再谈：给"去训练场用传送石"引导。
4. 进 2309151 打 BrownFox：显示「命中！造成 N 点伤害」，数值动态。
5. 普通副本/野外狐狸：**不得**出现教程专属文案。
6. 丢弃传送石再谈：补发 1 个。
7. 下线重登再谈：状态不倒退。
8. 完成任务再谈：完成态，不复接。
9. 礼箱 50100950 / 60010031：分别到账 10 / 50 Pon，客户端显示一致。
10. 记录书：界面显示 150,000 且到账一致。
11. 3 个 BOSS 房（重建后）：可进本、最终 BOSS 可击杀、掉落正常。

---

## 十一、未完成修复事项清单（交付 2 汇总）

明细见 `G22-306B_未完成清单.csv`（含 09 台账 210 条未完成项的高优先级摘取 + 本轮新增 9 条）。摘要：

- **静态完成·待实机**：新手引导 4 项、战斗飘字 2 项、礼箱 2 项、记录书 1 项、comDamage 编译 1 项。
- **待实施（待授权）**：计划任务旧路径（P0-1）、3 个 BOSS 房（P0-3）、旧路径归一（P1-1）、`server_scripts` 入库（P1-3）、Gitea bundle（P1-4）、云备份补目录（P2-1）。
- **待调查**：200805 等级门槛 999（官方意图未知）、`G22_SPACE_MAINT` 失败原因、宠物/坐骑/服务端 DLL（UNKNOWN）。
- **暂缓**：39 个缺失脚本（D，含 G2 巴里 2012 重制版，官方停用）、G23 全链（C 类原创，待立项）。

---

## 十二、交付物与收尾记录（交付 12、13、14）

| 项 | 值 |
|---|---|
| 本报告 | `D:\G22_CENTER\06_Documentation\G22-306B\G22-306B_MASTER_AUDIT_REPORT.md` |
| 47 项重分类表 | `…\G22-306B\G22-306B_47项重分类表.csv` |
| 未完成清单 | `…\G22-306B\G22-306B_未完成清单.csv` |
| 台账 | `log -Type decision`（本轮口径与重分类）+ `log -Type todo`（P0–P2 待授权项） |
| 项目记忆 | `01_当前项目状态.md` / `09_待办与后续计划.md` / `19_交接摘要.md` 已更新；知识档案 `D:\g20s2\docs\G20魔改知识档案.md` 追加 `## G22-306B` 并重登记哈希 |
| Git | 本轮只提交 `docs/G22-306B/*`，生产目录不 `git init`、不 checkout |
| check / selfcheck | 见本报告第三节 3.4（check PASS；selfcheck 2 项历史失败，与本轮无关，待 P0-1 修好后自然转 PASS） |
| 空间增量 | 本轮新增文档 3 个，约 0.1 MB；未产生备份副本，D 盘可用 105.51 GB（前后一致） |
| 纪律 | 未启动/停止/重启任何服务；未改任何脚本、配置、数据库、玩家数据；未删除任何文件 |

---

## 十三、结论（一句话）

**G22 目前没有"坏着"的东西在跑，但有 4 类"能修没修"的确定性问题**：①计划任务因旧路径彻底失效（备份能力=0，最该先修）；②新手引导/飘字/礼箱/记录书全是"静态已完成、实机没验"；③47 个缺失脚本里**只有 3 个 BOSS 房是真缺口且能确定重建**，其余 39 个暂缓有据；④原创内容有成熟底座（14 副本 + 28 个系统脚本 + 282 个 boss 房模板），第一批能落地的就是 BOSS 房重建 + 图鉴扩表 + 1 个隐藏副本。

**下一步建议顺序**：P0-1（junction 恢复备份）→ P0-2（分批启服做 11 项实机）→ P0-3（3 个 BOSS 房）→ P1（Git/云备份/旧路径归一）。
