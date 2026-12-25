# G22-377 ROLLBACK_PLAN —— 充值页白名单修复的回滚方案

## 一、回滚对象

仅一个文件：`<SERVER-ROOT>\wwwroot\web\gm\RechargeAdmin.aspx.cs`

## 二、回滚前提（脚本自检，任一不满足即拒绝执行）

1. 存在 `<DEPLOY-ROOT>\G22-377\rollback\RechargeAdmin.aspx.cs.<stamp>.BAK`；
2. 该备份 SHA256 **必须等于**改动前基线 `B87EC578（前 8 位；完整值仅本地保留）`（防"用更早/别的版本覆盖"）；
3. 生产当前哈希不等于基线（已是基线则判 NOOP 直接退出）；
4. 正式路径回滚必须管理员会话（IsAdmin=True）。

## 三、命令

```powershell
# 1) 看有哪些备份、当前哈希是什么（只读）
pwsh -NoProfile -ExecutionPolicy Bypass -File <DEPLOY-ROOT>\G22-377\rollback_377.ps1 -List

# 2) 预演（不写）
pwsh -NoProfile -ExecutionPolicy Bypass -File <DEPLOY-ROOT>\G22-377\rollback_377.ps1 -Last

# 3) 管理员会话真正回滚
pwsh -NoProfile -ExecutionPolicy Bypass -File <DEPLOY-ROOT>\G22-377\rollback_377.ps1 -Last -Commit
#    或指定某个备份： -Restore 20261225_2027
```

回滚后脚本会打印写后 SHA256 并判定是否等于基线，`PASS` 才算完成。

## 四、回滚是否重新引入旧口令风险

**不会。** 377 全程不接触口令：

- 回滚内容只是 `RechargeAdmin.aspx.cs` 的 code-behind 文本，其中口令来源一直是 `GmSecret("gm.pass")`（外置读取），**没有任何硬编码口令**；
- 377 未生成、未改写、未记录 `gm.pass`；
- 回滚后 `G22-372` 建立的"口令外置 + 认证入口收紧"结构保持不变（那段代码在 377 中未被改动，回滚自然保持）；
- 回滚只恢复"白名单解析是否过滤注释"这一处差异，不恢复任何旧认证入口、不改变 `fail-closed` 语义（基线件本身已含 G22-372 的 fail-closed 判断）。

## 五、回滚后的状态

- 生产件回到 `B87EC578…`，即"局域网可进、本机 404"的旧行为；
- 不启停服务、不回收应用池；
- `rollback\` 内备份文件保留，不删除。

## 六、已演练

在 `work\sandbox` 副本上实跑了 apply → rollback 全流程：apply 后哈希 = 候选值，rollback 后哈希 = 基线值，判定 PASS，生产件全程 `B87EC578…` 未变。
