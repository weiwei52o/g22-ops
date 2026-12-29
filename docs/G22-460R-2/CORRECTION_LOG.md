# G22-460R-2 补正日志（460R-1 → 460R-2）

只补正 460R-1 的两个残留点（方法 3 口径、C-22 闸门），并记录本轮自测中暴露的两个当轮缺陷。不重做 460R-1 已通过的 XML 转义统计、期限口径、价格降级、编号一致性四项。

---

## M1 方法 3：从"每行一次匹配"改为"逐节点统计"

**460R-1 现状**：`scripts\xml_stats.ps1` 方法 3 按行读取，对每行调用一次 `Regex.Match()` 取 `XML` 属性；行级计数，节点跨行或一行多节点时口径不严（460R-1 自己也记录了"`<Mabi_Item` 行数 40401 ≠ XmlReader 节点数 40402"）。

**复核要求**：方法 3 必须逐节点计数，不得用每行只匹配一次的方式作为节点计数依据。

**本轮改动**（`scripts\xml_stats.ps1`）：
- 整文件读取后以 `(?s)<Mabi_Item\b[^>]*?/>` 为节点边界匹配，匹配次数即节点数；节点跨行不再被拆开，一行多节点不再漏计。
- 每个节点内取 `XML="..."` 属性值 → `[System.Net.WebUtility]::HtmlDecode` 反转义 → 再判定 `onuse_client` / `onuse`。
- 读取用 `StreamReader(path, UTF8, detectEncoding:true)`，自动跳过 UTF-8 BOM，且不让文件内 `encoding="utf-16"` 的错误声明参与解码。

**本轮自测中暴露并当轮修好的缺陷（真实发生，如实记录）**：
- 首版属性正则写成 `XML="([^"]*)"`，与 XmlReader 口径差 840 个"含 XML 属性节点"，拆开为两部分（见 `evidence\E05_foodeffect_attr_probe.txt`）：730 个来自属性名 `FoodEffectXML="..."` 的尾串被误命中（全库 `XML` 18610、`FoodEffectXML` 856，字面 `XML=` 19466）；110 个来自空值 `XML=""` 被算作"含 XML 属性"，而方法 4 的 `GetAttribute` 取到空串时不计入。
- 修法：属性名加前置空白约束 `[ \t]XML="..."`；空值按方法 4 同口径不计入；并把"含 XML 属性节点数"纳入交叉校验维度，否则这类偏差不会触发 FAIL。
- 固化样本：`tests\samples\F_foodeffectxml_suffix.xml`（期望 `nodes=2, with_xml=1, client=1, onuse=0`），回归项 S-F.1..S-F.7。

**证据**：`evidence\E02_xml_stats_v2.txt`、`evidence\E02_xml_stats_v2.json`、`evidence\E02_xml_stats_v2_sample_F.txt/.json`、`evidence\E05_foodeffect_attr_probe.txt`。

---

## M2 方法 4：保持独立解析，不与方法 3 共用逻辑

**复核要求**：方法 4 继续使用独立的 XML 解析方式，不得为对齐结果而抄方法 3 的输出。

**本轮改动**：方法 4 仍用 `XmlReader` + `XmlReaderSettings(DtdProcessing=Ignore)` 逐元素读取 `Mabi_Item`，用 `GetAttribute('XML')` 取已反转义的属性值，独立累加四个维度；与方法 3 无共享计数变量（只共享"字段匹配"这一判定函数 `Test-Field`，属于判定标准的复用而非计数结果的复用）。

**证据**：`evidence\E02_xml_stats_v2.txt` 的"方法 4"段落；`scripts\xml_stats.ps1` 的 `Get-Method4`。

---

## M3 C-22：从"数文本里出现几次基准数字"改为"真读两方法结果"

**460R-1 现状**：C-22 判定为
`(Has $f '方法 1')..(Has $f '方法 4') -and ($n -ge 3) -and (Has $f '&quot;')`，其中 `$n` 是统计文件里基准数字出现的次数。这不构成"双方法不一致自动 FAIL"。

**本轮改动**：
- 新增 `scripts\xml_consistency.ps1`，导出 `Test-XmlStatsConsistency -JsonPath -InputPath`：读 JSON，逐字段比对 M3/M4 的 `nodes`、`nodes_with_xml`、`onuse_client`、`onuse`；并校验 `shasum` 与当前输入文件实际哈希一致。
- `scripts\check.ps1` 的 C-22 直接调用该函数，任一不满足即 FAIL（规则表见 `REPORT.md` 第四节）。
- 基准数字只出现在文本证据的"本次基准记录"行，由 C-23 校验"JSON 与文本记录一致"（自洽性），不作为任何通过条件。
- C-29 反向取证：`check.ps1` 源码中不出现该数字的字面量（拼接构造），防止再度写死。
- 校验结果文件另有 `-StatsJson` 参数，可指向任意结果文件，便于负向注入。

**本轮自测中暴露并当轮修好的缺陷**：C-29 首版把该数字直接写在 `check.ps1` 源码里（检查语句与提示文案各一处），导致 C-29 自指 FAIL。修法：把数字拆成 `'104' + '9'` 运行时拼接。该 FAIL 轮保留在 `logs\round1_check.log`、`logs\smoke_check.log`。

**证据**：`evidence\E04_gate_negative_control.txt`（注入 `M4.onuse_client=1048`，`check.ps1` 退出码 1，C-22 FAIL）；`logs\gate_negative_control_inner.log`。

---

## M4 回归验证：正向样本与负向控制分离

**复核要求**：用 460R-1 已保存的原始只读证据 + 可控样本做回归；人为不一致必须 FAIL；样本不得写入生产目录；不得为通过检查而修改原始证据。

**本轮实现**：
- `scripts\make_samples.ps1` 在 `tests\samples\` 生成六件样本（全部落盘字节可控，D 样本显式写 UTF-8 BOM）：

| 样本 | 场景 | 期望（两方法均需一致） |
| --- | --- | --- |
| A `A_single_node_single_attr.xml` | 单节点单属性 + `&quot;` | nodes=1, with_xml=1, client=1, onuse=0 |
| B `B_two_nodes_one_line.xml` | 同一行两个节点 | nodes=2, with_xml=2, client=1, onuse=1 |
| C `C_entity_escape_decoy_comment.xml` | `&quot;` 正常计数 + 注释内诱饵 | nodes=1, with_xml=1, client=1, onuse=0 |
| D `D_utf8_bom_utf16_decl.xml` | UTF-8 BOM + `encoding="utf-16"` | nodes=1, with_xml=1, client=1, onuse=0 |
| F `F_foodeffectxml_suffix.xml` | `FoodEffectXML` 后缀诱饵 | nodes=2, with_xml=1, client=1, onuse=0 |
| E `E_injected_mismatch.json` | 注入 M3/M4 `onuse_client` 差 1 | 门禁必须 FAIL |

- `scripts\regress_xml_stats.ps1`：逐样本调 `xml_stats.ps1` 复算并比对期望；负向控制 N-1..N-5（注入不一致 / 缺字段 / 哈希不符 / 文件缺失 / JSON 解析异常）均要求判定为不通过。结果 `PASS=41 FAIL=0`。
- `scripts\gate_negative_control.ps1`：门禁级验证——用注入样本跑完整 `check.ps1`，要求退出码 1 且 C-22 FAIL，输出 `GATE_BLOCKED`。
- 原始证据零改动：`evidence\E02_xml_stats_v2*` 全部由脚本重新生成，460/460R-1 的原始证据文件未触碰（哈希见 manifest）。

**证据**：`evidence\E03_regression_report.txt`、`evidence\E02_xml_stats_v2_sample_*.txt/.json`、`tests\samples\*`。

---

## M5 保留的失败记录（不删除、不伪装 PASS）

| 文件 | 性质 |
| --- | --- |
| `evidence\E01_r1_failure_logs.txt` | 460R-1 早期轮 X-04 FAIL 原始日志逐字节归集（含来源哈希） |
| `logs\smoke_check.log` | 本轮首次冒烟：C-29 自指、C-26/30/31/32/34/36/37 等 8 项 FAIL，真实记录（26 PASS / 8 FAIL） |
| `logs\round2_check.log` | C-26 判定口径不符（E04 缺 `EXIT=` 字样）导致的 1 项 FAIL（33 PASS / 1 FAIL），已修 `gate_negative_control.ps1` |
| `logs\round2_selfcheck.log` | 同轮 X-05 因"读上一轮 CHECK.log"语义导致的 FAIL，已改为读最新 `round*_check.log` |
| `logs\gate_negative_control_inner.log` | 负向控制内层日志：C-22 FAIL 属**预期**结果，已在 E04 说明用途 |
| `logs\round2..round5_*.log` | 各轮 check / selfcheck / regression / gate_negative 完整输出，逐轮保留 |

**记录损失（如实登记）**：第 1 轮日志因命名缺陷被写成 `logs\round.log`，该文件在同轮修复命名时被清理删除，第 1 轮 FAIL 的具体输出已不可复原。此后所有轮次日志完整保留，未再删除。`logs\probe1.ps1`、`probe2.ps1`（含 `HasAttribute` 方法不存在的报错）、`probe3.ps1` 为排查 FoodEffectXML 误命中时的临时探针，保留原状；其可复核结论已固化为 `scripts\probe_foodeffect_attr.ps1` → `evidence\E05_foodeffect_attr_probe.txt`。
