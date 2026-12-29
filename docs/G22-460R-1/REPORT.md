# G22-460R-1｜G22-460 复核问题补正与最终收口 — REPORT

- 任务：G22-460R-1（460 的补正与收口，非新调查）
- 上游：G22-460（提交 `325efdd19ccf34f483d8d89ce0bb71fd48ec6f9d`，tag `g22-460-final`）
- 上游再上：G22-459（tag `g22-459-final` → `d2781ae38f65e6fb5822f027cc06e66426802937`）
- 环境：Windows 本机 `client:582478:4316053213289242`（DESKTOP-IAI62H7，youyou，非管理员）
- 性质：**只读补正**。未改商城配置、未改 itemdb、未改客户端、未启停服务、未跑 BAT、未入游戏、未碰 1111/123123
- 采集时间：2026-12-29（Asia/Shanghai）
- 自引用说明：本报告**不内嵌自身提交号**（避免自哈希循环）；本补正对应的提交与 tag 以仓库 `g22-460r1-final` 指向为准，`G22-460` 的 `325efdd` 与 `g22-460-final` 保持不动

## 0 结论一句话

四项复核意见全部落实：onuse_client 统计从错误的 0 修正为 **1049**（onuse 仍为 0，但改用可复现的解析方法验证）；期限结论从「未写 expire 即推断为无期限」收窄为「无显式 expire + Category 含 expiring + 实际期限 BLOCKED/NOT TESTED」；价格区间降级为**候选讨论区间**（货币单位未确认）；门禁脚本数量与 P/S 编号对齐实测。原有「配置层可上架」等结论不变，无一项被升级为实机 PASS。

## 1 补正 1：XML 字段统计（E02）

| 项 | 460 原文 | 复核意见 | 460R-1 补正 |
|---|---|---|---|
| onuse_client 全库计数 | 0 | 统计受 XML 转义影响，不能用错误计数证明字段不存在 | **1049 个节点**（方法 3 HtmlDecode + 方法 4 XmlReader 双方法一致） |
| onuse 全库计数 | 0 | 同上，需用正确方法复核 | 0（双方法复核仍为 0，**此条结论成立，但成立理由改为"解析后为空"而非"搜索无命中"**） |
| 四件目标 ID | 已列原文 | — | 各 1 节点，`XML="<xml onuse_client="prepareskill(50003)" />"`（解析器反转义后原文） |

**错误根因（可复现）**：`itemdb.xml` 文件头是 UTF-8+BOM，却声明 `encoding="utf-16"`；`XML="..."` 属性内部是 HTML 转义文本，`onuse_client` 的引号写作 `&quot;`。原始统计按 `onuse_client="`（带真实双引号）做字面匹配，必然 0 命中 → 被误读成「字段不存在」。

反证：同一文件按 `onuse_client\s*=` 匹配原始行文本得 1049 行，按 HtmlDecode 后按节点计得 1049 个节点，用 `XmlReader` 逐节点解析同样得 1049。三种正确口径一致，错误口径 0。

- 证据：`evidence/E02R_xml_stats_corrected.txt`（四种方法并列 + 交叉判定）、`evidence/E02_ORIGINAL_ERROR.txt`（460 原文原样保留，含错误的 0）
- 复现：`scripts/xml_stats.ps1`（只读，重跑即重建 E02R）

**对既有结论的影响**：459/460 的「四件无服务端脚本入口」结论**不因本次修正而改变**——四件的 `onuse` 在解析后确为 0，`onuse_client="prepareskill(50003)"` 为客户端侧触发。变化只在「证明方法」：不再引用错误的全库计数。

## 2 补正 2：期限结论统一

| 层级 | 460R-1 口径 |
|---|---|
| 已证实（静态） | `youyou.mint` L56/L57 与 `shangdian.mint` L47/L48 的 `AddItemEx` 参数**只有 id / count / price，没有 expire**；两个脚本全文 `expire` 命中 0 行（E12 实测）；四件 itemdb 的 `Category` 均含 `expiring` 令牌（E02 原文） |
| 已证实（官方写法对照） | 官方商店脚本存在 `expire:10080` 用法（460 E06：walter L538、DungeonLobbyRock 通行证、devilcat L185；63027 由 `pc_event.mint` 以 `expire:10080` 发放）→ 说明「加 expire」在语法上可行，**不等于本服必须加** |
| BLOCKED / NOT TESTED | 实际是否过期、期限单位（10080 为分钟还是秒）、运行时由谁写入期限（`IItem::SetExpireTime` 等运行时路径未证） |
| 已删除的表述 | 460 中「未写 expire → 静态推断无期限」的确定性推断已删除，改为上述三层口径；本轮**未给任何商品添加 expire** |

**结论**：现役条目「没有显式 expire」是事实；「未写 expire 即等同于无期限」这类推断不再作为结论输出。若要给期限，属于配置变更，须另行授权（本任务禁止）。

- 证据：`evidence/E12_expire_scope.txt`

## 3 补正 3：价格结论修正

| 项 | 460R-1 口径 |
|---|---|
| 官方历史价格 | **仅作参考锚点**：`pierrick.mint` L576–596 整块被 `/* */` 注释的 `-id85033 -price2000 -b6`（约 333/张）属**未启用的官方历史写法**；`85101` 的 `Price_Buy=5000` 是 itemdb 标价，不等于本服售价 |
| 货币单位 | **未确认**：mint 只写数字，未写货币类型；`shangdian.mint` 另有 `[1]点卷` tab 而蜜蜡两件挂在 `[0]商城`；`youyou.mint` 四个 tab 均未标注货币；静态无法判定 price 扣金币还是点券 → BLK-01 保持 |
| 本服经济 | **未校准**：全店 75 条中 `price` 与 itemdb `Price_Buy` 的比值从 0.38 到 2,000,000（460 E05），无统一换算率，无法据官方价反推合理售价 |
| 400–500 / 3500–5000 / 5000–8000 | 一律降级为**候选讨论区间**，仅供决策讨论；**不是**落地售价，**不是**任何已完成批准的售价 |
| 整箱 300000–500000 | 同上，仅候选 |

**结论**：本轮不输出任何落地售价。定价需先确认货币单位与经济目标，属后续任务。

- 证据：`evidence/E13_price_currency_scope.txt`、460 `evidence/E05_price_matrix.txt`、460 `evidence/E06_official_scripts.txt`

## 4 补正 4：门禁一致性

| 问题 | 460 现状 | 460R-1 处理 |
|---|---|---|
| S-06 只列 4 个脚本，而 manifest 有 5 个 S 行（漏 `make_manifest.ps1`） | 不一致 | S-06 改为**动态校验**：`scripts\*.ps1` 实有条数 == manifest 中 S 行条数，且每个 S 行文件存在 → 结构上不可能再漂移 |
| `ROLLBACK.md` 写「check.ps1 的 P-01..P-08」 | 与实测 P-11..P-19 不符 | 本目录 `ROLLBACK.md` 统一写 **P-11..P-19（9 项）**；并由门禁 C-24 反向校验（ROLLBACK 必须含 P-11 与 P-19、不得含 P-01..P-08） |
| 每件交付物是否被检查 | 部分文档只靠人眼 | 新增 C-20..C-30 逐项校验 CORRECTION_LOG 四项、REPORT 期限/价格口径、E12/E13/E14 内容、编号一致性 |

本补正目录脚本为 6 个：`xml_stats.ps1`、`collect_corrections.ps1`、`make_manifest.ps1`、`check.ps1`、`selfcheck.ps1`、`run_check.ps1`；manifest S 行同为 6 行（S-01..S-06），S-06 用上面动态口径自校验。

## 5 未被改动的既有结论（保持不变）

1. 四件 itemdb 定义在现役 ch1 / `data_2025原版` / `G20母本` 三套基线上逐字段一致，各 1 节点（460 E02/E03）。
2. 现役售卖点：`youyou.mint` L56/L57、`shangdian.mint` L47/L48，参数完全相同（1000 张 / 100000）。
3. 「1000 张 / 10 万」来自原版 `data_2025原版\...\shangdian.mint` L223–225，非本项目新定。
4. `85101` 在全生产 mint 中引用合计 0 条（460 E09）。
5. `40000019` 实为 `Skill Rank F Activation Coin`，注释「蜜蜡翅膀」属原版自带误标。
6. 63027 是四件中唯一不含 `notTransServer`；跨服行为仍未证（BLK-05）。

## 6 结论分层（不得互相冒认）

| 层 | 本轮做了什么 | 结果 |
|---|---|---|
| A 静态可确认 | 有：E02R（XML 解析）、E12（expire 事实）、E13（货币/价格事实）、E14（编号一致性） | 见 §1–§4 |
| B 离线数据验证 | 有：itemdb 逐节点解析、三脚本行级比对、manifest/SUMS 哈希校验 | 数据层结论可用，功能不置评 |
| C 实机验证 | **未做** | 全部 NOT TESTED（实际期限、货币扣款、传送行为、入包边界） |

## 7 零变更与回滚

- 未写入 `Production` 任何文件；9 个关键件哈希由门禁 P-11..P-19 逐项复检，与采集基线一致。
- 本目录全部为文档与只读脚本，回滚/清理方式见 `ROLLBACK.md`。
- **G22-460 原提交 `325efdd` 与 tag `g22-460-final` 保持不动**；`g22-459-final` 仍锚 `d2781ae`；本轮不 force、不 amend、不 rebase、不 reset、不移动任何既有 tag。

## 8 停止点

完成交付与双检、推 Gitea → 同步 GitHub、三端一致性核验后**立即停止**，等幽幽复核。不进入 G22-461，不改任何商城配置，不给商品加 expire，不做实机测试。

