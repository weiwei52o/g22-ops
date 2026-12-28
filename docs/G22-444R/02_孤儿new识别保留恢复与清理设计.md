# G22-444R · 02 孤儿 `.new` 的识别、保留、恢复与清理设计

## 1. 为什么"只扫 `.ok`"不够

G22-444 `guard_v2.ps1` 的 `Get-GuardGenerations` 以 `.ok` 为主键枚举。后果：
- 写到一半的 `.new`（无 `.ok`）**完全不进视野**；
- 清理中断留下的"只删了 `.new` 的 `.ok`"（`DATA-MISSING`）也会被当成有代际；
- 无法回答"磁盘上是否有我们不知道的半成品"，与复核要求的"不得静默遗失"冲突。

本版改为 **`.wip`/`.new`/`.ok` 三者取并集** 生成 seq 集合，再按 01 的状态机逐 seq 归类。

## 2. 识别规则（可审计、可复算）

对每个 seq：
- `hasOk + hasNew` → 比对 `schema_version`、`seq`、`bytes`、`sha256`；任一不符即 `MARKER-*`/`DATA-MISSING`；
- `hasNew + !hasOk` → 看 `.wip`：
  - 有 `.wip` 且 `pid` 存活 → `WRITING-INFLIGHT`（**正在进行，禁止干预**）；
  - 有 `.wip` 且 `pid` 已死 → `INTERRUPTED-WRITING`（**崩溃残留**）；
  - 无 `.wip` → `ORPHAN-NEW`（**来源不明的半成品**）；
- `!hasNew + hasOk` → `DATA-MISSING`；
- `!hasNew + !hasOk + hasWip` → `CLAIM-ONLY`。

判定不使用"文件大小像不像""时间近不近"这类猜测规则，只使用文件存在性、可解析性、哈希与 pid 存活性。

## 3. 保留（默认动作：什么都不做）

**扫描是只读的**：`Get-GuardInventory` 不移动、不删除、不修改任何文件。孤儿在被人工确认前保持原位，`Read-GuardText3` 也不会读它。这一点由 T5 实测证明：扫描前后 `.new` 仍在，读者仍返回在世文件内容。

## 4. 隔离（唯一的结构性处置手段）

`Move-GuardOrphanToQuarantine -Path <live> -ConfirmToken QUARANTINE [-Seq ...]`：

1. 只接受可判定的异常态：`ORPHAN-NEW / INTERRUPTED-WRITING / CLAIM-ONLY / MARKER-CORRUPT / MARKER-MISMATCH / MARKER-SEQ-MISMATCH / DATA-MISSING`；
2. 目标目录：`<live目录>\_quarantine\<leaf>\gNNNNNN\`，逐件移动（先解 ReadOnly 属性）；
3. 每代写 `manifest.csv`（seq/kind/state/bytes/sha256/quarantined_at）；
4. 追加全局审计 `_quarantine\quarantine_audit.csv`（含 target 列），只追加不覆盖；
5. **绝不删除**；隔离件可 `Restore-GuardQuarantine -Seq n` 原样搬回（T5 实测还原后状态回到 `ORPHAN-NEW`）。

隔离而不是删除的理由：孤儿的字节可能是一次真实写入的唯一副本，删除即不可恢复；隔离保留字节+哈希+审计链，人工判定后再决定去留。

## 5. 恢复

- 崩溃残留（`INTERRUPTED-WRITING`）**不自动提升为有效代**：即使 `.new` 字节完整、哈希"看起来对"，没有 `.ok` 就不算提交。若要采用，只能人工评审后重发一版（走正常发布流程，产生新 seq）。
- `DATA-MISSING`（只有 `.ok`）不自动重建：数据已不在，重建等于编造内容。
- 隔离件回放：`Restore-GuardQuarantine` 只做文件搬回，不修改状态语义，回放后重新扫描即得原状态。

## 6. 清理

`Remove-GuardGeneration3 -Path <live> -Keep N -ConfirmToken DELETE [-IncludeOrphans]`：

| 约束 | 实现 |
|---|---|
| 先恢复扫描 | 入口检查 `LastRecoveryScan` 新鲜度（≤10 s），否则抛错（T6 断言 `cleanup-requires-scan=True`） |
| 默认只清已提交旧代 | 仅删除 `COMMITTED*` 中 seq 最小的 `count-Keep` 个 |
| 孤儿默认不动 | 需显式 `-IncludeOrphans`；正常清理路径下 T5 证明孤儿文件仍在 |
| 属性解除 | 删除前逐件 `Clear-GenReadOnly` |
| 失败不吞 | 每件失败进 `Warnings` 返回，不静默 |
| 保留数最小 | `-Keep 0` 也允许（测试用），生产建议 ≥2 |

## 7. 保留策略建议（待幽幽拍板）

- `Keep = 3`：保留最近 3 个已提交代，覆盖"上一次写坏"与"上上次写坏"两级回退；
- 隔离区不设自动过期，按季度人工盘点（本轮未实现自动过期，属已知边界）；
- 清理窗口建议与 `-FsUnlock` 清理 8 个正式 `.guardtmp` 的窗口合并，避免两次动生产。

## 8. 实测覆盖

T5（孤儿识别/保留/隔离/回放）、T2（写入中断）、T3（写完未提交）、T6（清理中断 + 顺序门禁）、T8（保留策略后仍可读最新代）；原始数据见 `evidence/p0_recovery.csv`。
