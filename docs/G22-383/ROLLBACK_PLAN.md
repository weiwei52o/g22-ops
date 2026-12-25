# G22-383 回滚方案

## 1. 回滚目标状态

- 生产三页回到 **G22-382 已部署值**（即 383 的部署前基线）：

| 页面 | 382 基线 SHA256 | 字节 |
|---|---|---|
| `default.aspx` | `1FB1F854（前 8 位；完整值仅本地保留）` | 183,134 |
| `dl.aspx` | `6DC589E5（前 8 位；完整值仅本地保留）` | 43,010 |
| `dlzip.aspx` | `081C776F（前 8 位；完整值仅本地保留）` | 20,239 |

- `state.tsv` **不需要回滚**：383 未改字段结构（仍为 `ip \t fails \t lockcount \t until`，tab 分隔、LF 结尾），382 页面可直接读取 383 写入的状态；如需彻底清空，用 379 目录下的 `clear_gm_fail.ps1`（管理员工具），不要手改。
- 状态目录 `_gmfail` 及其 ACL **不需要回滚**：383 部署脚本 `apply_383.ps1` 不新建目录、不改 ACL，完全沿用 379 部署时设置的最小权限（SYSTEM/Administrators F、DefaultAppPool M、IIS_IUSRS RX）。

## 2. 回滚触发条件

满足任一即回滚，不等复核：

1. 部署后 `/gm/default.aspx`、`/gm/dl.aspx`、`/gm/dlzip.aspx` 任一返回非 200 或出现 ASP.NET 编译错误；
2. 管理员**从回环（<LOOPBACK>）**也无法完成 GM 登录；
3. 日志出现 `fail-persist:` 且持续超过 5 分钟不自行恢复（说明状态目录权限/磁盘异常）；
4. 玩家侧出现与本次三个页面相关的异常（理论上不应发生：这三页只服务 GM 登录入口）。

## 3. 回滚步骤（脚本优先，禁止手改）

```powershell
# ①先看计划（默认 DRY-RUN，不写任何文件）
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-383\rollback_383.ps1

# ②确认前置检查全部 PASS 后再执行
pwsh -NoProfile -File <DEPLOY-ROOT>\G22-383\rollback_383.ps1 -Commit
```

- 回滚源优先取 `<DEPLOY-ROOT>\G22-383\backup\<时间戳>\*.BAK`（apply 时的原样备份，含哈希校验）；缺失时自动退回 `work\*.BASE382`（构建时从生产复制的 382 原件，哈希同基线）。
- 回滚后脚本逐页断言哈希 = 382 基线；证据写入 `EVIDENCE\08-rollback383-*.txt`。
- 全过程**不启停 IIS、不回收应用池**；ASP.NET 页面为按请求编译，覆盖文件后下一次请求即生效。
- 若回滚脚本也失败（极少见：文件被锁），手工兜底：把 `work\default.aspx.BASE382` / `dl.aspx.BASE382` / `dlzip.aspx.BASE382` 复制覆盖到 `<SERVER-ROOT>\wwwroot\web\gm\`，再用 `Get-FileHash` 对照 §1 表值。

## 4. 沙箱演练结果（已做）

在 `work\sandbox\gm\`（生产三页的副本）上完整跑过一遍：

- `apply_383.ps1 -Commit -TargetRoot <沙箱>` → **FAIL=0**，写后哈希 = 候选值、逐字节一致；
- `rollback_383.ps1 -Commit -TargetRoot <沙箱>` → **FAIL=0**，回滚后哈希 = 382 基线；
- 同一时刻生产的三个页面哈希未变（仍为 382 基线），**生产零写入**。

证据：`EVIDENCE\06-sandbox-apply-rollback.txt`。

## 5. 部署后验收清单（供 384 或维护窗口使用）

1. 生产三页 `Get-FileHash` = 候选值（`5FB3E284…` / `7F25F14A…` / `A170C51D…`）；
2. 回环 `http://<HOST>:<PORT>/gm/default.aspx` 返回 200 且页面正常；
3. 故意错误密码 1 次 → `_gm_auth.log` 出现 `login-bad` 且带 `ip=`，`state.tsv` 出现该 IP 一行（fails=1）；
4. 正确密码 1 次 → `login-ok`、`state.tsv` 该 IP 记录被清除；
5. 日志与状态文件不含密码、Cookie、Token；
6. `Get-Service W3SVC` 状态不变（脚本未启停、未回收应用池）。
