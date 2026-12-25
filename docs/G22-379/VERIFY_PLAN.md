# G22-379 部署后验证方案（无副作用优先）

## 一、零副作用项（默认执行）

```powershell
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\apply_379.ps1   # 部署前 DRY-RUN（管理员会话）
# 部署后仅 GET
Invoke-WebRequest 'http://<HOST>:<PORT>/gm/default.aspx' -UseBasicParsing
Invoke-WebRequest 'http://<HOST>:<PORT>/gm/dl.aspx'      -UseBasicParsing
Invoke-WebRequest 'http://<HOST>:<PORT>/gm/dlzip.aspx'   -UseBasicParsing
```

| # | 项 | 期望 | 副作用 |
| --- | --- | --- | --- |
| 1 | `apply_379.ps1` DRY-RUN（管理员） | 前置 FAIL=0 | 仅读 |
| 2 | 三页 GET | 200 / 200 / 403 `no auth`，无 500、无 `NullReferenceException` | 仅读 |
| 3 | 写后哈希 + 逐字节校验 | 与候选值一致 | 由 apply 内部完成 |
| 4 | `_gmfail` ACL | SYSTEM/Administrators F；DefaultAppPool M；IIS_IUSRS RX；密钥目录本身仍无写权限 | 仅读 |
| 5 | `clear_gm_fail.ps1 -List` | 正常输出（初始为 0 行 / 文件不存在） | 仅读 |
| 6 | 站点根 `/`、`/dl.ashx`（无指纹头） | 302 / 403，与部署前一致 | 仅读 |

## 二、有副作用项（必须单独授权、人工执行）

| # | 项 | 做法 | 副作用 | 谁做 |
| --- | --- | --- | --- | --- |
| A | 锁定生效 | 局域网另一台机器连错 5 次口令 | 写 `state.tsv`、写审计、产生锁定 | 幽幽 |
| B | 退避递增 | 解锁后继续连错，观察 5→10 分钟 | 同上 | 幽幽 |
| C | 回环豁免 | 本机连错 10 次，应**不被锁** | 写审计（不写 state） | 幽幽 |
| D | 跨回收保持 | A 之后回收应用池（`iisreset /recycle`）再访问，锁定仍在 | 影响在线会话，需停服窗口 | 幽幽 |
| E | 人工解锁 | `clear_gm_fail.ps1 -ClearIp <ip> -Commit` | 改 `state.tsv`（自动备份） | 幽幽 |
| F | 状态损坏 fail-closed | 手工写坏 `state.tsv` 一行，非本机应被拒、本机应放行；再 `-ResetAll -Commit` 恢复 | 改 `state.tsv` | 幽幽（仅演练环境） |

**脚本不代做 A–F**：这些都涉及真实登录或状态写入，按任务卡「禁止未经授权执行真实业务动作」处理。

## 三、判定口径

- §一 6 项全符合 → 部署技术验收 PASS
- 任一 500 / 白名单误放行 / 合法非回环 IP 被无故锁死且 `-ClearIp` 无效 → FAIL：先保现场（响应、`state.tsv` 副本、审计尾部），再报告，不自作主张回滚
- §二 未做 → 在报告里标 **NOT RUN**，不得写成 PASS
