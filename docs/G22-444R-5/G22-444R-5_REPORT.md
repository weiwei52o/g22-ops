# G22-444R-5 · 剩余验收缺口核查与阻断项收敛（REPORT）

- 任务：G22-444R-5｜剩余验收缺口核查与阻断项收敛
- 性质：**只读复核**。在 G22-444R-4 候选版本（`43f0c6e`）基础上，逐项核查 B-01～B-07、N-01～N-06，建立可复核的验收标准。
- 执行时间：2026-12-28 15:31～15:44（CST）
- 执行身份：`DESKTOP-IAI62H7\youyou`（非管理员，`is_admin=False`）
- 结论口径：**总门禁 PASS 不作为机制验收**；本轮**不新增任何 PASS**，只产出各阻断项的**独立结论 + 验收条件 + 尚缺证据**。

---

## 0 · 结论摘要（13 项，逐项独立）

| 编号 | 项目 | 本轮结论 | 风险 |
| --- | --- | --- | --- |
| B-01 | 专用低权写入/清理/读取身份 | **BLOCKED**（本机仅 youyou 一个启用账户，且非管理员，无法创建/赋权/验证） | P1 |
| B-02 | ACL DENY 真实防护能力 | **BLOCKED（受控实测未做）+ 事实已收敛**：DENY 只挡删除/改名，**不挡内容覆盖**，且对非 youyou 身份无效 | P0 |
| B-03 | 读者入口迁移（9 个 BYPASS） | **BLOCKED（迁移未做）**；静态盘点完成，`mem.ps1` 确认为唯一读在世台账的入口，且自身是无锁无原子写者 | P0 |
| B-04 | 正式 `_quarantine` 真实运行 | **BLOCKED**（正式隔离从未启用），并新增发现：候选隔离实现与现役 ACL 存在**结构性冲突**（`Move-Item` 需要 DELETE，而 youyou 被 DENY 删除） | P1 |
| B-05 | `_registry` 两册落地 | **BLOCKED**（两册文件在正式侧均不存在）+ 字段/幂等/恢复结构已取证；**三类失败路径本轮无注入，不判 PASS** | P1 |
| B-06 | 8 个正式 `.guardtmp` 清理窗口 | **BLOCKED**（未获清理授权）+ 8 件明细与残留根因已取证 | P1 |
| B-07 | 截断 journal 自动修复策略 | **BLOCKED（策略待批）+ NOT TESTED（无注入）**；现役口径为"不猜测、只 BLOCKED"，判定链已取证 | P1 |
| N-01 | 真实内核层 Mutex 释放失败 | **NOT TESTED**（仅 `$script:SimReleaseFail` 注入） | P2 |
| N-02 | 台账前言是否逐条归属 | **NOT TESTED / 口径待拍板**（现口径 HEADER 计覆盖不阻断，代码一致） | P2 |
| N-03 | 短号事务（<8 位十六进制） | **NOT TESTED / 口径待拍板**（现为 ADVISORY，未放宽也不阻断） | P2 |
| N-04 | 跨进程并发隔离 | **NOT TESTED**（无双进程竞争注入） | P2 |
| N-05 | 掉电/文件系统级持久化 | **NOT TESTED**（仅进程强杀层） | P2 |
| N-06 | 超长台账性能 | **NOT TESTED**（仅正确性，无规模基准） | P2 |

**未变**：R-4 的候选代码与测试证据仍有效（65/78 断言各三轮 exit 0），本轮未改任何候选代码、未重跑 R-4 测试。

---

## 1 · 只读边界与不变量（可直接复核）

1. **生产保护哈希 BEFORE/AFTER 全等**（6/6，字节数与 SHA256 均一致）
   - BEFORE：`evidence\E01_pins_before.txt`（2026-12-28 15:31:23）
   - AFTER ：`evidence\E_F_pins_after.txt`（2026-12-28 15:37:03）
   - 逐项：`01_当前项目状态.md` 751,193 / `8E1433EA…A547A0`；`G20魔改知识档案.md` 2,414,466 / `00179421…B789EF`；`events.jsonl` 4,338,858 / `75C0E7DC…F80FE`；`ledger_guard.ps1` 8,786 / `38AA6F43…7B39D`；`ledger_snapshot.ps1` 9,122 / `2C1990F8…98D86`；`ledger_write.ps1` 2,741 / `F0683B94…74717`
2. **8 个正式 `.guardtmp` 零变动**：COUNT=8、BYTES=7,774,745，字节与 SHA256 与对应在世文件**完全一致**（`E_D_guardtmp.csv`）；全部非只读属性
3. **正式侧两册与隔离根不存在**：`_quarantine`=False、`txn_journal.jsonl`=False、`id_reservations.jsonl`=False；`hashes.json` 存在 530,791 B（`E_I_formal_paths.csv`）
4. **未改 ACL**：`E_C3_icacls.txt`（目录原文）、`E_C4_file_icacls.txt`（文件原文）、`E_C6_acl_flat.csv`（平表，修正 R-5 早期 `E_C_acl.csv` 的异形对象导出缺陷）
5. **未启停服务、未执行 `-FsUnlock`、未触 1111/123123、未部署、未迁移读者路径**
6. **Git 只读三点一致**（`E_H_git_points.txt`）：`local main = local HEAD = Gitea origin/main = GitHub github/main = 43f0c6e2762f8f025e67a72b2a65f858d76643d0`；工作区仅 1 个既存未跟踪文件（`tools/watch_ch01 的冲突文件 2026-12-27 19：37：14.557948.ps1`，非本轮产出，未删未提交）
   - 本机 DNS 污染导致 github 直连不稳定，本轮按 IP 逐个重试，最终经 `140.82.114.3` 读通（`140.82.112.3`/`140.82.113.3`/`20.205.243.166` 本轮超时）

---

## 2 · 本轮关键发现（改变定性，均有硬证据）

### F1 · 原子替换在**生产台账根 100% 失效**（P0 级事实）
`_guard.log` 全部 `write` 事件按目标所在根分组（`E_G_guardlog_writes.csv` / `_summary.csv`）：

| 根 | 写入次数 | atomic-replace | inplace-truncate |
| --- | --- | --- | --- |
| `03_Project_Memory`（MEMROOT） | 14 | **0** | **14** |
| `D:\g20s2\docs`（KB） | 1 | **0** | **1** |
| `07_Deploy\…\sandbox`（沙箱，无 DENY） | 8 | 7 | 1 |
| 其他 | 1 | 1 | 0 |

即：凡落在两个受 DENY 保护的知识根上，`Write-GuardText` 的原子路径（写 `.guardtmp` → `Move-Item` 覆盖）**一次都没成功**，全部退化为 `inplace-truncate`（就地截断重写）。提炼：
- 所谓"原子写"在生产最关键的两个根上等于**不原子**；G22-444 的 P0 缺陷（截断窗口）**仍在生产生效**。
- 沙箱里 7/8 走 atomic，说明不是代码写错，而是**权限边界使然**（与 F3 互证）。

### F2 · `mem.ps1` 是日常主写路径，却是**无锁、无原子、无守卫**的写者（B-03 核心风险）
`…\.user_skills\g22-permanent-memory\scripts\mem.ps1`（74,233 B / 1317 行 / `E831AD6A…4BB886`）：
- 读入口 **23 行**（`L44/63/70/101/153/172/211/235/260/314/360/471/482/507/514/698/703/835/881/920/932/1077/1183`），其中 `L101/471/514/703/835` 读 `_registry\events.jsonl`、`L698` 读 `01_当前项目状态.md`、`L153/172` 读台账本体 → 均为**在世文件**；**无一走 `Read-GuardText`**。
- 写入口 **7 行**：`L58` `AppendAllText` / `L59` `WriteAllText`（台账 `^\d{2}_.*\.md$`）、`L79` `WriteAllLines`（`hashes.json`）、`L246/277` 追加审计档、`L396` `AppendAllText` 追加 `events.jsonl`、`L528` scheduler 日志。
- 全文 `Guard|guardtmp|Mutex` 命中 **0**（唯一 `Flush` 在 `L1082`）。

结论：**台账/事件流的日常写入完全绕开 `ledger_guard.ps1` 与事务层**。这与 G22-443 三份台账被删、G22-444 原子写缺陷同源，不是"历史遗留小瑕疵"。

### F3 · DENY 的真实语义：只挡**删除/改名**，不挡**内容覆盖**，且只针对 `youyou`
- 三处 `youyou:(OI)(CI)(DENY)(D,DC)`：`03_Project_Memory`（显式）、`03_Project_Memory\_registry`（继承）、`D:\g20s2\docs`（显式）；`05_Tools\Scripts\_tools` **无 DENY**（Administrators F / SYSTEM F / Authenticated Users M / Users RX）。
- DENY 覆盖 1358/1366 目录；8 个不带（`_logs`、`_logs\space_maint`、`_backups\20261125_221431_iis`、`_backups\20261126_142107/142649/142910/152300`、`_backups\20261202_iis_cleanup`）。
- 事实互证：DENY 生效 → `Move-Item`/删除被拒（F1 的 0/14 atomic、8 个 guardtmp 删不掉）；但 `inplace-truncate` **14/14 成功** → 内容覆盖不受限。
- 因而：**DENY 是"防自己手滑删"的护栏，不是"防篡改/防覆盖"的安全边界**；对 `Administrators`/`SYSTEM`/任何 `Authenticated Users` 身份**无效**。

### F4 · 候选隔离实现与现役 ACL **结构性冲突**（B-04 新增阻断）
`guard_v6.ps1` 的 `Move-GuardOrphanToQuarantine4`：默认 `QuarantineRoot = <Path 所在目录>\_quarantine`，对每个文件 `Clear-GenReadOnly` → `Move-Item`（L325-396）。移动/改名在 NTFS 上需要源对象的 DELETE（或父目录 FILE_DELETE_CHILD），而 `youyou` 在台账根被 `DENY(D,DC)`。
→ 在现役 ACL 下由 `youyou` 执行隔离，**逐件移动会被拒**（与 F1 的 `Move-Item` 失败同因）。B-04 因此不只是"未启用"，而是**启用前必须先解决权限前提**（ACL 窗口或专用身份）。

### F5 · R-4 的注入覆盖存在 5 处空洞（决定 B-05/B-07 不能写 PASS）
`txn_lib4.ps1` 内已有故障点 `resdone-fail`(L491)、`jdone-fail`(L501)、`reserve-fail`(L444)、`kill-after-reserve/event/ledger`、`kill-before-done`；但 `test_p1_v4.ps1` 只用到 `ledger-fail`(R02)、`event-fail`(R03)、R04（RESERVED 有 DONE 缺）、R05（三次修复幂等）、R06（abandoned 接管）。
**无注入**：`resdone-fail`、`jdone-fail`、重复 RESERVED/DONE、`ID-COLLISION-DIFFERENT-TXN`、`RESERVATION-REGRESSION`、`DONE-WITHOUT-RESERVED`、`JOURNAL-UNPARSABLE`（截断 journal）、`RESERVATION-UNPARSABLE`。
按卡片"只通过静态检查、未完成对应故障注入，均不得写 PASS" → 这些判定逻辑**存在但未验收**。

---

## 3 · B 项逐项核查

### B-01 · 专用低权身份（P1，BLOCKED）
- 原始问题：需要"写入身份 / 清理身份 / 读取身份"分离，才能让"同一身份的自我约束"不再充当保护。
- 当前实际状态：本机 `Get-LocalUser` 仅 `youyou` 启用（`E_B_localusers.csv`），`Administrator/Guest/DefaultAccount/WDAGUtilityAccount` 全部禁用；当前进程 `is_admin=False`，SID `S-1-5-21-4026416004-1066610474-2432803874-1002`（`E_A_identity.txt`）→ **没有任何可用的第二个身份**，也无法创建。
- 证据：`E_A_identity.txt` `AF778107…B83996`；`E_B_localusers.csv` `8B76D6B6…73029`。
- 验收条件（解除 BLOCKED 的最小集）：① 获批管理员窗口；② 创建 `g22-ledger-writer`（仅对台账根 `M`/`W`，无 `D`）、`g22-ledger-cleaner`（仅 `_quarantine` 与 `_prewrite` 的 `D`）、`g22-ledger-reader`（仅 `RX`）；③ 三者凭据不入仓库、不入知识档案；④ 用三者各跑一次"能/不能"矩阵，形成可复核日志。
- 尚缺证据：身份存在性、最小权限实测、凭据保护方式、三身份交叉验证日志。
- 下一步：等授权后一次做完；**在此之前任何"误删风险已解决"的说法都不成立**。

### B-02 · ACL DENY 实测方案（P0，BLOCKED + 事实收敛）
- 原始问题：把 `ReadOnly`/DENY 当作安全边界是否成立。
- 当前实际状态：DENY 语法与分布已核实（F3）；**受控实测不能做**（卡片禁止改 ACL，且无第二身份）。可确证的行为边界：
  - 能防：`youyou` 对受保护根的**删除/改名**（证据：`Move-Item` 0 成功、8 个 guardtmp 删不掉）。
  - 不能防：**内容覆盖**（`inplace-truncate` 14/14 成功）；**其他身份**（Administrators F / SYSTEM F / Authenticated Users M）。
  - `ReadOnly` 属性：8 个 guardtmp 与目标均 `ReadOnlyAttr=False`，且 `ReadOnly` 对 `Delete` 无阻断力（Windows 语义：只读属性不阻止删除，只在部分删除路径给出提示）；本轮**未做"清属性后删除"实测**，因此 `ReadOnly` 只能定性为"防误操作提示"，不是边界。
- 证据：`E_C3_icacls.txt` `1B8C0710…29BC3`；`E_C4_file_icacls.txt` `EE8EDDEB…7E67C`；`E_C5_deny_coverage.csv` `D2B09DD5…691CF`；`E_C6_acl_flat.csv` `9575A4E1…C3D44F`；`E_G_guardlog_writes.csv` `816E4A97…ABE994`。
- 验收条件：① 临时 ACL 试验田（非正式目录）+ 三个身份，逐项做"普通删除 / 强制删除 / 清属性后删除 / 目录权限允许删除 / 内容覆盖 / 改名"六类操作，每类留操作日志与结果；② 结论必须写成"能防 X、不能防 Y"，不得写"安全边界"。
- 尚缺证据：六类操作实测、非 youyou 身份实测、`ReadOnly` 单独作用实测。
- 下一步：与 B-01 同窗口进行（同一前提）。

### B-03 · 读者入口迁移（P0，BLOCKED；静态盘点完成）
- 扫描口径：`scan_r5.ps1`（与 R-4 同源）扫 17 文件 / 33 读取命中 / 10 命中文件（`scan_summary_v4.txt` `9D79F18D…6A201`）。
- 9 个 BYPASS 逐个核查后**只有一个真读在世台账/事件流**：

| 文件 | 读行数 | 读到的对象 | 判定 | 风险 |
| --- | --- | --- | --- | --- |
| `mem.ps1` | 23 | `events.jsonl`、`01_当前项目状态.md`、台账本体、`hashes.json`、seal | **必须迁移** | 高 |
| `ledger_snapshot.ps1` | 2 | 自身产物（快照 `MANIFEST.csv`） | 可保留 | 低 |
| `server_health.ps1` | 2 | 自身产物（服务日志） | 可保留 | 低 |
| `g22_preflight_check.ps1` | 2 | `version.txt`/`version.dat`（客户端版本） | 可保留 | 低 |
| `g22_secrets_admin.ps1` | 2 | 凭据库（自身产物） | 可保留 | 低 |
| `space_maint.ps1` | 1 | `l1_*.json`（盘点产物） | 可保留 | 低 |
| `daily_maintenance.ps1` | 1 | health 报告（产物） | 可保留 | 低 |
| `g22_db_backup.ps1` | 1 | 无读取在世文件（`Truncate-File` 写日志） | 可保留 | 低 |
| `g22_secrets.ps1` | 1 | 凭据库（自身产物） | 可保留 | 低 |

（表：`B03_migration_status.csv` `19D4AB81…6ACAC6`；上下文 `B03_reader_context.txt` `5C292461…A1380`；调用者 66 条 `B03_callers.csv` `EA64D3D9…1E8DB`；指纹 `B03_files_fingerprint.csv` `CF4ABE63…BDCEE`）

- `mem.ps1` 的**优先路径绕过**结论（卡片特别要求）：不是"某条分支绕过"，而是**整条主路径无守卫**（F2）。`mem.ps1` 的读取一律 `Get-Content` / `[IO.File]::ReadAllText`；写入一律 `AppendAllText`/`WriteAllText`/`WriteAllLines`。`Test-NoFingerprint`（L84-95）把 `^\d{2}_.*\.md$`、DailyDir、RegDir 从**指纹校验**里排除，但与读写守卫无关。
- 迁移状态：`mem.ps1` = NOT MIGRATED；其余 8 个 = 无需迁移（读自身产物）。残留风险：**`mem.ps1` 未迁移前，任何事务层/守卫层的加固对日常写入无效**。
- 证据：见上表；另 `readers_inventory_v4.csv`、`readers_files_v4.csv`、`legacy_calls_v4.csv`（0 条 legacy 调用）。
- 验收条件：`mem.ps1` 读走 `Read-GuardText`、写走事务/守卫（或显式声明"mem 主写路径例外并给出替代保护"），且迁移后在**副本**上跑一次读写回归（不动正式台账）。
- 尚缺证据：迁移补丁本身、迁移后回归、`mem.ps1` 全 23 个读行的逐行归属确认（本轮只有上下文样本）。
- 下一步：迁移窗口授权后，按 `mem.ps1` 优先。

### B-04 · 正式 `_quarantine`（P1，BLOCKED；新增结构性冲突）
- 当前实际状态：`_quarantine` 不存在（`E_I_formal_paths.csv` `4072B584…10449`）；正式侧从未产生 `_qrun.jsonl`/`manifest.csv`/`quarantine_audit.csv`。候选实现（`guard_v6.ps1` L325-396 / 恢复 L398-537）只在沙箱验证过。
- 与正式目录的差异（部署前置条件）：
  1. 隔离根默认落在**受保护台账根内部**（`<Path 目录>\_quarantine`）→ 继承 `DENY(D,DC)`，而隔离动作正是"移动（需要 DELETE）"→ **F4 结构性冲突**，必须先解决。
  2. 需 `-ConfirmToken QUARANTINE` 与显式 `-Path`/`-Seq`，无自动发现入口；正式侧目前没有调用者（`legacy_calls_v4.csv`=0）。
  3. 需先建目录与 ACL（写身份可写、清理身份可删、读身份只读），否则恢复扫描会因无法读取而判 `RECOVERY-BLOCKED`。
- 回滚要求：隔离是可逆的（`Repair-GuardQuarantine4` 支持 `resume-move`/`MOVED-SRC-RESURFACED` 检冲突），但回滚必须"逐件 SHA 相等才回填"，且不得覆盖目标已存在文件。
- 验收条件：在**正式沙箱克隆目录**（非正式根）用正式 ACL 复制品跑 8 个故障点 + 恢复幂等；正式启用需单独窗口。
- 尚缺证据：正式 ACL 下的移动可行性、正式隔离根目录与三身份 ACL、8 故障点在正式权限模型下的结果。
- 下一步：先解 F4（ACL/身份），再谈启用；**不得先建目录再试**。

### B-05 · `_registry` 两册（P1，BLOCKED + 结构已取证）
- 结构（`B05_txn_record_schema.csv` `32EF7AC0…D982A`，行号取自 `txn_lib4.ps1`）：
  - `txn_journal.jsonl`（只追加）：`RESERVED`(L449，含 `event_line`/`ledger_text` 载荷) → `EVENT-WRITTEN`(L457)/`EVENT-FAILED`(L460) → `LEDGER-WRITTEN`(L470)/`LEDGER-FAILED`(L473) → `VERIFIED`(L486)/`VERIFY-FAILED`(L483) → `RESERVATION-DONE-FAILED`(L495) → `JOURNAL-DONE-FAILED`(L506) → `DONE`(L502)；修复侧追加 `REPAIRED`(L380) + `DONE(repaired)`(L381)。
  - `id_reservations.jsonl`（只追加）：`RESERVED`(L450) → `DONE`(L492)；修复侧幂等补 `RESERVED/DONE(repaired)`(L372/L376)。
- 写者/读者：写者仅 `txn_lib4.ps1`（`Add-Journal3`/`Add-Reservation3`，L63/64，带 6 次重试的 `Add-TextAppend3`）；读者 `Test-TxnFullConsistency4`(L214) 与 `Repair-TxnJournal4`(L337)。**正式侧无任何调用者**（两册文件不存在，`legacy_calls_v4.csv`=0）。
- 幂等/恢复：修复只"补缺失"（先 RESERVED 后 DONE，已有 DONE 绝不再补 RESERVED，L370-378）；`journal` 尾非 `DONE` 才补 `REPAIRED`+`DONE`（L379-383）；`BLOCKED` 行**只报告不写**（L351-354）。重复修复三次不增长已被 R05 验证。
- **未验收路径（F5）**：`resdone-fail`、`jdone-fail`、重复 RESERVED/DONE、`ID-COLLISION`、`REGRESSION`、`DONE-WITHOUT-RESERVED` 全无注入 → 相关判定**不得写 PASS**。
- 落地前置：需正式写入授权、`_registry` 现有 ACL 下 `Add-TextAppend3` 可追加（文件不存在时创建需 `Create`，受 DENY `D,DC` 影响但不受阻），并需备份 + 首册初始化脚本 + 回滚（删两册即回滚，但会丢事务历史，需先导出）。
- 验收条件：正式侧两册创建并跑一轮"正常提交 + 上述 6 类失败注入"，每类有 journal 原始行与最终一致性结论。
- 尚缺证据：正式落盘、6 类失败注入、崩溃点 `kill-before-done`/`kill-after-reserve` 在正式侧的表现。
- 下一步：与 B-06/B-07 同窗口；先补注入再落盘。

### B-06 · 8 个 `.guardtmp`（P1，BLOCKED）
- 明细（`E_D_guardtmp.csv` `8F141B22…B7E83`）：8 件、7,774,745 B，与对应在世目标 `SameBytes=True`/`SameHash=True`，`ReadOnlyAttr=False`；mtime 集中 `2026-12-28 10:40:41`（6 件）/`10:43:24`/`10:43:53`。
- 残留根因（**推断，未实测**）：`Write-GuardText` 原子替换 `Move-Item` 失败 → `try` 删 tmp 同样被 `DENY(D,DC)` 拒 → 就地截断写成功 → tmp 残留且内容与目标一致。与 F1 的 14/14 `inplace-truncate` 时间戳一一对应（`01_当前项目状态.md` 10:43:24、`G20魔改知识档案.md` 10:43:53）。
- 安全清理条件（本轮**不执行**）：① 目标与 tmp **SHA 相等**（已满足，需清理时现场再算一次）；② 目标 mtime 晚于 tmp；③ 清理身份具备 DELETE（B-01/B-02 未解除前，youyou 删不掉 → 必须走 ACL 窗口或专用清理身份）；④ 清理前后各记一次生产哈希，8→0 且 6 个保护哈希不变；⑤ 单件失败即停，不批量。
- 尚缺证据：`-FsUnlock`/删除权限实测、清理窗口授权、清理后哈希对比。
- 下一步：等清理窗口；**在 B-01 解决前不要尝试删除**（会得到"拒绝访问"并可能诱导错误结论）。

### B-07 · 截断 journal 自动修复（P1，BLOCKED + NOT TESTED）
- 现役判定链（已取证）：journal 行不可解析 → `Get-JournalRecs3` 标 `UNPARSABLE`(L207) → 单元问题 `JOURNAL-UNPARSABLE`(L267) → 落入 `$hard`(L296，含 `UNPARSABLE` 正则) → `Verdict=BLOCKED`；`Repair-TxnJournal4` 对 `BLOCKED` 行**只报告不写**（L351-354，注释明示"BLOCKED 一律不猜测修复"）→ `Code=REPAIR-BLOCKED`，`Ok=False`。
- 覆盖缺口：**无 `JOURNAL-UNPARSABLE` 故障注入**（`test_p1_v4.ps1` 无该用例）；`RESERVATION-UNPARSABLE`、`EVENT-UNPARSABLE` 同样无注入。
- 数据保护边界：现状策略是"截断即阻断"，安全但不可自动恢复；若批准"自动修复"，必须定义：如何在不猜测的前提下重建被截断行的语义（截断行不含 `id`/`txn` 时无法归属）、以及修复后的审计追加格式。
- 验收条件：注入"journal 末行截断""journal 中间行截断""reservations 末行截断"三类，各自断言 `VERDICT=BLOCKED` + `REPAIR-BLOCKED` + `事件/台账零新增`；策略若改，另附策略评审记录。
- 尚缺证据：三类截断注入、策略拍板。
- 下一步：先补注入（不改策略），再评审策略。

---

## 4 · N 项逐项复核（不降级）

| 编号 | 原始定义 | 当前实际状态 | 依赖 | 阻断原因 |
| --- | --- | --- | --- | --- |
| N-01 | 真实内核层 `ReleaseMutex` 失败 | 代码路径存在（`Invoke-TxnLog4` L520/523-527 追加 `+RELEASE-FAILED` 且 `Ok=False`；`Repair` L397/400/405 同口径），但只有 `$script:SimReleaseFail` 注入，**无真实内核失败** | 需能构造"句柄失效/所有权非本线程"场景 | 无法在单进程内自然复现 |
| N-02 | 台账前言是否必须逐条归属 | 代码口径：前言块 → `HEADER`（`Get-LedgerParse4` L175，`Header=$true`），计入 `Coverage.HeaderBlocks`，**不阻断**；`AllRecordsAccounted` 要求 `Blocks = RecordBlocks + HeaderBlocks` | 复核是否认可 | 口径属策略，非缺陷 |
| N-03 | 短号事务（<8 位十六进制） | 缺 `txn` 字段的记录判 `TXN-MISSING(...)`（L285），落入 `ADVISORY`（L297），**不阻断**；门槛未放宽 | 复核是否放宽 | 属策略 |
| N-04 | 跨进程并发隔离 | 候选 `Move/Repair` **无跨进程锁**（仅事务层有 Mutex），两进程同跑 `_quarantine` 无互斥 | 需双进程竞争注入 | 本轮未构造 |
| N-05 | 掉电/文件系统级持久化 | 只有进程强杀（`Kill()`）注入；`AppendAllText` 无 `FlushToDisk`，掉电后末行可能为半行 | 需 FS 层/断电模拟 | 本轮未构造 |
| N-06 | 超长台账性能 | 只在 ~1.6 MB 台账上验证正确性；无百万行基准 | 需大规模样本 | 本轮未构造 |

---

## 5 · 防护能力矩阵（ReadOnly / ACL / 提交标记 / 清理门禁）

| 机制 | 能防什么 | 不能防什么 | 依据 |
| --- | --- | --- | --- |
| `ReadOnly` 属性 | 误操作提示；部分工具链的"覆盖确认" | 删除（Windows 删除不看只读位）；内容覆盖；任何脚本化删除 | 8 件 guardtmp 与目标均 `ReadOnlyAttr=False` 且全部残留（`E_D_guardtmp.csv`） |
| 目录 `DENY (D,DC)` × youyou | youyou 的删除/改名（含 `Move-Item` 覆盖） | 内容覆盖（14/14 `inplace-truncate` 成功）；管理员/SYSTEM/其他 `Authenticated Users`；任何非 youyou 身份 | `E_C3/E_C5/E_G` |
| 文件级 DENY | 同上（本轮未见文件级 DENY 生效实例，`E_C2/E_C4` 未发现文件级 DENY 行） | 同上 | `E_C4_file_icacls.txt` |
| 提交标记（`-ConfirmToken`） | 误触（`QUARANTINE` / `DELETE` / `FsUnlock` 需显式令牌） | 有意调用；脚本内直接 `[IO.File]` 写入（`mem.ps1` 就是） | `ledger_guard.ps1`、`guard_v6.ps1` |
| 清理门禁（白名单） | `Remove-GuardItem` 只允许 `LedgerSnapshots` 与 `G22-443\tmp` | 白名单外任何删除路径；`mem.ps1` 的 `Truncate-File`/`Set-Content` 等 | `ledger_guard.ps1` |

**结论**：现有保护组合的定位是"**防误操作**"，不是"**防越权/防篡改**"。要成为边界，必须 B-01（身份分离）+ B-02（ACL 实测）先落地。

---

## 6 · 读者入口盘点结论（只盘点，未改正式路径）

- 调用关系主干（`B03_callers.csv` 66 条，摘）：`daily_maintenance.ps1 → server_health.ps1`；`g22_secrets.ps1 → g22_secrets_admin.ps1`；`run_backup.cmd → g22_db_backup.ps1`；`开服自检.ps1 / backup_db.ps1 / db_index_maintenance.ps1 / g22_db_backup.ps1 / g22_preflight_check.ps1 / mem_sample.ps1 → g22_secrets.ps1`。
- 命中清单三分类：**必须迁移 = 1**（`mem.ps1`）；**可保留 = 8**（读自身产物）；**尚不能判断 = 0**。
- 守卫侧：`ledger_guard.ps1`（3 处，OWNER）、`ledger_write.ps1`（GUARDED-CLIENT）已走守卫。
- LEGACY 调用 = 0（`legacy_calls_v4.csv`）。

---

## 7 · 状态机（as-built，供复核比对）

**事务状态机（候选）**：`RESERVED → EVENT-WRITTEN|EVENT-FAILED → LEDGER-WRITTEN|LEDGER-FAILED → VERIFIED|VERIFY-FAILED → (RESERVATION DONE) → DONE`；失败止于对应 `*-FAILED`，`DONE` 仅在 `VERIFIED` 且预留 `DONE` 之后追加（L486-503）。修复侧只允许 `REPAIRED → DONE(repaired)`，且不覆盖历史行。

**异常锁接管流程**：`WaitOne` 捕 `AbandonedMutexException` → `got=True, takenOver=True`（L425）→ 立即 `Repair-TxnJournal4 -AssumeLocked`（L431-434）→ 修复 `Ok=False` 则 `TAKEOVER-REPAIR-BLOCKED` 并**不分配新号**（L435-438）→ 否则继续 `ID→EVENT→LEDGER→VERIFY→RESDONE→JDONE`，结果码 `DONE-AFTER-TAKEOVER`（L503）。释放失败独立成码（L520-527）。

**隔离恢复状态机**：`RUN-BEGIN → ITEM-PLANNED* → PLAN-DONE → ITEM-MOVED* → RUN-MANIFEST-DONE → RUN-AUDIT-DONE`；恢复判定 `CONFLICT-BLOCKED / RECOVERY-BLOCKED / MANIFEST-TRUNCATED / MOVED-MANIFEST-INCOMPLETE / NOT-MOVED / MANIFEST-DONE-AUDIT-PENDING / COMPLETE`（L487-494），且"有问题绝不写完成"。

---

## 8 · 交付清单（本目录 `D:\G22_CENTER\07_Deploy\G22-444R-5\`）

| 文件 | 说明 |
| --- | --- |
| `G22-444R-5_REPORT.md` | 本报告 |
| `G22-444R-5_BLOCKER_MATRIX.csv` | 13 项矩阵（七字段 + 状态 + 风险） |
| `G22-444R-5_EVIDENCE_MANIFEST.csv` | 证据与交付件逐件 SHA256 |
| `G22-444R-5_ROLLBACK.md` | 回滚说明 |
| `G22-444R-5_CHECK.log` | 自检日志（断言数/失败数/exit code） |
| `evidence\`（26 件） | 只读快照：身份、账户、ACL 原文与平表、DENY 覆盖、guardtmp、正式路径、守卫日志、事务字段表、读者盘点、Git 三点（清单收录 25 件；`_EVIDENCE_SHA256.csv` 为自身哈希表，不重复收录） |
| `R5_acl_guardtmp.ps1` / `R5_b03_analyze.ps1` / `scan_r5.ps1` / `R5_finalize_evidence.ps1` / `R5_check.ps1` | 取证与自检脚本（全部只读，幂等） |

---

## 9 · 门禁说明

- 本卡未授权写台账/知识档案，故**未跑 `mem log/handoff`**，也未改动 `01_当前项目状态.md`、`events.jsonl`。
- R-4 的 `check.ps1`（101 断言）/`selfcheck.ps1`（9 断言）针对 R-4 包内容，本轮**未重跑**（会写入 R-4 目录），其 PASS 不构成本轮任何机制证据。
- 本轮自检为 `R5_check.ps1`：校验不变量（生产哈希与 BEFORE 全等、guardtmp 8 件不变且与目标同哈希、正式侧两册与隔离根仍不存在、本地 main 仍为 `43f0c6e`、13 项矩阵字段完整且无 PASS、证据逐件哈希可复算、交付件齐全），结果见 `G22-444R-5_CHECK.log`：**44 断言 / 0 失败 / 两轮复跑均 exit 0**。**该自检仅为交付一致性，不代替机制验收。**
- 清单自指处理：`G22-444R-5_CHECK.log` 与 `G22-444R-5_EVIDENCE_MANIFEST.csv` 不列入清单（否则哈希自相矛盾），已在 CHECK 中单列断言 `MANIFEST-no-self`。
- **Git：本轮未提交、未推送**（按卡片"未经额外授权不得提交或推送"）。只读核查结果：`local main = local HEAD = Gitea origin/main = GitHub github/main = 43f0c6e…`，工作区仅 1 个既存未跟踪文件（非本轮产出）。R-5 交付件目前**只在本地暂存目录**，等待复核通过并获授权后再入库/镜像。
- 首轮自检曾出现 2 项失败并已修正（记录在此以免复核误解）：① `DELIV-…EVIDENCE_MANIFEST.csv` 在清单生成前被断言存在；② `REPORT-no-passclaim` 断言词误命中报告中"任何'误删风险已解决'的说法都不成立"这句否定句，改为断言两类**正向宣称用语**（"阻断…清零"／"四项…解决"）不出现。

---

## 10 · 未验证项汇总与建议（不安排 G22-446）

- 必须在**同一授权窗口**内一起解决的（有共同前提）：B-01（管理员建身份）→ B-02（ACL 试验田六类操作）→ B-06（清理 8 个 guardtmp）→ B-04（正式 ACL 下的隔离可行性）。
- 可独立推进、不需新权限的：B-05 的 6 类失败注入、B-07 的 3 类截断注入（都在临时目录，用 R-4 候选代码即可补测）、N-04 的双进程竞争。
- 需策略拍板的：N-02（前言归属）、N-03（短号）、B-07（是否允许自动修复）。
- P0 级事实提醒：F1/F2 说明**即便候选事务层上线，日常台账写入仍走 `mem.ps1` 的无守卫路径**——B-03 是当前风险最高的单项。

**本轮到此停止，等待幽幽独立复核。未修改任何正式文件、ACL、读者入口，未部署。**
