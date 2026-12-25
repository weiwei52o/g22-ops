# G22-383 测试报告（D1/D2 最小补丁）

生成时间：2026-12-25 22:45
测试对象：`src\guard_block_v2.txt`（383 补丁核心）与 `payload\gm\*.aspx`（三页候选件）
对照组：`src\guard_block_382.txt`（379 现役核心，未打补丁）
测试目录：`<DEPLOY-ROOT>\G22-383\work\guardtest\_gmfail`（测试专用，非生产）
生产：**零写入**（生产三页哈希与部署前基线一致，见 §4）

---

## 1. 结论

| 项目 | 结果 |
|---|---|
| D1 独立测试（T12–T15） | **PASS 7/7** |
| D2 独立测试（T16–T20 + T18 提权 ACL） | **PASS 13/13** |
| 379 原 18 项回归（T1–T11） | **PASS 18/18** |
| v2 全量 | **35 PASS / 0 FAIL** |
| v1 对照（未打补丁） | 28 PASS / **7 FAIL**（缺陷被稳定复现） |
| 38 项候选包自检 `check_383.ps1` | **38/38 PASS，FAIL=0** |
| 沙箱 apply/rollback 演练 | **FAIL=0**（生产未触碰） |

---

## 2. D1：状态表 200 条上限修复

**缺陷**（G22-382B 登记）：`GmFailWrite` 用 `if (n >= GMFAIL_MAX_ENTRIES) break;` 按字典枚举顺序截断；新增 IP 因插入序靠后，满额后永远写不进去 → 该 IP 的失败计数与锁定无法持久化，等于对"新来源"永久放行。

**修复**：改为 `GmFailWrite(map, string keepKey)`，把待保留记录先收集进 `keep`，超过 200 时按"淘汰优先顺序"排序（空闲记录 → 锁定更旧 → 计数更少），按序淘汰 `over = keep.Count - 200` 条，且**跳过本次变更项 `keepKey`**，然后按序写盘。`state.tsv` 四字段（ip / fails / lockcount / until）与 tab 分隔、`\n` 结尾格式完全不变。

| 用例 | 场景 | v1（现役） | v2（补丁） |
|---|---|---|---|
| T8 | 常规写入不超 200 行 | PASS | PASS |
| T9 | 过期锁定记录被回收、正常计数保留 | PASS | PASS |
| T12 | 种子 200 条后新增第 201 个 IP | **FAIL**（在库=False） | PASS（在库=True，行数 200） |
| T13 | 满额下新 IP 连错 5 次仍触发锁定 | **FAIL**（级别=-1 余数=-1） | PASS（级别=1 余数=0） |
| T14 | 满额下有 1 条空闲记录时，淘汰应丢空闲、保留有效计数 | **FAIL**（空闲在库=True、新增在库=False） | PASS（空闲在库=False、新增在库=True、行数 200） |
| T15 | 190 条种子 + 10 线程 IPv4/IPv6 混合并发新增 | PASS（v1 此时未满额，未暴露） | PASS（缺失=0、行数 200、无 .tmp 残留） |

证据文件：`EVIDENCE\03-guardtest-v1.txt`（失败对照）、`EVIDENCE\03-guardtest-v2.txt`（修复后通过）。

---

## 3. D2：状态写失败必须 fail-closed

**缺陷**：`GmFailRegister` 里 `err = GmFailWrite(map); if (err.Length > 0) { err = "persist-" + err; }` —— 写盘失败只做字符串前缀，**照常返回不锁定**，保护机制静默降级；且 `GmFailLocked` 若读不到状态也无法区分"审计失败"与"持久化失败"。

**修复**：
1. 新增 gate：`gmFailPersistBadUntil` + `gmFailPersistBadWhy`；`GmFailRegister` 写失败时 `err = "persist-" + err` 并 `GmFailMarkPersistBad(err)`，同时把 `lockSec` 抬到至少 `GMFAIL_PERSIST_MIN`（=5 分钟）。
2. `GmFailLocked` 在回环豁免之后**先查 gate**：未过期则对**非回环来源**一律返回锁定（`why = "fail-persist:<原因>"`），回环始终放行（管理员恢复通道）。
3. `GmFailLocked` 读成功后再做 `GmFailWritable()` 可写性探测（60 秒缓存）：`state.tsv` 存在则以 `FileMode.Open, FileAccess.ReadWrite, FileShare.ReadWrite` 开一次即关；不存在则在目录写一个 `.g22wtest.<8hex>.tmp` 再删。失败则 `why = "fail-state-ro:<原因>"`、剩余 30 分钟锁定。
4. 审计前缀可区分：`corrupt:`（读坏）与 `persist-`（写坏）。

| 用例 | 场景 | v1（现役） | v2（补丁） |
|---|---|---|---|
| T4 | state.tsv 内容损坏 → fail-closed | PASS | PASS |
| T11 | 状态目录缺失 → fail-closed | PASS | PASS |
| T16 | state.tsv 被 `FileShare.Read` 独占占用，写/替换失败 | **FAIL×2**（lockSec=0、why 空） | PASS（`persist-write:IOException`、lockSec=300、其他来源 `fail-persist`） |
| T17 | state.tsv 设只读属性 | **FAIL×2**（persist 前缀有、但不锁定） | PASS（lockSec=300、其他来源 `fail-persist`） |
| T18 | 目录 Deny(W,D)（提权实跑） | —（未测，v1 无此能力） | **PASS 4/4**（`persist-write:UnauthorizedAccessException`、lockSec=300、其他来源 fail-closed、回环放行、ACL 已恢复） |
| T19 | 损坏 → fail-closed，修复为空文件后立即恢复 | PASS | PASS（前=True 后=False，计数恢复 fails=1） |
| T20 | 损坏走 `corrupt:`、写失败走 `persist-`，审计可区分 | PASS | PASS |

T18 执行方式：`run_d2_acl.ps1` 以管理员会话在**测试目录**上加 `icacls <dir> /deny "<用户>:(W,D)"`，用环境变量 `G22_GM_DIR` 指向该目录运行 `guardtest_383_v2.exe d2acl`，随后移除 Deny 条目并验证可写。证据：`EVIDENCE\04-d2-acl.txt`（含 ACL 前后对比与恢复校验）。

---

## 4. 回归与生产零写入

- **379 原 18 项回归**：T1 阈值 5、T2 退避 299/600/1200/1800/1799 秒、T3 成功清零、T4 损坏 fail-closed + 回环放行、T5 12 线程并发 2/2、T6 归一化 4 项、T7 回环不计数、T8 上限、T9 过期回收、T10 空文件、T11 目录缺失 —— **全部 PASS**，未因补丁产生回归。
- **生产零写入**：生产三页 SHA256 在测试前后均为 `1FB1F854…`、`6DC589E5…`、`081C776F…`（与 382 部署值一致），本轮未写生产任何文件、未启停 IIS、未回收应用池、未读写 `gm.pass`、未动 ACL/数据库。

---

## 5. 已识别但本轮不修的问题（供复核决策）

| 编号 | 描述 | 等级 | 说明 |
|---|---|---|---|
| R-383-1 | 写盘失败时 5 分钟内**全站非回环来源** GM 登录一律被拒（含合法管理员） | 可用性 | 这是 fail-closed 的必然代价；回环通道保留，管理员可在服务器本机进 GM 恢复 |
| R-383-2 | 可写性探测 60 秒缓存，最坏情况下最多 60 秒延迟发现"目录已恢复可写" | 低 | 缓存用于避免每次请求都开文件 |
| R-383-3 | `GmFailRead` 与 `GmFailWrite` 之间仍有毫秒级竞态窗口（先读后写，非事务） | 低 | 与 379 现役同源；本轮不扩大改动范围 |
