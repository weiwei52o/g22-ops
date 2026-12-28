# G22-448 回滚说明

## 一、本任务做了什么（写入清单）

| 类别 | 位置 | 性质 |
|---|---|---|
| 交付件 | `D:\G22_CENTER\07_Deploy\G22-448\`（7 件 + `evidence\` 3 件 + `scripts\` 3 件 + `work\` 2 件） | 新建，纯文本/CSV |
| 暂存目录 | `D:\G22_ARCHIVE_STAGING\G22-448\`（`download\` 空、`evidence\` 空） | 新建空目录 |
| 仓库 | `D:\G22_CENTER\04_Repository\g22-ops\docs\G22-448\`（28 件以内） | 新增提交 |

**未写入**：生产目录、`ledger_*`、`mem.ps1`、ACL、`_quarantine`、`.guardtmp`、云盘目录、任何 BAT/PS1、任何解压产物、任何 ZIP 实物。

## 二、回滚步骤（按需，仅撤销调查产物）

1. 删除暂存目录（当前为空，删除不丢数据）：
   - `Remove-Item -LiteralPath 'D:\G22_ARCHIVE_STAGING\G22-448' -Recurse`
2. 删除交付目录：
   - `Remove-Item -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-448' -Recurse`
3. 仓库侧撤销（不要 `reset --hard` 动历史，用反向提交）：
   - `git -C D:\G22_CENTER\04_Repository\g22-ops revert <G22-448 提交号>`
   - 或只删目录后再提交一次删除变更
4. 推送：先 `git push origin main`（Gitea），再 `git push github main`（GitHub 只读镜像）。

## 三、不需要回滚的内容

- 生产环境零改动，无需恢复任何文件；回滚前后 `Production` 根 mtime 应仍为 `2026-12-26 17:10:43`。
- 6 个保护文件哈希本轮前后均为 MATCH，无需还原。

## 四、若取件阶段（G22-448B）出错

1. **立即停止**，不再发起新的下载。
2. 保留已下载的不完整/异常文件原样（不覆盖、不删除、不改名），并在 `MISSING_ORIGINALS.csv` 追加异常记录（文件名、字节、下载时刻、观察到的现象）。
3. 若怀疑下载内容与云端不符：只做只读校验（大小、SHA256、`zipfile` 抽检），**不覆盖**暂存文件、不重试到同名路径。
4. 若误将文件放入生产（本任务禁止）：立即登记，交由用户授权后再决定是否移除；不得自行删除生产文件。

## 五、判定线

- 回滚成功判据：`D:\G22_ARCHIVE_STAGING\G22-448` 与 `D:\G22_CENTER\07_Deploy\G22-448` 不存在；仓库 `docs/G22-448/` 不可见；`Production` 根 mtime 与 §8 表一致；6 个保护哈希全部 MATCH。
