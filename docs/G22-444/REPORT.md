# G22-444 交付报告 · 原子写入与编号并发缺陷最小修复验证

- 任务性质：**只读检查 + 临时目录验证**（候选库 + 沙箱故障注入/并发测试）
- 执行环境：Windows 本机 `DESKTOP-IAI62H7`（`client:582478:4316053213289242`），非管理员；PowerShell 7.6.4（沙箱 runtime 内 `pwsh`）
- 交付根：`D:\G22_CENTER\07_Deploy\G22-444\`
- 结论状态：**候选态，等待幽幽复核**；未部署、未改正式脚本/ACL/台账、未安排 G22-445

## 1. 一句话结论

ACL 加锁（`DENY(D,DC)`）与"同身份原子替换"在 Windows 上**结构性互斥**，正式 `Write-GuardText` 因此 100% 走非原子就地写；编号分配则完全无跨进程互斥、且台账读写在并发下会 `IOException`。候选方案用「代际发布 + 提交标记 + 读者状态机」与「互斥事务取号 + 占号持久化 + 共享读写」分别补上，并在沙箱内实测：**误删保护 + 写入完整性 + 编号唯一性三件事可同时成立**（E2）；生产落地（E3）与"专用写身份"路线均未验证。

## 2. 缺陷清单（可定位）

| 编号 | 缺陷 | 位置 | 等级 |
| --- | --- | --- | --- |
| D1-1 | 原子替换失败后**退回就地截断写**且不区分原因 | `ledger_guard.ps1:100-105` | E1+E2 |
| D1-2 | 清理 tmp 的 `catch { }` **空吞异常** | `:102` | E1+E2 |
| D1-3 | `inplace-truncate` 只记日志、无强制分支 | `:105` 后 | E1 |
| D1-4 | 写后断言只查"存在且非空"，不比对哈希/字节 | `:106-108` | E1 |
| D1-5 | 备份只对源取哈希，**不校验备份件** | `:114-126` | E1 |
| D1-6 | 长度比对用字符数而非字节数 | `:98` | E1 |
| D1-7 | `Move -Force` 依赖目标 `DELETE` 权限，与 DENY 互斥 | `:99` | E2（矩阵实测） |
| D2-1 | `Get-NextId` 无锁，读 max 与写事件分离 | `mem.ps1:97-113` | E1+E2（3 进程三同号） |
| D2-3 | 只扫 `events.jsonl`，人工台账编号不可见 | 同上 | E1 |
| D2-5 | `AppendAllText` 默认 `Share.Read`，并发追加 `IOException` | `mem.ps1` 写链路 | E2（stderr 原文） |
| D2-6 | `Get-Content`/`ReadAllText` 默认不允许并发写，读也抛 | 取号扫描 | E2（stderr 原文） |
| D2-7 | 无占号中间态，崩溃即"号凭空消失" | 设计缺口 | E1 |

## 3. 修复设计（候选，未落地）

| 目标 | 方案 | 关键机制 |
| --- | --- | --- |
| 原子写 | 路线 A `atomic-replace`（无 DENY 环境）/ 路线 B `gen-publish`（DENY 环境） | A：tmp → 校验 → `Move -Force` → 成功后核验最终 SHA256；失败**不退回就地写**。B：互斥体取 6 位序号 → 新建 `.gNNNNNN.new`（只 Create）+ `Flush($true)` + 哈希校验 → 新建 `.gNNNNNN.ok`（JSON 提交标记）→ 提交后自检序号 |
| 读 | `Read-GuardText2` + 状态机 | `COMMITTED` / `MARKER-UNPARSABLE` / `MARKER-MISMATCH` / `ORPHAN-NO-DATA`；无合格代际退回读在世文件 |
| 备份 | `Backup-GuardTarget2` | 源与备份双向 SHA256 必须相等 |
| 清理 | `Remove-GuardGeneration -Keep N -ConfirmToken DELETE` | 尽力而为，失败记 `Warnings`，不影响已提交状态 |
| 编号 | `Get-NextId2` 四步事务 | 互斥 30 s → 扫**全部来源** → 追加 `RESERVED` 占号（Flush）→ 释放锁 → 写事件 → `DONE` |
| 崩溃恢复 | `Test-ReservationHealth` | `RESERVED` 无事件 → `LOST-RESERVATION`（不静默、不自动释放） |
| 并发读写 | `Add-TextAppend` / `Get-TextShared` | `FileShare.ReadWrite`(+`Delete`) + 退避重试 |

## 4. 测试结果（沙箱，全绿）

| 组 | 内容 | 结果 | 数据 |
| --- | --- | --- | --- |
| ACL 矩阵 | 5 场景 × 10 动作，每场景断言实际 DENY 掩码 | 5/5 `ScenarioValid=True` | `evidence\p0_acl_matrix.csv` |
| ACL 删除专项 | `Remove-Item` / `IO.Delete` / `File.Move` 改名 | 全 FAIL（无 DENY 对照全 OK） | `evidence\p0_acl_delete.csv` |
| 原子写故障注入 | T01–T07 | **PASS 7/7，exit 0** | `evidence\p0_faultinjection.csv` |
| 编号并发 | P1-T1–T7（含原算法对照组） | **PASS 7/7，exit 0** | `evidence\p1_concurrency.csv` |
| guardtmp 取证 | 8 件逐件哈希/时间/前缀计数 | 8/8 `COMPLETE-SAME-AS-TARGET` | `evidence\p2_guardtmp.csv` |

关键数字（CSV 原文，未经改写）：
- 原算法 3 进程：`dup=1`（`-006,-006,-006`）；修复算法 3/10/30 次：`dup=0`、`orphan=0`。
- DENY 下发布：`liveUnchanged=True`（在世文件零字节改动）、`committed=1`、读者取新内容。
- 强杀半写：`committed=0`、孤儿 `.new` 可枚举、读者仍读原内容。
- 清理失败：`warnCount=2`、不抛未捕获异常、最新代际不变。

## 5. 零写入自证

6 个生产哈希钉与 443R 收尾**逐一相同**（含 `events.jsonl` 4,338,858 B / 3,134 条）；ACL 仍 `(DENY)(D,DC)`；8 个 `.guardtmp` 数量与总量（7,774,745 B）不变；无任何游戏服务进程；未执行 `-FsUnlock`、未删 guardtmp、未碰 1111/123123、未做 DB 操作。明细见 `08_验收结论.md`。

## 6. 未验证 / 阻塞

| 项 | 状态 | 说明 |
| --- | --- | --- |
| 生产落地（E3） | NOT TESTED | 任务卡禁止部署 |
| 专用写身份（SYSTEM 任务）路线 | BLOCKED | 非管理员，无法建立 `schtasks /ru SYSTEM` |
| 01 / 知识档案 `.guardtmp` 时间异常原因 | BLOCKED | 缺调用序列日志 |
| 代际读者语义变更 | **待幽幽拍板**（R1） | 落地前必须决策，否则无法在 DENY 下取得原子写 |
| `.guardtmp` 清理窗口 | 待授权 | 需 `-FsUnlock`，本轮明令禁止 |

## 7. 门禁与提交回执

| 门禁 | 结果 | 证据文件 |
| --- | --- | --- |
| `check.ps1` | PASS（FAIL=0，exit 0），24 条断言 | `check_result.txt` |
| `selfcheck.ps1` | PASS（FAIL=0，exit 0），4 条断言 | `selfcheck_result.txt` |
| `mem check` | PASS（exit 0） | `mem_check_result.txt` |
| `mem selfcheck` | PASS（exit 0） | `mem_selfcheck_result.txt` |

Git（Gitea 权威 → GitHub 只读镜像）：

| 项 | 值 |
| --- | --- |
| 仓库 | `D:\G22_CENTER\04_Repository\g22-ops`（`07_Deploy\G22-444` → 仓库 `docs/G22-444/`） |
| 提交 | 见 §7.1 回填（`git rev-parse HEAD`） |
| Gitea main | 与本地 HEAD 相同（`ls-remote origin main` 核验） |
| GitHub main | 推完 Gitea 后约 40 s，`ls-remote --heads https://github.com/weiwei52o/g22-ops.git` 核验同 SHA |

### 7.1 提交回执（运行后回填）

| 提交 1（交付物） | `00aa2ad24c713b0588fe9d890ddcd86cd5792fee` `[G22-444] 原子写入与编号并发缺陷最小修复验证交付（候选库+故障注入7/7+并发7/7+guardtmp取证8/8）` |
| 提交 2（门禁与回执回填） | `7174e77ab44c97e5fd27926913554694429b7031`（本段回填文本随提交 3 入库，提交 3 SHA 见 `git log`） |

入库文件清单（`docs/G22-444/`，共 **34 个文件**：根目录 29 + `evidence\` 5；其中 `MANIFEST.csv` 收录 28 项，按设计排除四份 `*_result.txt`）：

- 文档 9 份：`REPORT.md`、`01`–`08`
- 候选库 2 份：`guard_v2.ps1`、`id_alloc.ps1`
- 测试/取证 7 份：`test_p0_faultinjection.ps1`、`test_p1_concurrency.ps1`、`child_pub.ps1`、`child_log.ps1`、`e_acl_matrix.ps1`、`e_acl_delete.ps1`、`p2_forensics.ps1`；过程脚本 2 份（`probe_s1.ps1`、`set_deny.ps1`，MANIFEST 标 `PROCESS-DO-NOT-CITE`）
- 证据 5 份：`evidence\p0_acl_matrix.csv`、`p0_acl_delete.csv`、`p0_faultinjection.csv`、`p1_concurrency.csv`、`p2_guardtmp.csv`
- 门禁 5 份：`gen_manifest.ps1`、`check.ps1`、`selfcheck.ps1`、`MANIFEST.csv`、`SHA256SUMS.txt` + 四份 `*_result.txt`

**未入库**：`sandbox\`（现场保留在 `D:\G22_CENTER\07_Deploy\G22-444\sandbox`，体积与 `.new/.ok` 实验件不入库）。

## 8. 复核请求（请幽幽裁决 5 项）

1. **R1 读者语义变更**：是否接受"读最新已提交代"替代"固定路径直读"？若不接受，则 DENY 下无原子写方案，只能走未验证的专用写身份路线。
2. **代际保留数**：建议 `-Keep 3`，是否同意（每文件最多 3 代 × 2 文件）。
3. **占号文件**：是否接受新增 `_registry\id_reservations.jsonl`（每年 <1 MB）。
4. **`.guardtmp` 清理窗口**：何时授权 `-FsUnlock` 清理这 8 个残留（清理前后需各取 8 目标 SHA256）。
5. **是否进入 G22-445 落地窗口**（本轮不安排，等裁决）。

## 9. 交付物清单

文档：`REPORT.md`（本文件）、`01`–`08` 共 8 份专题文档。
候选库：`guard_v2.ps1`（v2.0.0-candidate）、`id_alloc.ps1`。
测试与取证：`test_p0_faultinjection.ps1`、`test_p1_concurrency.ps1`、`child_pub.ps1`、`child_log.ps1`、`e_acl_matrix.ps1`、`e_acl_delete.ps1`、`p2_forensics.ps1`（`probe_s1.ps1`、`set_deny.ps1` 为过程脚本，**结论不可采信**）。
证据：`evidence\*.csv`（5 份）。
门禁：`gen_manifest.ps1`、`check.ps1`、`selfcheck.ps1`、`MANIFEST.csv`、`SHA256SUMS.txt`、四份 `*_result.txt`。
现场：`sandbox\p0`（T01–T07）、`sandbox\p1`（P1-T1–T7）及各自 `guard.log`。
