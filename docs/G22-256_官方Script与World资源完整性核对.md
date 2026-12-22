# G22-256｜官方 Script / World 资源完整性核对（只读）

- 任务：G22-256
- 日期：2026-12-23
- 执行环境：本地 Windows `DESKTOP-IAI62H7`（env_id `client:582478:4316053213289242`）
- 工作对象：`D:\g22\_newshop\server`（唯一正式服务端）
- 正式环境修改：**0 个文件、0 个数据库对象、0 次服务启停**
- Git 起点：`HEAD == origin/main == ecb4b4b`

## 一、结论摘要

| 层 | 基准 | 结果 | A 类（确认官方缺失） |
|---|---|---|---|
| World | 客户端 pack `470_SQ.pack`（3,900 条）+ `data_00008.pack`（3,875 条） | 服务端 3,877 文件，3,875 条命中；仅 pack 有 25、仅服务端有 2 | **0** |
| Script | 客户端 13 个 pack 内 `.mint` 条目 = **0**，无 pack 基准 | 改用服务端自身引用完整性三层校验 | **4 条地下城 BOSS 房脚本缺失**（A1）+ 43 条活动/事件脚本缺失（A2） |

一句话：**World 层没有官方资源缺失；Script 层的真实缺口是 4 个地下城 BOSS 房脚本（主线剧情地下城 4 个副本的 BOSS 房）——但全机无任何可用还原件，按"无安全修复项"处理，不复制、不改 DungeonDB。**

## 二、方法与口径

1. 基准不取 `LoginServer64\data`（G22-255 已定性：`script` 仅 17 个、`world` 0 个，且含 17 个私服入口 NPC 与 12 个已清理的自制 NPC，只能作 db/local 参照）。本轮基准改为**客户端 pack 实际条目名**。
2. pack 读取方式（只读，不重打包）：文件头 512 字节后 16 字节解 4 个 uint32（`sum_, listLen, blank, dataSize`），`seek(544)` 读 `listLen` 字节条目区。条目名以 `01` 字节打头、定长 32 字节字段存放，路径分隔符为 `\`；统一归一化为 `/` 并**忽略大小写**比对。仅读条目区（最大 9.2 MB），全程未打开数据区。
3. 共提取 **13 个 pack**（用户任务书所说“客户端 6 个官方 pack”＝`D:\MabinogiPotato\package` 下 6 个；同时把 `NpcClient_ch1\package` 7 个 data 包一并提取，因其中 `data_00008.pack` 是 G22-243 已定性的 db/ai 真源，必须纳入才能不漏判）：

| 目录 | pack | size | 条目 | 前缀分布 |
|---|---|---|---|---|
| `D:\MabinogiPotato\package` | 470_SQ.pack | 433,536,262 | 8,409 | world 3,900 / db 3,029 / other 1,480 |
| 同上 | gfx1_SQ.pack | 3,676,964,215 | 64,837 | 全 gfx |
| 同上 | gfx2_SQ.pack | 1,397,780,876 | 43,785 | 全 gfx |
| 同上 | material1_SQ.pack | 773,728,445 | 18,658 | 全材质 |
| 同上 | pack20250523.pack1 | 18,633,219 | 29 | db 21 / other 8 |
| 同上 | zz2k_texture.pack | 1,201,639,561 | 6,241 | 全 2K 贴图（已按 D-20261223-001 清单层面退役） |
| `NpcClient_ch1\package` | data_00002–data_00007 | — | 34,740 / 878 / 343 / 500 / 1,439 / 1,318 | 无 script/world |
| `NpcClient_ch1\package` | data_00008.pack | 282,250,962 | 18,922 | db 14,704 / world 3,875 / other 343 |

明细见 `G22-256_pack清单摘要.csv`；全量条目清单落盘 `D:\RE_Tools\_out\g256_pack_index\<pack>.txt`。

## 三、World 层对照结果

- 服务端 `GameServer64_ch1\data\world`：**3,877 个文件 / 509 个顶层条目**。
- `data_00008.pack` 的 3,875 条 world 条目 **100% 命中**；`470_SQ.pack` 3,900 条命中 3,875 条。
- 仅 pack 有 **25** 条、仅服务端有 **2** 条；共有 3,875 条。
- 分类：
  - **A 类 = 0**。
  - **C 类 = 27**（25 条客户端新版本内容 + 2 条私服副本残留）。详见 `G22-256_差异表_world.csv`。
- 25 条仅 pack 的内容构成：`the first battle of moytura`（8）、`ula_ceann_tent`（3）、`math_fuath_boss`（2）、`region_variation_g26_*`（4）、`region_variation_730378/730379/730407/730408/730409/730410`（6）、`region_variation_750010`（1）、`sidhe_sneachta_n` / `tara_castle_greathall` / `tara_castle_library` 下的 g26 变体各 1。**服务端 db 全量扫描对这些路径引用数均为 0**（`math_fuath_boss` / `ula_ceann_tent` / `the first battle of moytura` / `region_variation_g26_` / `region_variation_7304xx` 关键串命中 0 个文件），补入后不会被加载，属客户端版本领先（2026 客户端 vs G22 时期服务端数据），不是现役故障。
- 2 条仅服务端：`world/uladh_dunbarton/region_variation_g22_780501.xml`、`region_variation_g22_780502.xml` —— 私服自制 780501/780502 副本的 region 变体残留，与 D-20261221 系列“暂停 780501/780502 后续开发”一致，不删不扩。

## 四、Script 层对照结果

### 4.1 pack 无 script 基准（重要口径）

13 个 pack 中 `.mint` 条目 **全部为 0**。pack 内与“脚本”有关的只有：`script_cache/mint@cache.xml`（客户端脚本缓存索引）、`local/script/*.china.txt`（本地化文本，非 mint）。即**官方 mint 脚本不由客户端携带，而是由服务端持有/下发**。因此“以 pack 条目为基准核对 `data\script`”在本服不成立，若强行比对会得出“服务端多出 8,606 个 mint”的假结论 —— 这正是 G22-255 已在 `LoginServer64` 上犯过的同类错误。本轮改用**服务端自身引用完整性**作为 script 层判据。

### 4.2 三层引用完整性校验（全部只读）

| 校验 | 范围 | 结果 |
|---|---|---|
| ① `db\NPCScriptLink_KOR.xml` → 脚本文件 | 3,807 条 `script=` 属性 / **1,458 个唯一 mint** | 磁盘缺失 **0** |
| ② `db\**` 全量文本引用（`data\script\*` / `data\world\*`） | 11,972 个 xml/txt/data（310.1 MB），18 个文件含引用，**1,989 个唯一引用** | 磁盘缺失 **47** |
| ③ 地下城定义 `<boss script>` 专项 | `DungeonDB.xml` 52 + `DungeonDB2.xml` 250 + `Dungeon_ruin.xml` 64 = **366 个唯一 BOSS 脚本** | 缺失 **4**（4/366 ≈ 1.1%） |
| ④ 地下城 `<puzzle descriptor>` 专项 | 同上三文件 **135 个唯一 puzzle 脚本** | 缺失 **0** |

结论：NPC 对话脚本与地下城 puzzle 脚本**零缺失**，全服 mint 引用健康度 98.4%（1,989 中 1,942 在位）。47 个缺口集中在活动/事件脚本（43）与地下城 BOSS 房脚本（4）。

## 五、A/B/C/D 分类差异表

### A 类（确认官方资源、正式环境确实缺失、有服务端引用）

**A1 — 地下城 BOSS 房脚本（4 条，优先级最高）**

| 缺失脚本 | 引用 db | 所属地下城 | 影响 |
|---|---|---|---|
| `data\script\puzzle\boss\MaizPlain_Arneng.mint` | `Dungeon_ruin.xml` | `maizplain_dungeon_Arneng_RP` | 麦兹平原遗迹·阿内 RP 地下城 BOSS 房（主线剧情地下城） |
| `data\script\puzzle\boss\MaizPlain_Voight.mint` | `Dungeon_ruin.xml` | `maizplain_dungeon_Voight_RP` | 麦兹平原遗迹·沃伊特 RP 地下城 BOSS 房（主线剧情地下城） |
| `data\script\puzzle\boss\Dunbarton_Rabbie_Andras.mint` | `DungeonDB2.xml` | `Dunbarton_Rabbie_Andras_Dungeon` | 拉比地下城·安德拉斯的秘密 BOSS 房 |
| `data\script\puzzle\RP_boss\G2_37_Bangor_Bari_gfMainStream2012Part1.mint` | `DungeonDB.xml` | `G2_37_Bangor_Barri_Dungeon_gfMainStream2012Part1` | 主线 G2 巴里地下城 2012 重制版 BOSS 房 |

证据链：
1. 引用语境为 `<boss script="…" value="1" />`（floor 定义的 BOSS 房节点），与 `puzzledesc` 同级；同文件同地下城还引用 `data/script/puzzle/element/*.mint` 等，说明该地下城其余脚本齐备，只有 BOSS 房脚本缺。
2. 同级目录并非整体缺失：`Puzzle\boss` 有 282 个脚本（含 `MaizPlain_Begin` / `MaizPlain_Japan_Event` / `MaizPlain_Shining_StoneGargoyle` / `MaizPlain_StoneGargoyle_*` / `MaizPlain_Twin_Sword`、`Dunbarton_Rabbie*` 全家桶、`LongaDesert_Andras` 等），`Puzzle\RP_boss` 有 38 个（含 `G2_04` / `G2_24` / `G1RP_*` 等 gfMainStream2012Part1 系列）；缺失的 4 个正是“同族里被摘掉的个体”，不是设计差异。
3. `DungeonDB.xml` 里同一地下城还有 `<boss script="data/script/puzzle/RP_boss/G2_37_Bangor_Bari.mint" />` 且该文件**存在**，只有 `_gfMainStream2012Part1` 变体缺 —— 进一步说明是文件级缺失而非定义差异。
4. 存在率统计：366 个唯一 BOSS 脚本仅 4 个缺失，135 个 puzzle 脚本 0 缺失；NPCScriptLink 1,458 个唯一脚本 0 缺失。

**恢复源检索（结论：全机无可用原件）**

| 检索范围 | 结果 |
|---|---|
| `D:\g22` 全盘（含 `_backups\`、`GameServer64_house`、`LoginServer64\data`、`NpcClient_ch1~ch4`） | 4 个文件名命中 **0** |
| `D:\` 全盘（排除 `D:\g22`、系统目录、`node_modules`，扫描 4,913 个目录） | 命中 **0** |
| 13 个客户端 pack 条目区 | `.mint` 条目 **0** |
| 文件名大小写/近似变体（`maizplain` / `rabbie` / `andras` / `gfmainstream`） | 仅有同族不同用途脚本（如 `Dungeon\maizplain_dungeon_Arneng_RP.mint` 是地下城流程脚本，非 BOSS 房脚本） |

→ **最小修复建议：无安全修复项**。补齐必须有字节级原件；用同族脚本顶替或改 `DungeonDB*` 指向其它 BOSS 脚本都属于“重写原版逻辑”，在无实机验证窗口时风险高于收益，本轮不做。待取得原始 `.mint` 后按“备份 → SHA256 登记 → 复制 → 静态校验 → 实机点击验证”流程补。

**A2 — 活动/事件/道具交互脚本（43 条，优先级低于 A1）**

- `BasicEventList.xml` 29 条（历年活动：2017–2022、各地域周年/万圣/圣诞/在线奖励等）
- `PropDB.xml` 13 条（含 `dungeon2\715500_CromBas`、`730343_MaterialGachaponDungeon`、`780630_G25_EP2_Queening`、`2022_halloween_event`、若干 NPC 道具事件、`DeactiveQuestboard`）
- `ChapterInfoDesc.xml` 1 条（`g23_event.mint`）

这些引用同样指向空文件，但触发条件是“活动开启/事件道具被使用”，当前这些活动未启用，**不影响日常游玩**；且同样无原件可补。逐条见 `G22-256_差异表_script引用缺失.csv`。

### B 类（正常分层或加载方式，不是缺失）

- World：3,875 条 pack 与服务端同名（含大小写差异，如 `abb_neagh_keep` vs `Abb_Neagh_Keep`）。
- Local：3 条仅 pack 有 —— `local/itemdb.china.txt`、`local/xml/ai.china.txt`、`local/xml/petexpeditionquestlist.china.txt`。本地化文本由客户端自己从 pack 读取，服务端 `data\local` 仅供服务端内部字符串；服务端缺这三份不影响客户端显示，属正常分层。

### C 类（历史版本差异 / 私服自制残留）

- World 25 条客户端新版本内容（见 §三）。
- World 2 条 `region_variation_g22_780501/780502.xml`（私服副本残留）。
- Local 11 条仅服务端有：10 个 `skillleveldescription.china.txt.bak*` 备份 + 1 个 `新建 文本文档.txt`（私服手工残留）。

### D 类（证据不足，暂不判定）

- 无。本轮所有差异都能归入 A/B/C。

## 六、修改统计与验证

| 项 | 结果 |
|---|---|
| 正式环境文件修改 | **0** |
| 数据库对象修改 | **0** |
| 服务启停 | **0**（ch1/house 全程未启动，开工前已确认 0 进程） |
| 客户端 pack 修改 | **0**（仅读取条目区） |
| 本轮新增产物 | 报告 1 份 + CSV 3 份（均在 `D:\G22_PROJECT_MEMORY\技术知识库\服务端业务链路\`）+ pack 条目清单 13 份（`D:\RE_Tools\_out\g256_pack_index\`） |
| 验证级别 | **E1/E2（静态 + 数据一致性）**；**未做 E0 实机验证**，不宣称任何运行通过 |

## 七、下一项最值得修的真实问题

1. **A1 的 4 个 BOSS 房间脚本寻源**（需外部官方原件）：这是唯一会影响主线/RP 地下城通关的缺口。寻源渠道建议：官方补丁包、外服同版本服务端发行件、历史整合包（按 `third-party-mabinogi-integration-package-triage` 方法只取单文件逐字节对照）。拿到后再按 §五流程补，且必须先备份、登 SHA256。
2. 次之：`TODO-20261223-009`（10 条 enternpc 绑定名不带下划线是否失效）需实机点击才能定论，仍挂 UNKNOWN。

## 八、回滚说明

本轮 0 修改，无需回滚。若后续按 A1 建议补脚本，回滚方式为：删除新增的 4 个 `.mint`（原目录本来不存在同名文件），`DungeonDB*.xml` 未改，无需回滚。

## 九、Git

- 提交信息：`[G22-256] 官方Script/World资源完整性核对…`，主提交 **46af44f**
- 仓库：`D:\G22_REPO\g22-ops` (remote Gitea)。
- 推送后 `HEAD == origin/main == 46af44f`，工作区干净；docs 内 4 个文件（1 md + 3 csv）随提交入库。
