# G22-460R-1 CORRECTION_LOG — 逐项补正记录

原则：**不改写历史**。G22-460 的交付与提交 `325efdd` / tag `g22-460-final` 全部原样保留；本文件只记录「460 原文 → 复核意见 → 补正后表述 → 证据」，错误原文一律以引用形式保留，不删除。

## C1 XML 字段统计（E02）

| 项 | 内容 |
|---|---|
| 460 原文（`G22-460\evidence\E02_itemdb_nodes.txt` 末两行） | 「全库 onuse= 出现次数: 0」「全库 onuse_client= 出现次数: 0」 |
| 复核意见 | XML 转义导致统计错误；不得以错误的全库计数证明字段不存在；需分别统计 onuse 与 onuse_client，并保留原始错误结果 |
| 错误根因 | ① 文件 UTF-8+BOM 却声明 `encoding="utf-16"`；② `XML="..."` 属性内是 HTML 转义文本，`onuse_client` 的引号为 `&quot;`；③ 原统计按 `onuse_client="`（带真实引号）字面匹配 → 0 命中 |
| 复现 | 方法 1（原口径）→ onuse_client 0、onuse 0；方法 2（按属性名匹配原始行）→ 1049 / 0；方法 3（属性值 HtmlDecode 按节点计）→ 1049 / 0；方法 4（XmlReader 逐节点）→ 1049 / 0 |
| 补正后表述 | onuse_client 节点数 = **1049**；onuse 节点数 = **0**（成立，但证据改为解析结果，不再引用错误计数） |
| 原始错误保留 | `evidence\E02_ORIGINAL_ERROR.txt`（460 E02 逐字节复制，SHA256 见 manifest） |
| 修正结果 | `evidence\E02R_xml_stats_corrected.txt`（四方法并列 + 交叉判定 + 四件节点数与 XML 原文） |
| 复现脚本 | `scripts\xml_stats.ps1`（只读 itemdb，重跑重建 E02R） |
| 对既有结论影响 | 四件 `onuse` 解析后为 0，故「四件无服务端脚本入口」结论**不变**；变化仅在证明方法 |

## C2 期限结论统一

| 项 | 内容 |
|---|---|
| 460 原文（REPORT §1 Q2 表「期限」行、§4 P4 行） | 「条目未写 expire … 静态推断「无期限、永久」，与 Category 里的 expiring 语义相悖」 |
| 复核意见 | 明确「没有显式 expire 字段」与「Category 含 expiring」两个静态事实；实际期限与运行时处理标 BLOCKED/NOT TESTED；删除或修正「等于永久」的确定性表述；不得擅自加 expire |
| 补正后表述 | 三层分开：已证实静态（无 expire 参数、Category 含 expiring）／官方写法对照（存在 `expire:10080` 用法，仅证明语法可行）／BLOCKED·NOT TESTED（是否过期、单位、运行时写入路径） |
| 实测补充 | 两店脚本 `expire` 命中行数均为 0（youyou.mint、shangdian.mint 全文） |
| 未做的事 | 未给任何商品添加 expire；未改任何脚本 |
| 证据 | `evidence\E12_expire_scope.txt` |

## C3 价格结论修正

| 项 | 内容 |
|---|---|
| 460 原文（REPORT §4「推荐商品清单」表 + §1 Q2 单价行） | 「单价 100 低于官方历史口径 333」「单张 400–500 / 小包 3500–5000 / 高端 5000–8000 / 整箱 300000–500000」并以「建议价」形式呈现 |
| 复核意见 | 官方历史价格只能作参考锚点；货币单位未确认、本服经济未校准；上述区间仅候选讨论；不得写成最终定价或已批准售价 |
| 补正后表述 | 官方价 = 锚点（且 `pierrick` 那段在 `/* */` 注释内、未启用）；货币单位 **未确认**（BLK-01 保持）；本服 ratio 0.38–2,000,000 说明无统一换算；全部区间降级为**候选讨论区间** |
| 货币证据 | 两家店 `AddItemEx` 只写数字；`shangdian.mint` 有 `[1]点卷` tab 而蜜蜡挂 `[0]商城`；`youyou.mint` 四 tab 无货币标注 |
| 证据 | `evidence\E13_price_currency_scope.txt` + 460 `E05` / `E06` |
| 未做的事 | 未改价、未改数量、未改上架状态 |

## C4 门禁一致性

| 项 | 内容 |
|---|---|
| 460 现状 | ① `check.ps1` S-06 列出 4 个脚本（collect / check / selfcheck / run_check），但 `EVIDENCE_MANIFEST.csv` 有 5 个 S 行（多 `make_manifest.ps1`）；② `ROLLBACK.md` 写「check.ps1 的 P-01..P-08」，而实测 P 组为 P-11..P-19 共 9 项；③ 文档级一致性缺自动校验 |
| 复核意见 | 统一 S-06 范围与实际脚本数；统一 ROLLBACK 的 P 编号；确认每件交付物均被检查；重跑双检并保留真实日志 |
| 补正做法 | ① S-06 改**动态**：`scripts\*.ps1` 实有条数 == manifest S 行条数，且每行文件存在（结构上不可漂移）；② 本目录 `ROLLBACK.md` 统一 P-11..P-19，并由 C-24 反向校验；③ 新增 C-20..C-30 覆盖 CORRECTION_LOG 四章、REPORT 期限与价格口径、E12/E13/E14、编号一致性、不得把静态写成实机 PASS |
| 本目录脚本清单（6 个） | `xml_stats.ps1`、`collect_corrections.ps1`、`make_manifest.ps1`、`check.ps1`、`selfcheck.ps1`、`run_check.ps1` |
| 编号映射证据 | `evidence\E14_id_mapping.txt`（460 与本目录的检查项 ID、S 行、P 编号逐项对照） |
| 双检日志 | `CHECK.log`（check + selfcheck 双 PASS）、`logs\round1_check.log`、`logs\round1_selfcheck.log`、`logs\verify_after_log_*.log` |

## 附：本补正未触碰的东西

| 类别 | 状态 |
|---|---|
| `Production` 文件（itemdb / NPC.xml / NPCScriptLink / youyou.mint / shangdian.mint / 客户端文本） | 只读，9 个关键件哈希由 P-11..P-19 复检 |
| 服务器进程 | 未启动、未停止、未重启 |
| BAT / CMD | 未执行 |
| 游戏内操作 | 未登录、未购买、未发放、未使用 |
| 账号 1111 / 123123 | 未触碰 |
| G22-460 交付与 Git 对象 | 原样保留（`325efdd`、`g22-460-final`）；`g22-459-final` 未移动 |
