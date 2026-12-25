# G22-385R 双频道一致性确认、384 勘误与镜像恢复准备 —— 部署前候选包最终复核报告

- 任务：G22-385R｜授权决定 A 方案（ch1 + house 同时修）、暂不部署、批准修正 384 错误结论
- 依据版本：G22-385 候选包（Git `785ea06` 及其前序 `881201f` / `4239828`）
- 时间：2026-12-25 23:26–23:30
- **生产部署授权：无（用户明确"暂不授权"）**，全程未执行 `apply_385.ps1 -Mode Prod -Commit`，生产 4 文件零写入
- 未启停任何服务、未碰数据库与账号 1111、未改 G22-383、未顺手修其他缺失目标

---

## 一、A 方案范围确认

| 项 | 结论 |
|---|---|
| 批准范围 | ch1 + house 两频道，4 个文件、10 处引用修改 |
| 实际构建 | 4 个文件、10 处（`(3+2) × 2 频道`） |
| 是否超出 | **否**：变更行逐条断言"精确等于同一替换"且"仅涉及已批准的两条引用名"，`794003` 在候选内出现 **0** 次 |
| 是否改了第三处引用 | **否**；`puzzle_20201013_season`、§F 单点等一律未动 |

## 二、4 个候选文件最终 SHA256

| 频道 | 文件 | 候选 SHA256 | 大小 | 与登记值 |
|---|---|---|---|---|
| ch1 | `794013_Final.mint` | `B75DC240663AFF74F889CF24BE4C0B661E735F11F9A927BE99A8AC0208995E6C` | 26,004 B | 一致 |
| house | `794013_Final.mint` | `B75DC240663AFF74F889CF24BE4C0B661E735F11F9A927BE99A8AC0208995E6C` | 26,004 B | 一致 |
| ch1 | `780406_G22_Clue_Tracking_2.mint` | `318E44CD1A9FABCA2B0C5AB4617FFB5A836647CD05AA0A6DC69AE92C31651966` | 26,060 B | 一致 |
| house | `780406_G22_Clue_Tracking_2.mint` | `318E44CD1A9FABCA2B0C5AB4617FFB5A836647CD05AA0A6DC69AE92C31651966` | 26,060 B | 一致 |

**双频道逐字节一致**：两组候选件 base64 全等（26,004 / 26,004 与 26,060 / 26,060）；备份原件同样逐字节相同。

**生产基线（未变）**：`794013_Final.mint` = `AEC6C91D…`(26,052 B)、`780406_G22_Clue_Tracking_2.mint` = `FA0FDA59…`(26,056 B)，四份 mtime 仍为 `2019/08/23 14:06:28`。

## 三、10 处修改清单

| # | 频道 | 文件 | 行 | 原 → 新 |
|---|---|---|---|---|
| 1 | ch1 | `794013_Final.mint` | L79 | `794013_GhostAtCastle.mint::OnNpcDie` → `794013_Final.mint::OnNpcDie` |
| 2 | ch1 | `794013_Final.mint` | L125 | `794013_GhostAtCastle.mint::OnKillMonster` → `794013_Final.mint::OnKillMonster` |
| 3 | ch1 | `794013_Final.mint` | L129 | `794013_GhostAtCastle.mint::OnKillMonster2` → `794013_Final.mint::OnKillMonster2` |
| 4 | ch1 | `780406_G22_Clue_Tracking_2.mint` | L275 | `80406_G22_Clue_Tracking_2.mint::TracePlayer` → `780406_G22_Clue_Tracking_2.mint::TracePlayer` |
| 5 | ch1 | `780406_G22_Clue_Tracking_2.mint` | L329 | 同上 |
| 6 | house | `794013_Final.mint` | L79 | 同上（OnNpcDie） |
| 7 | house | `794013_Final.mint` | L125 | 同上（OnKillMonster） |
| 8 | house | `794013_Final.mint` | L129 | 同上（OnKillMonster2） |
| 9 | house | `780406_G22_Clue_Tracking_2.mint` | L275 | 同上（TracePlayer） |
| 10 | house | `780406_G22_Clue_Tracking_2.mint` | L329 | 同上（TracePlayer） |

行数不变（432 / 375）；除上述 10 行外无任何字符变化（行级白名单断言）。

## 四、函数定义与引用目标匹配

| 引用 | 目标文件 | 定义位置 | 结果 |
|---|---|---|---|
| `794013_Final.mint::OnNpcDie` | `794013_Final.mint` | L88 `server void OnNpcDie` | 匹配 |
| `…::OnKillMonster` | 同上 | L175 | 匹配 |
| `…::OnKillMonster2` | 同上 | L214 | 匹配 |
| `780406_…::TracePlayer` | `780406_G22_Clue_Tracking_2.mint` | L230 `server void TracePlayer` | 匹配 |

两个目标文件在 ch1 与 house **均真实存在**；`794013_Final.mint` L170 为原有正确自引用，与本次修改口径一致。

## 五、编码与 BOM

两个文件全程保持 **UTF-16LE + BOM（FF FE）**：备份件与候选件高字节非零比例 < 5%（ASCII 文本特征）、Unicode 解码→编码往返逐字节一致、BOM 未变、无 BOM 被改写或编码漂移。

## 六、候选包复核（76 → 74）

| 项 | 结果 |
|---|---|
| 扫描口径 | 与 384 census 一致（ch1 `db/local/script/locale`，跳 `.bak` 与 >60MB，候选内容覆盖扫描） |
| 候选前 | 文件 20,799 / 引用点 63,186 / 缺失目标 **76** |
| 候选后 | 文件 20,799 / 引用点 63,186 / 缺失目标 **74** |
| 消失目标 | `794013_ghostatcastle.mint`（3 次）、`80406_g22_clue_tracking_2.mint`（2 次） |
| 新增缺失 | **0** |
| 结论 | **PASS** |

## 七、回滚验证（沙箱，385R 复跑）

把候选件放回沙箱 → `rollback_385.ps1 -Mode Sandbox` → 4 文件全部还原为基线字节（`B75DC240→AEC6C91D`×2、`318E44CD→FA0FDA59`×2）。Prod 模式仍需显式 `-Commit`，且内置"当前哈希不符即拒绝操作"。

## 八、384 勘误（用户批准）

改动落点：`GAPS.md §E` 与 `ISSUES.md P2` **只追加勘误段**，原报告正文与表格一字未改。

| 文件 | 勘误前 SHA256（保留） | 勘误后 SHA256 | 追加块 | "切除后重拼"是否等于原哈希 |
|---|---|---|---|---|
| `GAPS.md` | `BED221B6…11B56A1AAE3` | `1E65C9C427DDF602DD091543B41918464D35488BFBD9FD441AFE2598F08A0530` | L60–L67（8 行） | **是** |
| `ISSUES.md` | `741093C9…B08CEBA4F` | `AAC857D849006CCF04181BADBB09543E30F8F10E2A29915C9715A402AF87E893` | L22–L32（11 行） | **是** |
| `ERRATA_385R.md` | 新建 | `C164E04B3FC01DC02B480F0C87A645223375EFD550B51ACEE69DE1D44AD86D6B` | — | — |
| `REPORT_384.md` | `17C68EF7…57B5E19` | **未改动，哈希不变** | — | — |

勘误内容：**撤销**"`794013_ghostatcastle.mint` → `794003_GhostAtCastle.mint`"；**正确目标 = `794013_Final.mint` 自身**；依据为三函数实际定义（L88/L175/L214）与现有正确自引用（L170），并给出 `794003` 不定义 `OnNpcDie` 的反证。P2-7 及其余结论不变，P2 计数仍为 8。

机器证明方法与输出：`EVIDENCE\07-errata-384.txt`（按行切除勘误块后以 LF 重拼，SHA256 与原登记值逐字节相等）。

**历史证据保留**：384 的 `SHA256SUMS.txt` 不重算、不改写，仍对应勘误前版本；勘误后哈希以 `ERRATA_385R.md` 为准。

## 九、双检

- `check` **PASS**（事件流可解析、指纹全量一致）
- `selfcheck` **PASS**（版本 2.3.8 / 封条 / 调度器 / 基线 / 镜像 / 台账编号 / 交接顺序 / 架构与 Git 条款全部命中）

## 十、Git 与镜像状态（如实）

- 本轮只允许普通提交，无 force，未改 GitHub PAT。
- **GitHub 镜像仍为 BLOCKED**：`https://github.com/weiwei52o/g22-ops.git` 推送失败，`last_error = …fatal: Authentication failed…`；GitHub 端仍停在 `fe05849`。**不描述为同步成功**，等用户维护 PAT 后再同步。
- 具体三端 HEAD 与本地/Gitea 一致性见 `GIT_STATUS.txt`。

## 十一、结论

候选包 **PASS，可进入部署授权等待**；本轮**未部署**。唯一阻塞项是用户的部署授权与 GitHub PAT，二者均不在助手职权内。

---

## 附注（本轮扫描发现、未处理，仅报告）

按 385R 范围扫描仓库 `docs\` 时发现：**历史任务文档中存在大量未脱敏的绝对路径与内网 IP**（如 `docs\G22-373\EVIDENCE\*.txt`、`docs\G22-374\EVIDENCE\*`、`docs\G22-384\GIT_STATUS.txt` L21 的 `<CENTER>` 等），属既有历史遗留，不是本轮引入。

- 本轮**未修改**任何历史文档（超出 385R「不得扩大修改范围」授权）。
- 本轮新增/更新的 8 份入库文件已全部脱敏，扫描自身 0 命中。
- 建议：登记为独立任务（如 G22-386「docs 历史脱敏普查」），按文件清单分批替换为 `<CENTER>/<G20S2>/<GITEA>/<HOST>/<USER>` 占位符，再复核。