# G22-373 回滚方案

现状：生产已是 372 v2（口令外置 + ACL 收紧 + 审计），但页面有缺陷（500/404）。本文覆盖两种回滚方向。

## 一、方向 A：回退到部署前（v2 部署前 = 含旧口令的 BEFORE 版本）——**禁止**

- 372 `rollback.ps1 -Mode RestoreBefore` 运行即 `exit 5` 硬拒绝，因为 `*.BEFORE` 含已进入 GitHub 公开历史的旧硬编码口令，回滚等于把泄露重新上线。
- 本任务书同样要求"回滚不重新引入旧口令风险"，故该方向只作为取证材料保留（`…\G22-372\rollback\gm\*.BEFORE`）。

## 二、方向 B：v3 部署后回退到 v2（本次推荐的回退口径）

- 触发：v3 `apply_v3.ps1 -Commit` 之后，GM 登录页异常、或白名单行为与预期不符、或出现 500。
- 执行：`pwsh -NoProfile -File rollback_v3.ps1 -Restore <apply 时的 stamp>`（管理员会话）
  - 只覆盖 `default.aspx` / `dl.aspx` / `dlzip.aspx` 3 件；
  - 恢复源 = `apply_v3` 自动备份的 `rollback\v2_<stamp>\gm\`；
  - 恢复后逐件比对快照哈希；不触碰密钥目录、ACL、web.config、数据库、服务。
- 回退后状态：回到"口令已外置、ACL 已收紧、审计可用，但 `default.aspx` 500、`127.0.0.1` 404"的 v2 现场 —— **仍然不含旧口令**。

## 三、方向 C：安全停用（不修也不回退，显式关掉 GM）

- 用 372 现成停用桩：`rollback.ps1 -Mode Disable`
  - 把 4 件替换为返回 503 的最小桩（`rollback\disable\*.DISABLED`），先备份现场到 `rollback\at_<时间戳>\`；
  - 目的：避免 500 黄页把堆栈/路径暴露给访问者；GM 入口变成显式"已停用"。
- 需授权；本轮未执行。

## 四、故障处置对照

| 故障 | 判定依据 | 处置 |
|---|---|---|
| v3 部署后 `default.aspx` 仍 500 | GET 返回 500 + ASP.NET 黄页 | 保留现场 → 报异常 → 待批 `rollback_v3.ps1 -Restore` 或改补丁 |
| v3 后 `127.0.0.1` 仍 404 | GET 404 + `_gm_auth.log` 出现 `deny-ip ip=127.0.0.1` | 查 `gm.allow.txt` 是否被改动；必要时手工只留一行纯 CSV（改配置需授权） |
| v3 后 `_gm_auth.log` 不再增长 | 文件大小不变且无兜底日志 | 查 ACL（`icacls`）与 `AUTHLOG_ERR` 红条 |
| 写后哈希不符 | apply_v3 exit 3 | 立即停止，不叠加改动；用 `rollback_v3.ps1 -Restore` 回 v2 |
| 应用池身份变化 | apply_v3 exit 6 | 停止，重新核 `Temporary ASP.NET Files\root` 属主与站点应用池 |
| 站点整体不可用（玩家下载受影响） | `/version.txt`、`dl.ashx` 非 200 | 立即报 P0，优先恢复页面级最小改动，不动 web.config |

## 五、回滚后验收

1. 3 件哈希 = `rollback\v2_<stamp>\gm\` 快照哈希。
2. `/version.txt` 200（下载链路未受影响）。
3. 服务状态与回滚前一致。
4. `_gm_auth.log` 仍可写。
5. 结论按 PASS / FAIL / NOT RUN 分开登记。
