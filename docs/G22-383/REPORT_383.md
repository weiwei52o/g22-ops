# G22-383｜GM 登录保护 D1/D2 最小补丁（候选包，未部署）

- 执行时间：2026-12-25 22:20 – 22:50
- 授权依据：任务卡「G22-383｜GM 登录保护 D1/D2 最小补丁」；**仅本地文件与仓库修改**，不部署
- 交付目录：`<DEPLOY-ROOT>\G22-383\`
- 结论：**D1/D2 均已修复并以独立测试证据证明（v2 35/0，v1 对照 28/7），38 项自检全 PASS，沙箱 apply/rollback 演练 FAIL=0，生产零写入。停在待幽幽复核与部署授权。**

---

## 1. 修的是什么

两处缺陷来自 G22-382B 的只读审计（`ISSUES.md` D1/D2），均为 P3 但属"保护机制静默失效"类：

**D1｜状态表 200 条上限把新 IP 挡在门外**
原 `GmFailWrite(map)` 用 `if (n >= GMFAIL_MAX_ENTRIES) break;` 按字典枚举顺序截断。字典按插入序枚举，老 IP 永远在前，**满 200 条后新出现的来源永远写不进 state.tsv** → 它的失败计数与锁定无法持久化 → 相当于对"新来源"永久放行。清退也不区分有效记录与空闲记录，可能先丢掉正在计数的 IP。

**D2｜状态写失败不 fail-closed**
原 `GmFailRegister` 里 `err = GmFailWrite(map); if (err.Length > 0) { err = "persist-" + err; }` —— 写盘失败只加个字符串前缀，**照常返回不锁定**。若状态目录权限被改、文件被占用、磁盘异常，保护机制会静默降级为"不设防"，且审计里无法区分"读坏（corrupt）"与"写坏（persist）"。

## 2. 怎么改的（最小范围）

以 `src\guard_block_382.txt`（379 现役核心，8,120 字符，`FA5C6A5E…3475BC`）为基线，生成 `src\guard_block_v2.txt`（12,608 字符，`CC4C64C9…5CC81A`）：

- **D1**：`GmFailWrite(map)` → `GmFailWrite(map, string keepKey)`。先按原语义回收过期记录进 `keep`；`keep.Count > 200` 时按"淘汰优先顺序"排序（① 无计数且无锁定 → ② 锁定更旧 → ③ 计数更少），淘汰 `over = keep.Count - 200` 条并**跳过本次变更项 `keepKey`**，其余写盘。`state.tsv` 四字段与 `\t` / `\n` 格式一字未改。
- **D2**：新增 `GMFAIL_PERSIST_MIN = 5`、`gmFailPersistBadUntil`、`gmFailPersistBadWhy`、`gmFailProbeUntil`、`gmFailProbeOk`；`GmFailLocked` 在回环豁免之后先查 gate（非回环一律 `fail-persist:<原因>`），读成功后再做 `GmFailWritable()` 可写性探测（60 秒缓存，`fail-state-ro:<原因>` 锁 30 分钟）；`GmFailRegister` 写失败时标记 gate 并把 `lockSec` 抬到 ≥5 分钟。
- 回环（<LOOPBACK> / <LOOPBACK-V6>）**始终豁免**，保留管理员在服务器本机的恢复通道。

**逐行 DIFF**：`DIFF.txt`（unified diff）。核心块删除 **10 行 / 新增 101 行**，被删的 10 行全部落在 `GmFailWrite` 与被改写的那两行调用上，其它逻辑（阈值 5、退避 5/10/20/30 封顶 1800 秒、成功清零、原子替换、归一化、豁免）逐字未动。

## 3. 候选件

三页由 `build_383.ps1` 从**生产现役页**（只读读取）整块替换核心生成，并逐项断言（旧核心命中 1 次、新核心就位唯一、含 D2 常量与探测、`GmFailRegister` 传 `keepKey`、未新增 CRLF、BOM 与原件一致、体积增加、三页核心归一后逐字相同）：

| 页面 | 382 现役（部署前基线） | 383 候选 | 字节 |
|---|---|---|---|
| `default.aspx` | `1FB1F854…57695A` | `5FB3E284…96FE45` | 183,134 → 188,202 |
| `dl.aspx` | `6DC589E5…DCF016F5` | `7F25F14A…C1939CD` | 43,010 → 48,078 |
| `dlzip.aspx` | `081C776F…6CF58B` | `A170C51D…9AE6FD` | 20,239 → 25,307 |

> 注：v2 核心生成过程中修正过两处自身缺陷（比较器 lambda 形参 `a/b` 与外层 `StringBuilder b` 同域冲突 CS0136；`$host` 与 PowerShell 只读自动变量 `$Host` 冲突），均属候选包构建脚本问题，不涉及生产。

## 4. 测试证据（D1、D2 各自独立）

同一份 `work\_cc\test_main.cs` 分别链接 379 现役核心与 383 补丁核心编译成两个 exe，构成"打补丁前失败 / 打补丁后通过"对照：

- `guardtest_383_v1.exe`（现役核心）→ **28 PASS / 7 FAIL**：T12、T13、T14（D1 三项）+ T16×2、T17×2（D2 四项）稳定复现缺陷；
- `guardtest_383_v2.exe`（补丁核心）→ **35 PASS / 0 FAIL**：379 原 18 项回归全过 + D1 四项（T12–T15）+ D2 六项（T16–T20）；
- **T18 目录权限拒绝**：`run_d2_acl.ps1` 提权在测试目录加 `Deny(W,D)`，`G22_GM_DIR` 指向该目录跑 `exe d2acl` → 4/4 PASS（写失败有 `persist-write:UnauthorizedAccessException`、lockSec=300、其他来源 `fail-persist`、回环放行），随后移除 Deny 并验证可写，`T18 结论：PASS`。

详见 `TEST_REPORT.md`、`EVIDENCE\03-guardtest-v1.txt`、`EVIDENCE\03-guardtest-v2.txt`、`EVIDENCE\04-d2-acl.txt`。

## 5. 自检与沙箱

- `check_383.ps1`：**38 项全 PASS，FAIL=0**（候选件/哈希/基线副本/体积、CRLF 与 BOM 与基线一致、v2 核心唯一且旧核心清零、补丁语义 9 项、测试证据 4 项、DIFF 最小化），输出 `CHECK_383.txt`、`EVIDENCE\05-check383.txt`。
- `apply_383.ps1` / `rollback_383.ps1` 沙箱演练（`work\sandbox\gm\`，生产三页副本）：apply `-Commit` FAIL=0（写后哈希=候选、逐字节一致）、rollback `-Commit` FAIL=0（回滚后哈希=382 基线），同一时刻生产三页哈希未变。证据 `EVIDENCE\06-sandbox-apply-rollback.txt`。
  - `apply_383.ps1` 的应用池断言沿用 381R 回灌后的写法：`appcmd list app "mabinogi-web/" /text:applicationPool` + `applicationHost.config` 直读双印证，站点级 `applicationDefaults.applicationPool` 仅记录为 INFO（该节点恒空，是 379 原缺陷根因）。

## 6. 生产零写入声明

本轮**没有**：写生产页面/ACL/状态目录、启停或回收 IIS、读或改 `gm.pass`、动数据库与保护账号 1111、改白名单与认证方式、改 `state.tsv` 字段结构、部署 379/383、处理 NAS 与 GitHub 镜像网络配置。生产三页哈希在任务开始与结束时均为 382 现役值。

## 7. 需幽幽拍板的一项设计取舍

D2 采用"宁可拒绝不可放行"：**写盘失败后 5 分钟（`GMFAIL_PERSIST_MIN`）内，所有非回环来源的 GM 登录一律被拒**。代价是若状态目录恰好不可写，5 分钟内合法管理员也从外网进不了 GM（回环不受影响）。可选方案：

- **A（当前实现）**：固定 5 分钟全站 fail-closed；实现最简单，语义最强。
- **B**：只对"触发写失败的那个 IP + 其后新尝试"生效，其他来源不受影响；可用性更好，但攻击者可利用写失败窗口。
- **C**：把窗口缩短到 1 分钟并保留 30 分钟 `fail-state-ro` 只读锁。

不改也能部署（回环通道保底），但请确认 A 是否可接受。

## 8. 交付清单

- `REPORT_383.md`（本文件）、`TEST_REPORT.md`、`ROLLBACK_PLAN.md`、`DIFF.txt`
- `src\guard_block_382.txt`、`src\guard_block_v2.txt`、`make_v2_core.ps1`、`build_383.ps1`
- `payload\gm\{default,dl,dlzip}.aspx`、`work\*.BASE382`
- `apply_383.ps1`、`rollback_383.ps1`、`check_383.ps1`、`run_d2_acl.ps1`、`compile_tests.ps1`
- `work\_cc\test_main.cs`、`work\_cc\guard_host_v{1,2}.cs`、`work\bin\guardtest_383_v{1,2}.exe`
- `EVIDENCE\00-core-v2.txt`、`01-build.txt`、`02-compile.txt`、`03-guardtest-v{1,2}.txt`、`04-d2-acl.txt`、`05-check383.txt`、`06-sandbox-apply-rollback.txt`
- `CHECK_383.txt`、`CHECK_SELFCHECK.txt`、`SHA256SUMS.txt`、`GIT_STATUS.txt`

## 9. 状态

**待幽幽复核 → 授权后方可进入维护窗口部署（部署口径见 `ROLLBACK_PLAN.md` §5 验收清单）。** 本任务不含部署授权，已按要求停手。
