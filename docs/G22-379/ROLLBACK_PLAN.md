# G22-379 回滚方案（候选包配套）

前提：本包**尚未部署**。以下命令只在批准部署并执行后使用。

## 一、一键回滚

```powershell
# 看备份集
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -List
# 演练
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -Last
# 真回滚（管理员会话）
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -Last -Commit
```

- 只认 SHA256=基线的 `.BAK`；生产当前哈希既非基线也非候选 → **拒绝覆盖**并 FATAL
- 回滚后 `_gmfail` 目录与 `state.tsv` **保留不删**（三页回滚后不再读它，删不删都无引用；要删请人工确认后手动删）
- 不启停 IIS、不回收应用池；回滚后下一个请求自行重编译

## 二、回滚后必须核对

1. 三页哈希回到基线：`7895EE5C…` / `4F7A2D3D…` / `589DB609…`
2. `GET /gm/default.aspx` 200、`/gm/dl.aspx` 200、`/gm/dlzip.aspx` 403 `no auth`
3. 登录仍可用（回滚后锁定恢复为旧的进程内实现，5 次锁 5 分钟，应用池回收即清零）
4. `_gmfail\state.tsv` 仍在但已无引用；如需彻底清理，管理员会话删目录后立即复查三页 GET
5. 记录回滚时间/执行人/前后哈希，写 `03_修改变更记录.md`

## 三、“锁定把自己锁死”时的应急（不回滚也能恢复）

```powershell
# 管理员会话
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\clear_gm_fail.ps1 -List
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\clear_gm_fail.ps1 -ClearIp <LAN-HOST-B> -Commit
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\clear_gm_fail.ps1 -ResetAll -Commit   # 全清（状态文件损坏时用）
```
- 改动前自动 `state.tsv.bak_<时间戳>`
- **本机回环 <LOOPBACK> / ::1 永久豁免**，因此“把自己锁死”只会发生在用局域网/内网 IP 访问时
- 状态文件损坏（fail-closed）时也可以先 `-ResetAll -Commit` 重建空状态应急

## 四、回滚风险

- 回滚会重新引入「应用池回收即清空锁定」「dl/dlzip 零计数」两个已确认缺陷，只在出现页面 500、白名单误放行、合法 IP 被误锁且清状态无效时才回滚
- 回滚不涉及口令：**任何情况下都不动 `gm.pass`、不轮换、不恢复旧口令**
