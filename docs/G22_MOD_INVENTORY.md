# G22 私服魔改内容总清单（G22_MOD_INVENTORY）

- 任务：G22-269 ｜ 日期：2026-12-23 ｜ 证据等级：**E1 静态汇总**
- 正式环境改动：**0**（本轮只读；未启停服务）
- 数据来源：G22-255 ~ G22-270 既有报告与 CSV，**本轮不重复扫描**
- 结构化同源文件：`G22_MOD_INVENTORY.json`（本表的机器可读版，统计由 records 计算）

## 0. 分类字典

| 代号 | 含义 | 判定依据 |
|---|---|---|
| new | 私服新增 | 官方无、现役有；**不自动判定删除** |
| modified | 官方被改 | 官方有且现役有，但内容不同；看是否有意图/注释 |
| disabled | 官方被禁用 | 官方有、现役主动关闭（禁用脚本/注释门禁） |
| deprecated | 已废弃/失效 | 私服功能或官方内容当前无法运行/无引用 |
| unknown | 证据不足 | 未能定性，**不改动** |

> 原则：官方有现役无比一定缺；官方无现役有也不一定删。同一功能的多个文件只记一条。

## 1. 按系统统计

| 系统 | 私服新增 | 官方被改 | 官方被禁用 | 已废弃/失效 | 证据不足 | 合计 | 其中值得保留 |
|---|---|---|---|---|---|---|---|
| 物品 | 1 | 13 | 0 | 0 | 1 | 15 | 14 |
| NPC | 3 | 0 | 1 | 1 | 0 | 5 | 4 |
| 对话 | 1 | 1 | 1 | 1 | 1 | 5 | 3 |
| 任务 | 0 | 1 | 0 | 1 | 0 | 2 | 1 |
| 副本 | 1 | 0 | 0 | 1 | 0 | 2 | 0 |
| 活动 | 0 | 1 | 0 | 2 | 0 | 3 | 2 |
| 交易商城 | 2 | 1 | 0 | 0 | 1 | 4 | 3 |
| 客户端资源 | 1 | 1 | 1 | 0 | 2 | 5 | 1 |
| GM功能 | 1 | 0 | 2 | 0 | 0 | 3 | 2 |
| 技能 | 0 | 0 | 0 | 0 | 1 | 1 | 0 |
| 怪物 | 0 | 0 | 0 | 0 | 1 | 1 | 0 |
| 宠物 | 0 | 0 | 0 | 0 | 1 | 1 | 0 |
| 服务端DLL | 0 | 0 | 0 | 0 | 1 | 1 | 0 |
| 数据库 | 0 | 0 | 0 | 0 | 1 | 1 | 0 |
| **合计** | **10** | **18** | **5** | **6** | **10** | **49** | **30** |

**合计 49 条记录**，其中值得保留 30 条；私服新增 10、官方被改 18、官方被禁用 5、已废弃 6、UNKNOWN 10。

## 2. 全量明细

| 编号 | 系统 | 类型 | 对象 | 官方状态 | 现役状态 | 裁定/建议 | 保留 | 证据 | 关联任务 | 实际路径 |
|---|---|---|---|---|---|---|---|---|---|---|
| IT-01 | 物品 | 官方被改 | 92392 Eweca's Cristal Ball | Name0=Pawn、1x1、价400万、官方脚本仅发 id:2070 | Name0=Eweca's Cristal Ball、2x2、价1万、完整开箱(RandomItemSet 1742) | B 已修复（对齐客户端真值），保留，不回滚 | 是 | G22-259 §4 / 分类清单 CSV | G22-259 | `data\db\itemdb.xml; data\script\Event\Item\item92392.mint` |
| IT-02 | 物品 | 官方被改 | 92393 Winter Queen's Crystal | Pawn 占位 | 完整开箱，2x2、价1000、destroytime_20min | B 保留 | 是 | G22-259 §4 | G22-259 | `itemdb.xml; item92393.mint` |
| IT-03 | 物品 | 官方被改 | 92394 Carasek's Treasure Chest | Pawn 占位 | 完整开箱，Bundle100、价1万 | B 保留 | 是 | G22-259 §4 | G22-259 | `itemdb.xml; item92394.mint` |
| IT-04 | 物品 | 官方被改 | 92395 Blaze Wing Lucky Box | Pawn 占位 | 完整开箱，destroytime_20min | B 保留 | 是 | G22-259 §4 | G22-259 | `itemdb.xml; item92395.mint` |
| IT-05 | 物品 | 官方被改 | 92396 Green Cristal Ball | Pawn 占位 | 完整开箱，价1000 | B 保留 | 是 | G22-259 §4 | G22-259 | `itemdb.xml; item92396.mint` |
| IT-06 | 物品 | 官方被改 | 93848 My School days Package For Men | Pawn 占位 | 完整开箱，Bundle100、价1万 | B 保留 | 是 | G22-259 §4 | G22-259 | `itemdb.xml; item93848.mint` |
| IT-07 | 物品 | 官方被改 | 50100950 10点券礼箱 | count:10（官方还原版 2,790B） | 2026-12-14 改 count:10000 → 2026-12-23 已回退 count:10（BBE09947…） | 物品 A 保留；数值已回退（REV-20261223-001 更正 G22-259 原裁定） | 是 | G22-268 §2 / G22-270 §2.2 | G22-268、G22-270 | `data\script\Event\Item\item50100950.mint` |
| IT-08 | 物品 | 官方被改 | 60010031 50点券礼箱 | count:50（官方还原版 2,790B） | 2026-12-14 改 count:1000 → 2026-12-23 已回退 count:50（A4E6912D…） | 物品 A 保留；数值已回退 | 是 | G22-268 §2 / G22-270 §2.2 | G22-268、G22-270 | `data\script\Event\Item\item60010031.mint` |
| IT-09 | 物品 | 官方被改 | 50002010 萤火虫活动 | 官方版 17,389B | 换回官方版 18,816B（中服脚本） | B 保留；活动未启用 | 是 | G22-259 §4 / TOOL-20261214-037 | G22-259 | `data\script\Event\Item\item50002010.mint` |
| IT-10 | 物品 | 官方被改 | 50100040 神启心之翼礼包 | 官方 85,494B | 86,552B（换回官方版） | B 保留 | 是 | G22-259 §4 | G22-259 | `data\script\Event\Item\item50100040.mint` |
| IT-11 | 物品 | 官方被改 | 50100039 礼包 | 3,076B | 3,078B（仅注释乱码差异） | B 保留 | 是 | G22-259 §4 | G22-259 | `data\script\Event\Item\item50100039.mint` |
| IT-12 | 物品 | 私服新增 | 点券箱体系（8 档：93848/50100950/60010031/92392/92393/92394/92395/92396） | 官方存在这 8 个 ID，官方脚本为占位或抽奖实现 | 私服以 点卷.txt 定义"5/10/50/100/500/1000/5000/2500 点"面值体系，用 Pon(2070) 结算 | B 私服功能，保留（面值已按 itemdb 文本校准） | 是 | G22-268 §2.5（点卷.txt 9732BAEA…） | G22-268、G22-270 | `D:\g22\_newshop\server\点卷.txt` |
| IT-13 | 物品 | 官方被改 | 30000001 / 30000002 San Greal 圣杯 | 官方 itemdb 条目（item_shenbei_tuteng、价100000） | 私服补中文名 sq00277/sq00278，被 comTotem/xinshou/教学/6 NPC 引用；goblet.mint 加 IsNull 判空 | A+B 保留（禁删） | 是 | G22-268 §1 / G22-270 §2.3 | G22-268、G22-270 | `itemdb.xml; data\script\Event\Item\item3000000{1,2}.mint; Zhengzong\totemnpc\goblet.mint` |
| IT-14 | 物品 | 官方被改 | 服务端 ItemDB.china.txt 6 处文本 | 59639/59641 韩文"5点卷"等 | 改为"5点券礼包"+中文说明 | C 保留（汉化改进） | 是 | G22-259 §5 | G22-259 | `data\local\xml\ItemDB.china.txt` |
| IT-15 | 物品 | 证据不足(UNKNOWN) | itemdb 9 份副本一致性 | 5 份（Auction/Coordinator/NpcClient×3）为 Pawn 旧版，2 份与官方原件一致 | G22-260 实证：各方均经 ASSET 读 ch1 那份 → 运行链 B=0 | B=0，暂不同步（E 级，需确认各进程实际读取路径） | 否 | G22-260 §2/§3 | G22-260 | `AuctionServer\data\db\itemdb.xml 等 9 份` |
| NP-01 | NPC | 私服新增 | 私服入口 NPC 17 个（_kaour/_dai/_eirlys/_kanna/_elsie/_logan/_shangdian02/_duanzaoshi1/_jinjienpc/_questnpc/_perishnpc/_yanmietaguanli/_relicnpc/_relicenter/_wushi/_riki_upgrade/_witchgate） | 官方无 | region=22 隐藏，零影响 | B 保留（隐藏态） | 是 | G22-255 §3 | G22-255 | `data\db\NPC.xml` |
| NP-02 | NPC | 私服新增 | _youyou（可见私服 NPC） | 官方无 | region=14、35323,36930、youyou.mint（OnLogin/OnTalk），用户自建常驻角色 | 待用户裁决去留（TODO-20261223-008）；不擅自删 | 是 | G22-255 §3 | G22-255 | `data\db\NPC.xml; script\Zhengzong\enternpc\youyou.mint` |
| NP-03 | NPC | 私服新增 | 679 个非入口私服/系统 NPC（_castle1xxx、_soultotem、_*mgr、_xinshou、_sangreal 等） | 官方 3,231 实体 | 现役 3,930 实体（超集） | C 保留（城堡/图腾/管理器为系统生成） | 是 | G22-258 §2 | G22-258 | `data\db\NPC.xml` |
| NP-04 | NPC | 官方被禁用 | 官方 NPC 被移动/隐藏 | 3,200 唯一名含 region/area/坐标 | 逐项比较 0 处差异 | A=0，官方 NPC 全部原位可见 | 是 | G22-258 §2 | G22-258 | `data\db\NPC.xml` |
| NP-05 | NPC | 已废弃/失效 | 12 个自制 NPC 已被用户清理（_black_market/_effecttool/_invitation/_item_upgrade/_item5000001/001/002/_peelerge/_peelfashion/_peelmetal/_peelspecial/_saodang） | 仅在官方母本 NPC.xml 中存在 | 现役已删除 | 不恢复（符合用户意图） | 否 | G22-255 §3 | G22-255 | `NPC.xml（历史母本）` |
| DL-01 | 对话 | 官方被禁用 | 5 个自制面板 NPC 绑定改指 disabled_panel | black_market/item5000001/item5001001/item5002001/saodang → 各自 mint | 全部 → Zhengzong/disabled_panel.mint | C 保留（禁用方案） | 是 | G22-258 §3(a) | G22-258 | `data\db\NPCScriptLink_KOR.xml` |
| DL-02 | 对话 | 官方被改 | 15 条绑定路径写法差异（.mint 后缀/大小写） | 官方写法 | 现役等价写法 | B 零影响 | 是 | G22-258 §3(b) | G22-258 | `NPCScriptLink_KOR.xml` |
| DL-03 | 对话 | 已废弃/失效 | 16 条官方自身悬空绑定（cai/hamlet_actor_*/skijump_helper* 等） | 官方绑定存在但官方包内脚本与 NPC 实体都不存在 | 现役未建 | C 不恢复（恢复=造悬空引用） | 否 | G22-258 §3(c) | G22-258 | `NPCScriptLink_KOR.xml` |
| DL-04 | 对话 | 私服新增 | youyou → Zhengzong/enternpc/youyou.mint | 官方无 | 已绑定 | B 随 NP-02 一并裁决 | 是 | G22-258 §3 | G22-258 | `NPCScriptLink_KOR.xml` |
| DL-05 | 对话 | 证据不足(UNKNOWN) | 10 条 enternpc 绑定"名字不带下划线"是否被引擎匹配 | — | NPC.xml 实体名带下划线，绑定名不带 | UNKNOWN，只能实机点击验证（TODO-20261223-009） | 否 | G22-255 §3 | G22-255 | `NPCScriptLink_KOR.xml / NPC.xml` |
| QS-01 | 任务 | 官方被改 | 记录书任务经验 6,000,000 → 300,000（约 20 倍） | RecordBookQuest.xml 官方 194,784B | 现役 194,684B，gainexp(1,300000) 48 处，文本同步改 | C 私服平衡（db+文本配套），不自动回滚；如需回滚须成对（TODO-20261223-012） | 是 | G22-258 §5/§7 | G22-258 | `data\db\RecordBook\RecordBookQuest.xml; local\xml\recordbookquest.china.txt` |
| QS-02 | 任务 | 已废弃/失效 | 28 件任务遗留道具实例（70024×19、70079×9） | 官方模板存在 | 角色层残留，任务已结束 | 可清理候选（需授权，未执行） | 否 | G22-262 §0 | G22-262 | `Character/CharItem 表（幽幽宝宝）` |
| DG-01 | 副本 | 已废弃/失效 | 4 个地下城 BOSS 房脚本缺失（MaizPlain_Arneng / MaizPlain_Voight / Dunbarton_Rabbie_Andras / G2_37_Bangor_Bari_gfMainStream2012Part1） | 官方发行包同族齐全（366 个 BOSS 脚本仅缺这 4 个） | 现役缺失，全机无任何可用原件（D盘全盘 + pack 均 0 命中） | A1 缺失但无安全修复项，暂不补 | 否 | G22-256 §四/§五 | G22-256 | `data\script\puzzle\boss\*.mint; DungeonDB*.xml; Dungeon_ruin.xml` |
| DG-02 | 副本 | 私服新增 | 780501 / 780502 私服原创副本 | 官方无 | region 变体 2 条（uladh_dunbarton\region_variation_g22_780501/780502.xml），用户已决定暂停开发 | C 保留现状，不删不扩（D-20261221 系列） | 否 | G22-256 §三 | G22-256 | `data\world\uladh_dunbarton\region_variation_g22_78050{1,2}.xml` |
| EV-01 | 活动 | 已废弃/失效 | 43 条活动/事件/道具交互脚本缺失 | 官方 BasicEventList 29 条 + PropDB 13 条 + ChapterInfoDesc 1 条 | 现役缺失，触发条件为活动开启，当前未启用 → 不影响日常 | A2 无原件不补 | 否 | G22-256 §五 A2 | G22-256 | `见 G22-256_差异表_script引用缺失.csv` |
| EV-02 | 活动 | 已废弃/失效 | 50002010 萤火虫活动无法运行 | 官方脚本 | 现役脚本完好并多 22 行兑换项，但缺数据载体 50002011 | C 可修但不启用（开=开一条高价值兑换通道，需用户拍板；红线：不得启用） | 是 | G22-262 §0 | G22-262 | `data\script\Event\Item\item50002010.mint` |
| EV-03 | 活动 | 官方被改 | BasicEventList.china.txt 3 行公告文案（王城宴会） | 53,112B | 53,114B | C 私服文案 | 是 | G22-258 §5 | G22-258 | `local\xml\BasicEventList.china.txt` |
| EC-01 | 交易商城 | 私服新增 | 点券兑换链（Pon 2070 结算） | 官方 2070=Pon 金币物品 | 私服以 点卷.txt 8 档面值 + Coupon 券 + ItemDropType 掉落发 Pon | B 保留；面值已校准，无商店入口 | 是 | G22-268 §2.5/§3.3 | G22-268、G22-270 | `data\db\Coupon\china\1300046.xml 等; data\db\ItemDropType.xml` |
| EC-02 | 交易商城 | 官方被改 | 旧 CASHSHOP 协议脚本（2024 G22S2 定制） | 官方无此协议 | 私服曾用 GuildWarCustomLog(1,4,"CASHSHOP:…") 实时加点券；新商城 web 端 0 处消费 | C 已废弃，保留 .bak_20261214_不兼容版 作历史，不恢复 | 否 | G22-270 §2.2 | G22-270 | `data\script\Event\Item\item50100950.mint.bak_20261214_不兼容版 等` |
| EC-03 | 交易商城 | 私服新增 | VIP 面板兑换（vippanel.mint） | 官方无 | 2004 + 40040005×4亿 换 50100950；Auction/Coordinator 副本各一份 | B 保留（成本极高不构成刷取） | 是 | G22-268 §3.3 | G22-268 | `AuctionServer\data\script\Zhengzong\itemnpc\vippanel.mint` |
| EC-04 | 交易商城 | 证据不足(UNKNOWN) | 商店表 | PawnShop.xml 279,596B、PersonalShopLicense.xml 101,636B | 字节级完全一致；不存在独立商品表（靠 mint CreateShop） | A=0，无需处理 | 是 | G22-258 §4 | G22-258 | `data\db\PawnShop.xml; PersonalShopLicense.xml` |
| CL-01 | 客户端资源 | 私服新增 | 私服补 2,868 个汉化键（客户端推送 updates） | 官方 95,473 键 | 客户端 98,341 键 | C 保留（玩家可见侧完好） | 是 | G22-259 §5 | G22-259 | `wwwroot\web\updates\local\**; _master\updates\**` |
| CL-02 | 客户端资源 | 证据不足(UNKNOWN) | 服务端/客户端 itemdb 版本分叉 | 客户端独有 1,646、服务端独有 40 | 两侧双向差集 → 版本分叉而非私服新增 | 非缺陷，不动 | 否 | G22-259 §6 | G22-259 | `itemdb.xml（两侧）` |
| CL-03 | 客户端资源 | 官方被禁用 | 2K 贴图（zz2k_texture.pack 6,241 条） | 官方 pak | 清单层面退役（D-20261223-001） | 已退役，不回滚 | 否 | G22-256 §二 | G22-256 | `D:\MabinogiPotato\package\zz2k_texture.pack` |
| CL-04 | 客户端资源 | 官方被改 | ItemDB.china.txt 被启动器整包重下覆盖 | 官方 8,318,167B | 现役 8,318,114B | BUG-20261223-002，需授权从启动器侧解决 | 否 | G22-258 §5 | G22-258 | `local\xml\ItemDB.china.txt` |
| CL-05 | 客户端资源 | 证据不足(UNKNOWN) | World 层 25 条客户端领先内容 | 客户端 pack 有 | 服务端 db 对其引用数 0 | C 客户端版本领先，不补 | 否 | G22-256 §三 | G22-256 | `data\world\**` |
| GM-01 | GM功能 | 官方被禁用 | gmpanel 权限门禁（GetTitle 60000/60001） | 官方/整合包：门禁整段被注释（2023 网关母本即注释态） | 现役 2026-12-13 恢复 L40–44 称号门禁 + 前置 G22GM 白名单 | B 已按安全方案处理 | 是 | G22-262 §1 / G22-264 | G22-262、G22-264 | `Zhengzong\itemnpc\gmpanel.mint` |
| GM-02 | GM功能 | 私服新增 | item50002003 只读 GM 入口（新建 2,840B） | 不存在 | 新建 Event\Item\item50002003.mint，账号 meta 白名单 <受保护账号>/G22GM/b/true | B 保留；首次实机结果 NOT CAPTURED（G22-267） | 是 | G22-264 / G22-267 | G22-264、G22-267 | `data\script\Event\Item\item50002003.mint` |
| GM-03 | GM功能 | 官方被禁用 | 旧 GM 面板 NPC 入口 | item5000001/5001001/5002001 原绑定各面板 | 三项均改指 disabled_panel.mint | C 保持关闭（红线：不恢复整份旧脚本） | 否 | G22-267 §授权核验 | G22-267 | `NPCScriptLink_KOR.xml 3714–3716` |
| SK-01 | 技能 | 证据不足(UNKNOWN) | 技能层未纳入本轮普查 | — | — | UNKNOWN：本轮不重扫，需另立专项 | 否 | — | — | `—` |
| MO-01 | 怪物 | 证据不足(UNKNOWN) | 怪物层未纳入本轮普查 | — | — | UNKNOWN：本轮不重扫，需另立专项 | 否 | — | — | `—` |
| PT-01 | 宠物 | 证据不足(UNKNOWN) | 宠物层未纳入本轮普查 | — | — | UNKNOWN：本轮不重扫，需另立专项 | 否 | — | — | `—` |
| DLL-01 | 服务端DLL | 证据不足(UNKNOWN) | 服务端DLL层未纳入本轮普查 | — | — | UNKNOWN：本轮不重扫，需另立专项 | 否 | — | — | `—` |
| DB-01 | 数据库 | 证据不足(UNKNOWN) | 数据库层未纳入本轮普查 | — | — | UNKNOWN：本轮不重扫，需另立专项 | 否 | — | — | `—` |

## 3. 未覆盖范围（明确声明，不代表"没有魔改"）

| 系统 | 状态 | 说明 |
|---|---|---|
| 技能 | UNKNOWN | 本轮未扫；历史 G22-247/248 曾做全技能普查，但报告未落在 `服务端业务链路\`，本表不复述其数字 |
| 怪物 | UNKNOWN | 未扫 `db\Race.xml` / 怪物 AI 与 spawn |
| 宠物 | UNKNOWN | 仅知 NpcInfo 多 1 个 `youyou`，宠物表未比 |
| 服务端 DLL | UNKNOWN | 仅做过 `GameServer(x64).exe` / `GameSystemD64.dll` 的字符串取证，未做字节级修改普查 |
| 数据库 | UNKNOWN | 未做库表级魔改普查（本轮只碰过角色物品实例的只读核验） |
| 商城 Web 后端 | 部分 | `wwwroot\web` 150 文件仅做过关键词检索（CASHSHOP/Pon/2070 = 0 命中），未做全量差异 |

## 4. 统计可复算说明

- 所有计数由 `G22_MOD_INVENTORY.json` 的 `records[]` 按 `system` + `type` 聚合得出，任何人可重算。
- 每条记录带 `evidence`（报告章节）与 `path`（实际路径），可回查。
- `valuable=true` 表示"值得保留"，与是否被修改无关（一条 modified 也可能 valuable）。