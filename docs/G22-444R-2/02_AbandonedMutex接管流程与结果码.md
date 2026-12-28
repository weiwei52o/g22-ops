# G22-444R-2 · 02 · AbandonedMutexException 接管流程与结果码

## 1. 参考语义与 444R 的错误

.NET 文档语义：等待者收到 `AbandonedMutexException` 的**同时也已取得该 Mutex**，必须按"异常接管"处理，而不是当成未取锁。
444R 的实现把它与普通超时混在一个 `catch` 里，取锁失败与接管不可区分。

## 2. 本轮实测发现的第二层问题（关键证据）

PowerShell 调用 .NET 方法时，异常被包装为 `System.Management.Automation.MethodInvocationException`，
`catch [System.Threading.AbandonedMutexException]` **永远不命中**。

最小复现（`C:\Users\youyou\AppData\Local\Temp\dbg_aband.ps1` + `dbg_child.ps1`，子进程取锁后自 Kill）：

```
child exit=-1
caught: System.Management.Automation.MethodInvocationException
released
```

结论：判定必须沿 `InnerException` 链找 `AbandonedMutexException`。补正为：

```powershell
function Test-AbandonedErr { <# 沿 Exception/InnerException 链匹配 AbandonedMutexException #> }
try { $got = $mtx.WaitOne($LockTimeoutMs) }
catch { if (Test-AbandonedErr $_) { $got = $true; $takenOver = $true } else { $got = $false } }
```

## 3. 接管流程（先修复、后取号）

```
WaitOne
 ├─ true           → 正常路径
 ├─ Abandoned      → TakenOver=true（已持锁）
 │     └─ Repair-TxnJournal2 -AssumeLocked（不再二次取锁）
 │           ├─ 通过 → 继续取新号、写新事务
 │           └─ 阻断 → 返回 TAKEOVER-REPAIR-BLOCKED（不取号、不写）
 └─ 超时/其他异常  → LOCK-TIMEOUT（未持锁、不写）
```

释放：`finally` 中 `ReleaseMutex()`；失败则置 `ReleaseOk=false` 并在单一出口给 `Code` 追加 `+RELEASE-FAILED`。
单一出口改造原因：`finally` 内 `return` 无法把释放失败带回调用方，故改为 `$result` 变量 + 出口后追加。

## 4. 结果码分层（互不混淆）

| 码 | 含义 | 持锁 | 写事务 |
|---|---|---|---|
| `DONE` | 正常提交 | 是 | 是 |
| `DONE-AFTER-TAKEOVER` | 接管 abandoned 后提交 | 是（接管所得） | 是 |
| `LOCK-TIMEOUT` | 普通等待超时 | 否 | 否 |
| `TAKEOVER-REPAIR-BLOCKED` | 接管后修复被阻断 | 是 | **否** |
| `EVENT-FAILED` / `LEDGER-FAILED` / `VERIFY-FAILED` / `RESERVATION-DONE-FAILED` / `JOURNAL-DONE-FAILED` | 阶段失败 | 是 | 视阶段 |
| `... +RELEASE-FAILED` | 释放失败（叠加在所有码之后） | — | — |

## 5. 故障注入实测（证据：`evidence/p1_consistency_abandoned.csv` B 段）

| 用例 | 注入 | 期望 | 实测 |
|---|---|---|---|
| B1 | 子进程取锁后强制退出 | 下一进程 `DONE-AFTER-TAKEOVER`、TakenOver=True | 一致 |
| B2 | 持锁中在 RESERVED 后被 Kill | 接管先修复前一事务：事件/台账各 1、无重号 | prior=OK、event=1、ledger=1、新号≠旧号 |
| B3 | EVENT-WRITTEN 后被 Kill | 同上 | prior=OK、无重复 |
| B4 | LEDGER-WRITTEN 后被 Kill | 同上 | prior=OK、RsDone=1 |
| B5 | DONE 前被 Kill | 同上 | prior=OK、JournalLast=DONE |
| B6 | 持锁进程存活、等待 1.2s | `LOCK-TIMEOUT`、TakenOver=False、无事务 | 一致（与 B1 明确区分） |
| B7 | 接管后再跑第三次 | 事件/台账各 3、编号唯一、再修复 0 写入 | 一致 |

## 6. 必须记录的限制

- **释放失败路径（`+RELEASE-FAILED`）只完成代码实现与单一出口接线，未做故障注入**：本机无法在不破坏所有权的合法前提下稳定制造 `ReleaseMutex` 失败 → 标 **NOT TESTED**，不计 PASS。
- 跨机器/跨会话范围的同名互斥体行为未测试（本轮只在本机同一内核对象上验证）→ **BLOCKED**。
