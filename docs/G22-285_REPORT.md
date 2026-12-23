# G22-285｜G23 官方开启脚本原件追索与兼容性核验

- 任务日期：2026-12-23
- 唯一目标文件：`data\script\event\g23_event.mint`（函数 `StartG23`）
- 任务性质：**只追索、只核验**；未下载任何整包、未解包、未修改正式环境任何文件
- 最终分级：**D —— 未找到可信官方原件，保持缺失状态，停止扩大搜索**

---

## 一、目标与判据确认（E1）

唯一调用点，全库仅 1 处：

```
D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\ChapterInfoDesc.xml
L155  <generation id="23" title="_LT[xml.chapterinfodesc.113]" completeKeyword="g23_complete"
         image="data/gfx/gui/banner_G23.dds" alertStartDate="20181213" alertEndDate="20190228"
         frameWidth="370" frameHeight="120" originX="0" originY="0" __locale="korea">
L156    <summary text="_LT[xml.chapterinfodesc.114]" />
L157    <startCondtions condition="_LT[xml.chapterinfodesc.115]" method="_LT[xml.chapterinfodesc.116]" />
L158    <startButton isUse="true" scriptFunc="data/script/event/g23_event.mint::StartG23" />
L159    <rewards etcRewardsText="_LT[xml.chapterinfodesc.117]" />
L160    <questLists id="820101|...|820160" />
L161  </generation>
```

文件哈希：`ChapterInfoDesc.xml` 29,430 B，`67D3B172054843362FF03B86038BB8C5DA9C2CC08821DDAE0FB95D5128DE6A38`

全库（ch1 全部 `*.mint` + `*.xml`）搜 `g23_complete|StartG23|OnG23MainQuestClear`：**共 5 行、2 个文件**
- `ChapterInfoDesc.xml` ×2（L155 `completeKeyword`、L158 `scriptFunc`）
- `db\Keyword.xml` ×3（`KeywordID=9431 g23_complete`、`9434 g23_complete_ep1`、`9435 g23_complete_ep2`）

结论：**除这个 startButton 之外，服务端没有任何其他代码持有 `StartG23` 或 G23 主线推进逻辑**。

---

## 二、关键新增取证：G23 是韩服 locale 模板残留（E1，本轮新证）

`__locale` 是这套 db 的本地化分支标记，逐个 generation 对比：

| generation | `__locale` | 是否有 `startButton` |
| --- | --- | --- |
| 20 | china | 无 |
| 21 | china | 无 |
| 22 | china | 无 |
| **23** | **korea** | **有（唯一一个）** |

G23 条目的 `alertStartDate="20181213" / alertEndDate="20190228"` 对应韩服 G23 首开窗口，而现役客户端特性档位是 `features.xml=Regular, China`（G20S2/G22 通用启动参数）。

→ **G23 的「开始 G23」按钮属于中国版 db 中残留的韩服条目**；本次任务中现役服务端所有可执行逻辑都没有为它准备脚本。这与「该按钮在中国版下是否真的对玩家可见/可点」是两个问题，后者只能在客户端实机确认（V4，本轮未做）。

---

## 三、G2x 家族序列断点取证（E1，本轮新证）

`script\event\` 目录（ch1 侧 142 文件 / 9.48 MB）内 G20 以后的开启类脚本：

| 文件 | 大小 | ch1 | house |
| --- | --- | --- | --- |
| `g20_event.mint` | 45,830 B | 在 | 在 |
| `g20_DGC.mint` | 614,486 B | 在 | — |
| `g21_event.mint` | 53,706 B | 在 | 在 |
| `g21_NDT.mint` | 30,868 B | 在 | — |
| `g22_event.mint` | 33,738 B | 在 | 在 |
| **`g23_event.mint`** | — | **缺** | **缺** |

两侧序列**完全一致地在 g22 之后断掉**，`g23_event.mint` 双端 Test-Path 均为 False。

同时 G23 的**内容资源大量在位**：ch1 `data` 内文件名含 `g23` 的共 **37 个**，其中
- `db\cutscene\C7\C7G23_EP1_01 … 12.xml`（15 个，含 giant 分支）
- `world\*` 区域变化 15 个（`region_variation_g23_780459/780460/780462/780463/780466/780469/780471/780481/780482`、`region_variation_G23_EP2.xml`、`region_variation_g23_ep2.xml` 等）

→ **判断口径**：不是「整章 G23 都没给」，而是「客户端/场景/过场资源随包给了，服务端开启入口脚本没给」。这正是发行件把 G23 列为「未开放章节」的典型形态，与 G22-256/257 已证的「官方发行件自带悬空引用」同一性质。

---

## 四、结构对照基线（E1）

任务书要求与现役 `event\*.mint` 同族脚本做结构对照。由于**没有任何候选原件**，本轮把对照做成「原件应满足的接口契约」，供将来若拿到 A 级文件时一键核验：

`g22_event.mint`（410 行，33,738 B，`E1260C7C5BF946C6FA1AD49E00FEABED9EB8D5376EA605FD13F408B38296E3AE`）头部实样：

```
///////////////////////////////////////////////////////////////////////////////////////////
//                  Chapter.7 / G22 Mainstream
//                  2018/04    by  cieljang@nexon.co.kr
///////////////////////////////////////////////////////////////////// component of Mabinogi
server void OnG22MainQuestClear (character me, int _idQuest)
// G22 메인스트림 퀘스트 완료 시 pc_event.mint 에서 호출되는 함수 부분
{
    if ((_idQuest >= 820001 && _idQuest <= 820005) || (_idQuest >= 820016 && _idQuest <= 820031))
    { me.AddQuest(_idQuest + 1); }
    ...
    me.RemoveKeyword(`g22_dunba_pr`);  me.AddKeyword(`g22_abb_pr`);
```

对照结论（三条，均为 E1）：

1. **同族脚本没有 `StartGxx` 形态**。`g20_event.mint` / `g21_event.mint` / `g22_event.mint` 的入口都是 `server void OnGxxMainQuestClear(character me, int _idQuest)`，由 `pc_event.mint` 在主线任务完成时回调；G20/21/22 的 `generation` 条目**都没有 `startButton`**。G23 是**唯一**采用「按按钮调 `StartG23`」的 generation —— 开启机制本身就与前三代不同，不能照 G22 的形态反推。
2. **可核验契约（若将来拿到原件）**：① 必须是 `server void StartG23(character me, ...)` 形态、能在 `ChapterInfoDesc.xml::scriptFunc` 的调用约定下被解析；② 内文须出现 `g23_complete` 家族 keyword（`9431/9434/9435`）与 questList 首环 `820101`；③ 引用 `_LT[...]` 与 `data/...` 路径须与现役 China locale 对应；④ 头部注释应含 `nexon.co.kr` 作者行与 `Chapter.7 / G23` 章节行；⑤ 不得出现 `__locale` 其它分支专属的 NPC/脚本路径。
3. **兼容性风险点（前置提示）**：即使拿到原件，`ChapterInfoDesc.xml` 的 G23 条目是 `__locale="korea"`，`startCondition` 与 `rewards` 文本走 `_LT[xml.chapterinfodesc.115/116/117]`；中国版是否加载 Korea 分支、按钮是否显示，属客户端侧问题，需 V4 实机确认，不能仅凭脚本落地就宣称 G23 可开。

---

## 五、外部原件追索结果（E1 证据，全部未下载）

| # | 渠道 | 检索/动作 | 结果 |
| --- | --- | --- | --- |
| 1 | 通用搜索 | `"g23_event.mint" mabinogi server script` | 返回空结果 |
| 2 | 通用搜索 | `"StartG23" OR "g23_event" mabinogi generation 23 start script` | 返回空结果 |
| 3 | Bing 网页精确检索 | `"g23_event.mint" OR "g23_event" mabinogi` | **0 条相关**（命中全是 G23 次高铁、瑞萨 RL78/G23 单片机、G23 鼠标） |
| 4 | Gitee 仓库搜索 | `g23_event.mint` | `about 0 results` |
| 5 | RaGEZONE 主帖首页 | `mabinogi-g22-client-server-files-no-fake-files.1236906` | 整包 **11 GB 单档 `g22complete.7z`**，目录结构 `Server`（AuctionServer/Authenticator/Coordinator64/DB_XMLServer/GameServer64_ch1/LoginServer64/NpcClient_ch1/…）+ `Client`，**与现役 G22 目录同构**；帖内无文件清单、无脚本级索引 |
| 6 | 同帖 page 9（2026-12-17 最新回帖） | 读最新技术讨论 | 该包另有别名 **`ShenQiNewLeak.zip`（16.53 GB，即「神启洛奇G22」）**；帖内明确：**1fichier / Vikingfile / gigafile / xgf.nu 全部 `File not found`**，多名用户求 re-upload 至今无人应答；另有 16 GB 链接被 VirusTotal 判为高危 |
| 7 | 同帖 page 9 技术要点 | — | 仅 itemdb / ItemUpgradeDB / ItemMetalWareSet / OptionSet / PetRaceDesc 等文件用途说明，**无任何 G23 相关内容** |
| 8 | 魔兽有爱论坛「神启洛奇G22」帖 | 追国内同名整合包 | 只有版本介绍与运行问题（读书卡下载、NPC 服务崩溃），**无 g23 脚本线索**，且帖内本体链接被举报失效 |

### 为什么即便拿到整包也不解决问题（关键判断）

1. 现役 G22 的 `Dungeon_ruin.xml`、`DungeonDB.xml`、house/ch1 三份 DB 已与 **2019 官方母本 `server新商城.part01-03.rar` 字节级同哈希**（G22-283 取证）；`boss`/`RP_boss` 脚本数量与名称两侧 100% 一致（G22-256/257）。
2. 上述外部整包与现役**同源**（同为 G22 期「神启/新商城」系整合包，目录同构）。
3. 因此包内大概率**同样没有** `g23_event.mint` —— 该缺失是**发行件本身未打包 G23 开启脚本**，不是私服丢文件。**为验证一个几乎必然的结论下载 11–16 GB 整包，与任务书「不得为找文件下载、解包大量无关资源」直接冲突**，故不执行。
4. 要真正拿到原件，需要 **G23 及以后版本（2019-07 之后）的官方服务端数据**；本轮 5 条检索未发现任何该类资源被公开流出。

---

## 六、最终分级

**D 级：没有找到可信官方原件，保持缺失状态。**

- A 级（可信官方原件，可进恢复审批）：**0 项**
- C 级（第三方或来源不足，仅留档）：**0 项**（未取得任何候选文件，无档可留）
- D 级：**1 项** —— `data\script\event\g23_event.mint`

停止追索依据（§23.3 两轮无新证据止损）：精确文件名在 Bing / Gitee / 通用搜索三处均为 0 命中；唯一已知整包渠道确认全部链接死亡；该缺失的成因已被 G22-256/257/283 的字节级证据锁定为「发行件自带」。继续扩大搜索范围不会产生新证据类型。

---

## 七、正式环境状态

- 本轮**零写入**：`01_Server\Production` 下无任何文件被创建、修改或删除（仅只读 `Test-Path` / `Get-FileHash` / `Select-String`）
- 服务端进程：全程 0（未启停）
- `ChapterInfoDesc.xml`：未修改（哈希仍为 `67D3B172…6A38`）
- 未下载、未解包任何外部包；本轮新增文件仅本报告与 1 份 CSV（`06_Documentation\G22-285\`，合计 < 40 KB）
- D 盘：202.29 GB 总 / **87.05 GB 可用**（G22-283 收尾 87.04 GB，持平；差值来自台账文本增长，无大文件）

---

## 八、未解决问题与下一步最小建议

1. **无法恢复，但不一定影响玩家**：G23 条目是 `__locale="korea"`，中国版下「开始 G23」按钮是否显示尚未实机确认。**最小验证动作**（用户在客户端测试机、1 分钟）：进游戏 → 打开剧情/图鉴界面 → 看是否有 G23 条目与按钮。若无按钮，则本项缺失对玩家零影响，可直接在 `09` 关闭。
2. 若按钮存在且可点（点后无反应/报错），则确认是可感知缺陷；此时可走 **B 方案**：另立任务编写 `StartG23` 等价逻辑，但**必须在脚本头与台账中明确标注「非官方自制」**，不得冒充官方恢复。
3. 不推荐、也不再申请：下载 RaGEZONE / 百度盘 11–16 GB 整包取单文件（同源同残概率极高，且链接已死）。
4. 其余 42 项（G22-284 的 D 类 41 项 + E 类 1 项假阳性）维持 G22-284 结论，不再逐项审计。

---

## 九、引用与关联

- 上一环：`D:\G22_CENTER\06_Documentation\G22-284\G22-284-REPORT.md`（43 项分类，C 类即本项）
- 源头证据：`03_Project_Memory\技术知识库\服务端业务链路\G22-256_官方Script与World资源完整性核对_20261223.md`、`G22-257_四个地下城BOSS房脚本原件追溯_20261223.md`
- 相邻任务：`06_Documentation\G22-283\G22-283-REPORT.md`（四 BOSS 房，D 级 3 项、官方死配置 1 项）
- 台账：`D-20261223-032`（本裁定）、`TEST-20261223-034`、`TODO-20261223-037`
