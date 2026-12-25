# G22-384 全项目功能总清单（INVENTORY）

口径：全部取自正式环境实测（2026-12-25），只读。路径均为服务端 `<SERVER>\GameServer64_ch1\data\` 下的相对路径。

## 1. 服务端数据（db）

| 目录 / 文件 | 文件数 | 用途 | 备注 |
|---|---|---|---|
| `db\GameQuest` | 3,691 | 主线/支线任务定义 | 任务定义点 3,687 |
| `db\Quest` | 2,733 | 剧情任务（另一套） | 定义点 2,707 |
| `db\Arbeit` | 797 | 打工/兼职（含 `SmartContentArbeit_China.xml`） | 任务定义 797，**Arbeit 任务 id 即 500xxx 段** |
| `db\Coupon` | 2,524 | 优惠券/礼包定义 | 任务定义 2,523（生成式） |
| `db\cutscene` | 893 | 演出/过场定义 | — |
| `db\Layout2` + `db\layout` | 701 + 208 | 房屋/农庄布局 | — |
| `db\Ruin` | 107 | 遗迹/化石复原 | — |
| `db\Captcha` | 103 | 采集/打工验证 | — |
| `db\ai` | 44 | AI 定义 | — |
| `db\FieldMap` | 19 | 野图配置（15.3 MB） | — |
| `db\npc` | 12 | NPC 辅助数据 | — |
| `db\Pet` | 11 | 宠物（23.0 MB） | 技能/成长数据 |
| `db\FossilRestoration` | 10 | 化石复原 | — |
| `db\tooltipextension` | 8 | 提示扩展 | — |
| `db\Skill` | 6 | 技能（16.8 MB） | 等级/修炼数据 |
| `db\EgoWeapon` | 6 | 精灵武器 | — |
| `db\ErinnLand` | 4 | 爱琳大陆 | — |
| `db\MiniGame` | 3 | 小游戏 | — |
| `db\SubSkill` / `ErgEnhance` / `SoulMate` / `EchoStone` / `MyKnights` | 2 / 2 / 2 / 2 / 2 | 子技能、强化、灵魂伴侣、回音石、骑士团 | — |
| `db\DiscipleTransform` / `RecordBook` | 1 / 1 | 变身、图鉴 | 图鉴 73 条任务定义 |
| 单文件 | — | `itemdb.xml`(42.0 MB)、`NPC.xml`(4.1 MB)、`Race.xml`(24.2 MB)、`DungeonDB.xml`(1.3 MB)、`DungeonDB2.xml`(6.2 MB)、`DungeonDB3.xml`(272 KB) | — |
| **合计** | **11,961**（不含 `.bak*`） | **509 MB** | — |

## 2. 服务端脚本（mint）

| 目录 | ch1 | house | 说明 |
|---|---|---|---|
| `script\Event` | 5,136 | 5,138 | 活动脚本（历年） |
| `script\Korea` | 1,395 | 1,929 | 韩服区内容（house 多 534） |
| `script\dungeon2` | 956 | 956 | 脚本型副本（DungeonDB3 指向此处） |
| `script\Puzzle` | 442 | 441 | 机关/谜题片段 |
| `script\Dungeon` | 381 | 381 | 随机副本生成器脚本 |
| `script\Zhengzong` | 112 | 112 | 主线/正统内容（NPC/任务入口） |
| `script\FieldEvent` | 72 | 72 | 野外事件 |
| `script\FieldQuest` | 39 | 39 | 野外任务（G22-315 部署 10 个） |
| `script\CharEvent` | 33 | 33 | 角色事件 |
| `script\Drama` | 19 | 19 | 剧情演出 |
| `script\Treasure` | 16 | 16 | 宝箱 |
| `script\World` | 8 | 8 | 世界级 |
| 根目录 | 1 | 1 | — |
| **合计** | **8,610（140 MB）** | **9,145** | — |

差异：仅 ch1 有 2 个，仅 house 有 **537** 个（house 的韩服扩展，属既定设计）。

## 3. 客户端

| 项 | 值 |
|---|---|
| pack 数量 / 体积 | 4 个 / 5.85 GB |
| `features.xml.compiled` | 72,599 B，与根目录同名文件一致（编译态，静态不可读） |
| `data\db` 内 XML | 3 个（客户端只放少量覆盖定义，主体走 pack） |

## 4. 定义类实体计数（普查用基准）

| 实体 | 数量 | 来源 |
|---|---|---|
| NPC | 3,969 | `NPC.xml` `<npc name=>`（`item` 节点 6,740、`pos` 2,712） |
| 物品 | 40,402 | `itemdb.xml` `<Mabi_Item ID=>` |
| 任务（去重 id） | 9,715 | 8 个来源 `<quest id=>`，定义点 13,639 |
| 副本（脚本型） | 648 去重 / 679 条 | `DungeonDB3.xml` `script=` |
| 副本（生成型） | 422 | `DungeonDB.xml` 73 + `DungeonDB2.xml` 349 |
| 本地化键（物品） | 71,873 | `local\xml\ItemDB.china.txt` |
| 本地化键（任务） | 35,641 | `local\xml\quest.china.txt` |

## 5. 官方内容与私有内容分类

判定依据：**文件来源与既有审计结论**，不凭文件名/外观下判（遵循任务卡"不得仅凭文件名或外观判断"）。

| 类别 | 内容 | 依据 |
|---|---|---|
| **官方原版**（主体） | `db\` 下 `itemdb.xml`、`Race.xml`、`NPC.xml`、`DungeonDB*.xml`、`GameQuest/Quest/Arbeit` 全部、`script\` 除下述自制项外的全部 | 官方私服发行包母本 `<ORIGINAL_ARCHIVE>\Server` 与 2023 客户端包条目，与 G22-256/258/290 的历史比对结论一致 |
| **私服自制 / 深度改造**（已登记） | `script\Zhengzong\*`（幽幽商店/接待员等）、`script\FieldQuest\` 10 个（G22-315）、`wwwroot\web\webshop\` 商城页、GM 后台三页（G22-377/378/379/383）、`NPC.xml` 内 `_youyou*` 相关 NPC | G22-290/291/295/302/377/378 台账与部署记录 |
| **来源 2019/后期版本拼接**（待复核） | `script\Korea\` 1,395（ch1）中 G23/G25 相关脚本、`dungeon2` 内 G23 段 | G22-291 第四项结论（2019 官服服务端来源）；GAPS §A 的缺失项正属此段 |
| **无法判定（UNKNOWN）** | `Event\` 5,136 中逐年活动脚本的具体来源版本、house 独有的 537 个韩服脚本 | 需与官方多版本母本逐版比对，本轮不做 |

> 本清单不做任何删除/隐藏建议；分类只用于后续"误隐藏/误禁用"复核（ROADMAP 阶段 4）。
