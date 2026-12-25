# G22-377/378 合并部署回滚方案

## 1. 一键回滚（推荐）

```powershell
# 只看有哪些备份集
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-377_378\rollback_merge.ps1 -List
# 演练（不写）
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-377_378\rollback_merge.ps1 -Last
# 真回滚
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-377_378\rollback_merge.ps1 -Last -Commit
```

安全设计：
- 只回滚 SHA256 等于基线的 `.BAK`（不认“任意备份”）；若生产文件当前哈希既非候选也非基线（说明被别的改动覆盖过），**拒绝覆盖**并 FATAL 退出；
- 不启停 IIS、不回收应用池 —— 回滚写完后 ASP.NET 在下一个请求自行重编译；
- 回滚脚本不动 `default.aspx.bak_*` 等五个历史备份、不动密钥目录、不动 `gm.allow.txt`。

## 2. 手工回滚（脚本不可用时）

```powershell
$bak='<DEPLOY-ROOT>\G22-377_378\backup\20261225_204449'
$gm ='<SERVER-ROOT>\wwwroot\web\gm'
Copy-Item "$bak\RechargeAdmin.aspx.cs.BAK" "$gm\RechargeAdmin.aspx.cs" -Force
Copy-Item "$bak\default.aspx.BAK"          "$gm\default.aspx" -Force
Get-FileHash "$gm\RechargeAdmin.aspx.cs","$gm\default.aspx" -Algorithm SHA256   # 期望 B87EC578… / FACE111B…
```

## 3. 回滚后必须做的核对

1. 两文件哈希回到基线（`B87EC578…` / `FACE111B…`）；
2. `GET /gm/default.aspx` 返回 200；`GET /gm/RechargeAdmin.aspx` 回到 404（这是修复前的已知缺陷表现，属预期，不是新故障）；
3. `GET /gm/dl.aspx`、`/gm/dlzip.aspx`、`/`、`/dl.ashx` 状态与部署前一致；
4. 记录回滚时间、执行人、前后哈希，写进台账 `03_修改变更记录.md`（回滚必须留痕，不得静默回退）。

## 4. 不改动项（回滚时同样不碰）

- `gm.pass`（本轮明确禁止轮换/修改）、`gm.allow.txt`、`_gm_auth.log`、`web.config`、`secrets\appsettings.config`
- 五个 `.bak_*`（`default.aspx.bak_pushlink_20261204` 等）——只保留原位，不移动不删除
- `Launcher` / `updates` 目录、任何服务进程与计划任务

## 5. 回滚风险

- 回滚 377 会让充值管理页重新回到「本机 404」状态（即重新引入 G22-373 的 F1 类缺陷）——只在 377 引入业务副作用时才回滚；
- 回滚 378 会丢掉登录审计三态记录，不影响登录本身；
- 两个文件可单独回滚（各自 `G22-377\rollback_377.ps1` / `G22-378\rollback_378.ps1`，备份集在各自目录），合并脚本是“一次退两个”的便捷方式。
