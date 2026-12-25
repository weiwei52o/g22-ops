# G22-369｜回滚方案（ROLLBACK_PLAN）

## 一、什么时候回滚

满足任一条件**立即回滚**，不要在坏状态上叠加新改动：

| # | 触发 |
|---|---|
| T1 | 部署后 `/gm/dl.aspx` 返回 500 / 500.19 / 编译错误页 |
| T2 | 本机用新口令进不去（且确认 `gm.pass` 内容正确、`_gm_auth.log` 显示 `login-fail`） |
| T3 | `default.aspx` 或 `RechargeAdmin.aspx` 打开报错，或关键动作（改金币/发物品/充值审核）异常 |
| T4 | 玩家侧 `dl.ashx` / `updates` 下载出现异常（说明误伤面超出预期） |
| T5 | `verify.ps1` 任一 PASS 项变 FAIL 且无法在 5 分钟内定位 |

## 二、回滚材料（已随包就位）

| 文件 | 内容 | 位置 |
|---|---|---|
| 基线备份 | 改造前 4 件原件（`*.BEFORE`） | `07_Deploy\G22-369\rollback\gm\` |
| 部署时备份 | `apply.ps1 -Commit` 现场再备一份 | `07_Deploy\G22-369\rollback\at_<时间戳>\gm\` |
| 回滚脚本 | `rollback.ps1`（默认 DRY-RUN） | `07_Deploy\G22-369\` |

基线备份哈希（与 368/369 基线一致，可独立核对）：

```
436BA03578155A454C2A026AE1E72125042F6648F8D65B72F0CD3C45E802448B  dl.aspx.BEFORE            25,950 B
26E3E1C277009239885D55486B348A8B507647460144A0D46EE9804B0667012B  dlzip.aspx.BEFORE          6,041 B
4596909EB402C5FC0105F3643AFA67D5DF499D60B3CD985FAC4505010FBA8E55  default.aspx.BEFORE      166,978 B
70962046AC9BFA931C1CBC8272DC17155337F3DF76F2233E0581E34978016E3B  RechargeAdmin.aspx.cs.BEFORE 21,191 B
```

## 三、回滚步骤

```powershell
# 1) 先看能不能回（零写入）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-369\rollback.ps1
# 2) 真要回（把本次加固版另存到 rollback\pre_rollback_<时间戳>，便于二次前进）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-369\rollback.ps1 -Commit
# 3) 回滚后只读核对（此时 verify 中「无旧口令」两项会重新变 FAIL，属正常）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-369\verify.ps1 -Probe
```

`rollback.ps1 -Commit` 做的事：
1. 校验 4 个回滚源存在；
2. 把当前（加固版）4 件备份到 `rollback\pre_rollback_<时间戳>\`；
3. 用基线覆盖生产 4 件，逐件比哈希；
4. 写 `rollback_<时间戳>.log`。

## 四、回滚不做什么（重要）

- **不删除** `_gmsecret\`（含新口令）。回滚后代码不再读它，但删文件是不可逆动作，留给幽幽手工处理。
- **不恢复**旧口令到源码以外的地方 —— 回滚就是把旧口令原样放回去，**旧口令立刻重新有效**，安全风险同步回归。
- **不动** `web.config` / `appsettings.config` / 分发目录（本来就没改，无需恢复）。
- **不需要**重启站点或回收应用池（页面动态编译 + 口令按请求读文件）。

## 五、回滚后必须做的事

1. 在 `_gm_auth.log` 留一条手工备注（谁、何时、为什么回滚），避免下次误判。
2. 把回滚原因写进 `D:\g20s2\docs\G20魔改知识档案.md`，否则下一次还会踩同一个坑。
3. 复盘是哪一项触发 T1–T5：若是「新口令读不到」（文件权限/路径），修好权限后重新 `apply -Commit`；若是「页面编译错」，拿 `EVIDENCE\compile-check.txt` 与生产错误页对照后重新出包，**不要**在生产上手改页面。

## 六、二级回滚（最坏情况）

若基线备份本身也损毁：

1. 生产 4 件可从 Gitea 仓库副本取回（`wwwroot/web/gm/*`，与生产改造前逐字节一致，见 `EVIDENCE/00`）；
2. 仍未恢复则以管理员读 `C:\inetpub\logs` 与站点历史备份，**不得**用 368 之前任意旧快照顶替；
3. 任何替换件必须先用 SHA256 与上表对上，再落盘。
