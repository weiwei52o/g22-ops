# G22-444R-4 · 报告：台账全量解析、隔离恢复完整性与冲突幂等补正

- 任务卡：G22-444R-4｜台账全量解析、隔离恢复完整性与冲突幂等补正
- 执行环境：Windows 主机 `DESKTOP-IAI62H7`（`DESKTOP-IAI62H7\youyou`，非管理员）
- 性质：只读复核 + 临时目录候选代码补正 + 故障注入。未部署、未改正式件、未启停服务、未动数据库。
- 结论：**三项机制缺口逐项有故障注入证据；四项门禁全 PASS；7 项 BLOCKED、6 项 NOT TESTED 明确列出**。
  不写"误删风险已解决"，不写"读者入口已迁移"。

## 一、本轮修了什么（相对 G22-444R-3）

| 编号 | 缺口 | 根因（代码位置） | 补正 | 证据 |
| --- | --- | --- | --- | --- |
| P1-1 | 台账解析静默丢记录 | `txn_lib3.ps1` 93–106 `Get-LedgerRecs3` 只认合法标题行，其余全丢，且用筛选集合自证完整 | 新增 `Get-LedgerLineTable4` + `Get-LedgerParse4`：全量分块分类、BOM/终止符/空行逐字节对账、7 类不可解析单列；盘点纳入覆盖结论 | D01–D14（65 断言中含 34 条台账断言） |
| P0-1 | 已记账移动项不核验目标 | `guard_v5.ps1` 410–417 只判源复活后 `continue`，453–457 只让 Verified 少计 | `Repair-GuardQuarantine4` 对每条 `ITEM-MOVED` 核验 dst 存在/长度/SHA 与 src 复活，四项稳定问题码；结论加反向检查 | E02/E03/E04/E08/E12 |
| P0-2 | 冲突/阻断重复堆记录 | `guard_v5.ps1` 391、404 无条件追加，无关联键 | 稳定键 `run\|seq\|kind\|problem\|src\|dst`；`Add-QProblemOnce`/`Clear-QProblemOnce`（同键只写一次、恢复后追加一次 CLEARED） | E02/E03/E05/E06/E07/E10 |

旧入口 `Move-GuardOrphanToQuarantine3` / `Repair-GuardQuarantine3` 实现体已整段删除，只留 `GUARD6-DEPRECATED` 抛错桩（E11 验证抛错且不动文件）。

## 二、候选件

| 文件 | 字节 | 行 | 版本 | SHA256（完整值见 SHA256SUMS.txt） |
| --- | --- | --- | --- | --- |
| txn_lib4.ps1 | 31,765 | 529 | 3.3.0-candidate | 见清单 |
| guard_v6.ps1 | 37,013 | 547 | 6.0.0-candidate | 见清单 |

基线（原样留档 `baseline\`）：`txn_lib3.ps1` 24,872 B / `E29CEC83…78536`；`guard_v5.ps1` 30,911 B / `6F7886E0…680914`。

## 三、故障注入与复跑

- `test_p1_v4.ps1`：**65 断言**，D01–D14（台账 7 类源形态 + 覆盖恒等式 + 盘点纳入/误判反向）+ R01–R06（提交、EVENT/LEDGER 失败码、预留补 DONE、三次修复幂等、abandoned 接管）。
- `test_p0_v4.ps1`：**78 断言**，E01–E16（基线、删目标、等长改内容、改长度、还原后 CLEARED、源复活、双缺重复、崩溃窗口+删目标降级、manifest/audit 交叉、键区分、旧入口抛错、反向检查、无候选、状态序列、搬移阶段冲突、ReadOnly 实测）。
- 三轮复跑：`p1R1/R2/R3=0`、`p0R1/R2/R3=0`（`evidence\exit_codes_v4.txt`；每轮 CSV 与日志同名落盘）。
- 用例↔代码分支映射见 `docs\03_故障注入与用例映射.md`。

## 四、四项门禁

| 门禁 | 断言 | 结果 |
| --- | --- | --- |
| `check.ps1` | 见 `check_result.txt` 首行 | PASS（见结果文件） |
| `selfcheck.ps1` | 见 `selfcheck_result.txt` 首行 | PASS |
| `mem check` | —— | `完整性检查：PASS`，exit 0 |
| `mem selfcheck` | —— | `selfcheck: PASS`，exit 0 |

## 五、生产零写入证据

六处哈希钉与 R-3 完全一致（字节+SHA 全等）：
`01_当前项目状态.md` 751,193 / `8E1433EA…547A0`；`G20魔改知识档案.md` 2,414,466 / `00179421…B789EF`；
`events.jsonl` 4,338,858 / `75C0E7DC…ADF80FE`；`ledger_guard.ps1` 8,786 / `38AA6F43…B39D`；
`ledger_snapshot.ps1` 9,122 / `2C1990F8…98D86`；`ledger_write.ps1` 2,741 / `F0683B94…4717`。
8 个正式 `.guardtmp` 共 7,774,745 B，数量与字节均未变；正式目录 DENY 未解除；0 次 `-FsUnlock`。

## 六、读者入口盘点（只读）

17 个 `.ps1`、33 行读者命中、10 个文件；BYPASS-CANDIDATE 9 个（`mem.ps1` 18 行为首）、GUARDED 2 个
（`ledger_guard.ps1` OWNER、`ledger_write.ps1` CLIENT）；`LEGACY_CALLS=0`。
本轮按"是否字面命中在世文件"给出建议：MUST-MIGRATE 0、UNCERTAIN 30、KEEP 3 —— 不迁移、不改一行。

## 七、RU 复核重点（请优先看这里）

1. **口径取舍**：台账前言（`# 标题`+正文）判 `HEADER`（计入覆盖、不阻断）；末行无换行的合法记录判 `TRUNCATED-TAIL` 且不采信编号（严格取向）。两条都在 `docs\02` 与 `docs\07` 登记，若复核另有口径需重定义。
2. **反向检查**：`RECOVERED` 现在要求 `Conflicts/Blocked/Unparsable/Unverified` 全 0；E12 证明"目标坏但只剩少计"的旧路径已关闭。
3. **幂等边界**：同键问题不重写，事实恢复只追加一次 `RECOVERY-CLEARED`，旧记录保留；三次恢复后 `Actions=0`（E02/E03/E06/E07）。
4. **未解风险**：低权身份（B-01）、ACL DENY 实测（B-02）、读者迁移（B-03）、正式 `_quarantine`（B-04）等 7 项 BLOCKED 依旧存在，本轮不声称解决。

## 八、状态

候选态、等待幽幽独立复核。未部署生产、未改正式文件/ACL/读者入口、未安排 G22-445。
