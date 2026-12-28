# 02 · Mutex 单一出口与释放失败矩阵（G22-444R-3 P1-2）

## 1. 阻断问题

`txn_lib2.ps1` 里 `Invoke-TxnLog2` 与 `Repair-TxnJournal2` 都曾用 `finally { ReleaseMutex }` + 提前 `return`：

- `return` 发生在 `try` 内部时，`finally` 会执行，但**紧随 `finally` 之后用于“把释放失败写进结果码”的代码不会执行**；
- 结果对象在 `return` 时已构造完毕，`ReleaseOk=$true` 被写死，`ReleaseMutex` 抛异常只体现在 `finally` 的吞掉里；
- `Repair-TxnJournal2` 用 `try/finally` + 直接 `return`，连结果对象都没有统一出口。

结论：**释放失败对调用方完全不可见**，`DONE` 与 `DONE-AFTER-TAKEOVER` 可能在不持有/未释放的情况下被报出。

## 2. 补正设计

### 2.1 单一出口结构（`Invoke-TxnLog3`）

```powershell
$result = [pscustomobject]@{ Ok=$false; Code='UNSET'; Id=''; Txn=$txn; TakenOver=$false; ReleaseOk=$true; Stage='LOCK' }
try {
    <获取锁 / 接管判断 / ID / 预留 / 事件 / 台账 / 校验 / 预留DONE / journal DONE>
    每条分支只设置 $result.Code / $result.Stage，绝不 return
} catch { $result.Code='UNEXPECTED-ERROR' }
finally { if ($mtx) { if ($got) { try { ReleaseMutex } catch { $releaseFail=$true } }; $mtx.Dispose() } }
if ($script:SimReleaseFail) { $releaseFail = $true }        # 测试缝，仅测试置位
if ($releaseFail) { $result.ReleaseOk=$false; $result.Ok=$false; $result.Code="$($result.Code)+RELEASE-FAILED" }
return $result
```

要点：

1. **所有**提前返回改为设置状态，函数只有一个 `return`；
2. `finally` 只负责释放与记录 `$releaseFail`，不构造结果；
3. 释放失败在出口之后追加 `+RELEASE-FAILED` 并把 `Ok` 置 false —— 与 `DONE` 互斥；
4. `Repair-TxnJournal3` 同构，且 `-AssumeLocked` 调用（接管内部复用）不参与释放失败判定：`if ($mtx -and $script:SimReleaseFail)`，因为该调用根本没有持有锁。

### 2.2 AbandonedMutexException 语义

.NET 文档（https://learn.microsoft.com/en-us/dotnet/standard/threading/mutexes）规定：等待者收到 `AbandonedMutexException` 时**已经取得该 Mutex**。因此：

- `catch [System.Threading.AbandonedMutexException]` 在 PowerShell 里永不命中 —— .NET 阻塞方法被包成 `System.Management.Automation.MethodInvocationException`，实测 B03 打印 `wait threw: ...MethodInvocationException abandoned=True`；
- 判据必须沿 `Exception.InnerException` 链匹配，实现 `Test-AbandonedErr`；
- 判定为 abandoned 时置 `$got=$true; $takenOver=$true`，**不是**“未取得锁”；
- 接管后先跑 `Repair-TxnJournal3 -AssumeLocked`（盘点 + 修复），再决定继续/阻断；
- 未完成事务未核验前绝不分配新编号（B05 断言 `Id` 为空、events 零新增）。

### 2.3 释放结果矩阵（全部退出路径）

| # | 路径 | 是否持锁 | 释放动作 | `ReleaseOk` | 结果码 | 用例 |
|---|---|---|---|---|---|---|
| 1 | 正常拿到锁并提交 | 是 | ReleaseMutex 成功 | true | `DONE` | B01 |
| 2 | 等待超时 | 否 | 不释放 | true | `LOCK-TIMEOUT` | B02 |
| 3 | abandoned 接管后正常提交 | 是（接管） | 成功 | true | `DONE-AFTER-TAKEOVER` | B03 |
| 4 | abandoned 接管 + 待补 RESERVED | 是（接管） | 成功 | true | `DONE-AFTER-TAKEOVER` | B04 |
| 5 | abandoned 接管 + 存在不可修单元 | 是（接管） | 成功（但已阻断） | true | `TAKEOVER-REPAIR-BLOCKED` | B05 |
| 6 | 提交成功但释放失败 | 是 | 失败 | **false** | `DONE+RELEASE-FAILED` | B06 |
| 7 | 事件写入失败 | 是 | 成功 | true | `EVENT-FAILED` | B07 |
| 8 | 预留 DONE 写入失败 | 是 | 成功 | true | `RESERVATION-DONE-FAILED` | B08 |
| 9 | journal DONE 写入失败 | 是 | 成功 | true | `JOURNAL-DONE-FAILED` | B09 |
| 10 | 修复成功但释放失败 | 是 | 失败 | false | `REPAIRED+RELEASE-FAILED` | B10 |
| 11 | 校验失败（事件重复） | 是 | 成功 | true | `VERIFY-FAILED` | B11 |
| 12 | 接管提交成功但释放失败 | 是（接管） | 失败 | false | `DONE-AFTER-TAKEOVER+RELEASE-FAILED` | B12 |
| 13 | 接管内部修复（-AssumeLocked） | 否（借用外部锁） | 不释放 | true | 不影响外层码 | B04/B05 |

- 任一 `+RELEASE-FAILED` 时 `Ok=False`，不可能出现“释放失败却报 DONE”的情形（B06/B10/B12）。
- 普通超时与 abandoned 不混淆：B02 `TakenOver=False`+`LOCK-TIMEOUT`；B03/B04 `TakenOver=True`+`DONE-AFTER-TAKEOVER`。

## 3. 故障注入结果（B 组 50 条断言，全绿）

| 用例 | 注入方式 | 断言数 | 关键结果 |
|---|---|---|---|
| B01 | 无故障 | 4 | `DONE`、`Stage=JDONE`、`ReleaseOk=True`、一致性 OK=1 |
| B02 | 子进程持锁不放，主进程 800ms 超时 | 4 | `LOCK-TIMEOUT`、`ReleaseOk=True`、`TakenOver=False`、未写事件 |
| B03 | 子进程取得 Mutex 后 Stop-Process 强杀 | 3 | `TakenOver=True`、`DONE-AFTER-TAKEOVER`、`ReleaseOk=True` |
| B04 | 子进程“预留后持锁”被强杀 | 9 | 接管先修复遗留单元（补 DONE、unit→OK、无孤儿），再提交新事务；两事务各 1 条事件、2 个台账块 |
| B05 | 接管时存在 DONE 无 RESERVED 单元 | 4 | `TAKEOVER-REPAIR-BLOCKED`、`Ok=False`、`Id` 为空、events 零新增 |
| B06 | 测试缝 `SimReleaseFail` | 3 | `DONE+RELEASE-FAILED`、`Ok=False`、`ReleaseOk=False` |
| B07 | 注入事件写入异常 | 7 | `EVENT-FAILED`；修复 `REPAIRED`；Event=1；全部 OK；第二次 `REPAIR-NONE` |
| B08 | 注入预留 DONE 异常 | 4 | `RESERVATION-DONE-FAILED`；修复后全部 OK、状态含 DONE |
| B09 | 注入 journal DONE 异常 | 4 | `JOURNAL-DONE-FAILED`（非 DONE 开头）；修复后全部 OK |
| B10 | 修复路径释放失败 | 3 | `REPAIRED+RELEASE-FAILED`、`Ok=False` |
| B11 | 注入校验失败（事件重复） | 3 | `VERIFY-FAILED`、命中 `EVENT-DUPLICATE`、journal 无 DONE 行 |
| B12 | 接管 + 释放失败 | 2 | `DONE-AFTER-TAKEOVER+RELEASE-FAILED`、`Ok=False` |

## 4. 测试缝说明（诚实登记）

`$script:SimReleaseFail` 是**唯一**的释放失败注入手段：`ReleaseMutex` 在正常进程里无法被可靠地弄失败（句柄有效且所有权正确）。该开关只在测试脚本里置位，候选库默认 `$false`，且只在真实持锁（`$mtx -ne $null`）时生效。

- 因此“释放失败”是**注入验证**（B06/B10/B12），不是系统级故障演练；
- 真实内核层释放失败（句柄被外部关闭等）未做环境级复现 → 见 08 号文档 NOT TESTED。
