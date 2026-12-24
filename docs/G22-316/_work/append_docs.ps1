$ErrorActionPreference='Stop'
$enc=New-Object System.Text.UTF8Encoding($false)

$s1=@'

---

## 2026-12-24 14:0x ｜ G22-316 玩家经济与奖励只读审计完成（P0=0，真实 P1 三条）

- **性质**：全程只读。未改任何生产文件、未启停服务、未触碰玩家数据；服务全程运行未干预。
- **语料**：CH1 8,610 + HOUSE 9,145 = 17,755 个 mint；道具/货币操作行 133,700（AddItemEx 62,308 / AddItem 60,264 / RemoveItemCls 10,800）；deepcheck 基线 悬空 115 / 唯一文件 28 / BOM 944 / 结构 79 / P0=0（与 G22-315 收尾一致）。
- **结论**：P0=0；真实 P1 3 条（V-01 `questnpc.mint` OnReward 268-271 先清委托券再发三件奖且全不判空；V-02 `invitation.mint` 71-74；V-03 `effecttool.mint` AddTotem 388-447）；潜在 P1 3 条（V-04 锻造 1143、V-05 圣杯、V-06 神器抽取）；P2 6 条含 **双服同名脚本 4 个内容不同**（HOUSE 圣杯缺 `_dungeon.IsNull()` 保护、twinpillar 坐标与怪物不同）与原创 Raid 保底奖励无荣誉/贡献门槛。
- **误报澄清**：`gmpanel.mint:40` 的 `IsAccountMetaAvailable('G22GM')` 看似写反，经官方注释（`2018_nov_ontime_china.mint:45`）与 `item50002003.mint` 交叉比对确认「返回 true = 尚未持有」，门禁正确；且 `item5000001` 链接到 `disabled_panel.mint` 空桩、gmpanel 全库 0 引用 → 不可达。
- **台账**：D-20261224-011（审计结论与判定口径）/ TEST-20261224-011（覆盖率与 E1 声明）/ TODO-20261224-017（修复清单与依赖）；报告 `06_Documentation\G22-316\G22-316_报告.md` + `G22-316_漏洞清单.csv` + `_work\` 全部扫描件。
- **未做**：任何修复；实机验证（V4）未执行，故不宣称任何修复效果。
'@
[IO.File]::AppendAllText('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md',$s1,$enc)

$s2=@'

## G22-316 玩家经济与奖励系统漏洞审计（只读，2026-12-24）

- 范围：道具与货币 / 任务与活动奖励 / 副本与结算 / NPC 与交互入口 / 角色数据安全；双服 17,755 个 mint 全量抽取 133,700 行道具货币操作，函数级规则 R1a 32 / R1b 4 / R2 425 / R3 6 / R4 32 / R5 0，单参数 `RemoveItemCls` 全库 2,854 行。
- 核心结论：P0=0。真实 P1 三条同源——「先扣后发 + `AddItemEx` 不判空」：`Zhengzong\questnpc.mint` 268-271（每日委托：清空 40101001 后发金币/40101002/印章，全不判空）、`Zhengzong\itemnpc\invitation.mint` 71-74、`Zhengzong\itemnpc\effecttool.mint` AddTotem 388-447。
- 潜在 P1：`duanzaoshi.mint` ForgeAccFable 1143（发奖不判空 → 1166 销毁底装 + 1168-1171 扣材料；是否双损取决于空对象写入是否抛异常，需实机）、`goblet.mint` 22-31（单参数清空全部只换 1 件）、`relicnpc.mint` OnTracing 115（同文件 OnAgain/OnRelic 有判空，本函数没有）。
- P2：`peelmetal.mint` 覆盖既有鉴定无二次确认 + 载体 20001101 不判空；`blackmarket.mint` UnsealMetal 976-978 载体 40101011 不判空；**双服脚本漂移**（goblet / 780501_g22_twinpillar / disabled_panel / gmpanel 四个同名文件 CH1≠HOUSE，HOUSE 圣杯缺 `_dungeon.IsNull()`）；原创 Raid `OnRewardEvent` 172-207 保底奖励无 honor/贡献门槛；HOUSE 多 537 个脚本（534 个「event - 副本」+3 个 item52391 副本）。
- 误报留档：`gmpanel.mint:40` 权限判断不是写反——`IsAccountMetaAvailable` 语义为「尚未持有」（官方 `2018_nov_ontime_china.mint:45` 注释、`item50002003.mint` 实现、G22-264 术语表三方一致）；且该脚本不可达（`NPCScriptLink_KOR.xml:3714` 指向 disabled_panel.mint 空桩）。
- 复用：G22-310/311/312 的 98 处年份/地区闸门不可达结论、G22-314/315 的 40010042→40000042 闭环，本轮均不重复。
- 证据：`D:\G22_CENTER\06_Documentation\G22-316\`（报告 + 漏洞清单 CSV + `_work\` 扫描脚本与 CSV + deepcheck）。
'@
[IO.File]::AppendAllText('D:\g20s2\docs\G20魔改知识档案.md',$s2,$enc)
'已追加 01 与知识档案'