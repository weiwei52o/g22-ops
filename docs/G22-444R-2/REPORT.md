# G22-444R-2 · REPORT（161 场景无关，本轮为机制补正）

> 本卡不涉及 G22-442 的 161 次经验奖励溯源；本卡只处理 444R 遗留的四项机制缺口。溯源结论仍以 G22-442 为准（BLOCKED）。

## 一、结论速览

| 缺口 | 处理 | 结论 |
|---|---|---|
| P1 编号事务预留状态"看似一致" | `txn_lib2.ps1` 按 `(id,txn)` 精确关联 + `RESERVED→DONE` 状态机 + 预留先于 journal 提交 + 阻断规则 | **已补正并有注入证据（A1–A11）** |
| P1 AbandonedMutex 被当普通超时 | 沿 InnerException 链识别 + 接管先修复再取号 + 结果码分层 | **已补正并有注入证据（B1–B7）**；释放失败 NOT TESTED |
| P0 ReadOnly 被当安全边界 | 4 类真实操作实测 + 能力矩阵 + 身份分离方案 | **已重定级**；专用低权身份 **BLOCKED** |
| P0 隔离中断不可恢复 | `guard_v4.ps1` 运行级事务 + 5 类中断态恢复 + 不覆盖不删除 + 哈希回放 | **已补正并有注入证据（D1–D8）** |
| 读者入口未盘点 | 只读扫描 5 文件/39 行 | **已完成清单**；迁移未做（需批准） |

## 二、关键实测事实

1. **PowerShell 包装异常**：`catch [System.Threading.AbandonedMutexException]` 永不命中，实际抛 `MethodInvocationException`。这是 444R"接管不可识别"的第二个根因，最小复现已落盘（02 文档）。
2. **ReadOnly 不是边界**：`[IO.File]::Delete` 被挡，`Remove-Item -Force` 与 `Rename-Item` 均成功（C1/C2/C5）。
3. **隔离事务可恢复**：6 类注入下，恢复只做"续做计划内移动 / 补标记 / 追加审计"，第二次起 `Actions=0`，逐件 SHA256 6/6 一致（D1–D8）。
4. **预留 DONE 与 journal DONE 的失败可分辨**：A3（预留写失败）、A4（journal 写失败）、A11（journal 已成、预留缺失）三种状态各自可检出、可修、且不重复写。

## 三、断言与门禁

- `test_p1_v2.ps1`：**76 断言 / 0 失败 / exit 0**（两轮一致）
- `test_p0_v2.ps1`：**50 断言 / 0 失败 / exit 0**（两轮一致）
- `check.ps1`、`selfcheck.ps1`：见 `check_result.txt` / `selfcheck_result.txt`
- `mem check`、`mem selfcheck`：**PASS / exit 0**

## 四、生产状态

零写入。六个关键件哈希与 8 个 `.guardtmp`（8 件 / 7,774,745 B）均未变；正式 ACL 未改；未启停服务、未动数据库、未碰 1111/123123。详见 07 文档。

## 五、必须由幽幽拍板的事项

1. 读者迁移范围（4 个脚本，`mem.ps1` 优先）
2. 专用低权写入身份是否具备创建条件（当前 BLOCKED）
3. `_registry\txn_journal.jsonl`、`id_reservations.jsonl` 是否落地为正式文件
4. `_quarantine` 隔离区是否落地及盘点周期
5. 8 个正式 `.guardtmp` 的 `-FsUnlock` 清理窗口
6. 释放失败注入是否需要在专用环境中补做

## 六、下一步最小取证建议

1. 在具备管理员/服务账户的机器上验证 Deny 对"另一个低权身份"的实际效果（解 BLOCKED）
2. 用 PowerShell AST 扫描替代关键字，补间接读取入口
3. 为 `ReleaseMutex` 失败构造可控注入（如注入 fake mutex 包装器）以补齐 NOT TESTED
4. 仅在批准后，将 `mem.ps1` 的 `Get-NextId`/`Invoke-Log` 迁移到 `txn_lib2`

完成后停止，不自行安排 G22-445，不实施任何修复。
