# G22-380 回滚方案（379 候选包）

## 一、回滚边界

| 对象 | 回滚方式 | 说明 |
|---|---|---|
| 三页 `default.aspx` / `dl.aspx` / `dlzip.aspx` | `rollback_379.ps1 -Last -Commit` | 备份在 `07_Deploy\G22-379\backup\<stamp>\*.BAK`，只认“哈希 = 基线”的备份 |
| 状态目录 `server_gmsecret\_gmfail\`（含 `state.tsv` 与 ACL） | `rollback_379.ps1 ... -RemoveState` | 默认**保留**；加了 `-RemoveState` 才删，删前自动备份 `state.tsv.bak_<stamp>` |
| `_gm_auth.log` | 不回滚 | 只追加不重写；旧记录保留，符合“不清理历史日志”的红线 |
| `gm.pass` / `gm.allow.txt` | 不回滚 | 本次部署不碰这两个文件 |
| 五个 `.bak_*` | 不回滚 | 不移动、不删除、不改名 |
| `web.config` / Launcher / `updates` | 不回滚 | 本次部署不涉及 |

## 二、回滚前的三条硬门禁（脚本内建）

1. 备份文件哈希必须等于生产基线；不等于基线的一律拒绝（防止把半成品当备份回灌）。
2. 目标三页当前哈希必须等于候选值（若已是基线则只记 NOTE，不重复覆盖）。
3. `-RemoveState` 额外要求：目录名恰为 `_gmfail`，且三页必须已全部恢复成功；否则拒绝清理。

## 三、操作步骤

```powershell
# 0) 看有哪些备份集、每页是什么状态（只读）
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -List

# 1) DRY-RUN：只校验，不写
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -Last

# 2) 真正回滚三页（管理员）
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -Last -Commit

# 3) 若同时要清掉锁定状态目录（可选，需管理员）
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-379\rollback_379.ps1 -Last -Commit -RemoveState
```

## 四、回滚后必须核对的四件事

1. 三页 `Get-FileHash` = 基线三值（脚本已逐个 PASS，仍建议人工复看一次）；
2. `/gm/default.aspx`、`/gm/dl.aspx` 返回 200，`/gm/dlzip.aspx` 返回 403 `no auth`（不带 Cookie、不带参数）；
3. `_gm_auth.log` 仍可追加（回滚不涉及它，应无变化）；
4. 若用了 `-RemoveState`：`server_gmsecret` 下不应再有 `_gmfail`；并确认 `state.tsv.bak_*` 备份位置已记录在案。

## 五、沙箱实测记录（G22-380）

- `EVIDENCE\06-rollback-removestate.txt`：沙箱 `apply -Commit` → `rollback -Last -Commit -RemoveState`，exit=0；
- 三页逐字节回到基线；`state.tsv` 清理前已备份；状态目录（含 ACL 载体）整体消失；
- 沙箱期间**生产三页哈希全程未变**（三次 `Get-FileHash` 均为基线）；
- 沙箱备份集已移入 `work\sandbox_backup`，不在生产 `backup\` 根，避免误用。

## 六、回滚不重新引入旧口令风险（说明）

379 回滚只还原**页面文件**，不还原任何口令或认证入口：

- 页面里不含口令明文（`check_379.ps1` 的静态断言逐页验证：无硬编码口令、无 `gm.pass` 内容）；
- 口令仍只在 `server_gmsecret\gm.pass`，读取方为页面运行期；
- 回滚不会恢复任何“旧认证入口”（`push.aspx` 早在 20261204 已移走，不在本次范围）。

因此“回滚 = 回到 377/378 已上线的状态”，不会把已修掉的白名单/审计缺陷带回来。
