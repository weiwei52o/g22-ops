# G22-384 缺失脚本与断点清单（GAPS）

口径：服务端 ch1 `data\script` 为基准树，扫描 `data\db`、`data\local`、`data\script` 全部 XML/TXT/MINT 中的 `.mint` 引用；共 **20,799 个被扫文件、63,186 个引用点**，得到 **76 个找不到目标的 basename**（含 1 条注释伪引用）。
同时核查 house 是否有同名文件：**75 个全部为 NO**（house 也没有），因此不是"只在另一个频道"的问题。
证据：`EVIDENCE\01-missing-mint-refs_*.csv`（引用次数与来源）、`EVIDENCE\10-missing-mint-attribution_*.txt`（house 归因）。

---

## A. G23/G25 主线与后期赛季副本脚本（10 个）— P2

| 脚本 | 引用数 | 引用来源 | 影响 |
|---|---|---|---|
| `780451_g23_story_of_hero.mint` | 1 | `C7G23_EP1_01.xml` | G23 EP1 第 1 章断点 |
| `780453_g23_morfidrianas.mint` | 1 | `C7G23_EP1_02.xml` | EP1 第 2 章断点 |
| `780456_g23_strange_phenomenon.mint` | 2 | `C7G23_EP1_04(_giant).xml` | EP1 第 4 章断点 |
| `780458_g23_schurkisch_contact.mint` | 3 | `C7G23_EP1_05/06` | EP1 第 5–6 章断点 |
| `780461_g23_assimilation.mint` | 2 | `C7G23_EP1_07(_giant).xml` | EP1 第 7 章断点 |
| `780463_g23_strange_laboratory.mint` | 2 | `C7G23_EP1_09(_giant).xml` | EP1 第 9 章断点 |
| `780465_g23_unsurprising_identity.mint` | 2 | `C7G23_EP1_10(_giant).xml` | EP1 第 10 章断点 |
| `780469_g23_test_of_evil_eye.mint` | 1 | `C7G23_EP1_11.xml` | EP1 第 11 章断点 |
| `g23_event.mint` | 3 | `ChapterInfoDesc.xml`、`C7G23_EP1_03/12` | G23 事件入口缺失 |
| `780630_g25_ep2_queening.mint` | 2 | `PropDB.xml` | G25 EP2 缺失 |
| `g23_mnn_portal.mint` | 4 | `PropDB.xml` | G23 传送门道具无脚本 |

**判定**：G23 主线 EP1 在任务/章节描述层是"已登记"，但**实际副本脚本缺失**，玩家推进到对应章节会撞空。属主线断点（P2），需官方母本或按 dungeon2 模板重建。

## B. 历年活动脚本（BasicEventList 驱动，29 个）— P3（活动未启用即正常）

`2017_usa9thanniversary_event`、`2019_bingo_event`、`japan_13th_ontime`、`taiwan_13th_ontime`、`2018_dog_appreciation`、`g21s3_ontime`、`2018_flora_cheerup`、`2019_valentinesday_usa`、`2019_svmerge_ev_usa`、`springofsound_event`、`give_everynaobless_event`、`2018_halloween_event`、`2018_bubblepiece`、`2018_taiwan_freeseason`、`taiwan_18y7m7d_ontime`、`2018_summerpuppy`、`2019_lunar_event`、`g19_clearevent`、`13th_anniversary_coin_event`、`2018_xmas_newyear_event`、`g22_balloon_ontime`、`2017_twilight__event`、`2018_nov_ontime_usa`、`eweca_ladeca_flower_care`、`2018_giveaways`、`2018_spiritcare_ontime`、`g22hottime_usa`、`give_everyontime_event`、`2019_winter_drawing_event`

与 G22-256 的 A2 判定一致（`G22-256_差异表_script引用缺失.csv`）：这些是历年在期活动，**活动不开就不加载**，不构成日常游戏缺陷。

## C. 道具/事件属性脚本（PropDB 驱动，12 个）— P3

`tory_prop_event`(4)、`gbd_prop_event`(3)、`mercenary_prop_event`(3)、`arcana_prop_event`、`2018_halloweenevent_commonnpc`(2)、`commerce_party_event`(2)、`715500_crombas`(2)、`concerthallprop`、`deactivequestboard`、`730343_materialgachapondungeon`、`2022_halloween_event`(2)、`commercec_robber`(2)

多为韩服地区事件（tory/ceann/sliabmish 地区的 prop），本服无对应区域触发源，补了也不会生效。

## D. puzzle 子脚本（9 个）— P2/P3 混合

| 脚本 | 引用数 | 所属 | 影响 |
|---|---|---|---|
| `puzzle_20201013_season.mint` | **26** | `dungeon2\20201013_season.mint` | 2020 赛季活动副本机关全断（引用最多的单项） |
| `puzzle.mint` | 10 | 701010–701012 城堡幽灵/巨魔/收集 | 城堡副本机关缺失 |
| `transparent_4switch.mint` | 6 | 冰原/沙漠/通用四开关 | 四开关谜题缺失 |
| `puzzle_talanpc_797102/797002/797001` | 4 | cichol / g16_storyhelper / g16_event | 塔拉 NPC 谜题缺失 |
| `797003_spying`、`797004_assassin` | 4 | `puzzle_distanceCheck`、`puzzle_Dungeon_721003_4_control` | 721003 双人副本分支缺失 |
| `puzzle_spawn796007` | 1 | `796007_Belfast_Escape` | 出生点缺失 |

## E. 明确断链（引用名写错，目标文件其实存在）— P2，可直接修

| 断链 | 现名 | 正确目标（实查存在） | 证据 |
|---|---|---|---|
| `794013_ghostatcastle.mint` | 3 次引用 | `794003_GhostAtCastle.mint` | `01-missing-mint-refs` 第 8 行 + 目录实查 |
| `80406_g22_clue_tracking_2.mint` | 2 次引用 | `780406_G22_Clue_Tracking_2.mint` | 同表 + 目录实查 |
| `puzzle_20201013_season.mint` | 26 次引用 | 无同名近邻（`20201013_season.mint` 自身存在，缺的是它调用的 puzzle 片段） | 同表 |

前两条**只改脚本里的引用字面**即可恢复，是全部缺口里风险最低、收益最直接的两处。

> **⚠ 勘误（G22-385R，2026-12-25，用户批准）— 上表第 1 行结论作废，第 2 行仍有效**
>
> - **作废**：`794013_ghostatcastle.mint` 的"正确目标 = `794003_GhostAtCastle.mint`"这一判断**错误**，予以撤销。
> - **正确目标**：引用应指向**本文件自身** `794013_Final.mint`。
> - **依据（E1 静态取证，可复核）**：`794013_Final.mint` L88 `server void OnNpcDie`、L175 `OnKillMonster`、L214 `OnKillMonster2` 三个函数都在该文件内定义，且 L170 早已存在正确写法自引用 `794013_Final.mint::OnKillMonster`；而 `794003_GhostAtCastle.mint`（29,864 B，ch1/house 各一份）内部只做 `794003_GhostAtCastle.mint::…` 自我引用，**并不定义 `OnNpcDie`**，按其改会指向不存在的函数。
> - **错误成因**：仅凭"文件名相近 + 数字 3→0 像截断"推目标，属按名猜测，违反"判定引用目标必须落到目标文件里有没有这个函数"。
> - **修正落点**：G22-385 / 385R 候选包（4 文件 10 处，见 `07_Deploy\G22-385\REPORT_385.md` 与 `EVIDENCE\03-diff.txt`）。
> - **本表原文与本节其余内容保留不改**，勘误只在原文旁追加；`SHA256SUMS.txt` 中的旧哈希仍对应勘误前版本，勘误后哈希见 `ERRATA_385R.md`。

## F. 其他单点（13 个）

`storyhelper_ep7`、`onloginkorea`(2)、`750004_phantasmrabbie`、`g2_37_bangor_bari_gfmainstream2012part1`（DungeonDB 引用）、`790024_pryingintocamp8`、`townnpc`（GuildWar_townNPC 引用）、`799101_neid_and_merlin`、`701018_abbneaghtest`、`701019_skathatest`、`701020_belfasttest`、`731015_samhain_shipbattle`、`780320_g21_nightmare_of_llywelyn`（G21 主线，P2）、`794013`（见 E）

其中 **`780320_g21_nightmare_of_llywelyn.mint` 是 G21 主线"卢埃林噩梦"，DungeonDB3 有定义（script= 引用）但脚本不存在**，属主线断点。

## G. 注释伪引用（1 条，非缺陷）

`//puzzle_timer_730134.mint` 这类以 `//` 开头的注释行被正则抓到，实际不加载。已单列，不计入缺口。

---

## 附：DungeonDB3 脚本型副本的 5 个缺失（与 A/F 重叠，单独列出便于验收）

679 条 `script=` 引用、去重 648，缺 5：`701018_AbbNeaghTest`、`701019_SkathaTest`、`701020_BelfastTest`、`731015_Samhain_ShipBattle`、`780320_G21_Nightmare_of_Llywelyn`。
**覆盖率 643/648 = 99.2%**，证据 `EVIDENCE\03-dungeon-db-vs-script_*.csv` 与现场 5 文件逐个 Test-Path 结果。
