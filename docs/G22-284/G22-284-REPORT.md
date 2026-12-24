# G22-284｜官方活动与事件脚本恢复（43 项分类 + 可达性取证）

- 任务：G22-284（接续 G22-256 / G22-257 / G22-269 / G22-283）
- 日期：2026-12-23
- 环境：`D:\G22_CENTER\01_Server\Production`（ch1 + house），全程未启停服务
- 正式环境修改：**0 个服务端/客户端/数据库文件**
- 证据等级：**E1 静态**；E3/E4 实机未做
- 一句话结论：**43 项里 A 类 0、B 类 0、C 类 1、D 类 41、E 类 1。唯一"真实可点、缺脚本就会失效"的是 `g23_event.mint`（G23 主线开始按钮）；其余 41 项玩家根本碰不到或活动从未启用。全部 43 项本机与外网均无原件，按红线不补，实际恢复 0 项。**

---

## 一、分类结果

| 分类 | 数量 | 含义 |
|---|---|---|
| A 有可信同版本官方原件，具备恢复条件 | **0** | — |
| B 有可靠候选原件，需结构/依赖/版本核验 | **0** | — |
| C 只有第三方来源，无法证明原始真实性 | **1** | `script\event\g23_event.mint`（真实可达，但无任何来源） |
| D 已停用/废弃/无实际调用，不应恢复 | **41** | 28 项 BasicEventList 未启用活动 + 13 项 PropDB 未放置道具 |
| E 历史已恢复或现役实际存在/无缺失影响 | **1** | `script\event\g19_clearevent.mint`（假阳性） |

明细：`G22-284-43项状态表.csv`（43 行 × 8 列）

---

## 二、本轮相对 G22-256 的三条新证据

G22-256 的判定方法与边界是"`db` 全量正则扫引用 + 全盘目录找文件"，没有区分**引用的实际生效性**。本轮补上这一层，结论发生实质变化：

### 2.1 `g19_clearevent.mint` 是假阳性（E 类）

- `BasicEventList.xml` 里该条目原文只有公告串：
  `<Event name="g19_clearevent" start_msg="_LT[…951]" progress_msg="_LT[…952]" end_msg="_LT[…953]" />`
  —— **没有任何 `initialize_script / finalize_script / ontimer_script / login scriptPath`**。
- 文件名出现在该文件的**头部注释示例**里：
  `ex> g19_clearevent 에 연결한 경우 "data/script/event/g19_clearevent.mint::OnLogin" 이렇게 호출하게 된다.`
- 而该活动**真正的 NPC 侧脚本在位**：`NPC.xml` L7527 `<npcgroup name="g19_clearevent_eventhelper" use="true" event="g19_clearevent">`，`NPCScriptLink_KOR.xml` L2233 → `data/script/Korea/NPC/Variable/Event/g19_clearevent_eventhelper.mint`（文件存在）。
- 结论：该活动所需的实体脚本一个不缺，被判"缺失"的只是一个注释示例里的路径。**不需要恢复。**

### 2.2 PropDB 的 13 项道具级事件，道具全部没被放到世界（D 类）

13 个脚本都挂在 `PropDB.xml` 的 `PropClass ... Events="callserverscript(touch, <script>::Func)"` 上，引用本身是真实的。但触发前提是**该道具被布置到世界**：

| ClassID | ClassName | world(3877 文件)放置 | db(除 PropDB) |
|---|---|---|---|
| 47984 | scene_prop_commerce_chest01 | 0 | 无 |
| 48802 | scene_int_ceann_tent01_mysticalbutterfly01 | 0 | 无 |
| 46748 | scene_emain_concert_hall_barricade01 | 0 | 无 |
| 46482 | field_prop_mnn_portal01 | 0 | 无 |
| 48362 | field_prop_sliabmish_crackdoor01 | 0 | 无 |
| 48163 | scene_int_tara_gatehall_to_2F_door | 0 | 无 |
| 46686 | field_prop_tr_smallboat01 | 0（前次疑似命中经核为坐标数字巧合） | 无 |
| 48136 | scene_prop_questorder_board01 | 0 | 无 |
| 46449 | dg_halloween2018_closet01 | 0 | 无 |
| 44315 | scene_prop_taill_chest_03 | 0（NPC.xml 命中是 `x="44315"` 坐标值，非类 ID） | 无 |
| 48217 | dg_halloween2022_mirrorportal01 | 0 | 无 |
| 730343 / 780630 | 非 ClassID 形态（dungeon2 编号） | — | 无 |

→ 道具不在地图上，玩家摸不到，脚本缺失**不产生任何玩家可见后果**。

### 2.3 `g23_event.mint` 是唯一真实可达项（C 类）

`ChapterInfoDesc.xml` 的 `<generation id="23">` 段：

```xml
<generation id="23" completeKeyword="g23_complete" image="data/gfx/gui/banner_G23.dds"
            alertStartDate="20181213" alertEndDate="20190228" ...>
  <startButton isUse="true" scriptFunc="data/script/event/g23_event.mint::StartG23" />
```

- `startButton` **`isUse="true"`** → 客户端会显示"开始 G23"按钮；
- 点击后服务端执行 `g23_event.mint::StartG23` → 该文件不存在；
- 对比：`generation 20 / 21 / 22` **都没有 startButton**，只有 23 有 —— 说明这是 G23 特有的"点按钮开启主线"机制；
- 现役含 G23 内容与任务（`C7G23_EP1_03.xml`、`C7G23_EP1_12.xml`、`820101–8201xx` 任务列表同在）。

**这是 43 项里唯一"玩家真的会点、点了会失效"的项。** 但也无原件（G22-256/257 已穷尽 11 类来源，本轮补扫 144 个压缩包内部亦 0）。

### 2.4 BasicEventList 的 28 项：真悬空引用，但活动不启用

29 项 BasicEventList 条目中，除 `g19_clearevent` 外，**28 项在条目属性里直接 `initialize_script`/`finalize_script` 指向缺失的 mint**（例：`<Event name="2019_winter_drawing_event" … initialize_script="data/script/event/2019_winter_drawing_event.mint::initialize" />`）。

引用是真实的，但生效前提是 `IsCurrentEvent(<活动名>)` 为真。这类 2017–2019 限期活动（台湾/日本/美国版、周年、宾果、抽奖）在当前服务端**没有任何启用记录**：

- `MabiOnTime.xml`（2018 韩服签到排期）、`AnniversarySchedule.xml`、`EventReward.xml`、`FieldEvent.xml` 均 0 命中这些活动名；
- 服务端 `_logs` 无对应活动初始化记录；
- 分类 D：官方发行件自带的悬空引用，活动不启用 → 无实际影响，也不应擅自启用（任务书 §四.8）。

---

## 三、恢复执行情况

| 项 | 是否执行 | 原因 |
|---|---|---|
| A 类 | — | 0 项 |
| B 类 | — | 0 项 |
| C 类（g23_event） | 未执行 | 无原件；任务书 §四 明确"C 类不得直接进入正式环境"，更不能自写 `StartG23` 逻辑冒充实装 |
| D 类 41 项 | 不执行 | 活动未启用 / 道具未放置，恢复无意义，且任务书 §四.8 禁止擅自启用已停用官方活动 |
| E 类 1 项 | 不执行 | 实际不缺 |

**本轮对正式环境 0 新增、0 覆盖、0 删除。无备份需求、无回滚需求。**

---

## 四、唯一有实际价值的最小恢复接口（g23_event）

若将来取得官方同版本 `g23_event.mint`：

1. 逐字节抽单文件，登记来源包/版本/内部路径/大小/SHA256；
2. 与同族 `data\script\event\*.mint` 做结构对照（钩子名 `StartG23`、引用的任务 820101+ 与关键词 `g23_complete`）；
3. 落入 `GameServer64_ch1\data\script\event\` 与 `GameServer64_house\data\script\event\`（两侧同源）；
4. **无需改 `ChapterInfoDesc.xml`**——`startButton` 与 `scriptFunc` 已在位；
5. 走改动八件事 + check/selfcheck，并在维护窗口后实机点一次 G23 开始按钮（E3/E4）。

其余 41 项即使拿到原件也**不建议启用**：启用历年限期活动会改动运营状态与掉落，属"擅自启用已停用官方活动"，需另立运营任务并由用户拍板。

---

## 五、验收对应（任务书 §八 五栏）

| 栏位 | 结果 |
|---|---|
| 已实际恢复 | **0 项** |
| 已确认无需恢复 | **42 项**（D 41 + E 1），逐项依据见 CSV |
| 已找到原件但尚未实施 | **0 项** |
| 暂时无法恢复 | **1 项**：`g23_event.mint`（可达、无原件） |
| 需要用户决策 | 是否授权外部整包寻源（同 G22-283 的 A/B/C 选项）；是否另立"自制 G23 开启脚本"任务（须标注非官方） |

---

## 六、基线与证据

| 项 | 值 |
|---|---|
| 服务端进程（开工/收工） | 0 / 0 |
| `BasicEventList.xml` | 201,234 B，636 行 |
| `PropDB.xml` / `ChapterInfoDesc.xml` | 见 workspace 扫描产物 |
| world 文件数 | 3,877 |
| db 文本文件 / script 文件 | 11,962 / 8,607（本轮全量读入做引用分布） |
| 证据 CSV | `_g284_refscan.csv`（43 项跨文件命中）、`_g284_bel_elems.csv`（29 条 BasicEventList 条目属性）、`_g284_propids.csv`（13 个 PropClass ID） |
| `check` / `selfcheck` | 见台账 |
| D 盘剩余 | 87.04 GB（持平，本轮新增仅文档，无临时解包） |

## 七、空间变化（§53）

| 字段 | 内容 |
|---|---|
| 新增文件 | 报告 1 + 状态表 1 + 证据 CSV 3，合计 < 60 KB |
| 临时解包/构建产物 | 无（全部只读解析，未解包任何压缩包） |
| 重复副本 | 无 |
| 最终空间变化 | +<60 KB |

---

## 八、下一步建议

1. **g23_event 是 43 项里唯一值得继续追的**，其余 41 项建议在台账里关闭，不再重复审计（避免下一轮又当"43 个缺失"重列）。
2. 若要继续追 g23_event，唯一未试路径是外部 G22 整包（同 G22-283 的 A 方案），需用户授权下载并接受"只能算 C 级候选、须同族结构对照"。
3. 任务书 §二.5 提到的 G22-068～G22-076 已处理活动，本轮 CSV 43 项中未发现与之重叠（那批是活动奖励/道具侧修复，不涉及这 43 个 Event 脚本），无需去重处理。
