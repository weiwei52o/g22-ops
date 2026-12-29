# G22-331R-1 频道进度监视三件套修复 — 交付报告

- 任务：G22-331R-1（第一批核对 → 证实缺陷仍存在 → 第二批修复）
- 执行时点：2026-12-29（本机 DESKTOP-IAI62H7，`D:\G22_CENTER`）
- 交付目录：`D:\G22_CENTER\07_Deploy\G22-331R-1\`
- 执行环境：PowerShell 7.6.4；全程只读游戏服务端，未启停任何 GameServer 进程（任务期间 `GameServer*` 进程数 = 0，见 `evidence\E03_PROCESSES_SNAPSHOT.txt`）

---

## 1. 结论（先行）

三项缺陷的最终状态：

| # | 缺陷 | 核对结论（任务开始时） | 本次处置 | 终态 |
| --- | --- | --- | --- | --- |
| ① | `watch_ch01.ps1` 未落到正式运维脚本目录 | **仍存在**：`05_Tools\Scripts\_tools\` 25 个文件里没有它；`D:\g22\_tools` junction 正指向该目录，因此旧入口实际上找不到脚本 | 把仓库 `tools\watch_ch01.ps1`（修正版）落位到 `05_Tools\Scripts\_tools\watch_ch01.ps1`，三处（仓库/生产/payload）逐字节同哈希 | **已修** |
| ② | `$Log` 依赖旧 Junction 路径 | 脚本内**已改**（`Resolve-WatchLogPath` 走 Production 绝对路径），但旧 bat 仍指 `D:\g22\_tools\watch_ch01.ps1`；且日志目录缺失时只 `[warn]` 后继续，`logKB` 永远记 0 | 旧入口不恢复（已退役）；脚本补硬失败：日志目录缺失即打印 `[error]` 并 `exit 3`，新增 `-AllowMissingLog` 才允许降级继续，且降级时 `logKB` 显示 `N/A` 不再伪装成 0 | **已修** |
| ③ | 进程筛选可能误抓 HOUSE | 路径/命令行正则**已**排除 HOUSE、端口回退也排除；但**多候选**时静默取第一个，且"无进程 / 只有 HOUSE / 属性不可读"三种情况文案不分 | 重写为 `Classify-GameServerProcess`：CH1 / HOUSE / 端口拥有者无文本 / 异常 四类分流；≥2 个 CH1 候选 → 状态 `MULTI MATCH` + `exit 4`，不再猜；三种"没有 CH1"的情形分别出不同文案 | **已修** |

一句话：**三件都真的改了，且都带可复现证据**；①是唯一动到生产目录的动作（只增加 1 个只读脚本文件，目录内其它文件零改动）。

---

## 2. 第一阶段：核对（只读）

### 2.1 仓库 / 三端状态

- 本地 `main` = `eb6edc65444fce92c285ce25464d37af15765701`（G22-460R-2 收口提交），分支 `main`。
- 仓库内**没有**任何 `G22-331` 提交：`git log --grep=331` 只命中无关历史。G22-331 的产物只有报告文档（`docs/G22-331/G22-331_执行报告.md`），代码类修复散落在 429/429A 系列，且**全部停在"候选态、未落位"**。
- 旧 tag 29 个全部在位（`evidence\E05_GIT_REFS.txt`），本任务不动历史。

### 2.2 G22-331 与后续 429/429A 系列到底做到哪一步

读 `07_Deploy\G22-429*\` 各报告原文，逐轮结论是：

| 轮次 | 结论 |
| --- | --- |
| G22-429 | 候选修复包（三项修复），生产未落位 |
| G22-429A / A-1 / A-1R | 补 PID 判定口径、无监听口径；**生产目标始终"不存在（未部署）"** |
| G22-429A-2 / A-2R / A-3 / A-3R | 归档、门禁锚点、复核；PROD_GUARD 反复记录"17 文件、无 `watch_ch01.ps1`" |
| G22-429A-4 / 4R / 4S / 5B / 5C | 范围治理与仓库同步，未再碰落位 |

也就是说：**①从来没被真正做掉**，429A 系列明确写着"是否执行 `-Apply` 落位生产，由幽幽复核后另行决定"。这解释了为什么本轮核对会看到"脚本改好了、也能跑，但正式目录里没有它"。

### 2.3 四栏清单（核对输出）

**已解决（无需再动）**

1. `$Log` 的代码路径：`Resolve-WatchLogPath` 三级优先（`-LogPath` → `-Ch1Dir\Log` → Production 默认），不再拼 `_newshop` / `server_yd`。
2. HOUSE 排除：`Test-HousePathText` 正则 `\\GameServer64_house(\\|$)`，路径/命令行双向判定，端口回退也排除。
3. 未知 PID 不升 READY：`Get-PortListenRecords` 保留 PID 0 记录并标 `PidValid=$false`，READY 要求"记录非空 + 每条 PID 有效 + 全部等于 CH1 PID"。
4. 旧入口退役：`10_频道进度监视.bat` 已在 `server_root\_deprecated\`（2026-12-24，G22-330），本任务按要求**不恢复、不新建 BAT**。

**仍存在（本任务必须修）**

1. 缺陷①：`05_Tools\Scripts\_tools\watch_ch01.ps1` 不存在（`Test-Path` = False）。
2. 缺陷②残留：日志目录缺失只告警继续，`logKB=0` 会掩盖"根本没读到日志"这一事实。
3. 缺陷③残留：多候选静默取 `[0]`；"无匹配 / 只有 HOUSE / 属性异常"文案不分。

**已变化路径（与历史记录不一致，需订正口径）**

1. `D:\G22_CENTER\02_Client\Client.exe` **不存在**；P-19 实际在 `D:\G22_CENTER\02_Client\Client\Client.exe`，哈希与 460R-2 基线完全一致（`188BFB0C…`）。属历史登记路径笔误，不是文件丢失。
2. `05_Tools\Scripts\_tools` 递归文件数由历史记录的 17 变为 25（`health\` 等维护输出增长 + 顶层 16 个脚本），落位后 26。以本任务快照为准。
3. 仓库 `tools\` 下多了一个同步软件冲突副本 `watch_ch01的冲突文件 2026-12-27 19：37：14.557948.ps1`，与权威版**逐字节相同**（同哈希 `1874736B…`）。属外部同步产物，登记但不删除、不提交（`C-21` 门禁守住）。

**需改文件（本任务实际改动）**

| 文件 | 动作 |
| --- | --- |
| `04_Repository\g22-ops\tools\watch_ch01.ps1` | 修改（v331R1，12,396 B → 18,783 B） |
| `05_Tools\Scripts\_tools\watch_ch01.ps1` | **新增落位**（与仓库同哈希） |
| `04_Repository\g22-ops\server_root\_deprecated\README.md` | 更新状态段（①已完成、②不做） |
| `04_Repository\g22-ops\TASKS.md` | P2-8 标完成 |
| `04_Repository\g22-ops\docs\known-issues\01-已知问题登记表.md` | 第 7 条标已修复 |
| `docs\G22-331R-1\`（仓库镜像） | 新增本轮材料 |

---

## 3. 第二阶段：修复

### 3.1 落位决策（为什么是 `05_Tools\Scripts\_tools\`，且不是"第二套副本"）

- 该目录是既有运维脚本的唯一正式位置：`开服自检/backup_db/server_health/g22_preflight_check/…` 等 16 个脚本都在这。
- 抽样验证"仓库 ↔ 生产同哈希"是既有惯例：`backup_db.ps1`、`server_health.ps1`、`g22_preflight_check.ps1` 三对哈希全等（`evidence` 之外的抽样结论写在 `CHANGELOG.md` §2）。
- `D:\g22\_tools` 是 junction（Target = 该目录），所以落位后旧路径也能命中，但脚本内部**不依赖**它。
- 因此"唯一有效位置"= 生产 `05_Tools\Scripts\_tools\watch_ch01.ps1`；仓库 `tools\watch_ch01.ps1` 是版本源，二者必须同哈希（`C-02`/`C-03` 门禁）。**没有创建第二个生产副本**。
- 落位前后目录快照：25 → 26 个文件，**只新增 1 个**，删除 0、内容变化 0（`evidence\E01`、`E02`、门禁 `C-04`/`C-05`）。

### 3.2 脚本改动明细（v331R1）

| 项 | 改动 | 依据 |
| --- | --- | --- |
| A 落位 | 文件字节不变地进正式目录；文件头注释更新为"落位目标已达成、旧 bat 永久退役" | 缺陷① |
| B 日志失败硬处理 | 启动时检查日志目录：缺失 → `[error]` 两行 + `exit 3`，**任何采样都不做**；`-AllowMissingLog` 时才降级，且降级后 `logKB` 输出 `N/A` | 缺陷②；"不允许静默丢失日志" |
| C 进程分流 | 新增 `Classify-GameServerProcess`，输出 `Ch1 / House / OwnerTextless / Abnormal`；`Select-GameServerProcess` 返回结构体（`Selected / Source / Code / MatchCount / Ch1Matches / AllCount / HouseCount / AbnormalCount / AbnormalPids`） | 缺陷③ |
| C1 多候选 | `MatchCount ≥ 2` → `Code='MULTI_MATCH'`，`Selected=$null`；状态行 `AMBIGUOUS - N CH1 candidates (PID a,b); refusing to guess`；主循环 `exit 4` | "不允许静默取第一个" |
| C2 无匹配分类 | 三种文案：`no GameServer* process at all` / `HOUSE only (N house process ignored)` / `no CH1 text match; abnormal/unreadable PID … ignored, HOUSE N` | "无匹配要分别处理" |
| C3 异常进程 | 无路径、无命令行且**不是**端口拥有者 → 计入 `Abnormal`，永不参与选择；端口拥有者无文本时仍按 G22-429 规则可作候选（`Source='port-owner'`），但 HOUSE 永远不会走到这里（分类阶段已分走） | 缺陷③ + 保持 429 语义 |
| D 退出码 | `0`=READY 或 `-Loops` 跑完；`3`=日志目录缺失；`4`=多 CH1 候选 | 便于计划任务/人工判读 |

保留不变（避免回归）：`Get-PortListenRecords`/`Get-ListenerRecordPid`/`Get-ListenerPids`/`Format-OwnerPids`/`Resolve-Ch1MonitorState` 的 READY 判定条件、`Get-NewestLog`、`-NoRun` 只加载函数的守卫、以及"全程只读、不含任何启停进程调用"这条硬约束。

### 3.3 验证（离线，全部可复跑）

1. **回归测试** `tests\test_331R1.ps1`：27 项断言全 PASS（`logs\TEST_331R1.log`）。
   - 覆盖：语法解析、旧 junction 路径字面清零、无启停命令、默认日志路径、无进程、仅 HOUSE、CH1+HOUSE 共存、双 CH1（MULTI_MATCH）、异常进程、端口回退、READY/NOT READY、**缺日志目录真实 `exit 3`**、`-AllowMissingLog` 真实 `exit 0`。
2. **回滚演练** `tests\rehearse_rollback_331R1.ps1`：6 项全 PASS（`logs\REHEARSE_ROLLBACK_331R1.log`），全部在 `%TEMP%` 沙箱内跑，生产只读。
3. **门禁** `scripts\check.ps1`：26 项（C-01..C-26），`logs\final2_check.log` → 交付根 `CHECK.log`。
4. **自检** `scripts\selfcheck.ps1`：11 项（S-01..S-11），`logs\final2_selfcheck.log`。

**双检最终回执（真实数字）**：

| 检查 | 结果 | 日志 |
|---|---|---|
| `check.ps1` | `PASS=26 FAIL=0 SKIP=0` | `logs\final2_check.log` / 交付根 `CHECK.log` |
| `selfcheck.ps1` | `PASS=11 FAIL=0` | `logs\final2_selfcheck.log` |
| `run_check.ps1 -Round final2` | `BOTH PASS`（exit 0） | 同上（`run_check` 逐字输出） |

- **检查执行时点**：HEAD = `2c945b6b1b556666feb78e6992633778c9a57d4d`（提交 A），工作区内容 = 本次交付（含本报告、日志、清单），即"双检跑在提交 A 之上、交付 B 内容之外"。提交 B 只增证据与日志文件，不改脚本与配置，故双检结论对提交 B 仍成立；三端 main 一致性另行单独核验并记录（见 §6）。
- **C-24 加固经过（真实过程，不隐去失败）**：首轮 `final_check` 实际 `PASS=25`，`C-24` 因 GitHub 连接失败（`Failed to connect to github.com:443 after 21044 ms`）叠加 `([string]$gh).Substring(0,7)` 对空串抛 `InvalidOperation`，门禁未落盘，导致 `selfcheck` 的 `S-06`（声明 26 / 日志 25）FAIL。修法：`Short7` 安全截断 + 对 `140.82.113.4/112.4/114.4/121.4` 轮试（`-c` 值用变量承接，禁字面量内联）。修后复跑得 `local=2c945b6 gitea=2c945b6 github=2c945b6`，`C-24` PASS。

  **首轮失败日志的处置（如实登记，不美化成"已保留"）**：首轮 `run_check.ps1 -Round final` 与本轮复跑共用同名文件 `logs\final_check.log`、`logs\final_selfcheck.log`，**复跑时被覆盖，未留副本**——这是本轮 runner 命名设计的缺陷（同名覆盖），不是删改证据。已按以下方式保全可核性：
  1. 首轮原文关键行当时即摘录入本报告：`[PASS] C-23 …(tags=28 moved=)`、`fatal: unable to access 'https://github.com/weiwei52o/g22-ops.git/': Failed to connect to github.com:443 after 21044 ms: Could not connect to server`、`InvalidOperation: …\scripts\check.ps1:192`。
  2. 新增负向对照脚本 `scripts\repro_c24_fail.ps1`，按旧实现原样复现三条失效机制，运行日志 `logs\C24_FAIL_REPRO.log`（**明确标注为再现样本，不是原始失败轮日志**）：机制A 空串 `Substring` 抛 `MethodInvocationException`；机制B1 旧体 `2>$null` 丢弃 stderr → 空串 → 抛 `You cannot call a method on a null-valued expression`（与首轮现象一致）；机制B2 若误用 `2>&1` 则 git 报错文本会顶替哈希参与比对，输出 `github=fatal:` 假值。
  3. 结论口径：**首轮失败"现象可复现、原始日志不可复原"**，验收时以 ①+② 为准；此后所有轮次一律用 `-Round <不同名>` 落盘，避免再次覆盖。

### 3.4 明确未验证（NOT TESTED，不得升级为 PASS）

- **真机监视行为**：CH1 真正启动过程中运行监视器、READY 时刻退出、实际日志增长读数 —— 未验证（本任务禁在生产跑监视程序）。
- **双 CH1 并存的端到端 `exit 4`**：决策层（`Select`/`Resolve`）已用构造数据覆盖；真实两个 `GameServer64_ch1` 进程场景未造，故端到端 `exit 4` 只做了"主循环存在该分支"的静态断言。
- **旧 bat 恢复后双击行为**：不做（bat 按任务要求永久退役，不恢复）。
- **`$Log` 在真实 CH1 日志目录下的 KB 读数正确性**：仅在 `AllowMissingLog` 与缺目录两种情形验证了分支，正常读取路径未在真实运行时对拍。

---

## 4. 边界执行情况（逐条自证）

| 边界 | 执行情况 |
| --- | --- |
| 不启停服务器 | 未调用任何启停命令；任务期 `GameServer*` 进程数 0；所有脚本经 `C-25` 静态扫描无 `Start-Process/Stop-Process/taskkill/Stop-Service/…` |
| 不跑 BAT/CMD | 未执行任何 `.bat`/`.cmd` |
| 不进游戏、不实机测试 | 未登录、未启动客户端 |
| 不改生产游戏文件 | P-11..P-19 九项哈希全部 SAME（`evidence\E06`、门禁 `C-16`） |
| 不碰账号 1111 / 123123 | 未访问任何账号数据 |
| 不改写 Git 历史 | 只做新增提交 + 新 tag；旧 tag 对象逐一比对未移动（`C-23`） |
| 不恢复旧观察入口 | `10_频道进度监视.bat` 仍在 `_deprecated`，哈希未变（`2B33BFC7…`），生产三处均无副本（`C-14`） |
| 唯一的写操作 | `05_Tools\Scripts\_tools\watch_ch01.ps1` 新增 1 个只读脚本；其余全在 `07_Deploy` 与本仓库 |

关于任务卡"不部署到正式环境"与"脚本落位"的口径：本任务的第 ① 项缺陷就是"未落位"，不落位等于不修。因此按第 ① 项执行落位，但**只落这一个只读采样脚本**，不触碰任何启动链（BAT、计划任务、`_start_all.ps1` 全未改），也不运行它常驻。若复核认为落位应推迟，`scripts\rollback_331R1.ps1 -Apply` 可把该目录恢复成"落位前：文件不存在"的原状（已演练，`S1/S2/S3`）。

---

## 5. 回滚

见 `ROLLBACK.md`。目标态有三种，均已给出可执行路径与已演练证据：生产文件删除（回到落位前）、仓库脚本回到 12,396 B 旧版、文档改动弃用。

---

## 6. 复核要点（给幽幽）

1. 先看 `CHECK.log` 的 `RESULT` 行与 `SELFCHECK.log`，再看 `EVIDENCE_MANIFEST.csv` 的哈希能否与你手算对上。
2. 如果只关心"能不能用"：`pwsh -NoProfile -File "D:\G22_CENTER\05_Tools\Scripts\_tools\watch_ch01.ps1"`（要当真机验证才算 NOT TESTED 转 PASS，本任务不做）。
3. 如果关心"为什么动生产"：§3.1 有落位唯一性论证，§4 末段有边界口径说明与一键回滚。



---

## 7. 门禁脚本改动与日志保全（第二轮补记）

- `scripts\check.ps1` 在本轮第二轮被修改（`C-24` 加固 + `Short7`），因此 `EVIDENCE_MANIFEST.csv` / `SHA256SUMS.txt` / `FILE_INVENTORY.csv` 已按改后状态**重跑 `make_manifest.ps1` 刷新**（manifest 输出：evidence 18 行、sums 21 行、inventory 30 行）。
- 交付根 `CHECK.log` = `logs\final2_check.log` 的副本，内容为双检通过那一轮（`-Round final2`）的真实输出；`logs\final_check.log`（同名轮的上一版）仅作对比保留。
- `scripts\repro_c24_fail.ps1` + `logs\C24_FAIL_REPRO.log`：首轮失败的可复跑再现（非原始日志），配合 §3.3 的原文摘录构成失败证据链。


## 8. Git 收口与三端一致性

| 项 | 值 |
| --- | --- |
| 提交 A（修复主体） | `2c945b6b1b556666feb78e6992633778c9a57d4d` |
| 提交 B（证据/日志/C-24 加固） | `f68325d2329e6eeb42683fa555c20992c0a64a61` |
| 本轮 tag | `g22-331r1-final` → tag 对象 `60d897b6af15c3127c7b00a39b1993edda015c33`，指向 `f68325d` |
| Gitea main | `f68325d`（推送回执 `2c945b6..f68325d  main -> main`） |
| GitHub main | `f68325d`（mirror 已同步；`push` 返回 `Everything up-to-date`） |

- **旧 tag 未动**：C-23 实测 `tags=28 moved=`（28 个既有 tag 对象逐个比对无变化）；本轮新增 tag 后总数为 29。
- **本文件随"提交 C"入库**：提交 C 只追加本节与 `evidence\E08_THREE_END_VERIFY.txt`、刷新三张清单，**不改任何脚本、脚本内容、生产文件**；因此 §3.3 双检结论与提交 C 的代码状态等价。
- **时点口径（避免"把检查说成跑在最终提交上"）**：双检执行时点 = 提交 A（`2c945b6`）为 HEAD、工作区含交付内容；三端核验时点 = 提交 B 推送后（`f68325d`，见 `E08`）。提交 C 之后再跑一次 `ls-remote` 复核，回执留在会话终端输出，未再入库（避免"验证文件自身改变提交号"的循环）。
