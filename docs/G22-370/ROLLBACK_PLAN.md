# G22-370 回滚计划（ROLLBACK_PLAN）

> 前置：回滚随时可执行，不需要停服、不需要数据库、不需要重新部署任何依赖。

## 1. 回滚触发条件（任一即回）

- `/gm` 任一页面 500 / 动态编译报错；
- 新口令登录失败且 `gm.pass` 哈希正确（应用池读不到文件，ACL 身份不匹配）；
- 行为断言不达标：`GET dl.aspx?a=…` 不再 403、CSRF token 不出现、`dlzip.aspx` 未认证可下载；
- 玩家侧出现任何异常（下载 403/404、启动器更新失败）—— 最高优先；
- 幽幽明确要求恢复原状。

## 2. 回滚粒度（三选一，默认第 1 种）

| 粒度 | 范围 | 做法 |
|---|---|---|
| **① 全量回滚页面（默认）** | 4 个页面回到部署前 | `rollback.ps1 -Commit`（用 `rollback\gm\*.BEFORE` 覆盖，先留现场到 `rollback\pre_rb_<时间戳>`） |
| ② 只回某个页面 | 单件 | 手工 `Copy-Item rollback\gm\<file>.BEFORE → 生产`，再核对哈希 |
| ③ 只恢复口令 | 口令错但不回滚代码 | 不推荐：旧页面读的是硬编码旧口令，与 `server_gmsecret` 无关；`server_gmsecret` 仅新页面读 |

## 3. 回滚步骤

```
# ① 空跑（确认回滚源齐备）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-370\rollback.ps1

# ② 真回滚
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-370\rollback.ps1 -Commit
```

回滚脚本行为：先把当前现场 4 件复制到 `rollback\pre_rb_<时间戳>\`，再用 BEFORE 覆盖，最后逐件哈希比对（PASS 才算回滚成功；FAIL 退出码 3）。

## 4. 回滚后必须知道的四件事

1. **旧口令重新生效**：BEFORE 页面里是硬编码旧口令，回滚即等于把泄露的旧口令重新暴露给"知道它的人"。因此**回滚是应急手段，不是安全状态**——回滚后要立刻把"重新整改"顶上来，不能就这么放着。
2. **`server_gmsecret` 目录保留**：回滚不删它（内含新口令，旧页面不读）。要彻底清理需另行授权；留着不影响功能，也不构成认证途迳（旧页面只认硬编码值）。
3. **Cookie 状态**：回滚后旧 Cookie（旧口令签发）重新有效；新页面签发过的 `gm_auth`/`g22dl`/`gm_csrf` Cookie 对旧页面无意义（旧页面按自己的盐校验，必然失败），需重新登录一次。
4. **无需重启**：页面动态编译，覆盖文件后首次请求自动重编译；不涉及应用池回收、不涉及数据库。

## 5. 回滚验收

1. 4 件生产文件哈希 = `rollback\gm\*.BEFORE` 哈希（脚本自动打印）。
2. `GET /gm/default.aspx` 返回 200 且页面含 `GM 后台`。
3. 用**旧口令**登录 `/gm` 成功（说明确实回到旧状态）；随后立刻改用新方案。
4. 玩家侧抽测一条：`/dl.ashx/<任一有效码>` 或启动器更新可正常进行。

## 6. 回滚源清单（不可再生，注意保护）

| 文件 | SHA256（= 部署前生产件） |
|---|---|
| `rollback\gm\dl.aspx.BEFORE` | `436BA03578155A454C2A026AE1E72125042F6648F8D65B72F0CD3C45E802448B` |
| `rollback\gm\dlzip.aspx.BEFORE` | `26E3E1C277009239885D55486B348A8B507647460144A0D46EE9804B0667012B` |
| `rollback\gm\default.aspx.BEFORE` | `4596909EB402C5FC0105F3643AFA67D5DF499D60B3CD985FAC4505010FBA8E55` |
| `rollback\gm\RechargeAdmin.aspx.cs.BEFORE` | `70962046AC9BFA931C1CBC8272DC17155337F3DF76F2233E0581E34978016E3B` |

（另存 `RechargeAdmin.aspx`（无口令、CodeFile 动态编译）`54EBC6C27A7897DC3ACD53F80F5C5657533E4D68AC78A57299C3227F9980A992`，本次不改，仅备查。）

**恢复源不重复生成**：`rollback\gm\*.BEFORE` 是部署前生产件的字节级副本，本轮已核对与生产逐字节一致；任何情况下不得用 369 目录或更早快照覆盖它们。
