# G22-460R-2 交付报告：XML 统计交叉校验门禁补正

> 本报告不内嵌自身提交号，提交与 tag 以 `g22-460r2-final` 指向为准。
> 全部结论均可用 `evidence\` 与 `scripts\` 内文件复核；路径为相对本目录。

## 一、任务与边界

任务：补齐 G22-460R-1 遗留的唯一验收缺口——方法 3 未逐节点计数、C-22 只数文本里出现几次基准数字而未真正读取两种方法的统计结果。

边界（本轮严格遵守）：只读生产；不修改 itemdb / youyou.mint / shangdian.mint / 数据库；不部署、不启动、不停止、不重启服务器；不运行 BAT/CMD；不进游戏、不做实机测试；不碰保护账号；不改写 Git 历史、不移动既有 tag；不扩大到 G22-461。

## 二、结论摘要

1. **方法 3 已改为逐节点统计**：以自闭合 `<Mabi_Item ... />` 为节点边界整文件匹配（`(?s)` 允许跨行），不再"每行只匹配一次"；对每个节点的 `XML="..."` 属性值做 HTML 反转义后判定字段。
2. **方法 4 保持独立实现**：`XmlReader` 逐元素解析，`GetAttribute('XML')` 直接取已反转义的属性值。
3. **四维度交叉校验**：节点数、含 XML 属性节点数、`onuse_client`、`onuse`。生产 itemdb 上两方法全部一致：
   - 节点数 40402 / 含 XML 属性节点数 18500 / `onuse_client` 1049 / `onuse` 0（见 `evidence\E02_xml_stats_v2.txt`、`.json`）
   - 1049 与 0 仅作为**本次基准记录**，不作为门禁通过条件（见第四节的 C-22 实现规则）。
4. **C-22 已是闸门而非提示**：门禁真实读取 JSON 里 M3/M4 两组结果逐字段比对；任一维度不一致、任一结果缺失、JSON 解析异常、输入缺失或输入哈希不符，一律 FAIL。已用注入样本证明其会拦截（`evidence\E04_gate_negative_control.txt`，`check.ps1` 退出码 1，C-22 FAIL）。
5. **回归覆盖 A~D/F 正向样本 + N-1..N-5 负向控制**，全部符合预期（`evidence\E03_regression_report.txt`，PASS=41 FAIL=0）。

## 三、本轮新发现并修正的一个真实缺陷

初次实现方法 3 时用 `XML="([^"]*)"` 直接取属性，与 `XmlReader` 口径差了 **840 个节点**，拆开是两部分（`evidence\E05_foodeffect_attr_probe.txt`）：

- **730 个**来自属性名 `FoodEffectXML="..."` 的尾串被 `XML="` 命中（全库 `XML` 18610 次、`FoodEffectXML` 856 次，字面 `XML=` 合计 19466 次）；
- **110 个**来自空值 `XML=""`：方法 3 当时把空值也算作"含 XML 属性"，方法 4 用 `GetAttribute` 取到空串则不计入。

修正方式：属性名必须带前置空白（`[ \t]XML="..."`），空值按与方法 4 相同口径不计入；并把"含 XML 属性节点数"加入交叉校验维度——若不加这个维度，这类偏差只会体现为两方法数值不同却不被门禁发现。修正后两方法同为 18500。

这条属于本轮自测中暴露、当轮修好的缺陷，不是 460R-1 遗留；如实记录，样本 `tests\samples\F_foodeffectxml_suffix.xml` 固化为回归项。

## 四、C-22 的判定规则（可复核）

`scripts\xml_consistency.ps1` 中的 `Test-XmlStatsConsistency`：

| 触发条件 | 结果 |
| --- | --- |
| 统计结果文件不存在 | FAIL |
| JSON 解析异常 / 为空 | FAIL |
| 缺 `methods.M3` 或 `methods.M4` | FAIL |
| 缺 `nodes` / `nodes_with_xml` / `onuse_client` / `onuse` 任一字段 | FAIL |
| 节点数或含 XML 节点数两方法不等 | FAIL |
| `onuse_client` 两方法不等 | FAIL |
| `onuse` 两方法不等 | FAIL |
| 输入文件缺失 / 未记录哈希 / 实际哈希与记录不符 | FAIL |
| 以上全部满足 | PASS |

`scripts\check.ps1` 的 C-29 反向取证：门禁脚本源码中不出现基准数字字面量（拼接构造），确保 C-22 没有把该数字写死成通过条件。

## 五、验证边界（静态 / 离线 / 实机）

- **A 静态代码可确认**：方法 3/4 的计数口径与实现；C-22 判定逻辑；样本统计结果；门禁在注入不一致时退出码 1。
- **B 离线数据可验证**：生产 itemdb 的 40402 / 18500 / 1049 / 0 四维度一致；样本 A~D/F 的期望值；N-1..N-5 负向判定。
- **C 必须实机（本轮不做）**：物品在游戏内使用后的实际表现；`expire` 字段的运行时处理；商城条目的实际期限；货币单位与本服经济校准。

## 六、未确认事项（沿用上游，不因本轮而升级）

- 蜜蜡翅膀 85033 / 85034 / 85101 / 63027 在游戏内的实际效果与限制：**NOT TESTED**（本轮不进游戏）。
- 商城条目的实际有效期与运行时 `expire` 处理：**BLOCKED**（静态只能确认商城条目无显式 expire 字段，不能确认运行时是否另行写期限）。
- 货币单位与本服价格校准：**BLOCKED**（上游 460/460R-1 已降级为候选讨论区间，本轮不重查）。

上述三项均不因静态统计通过而被写成实机结论；`onuse_client=1049` 仅为统计事实，不代表任何商品的功能已验收。

## 七、生产文件与服务器状态

- 九项生产只读基线 P-11..P-19 逐项哈希核对一致，零变更（`CHECK.log` 的 SECTION 6）。
- 未运行任何 BAT/CMD，未启动/停止/重启服务器，未连接数据库写入。
- 所有新增文件都在 `D:\G22_CENTER\07_Deploy\G22-460R-2\` 内；测试样本仅在 `tests\samples\`，运行时临时件在 `tests\tmp\`。

## 八、交付物

| 类别 | 内容 |
| --- | --- |
| 文档 | `REPORT.md`、`CORRECTION_LOG.md`、`ROLLBACK.md` |
| 证据 | `evidence\E01_r1_failure_logs.txt`、`E02_xml_stats_v2.txt/.json`（含 A~D/F 样本统计）、`E03_regression_report.txt`、`E04_gate_negative_control.txt` |
| 脚本 | `scripts\xml_stats.ps1`（修正后统计）、`xml_consistency.ps1`（交叉校验库）、`make_samples.ps1`、`regress_xml_stats.ps1`、`gate_negative_control.ps1`、`collect_prev_logs.ps1`、`make_manifest.ps1`、`check.ps1`、`selfcheck.ps1`、`run_check.ps1` |
| 样本 | `tests\samples\` 六件（A/B/C/D/F + 注入不一致 E） |
| 门禁产物 | `EVIDENCE_MANIFEST.csv`、`SHA256SUMS.txt`、`CHECK.log`、`logs\`（含真实失败轮与新执行日志） |

清单条数与哈希以 `EVIDENCE_MANIFEST.csv` 与 `SHA256SUMS.txt` 为准，由 `make_manifest.ps1` 动态扫描生成，脚本条数与 S 行条数由 C-30 动态比对，不写死。

## 九、双检结果

`CHECK.log` 为 `run_check.ps1` 最新一轮的完整输出，含：

- SECTION 1 脚本完整性（S-01..S-11）
- SECTION 2 C-22 真交叉校验（C-22..C-29）
- SECTION 3 回归与负向控制（C-24..C-26）
- SECTION 4 清单与哈希（C-30..C-33）
- SECTION 5 文档口径（C-34..C-37）
- SECTION 6 生产零变更（P-11..P-19）
- 末尾 `SUMMARY PASS=36 FAIL=0` / `RESULT: PASS`，以及 selfcheck 的 `PASS=10 FAIL=0`。

失败记录处置：
- `logs\smoke_check.log`（首次冒烟 26 PASS / 8 FAIL）、`logs\round2_check.log`（33 PASS / 1 FAIL，C-26）为真实失败轮，保留未删。
- 第 1 轮的日志因脚本命名缺陷（`"round$Round_check.log"` 中的 `$Round_check` 被解析为未定义变量，实际写成 `round.log`）被同轮修复时的清理动作删除，属**记录损失**，已在 `CORRECTION_LOG.md` M5 节如实登记，不补写、不美化。
- `logs\gate_negative_control_inner.log` 中的 C-22 FAIL 属负向控制的**预期**结果，用途见 `evidence\E04_gate_negative_control.txt`。

## 十、停止点

交付完成即停止，等待幽幽复核。不进入 G22-461，不自行启动服务器做实机测试，不自行修改商城配置。
