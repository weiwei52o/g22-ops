# G22-378 ROLLBACK_PLAN —— 登录审计补丁的回滚方案

## 一、回滚对象

仅一个文件：`<SERVER-ROOT>\wwwroot\web\gm\default.aspx`

## 二、回滚前提（脚本自检）

1. `rollback\default.aspx.<stamp>.BAK` 存在；
2. 备份 SHA256 **必须等于**基线 `FACE111B（前 8 位；完整值仅本地保留）`；
3. 当前生产哈希 ≠ 基线（否则 NOOP）；
4. 正式路径需管理员会话。

## 三、命令

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File <DEPLOY-ROOT>\G22-378\rollback_378.ps1 -List
pwsh -NoProfile -ExecutionPolicy Bypass -File <DEPLOY-ROOT>\G22-378\rollback_378.ps1 -Last
pwsh -NoProfile -ExecutionPolicy Bypass -File <DEPLOY-ROOT>\G22-378\rollback_378.ps1 -Last -Commit
```

## 四、回滚会不会重新引入旧口令风险

**不会。** 378 只加"写审计 + 字段清洗"：

- 基线件本身已含 G22-372 的"口令外置 + fail-closed + 审计三级回落"，回滚到这个基线就是回到"外置口令、无登录审计"的状态，**不含任何硬编码口令**；
- 378 未改 `gm.pass`、未改认证入口、未改 Cookie 校验；
- 回滚不恢复任何已被移除的旧认证通道。

## 五、回滚后的副作用

- 登录仍可用，只是不再写 `login-ok` / `login-bad` / `login-locked` 三类记录（`deny-ip` / `deny-noallow` 仍在）；
- `_gm_auth.log` 里已写入的记录不会回滚（历史留痕，属正常）；
- 不启停服务、不回收应用池。

## 六、已演练

`work\sandbox` 副本上实跑 apply → rollback：写后 = 候选哈希、回滚后 = 基线哈希，均 PASS；生产件全程 `FACE111B…` 未变。
