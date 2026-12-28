# G22-452｜回滚方案

- 本任务性质：**只读准备**（未改 ACL、未启停服务、未执行 BAT、未解绑云盘、未恢复 ZIP）
- 因此：**本轮回滚不适用**；以下第 3 节是"未来 ACL 实施阶段"的回滚手册，供批准后执行。

---

## 1. 本轮（G22-452）为何不需要回滚

| 动作 | 是否发生 | 证据 |
|---|---|---|
| `icacls` 写操作 / `Set-Acl` | **否** | 全程只用 `Get-Acl`/`Get-ChildItem`/`Get-FileHash`/`netsh show` |
| 生产目录新增/修改/删除 | **否** | `Production` 顶层 71 项；SDDL 与 `E04` 一致；全树未落任何交付文件 |
| 服务启停 | **否** | 12 个游戏进程 0；`MSSQL$SQLEXPRESS` 仍 Running（未动） |
| 执行 BAT | **否** | 仅读取 23 个入口件指纹（`E09`） |
| 云盘解绑/开启同步 | **否** | 客户端进程 0；同步库哈希未变（`E03`） |
| ZIP 恢复 | **否** | 未触碰 `G22-449` 恢复区 |
| 受保护文件 | **未改** | `01_当前项目状态.md`、`G20魔改知识档案.md`、`ledger_*.ps1` 哈希与基线一致 |

本任务唯一的写入发生在**交付目录**（`D:\G22_CENTER\07_Deploy\G22-452\`）与**对 G22-451 交付目录的追加勘误**（`REPORT.md`/`CHECK.log` 追加段 + `SHA256SUMS.txt` 重算）。后者有零改动证明（前 N 字节哈希一致），详见 `GIT_RECEIPT_CORRECTION.md §5`。

### 1.1 若发生"意外写入"的处置（预案，本轮未触发）

1. **立即停止**当前操作，不再执行任何后续命令。
2. 记录：路径、时间（精确到秒）、执行的命令原文、操作者会话、目标文件当前哈希。
3. 保留现场：不做二次修改、不删除、不"修复"。
4. 若指向生产：先 `Get-Acl` 取证当前 SDDL，再与 `D:\G22_CENTER\07_Deploy\G22-451\evidence\E02_prod_root_acl.txt` 比对差异项。
5. 上报复核，由幽幽决定恢复路径。

## 2. Git 侧回滚（本轮涉及文档追加）

- 追加勘误是**新增提交**，不改写历史；如需撤销，用 `git revert <sha>`（禁止 `reset --hard`/`force push`）。
- 回退 tag 的策略（**G22-452R 修正**）：**不移动、不覆盖任何已有 tag**，禁止 `git tag -f`、禁止 `git push --force`。回退点用"新建版本 tag"表达（如补正用 `g22-452-final-r1`，若再回退则新建 `g22-452-final-r2` 指向回退后的提交）；代码侧回退一律用 `git revert <sha>` 产生普通新提交。
- 回退后必须重新核对 `origin/main` 与 `github/main`（`git ls-remote`），不得依赖 `Everything up-to-date` 输出。

## 3. 未来 ACL 实施阶段的回滚手册

### 3.1 通用机制：ACL 快照与恢复

```
# 备份（每阶段、每对象，带 /T 递归）
icacls "<目标>" /save "D:\G22_CENTER\07_Deploy\G22-452\work\acl_backup\<ID>.acl" /T
# 恢复（注意：/restore 的路径参数是"备份文件所在目录 + 文件名"，且需与 /save 时的相对根一致）
icacls "<目标的父目录>" /restore "D:\G22_CENTER\07_Deploy\G22-452\work\acl_backup\<ID>.acl"
```

**注意**：`/save` 记录的是相对路径，`/restore` 必须在同一父目录下执行，否则会报 `The system cannot find the file specified` 或恢复到错误位置。因此每个对象单独一个 `.acl` 文件、记录其"恢复基准目录"。

### 3.2 分阶段回滚

| 阶段 | 回滚命令 | 回滚后验证 | 备注 |
|---|---|---|---|
| P1（去 Everyone） | `icacls "<父>" /restore "<备份>\P1-0x.acl"` | `Everyone` ACE 重新出现（回到原状）；目录/文件计数不变 | 可在线，风险最低 |
| P2-01（根断链） | `icacls "D:\G22_CENTER\01_Server\Production" /restore "<备份>\P2-01.acl"` | `AreAccessRulesProtected=False`；8 条 ACE 回归（AU:Modify 恢复） | 恢复后子项继承自动回流 |
| P2-02（入口件） | 逐文件 `icacls "<父>" /restore "<备份>\P2-02-<name>.acl"` | 23 个入口件 ACL 回归；SHA256 与 `E09` 一致 | 入口件内容本轮未被修改 |
| P3（日志/缓存/DB 配置） | 逐目录 `/restore` | `Protected=False`、AU 回归、写入抽检通过 | **必须与 P2 回滚同批**，否则会留下"根已断链、子目录未授权"的不可写状态 |
| P4（IIS） | 逐目录 `/restore` | apppool ACE 回归、`18085` 探测正常 | 需观察 `500.19` |
| P5（SQL 目录） | `/restore` 后启动 `MSSQL$SQLEXPRESS` | SQL 起、库可读 | 必须先停 SQL 再 restore |

### 3.3 回滚的"最短可玩"判据（回滚是否成功）

1. `Get-Acl` 显示 `AreAccessRulesProtected=False`（根与各对象）。
2. `Authenticated Users` 的 `Modify`/`DELETE` ACE 重新存在（与 `E02`/`E04` 基线一致）。
3. 12 个进程按 `00_一键启动全部.bat` 能起到监听态（13001/21000/8002/15001/11700/11110/7189/21020/11031）。
4. `_logs` 有新写入（时间推进）；`LoginServer64\BLOG` 有新目录/文件。
5. 数据库可读（`01_数据服_XMLDB.bat` 不报错）。

> 只要 5 条中有任一条不满足，即视为"回滚未完成"，继续按 §3.2 处理并对该对象单独取证。

## 4. 失败停止条件的统一口径

- 单对象失败 → 只回滚该对象，**停止**后续同阶段对象。
- P2/P3 之间失败 → 回滚 P2（连 P3 已改对象一并回滚），回到"全继承"原始态。
- P5 失败 → 回滚 SQL 目录，重启 SQL，游戏服不动。
- 任何阶段出现"入口件哈希变化 / 生产目录出现非预期新文件 / `server_gmsecret` 被触碰" → **全局停止**并上报。
