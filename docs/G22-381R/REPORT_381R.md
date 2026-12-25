# G22-381 报告：379 应用池断言回灌与部署包重新验收

- 执行时间：2026-12-25 22:06–22:11（本地 UTC+8）
- 授权范围：仅本地文件与仓库修改；**未部署、未触碰生产页面/ACL/状态目录、未启停或回收 IIS、未动数据库**
- 交付目录：`<DEPLOY-ROOT>\G22-381R\`（`G22-381` 目录已被上一轮"E3 闭环 + 379 决策材料"占用，故本轮用 `381R`，R = refill）
- 结论：**回灌 PASS，38 项清单 PASS，check/selfcheck 双 PASS，生产零写入**

## 一、结论表

| 项目 | 结果 | 依据 |
| --- | --- | --- |
| 原始 `apply_379.ps1` 应用池断言正确 | PASS | 干跑实测 `PASS 站点根应用 mabinogi-web/ 的应用池 = DefaultAppPool（实际 'DefaultAppPool'）` + `PASS applicationHost.config 站点根 applicationPool = 'DefaultAppPool'` |
| 只改断言，未动其他逻辑 | PASS | `DIFF_BACKFILL.txt`：替换片段 + 全文行数 128→136，其余零改动 |
| 语法可解析 | PASS | `Parser::ParseFile` 语法错误数 = 0 |
| 原件留存 + 哈希 | PASS | `381R\backup\apply_379.ps1.ORIG_1D07663F`，哈希与原文件逐字一致 |
| 38 项清单重算 | PASS | 条目集合不变（仍 38 项），仅 `apply_379.ps1` 哈希变化；自校验不符 0 |
| `check_379.ps1` | PASS | 结论 `FAIL=0`，含三页锁定核心 8120 字符逐字一致、fail-closed 未变、无口令明文 |
| 生产零写入 | PASS | 三页哈希仍 = 已部署候选值；`state.tsv` 仍 0 B；服务 Running、`w3wp` 仍 5884 |
| Git | PASS | 普通提交 main，无 force；工作区 clean，本地 = Gitea main |

## 二、回灌细节

| 项 | 值 |
| --- | --- |
| 目标文件 | `<DEPLOY-ROOT>\G22-379\apply_379.ps1` |
| 回灌前 | `1D07663F（前 8 位；完整值仅本地保留）`，7,362 B，128 行 |
| 回灌后 | `37029A55（前 8 位；完整值仅本地保留）`，8,314 B，136 行 |
| 原件备份 | `<DEPLOY-ROOT>\G22-381R\backup\apply_379.ps1.ORIG_1D07663F`（哈希 = 回灌前，逐字节一致） |
| 参照副本 | `<DEPLOY-ROOT>\G22-382\apply_379_fix382.ps1`，`DE0E0561（前 8 位；完整值仅本地保留）` |
| 379 清单 | `SHA256SUMS.txt` 现 `C9864C63（前 8 位；完整值仅本地保留）`，38 项 |

改的是什么：

```
-   $sp = & $appcmd list site "mabinogi-web" /text:applicationDefaults.applicationPool
-   Chk ($sp -eq $AppPool) "站点 mabinogi-web 的应用池 = $AppPool（实际 '$sp'）"
+   $spSite = 站点级取值（保留作对照，恒为空）
+   $sp     = & $appcmd list app "mabinogi-web/" /text:applicationPool
+   INFO  站点级 applicationDefaults.applicationPool=''（IIS 无此节点）
+   Chk   站点根应用 mabinogi-web/ 的应用池 = DefaultAppPool（实际 'DefaultAppPool'）
+   Chk   applicationHost.config 站点根 applicationPool = 'DefaultAppPool'
```

与 382 副本的差别只有一处文案：382 副本里那条 `Chk` 的消息误把 `'… = ' + $AppPool` 拼在引号外，导致日志显示成 `PASS applicationHost.config 站点根应用池 = `（值丢失）。回灌版改为括号整体拼接，实测已正确显示 `'DefaultAppPool'`。这是显示层修正，不影响判定逻辑。

## 三、重新验收证据

1. **干跑（只读，不写任何文件）**：`apply_379.ps1 -DryRun`，`IsAdmin=True`，`沙箱=False`，末尾 `DRY-RUN 结束：未写入任何文件  FAIL=0`，退出码 0。证据 `EVIDENCE\02-dryrun-after-backfill.txt`。因三页已是候选件，脚本按设计走 `NOTE 已是候选件（重复执行）` 分支，不误判。
2. **`check_379.ps1`**：`结论 FAIL=0`，退出码 0；其中三页锁定核心逐字一致（8,120 字符）、`fail-closed` 未变、`IpAllowed`/`GmAuthLog` 唯一、无口令明文。证据 `EVIDENCE\03-check379-after-backfill.txt`。
3. **生产零写入**（提权只读）：三页 `1FB1F854…` / `6DC589E5…` / `081C776F…`（mtime 均 2026-12-25 20:46:37，本轮未改）；`state.tsv` 0 B、mtime 22:00:09（上一轮部署时创建）；`_gm_auth.log` 34 行、mtime 22:00:40（本轮未追加）；`_gmfail` ACL 四段未变；W3SVC/WAS Running，`w3wp` 仍为 5884。证据 `EVIDENCE\04-production-untouched.txt`。
4. **台账**：`FIX-20261225-003`（回灌）、`TEST-20261225-044`（复验）、`TODO-20261225-040`（更新 TODO-039：回灌项关闭，剩 2 项）。
5. **check / selfcheck**：双 PASS，见 `CHECK_SELFCHECK.txt`。

## 四、回滚（如需撤销回灌）

```powershell
Copy-Item -LiteralPath '<DEPLOY-ROOT>\G22-381R\backup\apply_379.ps1.ORIG_1D07663F' `
          -Destination '<DEPLOY-ROOT>\G22-379\apply_379.ps1' -Force
# 校验应回到 1D07663F（前 8 位；完整值仅本地保留）
# 再把 SHA256SUMS.txt 中 apply_379.ps1 一行改回该哈希与 7362 B（或用本轮 recalc 脚本反向重算）
```

回灌只影响部署脚本，**不影响已部署的生产三页**：真要退回旧版页面，走 `rollback_379.ps1 -Stamp 20261225_220009 -Commit`。

## 五、仍未闭环的两项（不在本轮授权内）

1. 应用池进程回收后锁定状态是否保留（需回收，任务卡禁止）。
2. 生产实机连续 5 次错口令的 5 分钟锁定与 `lock` 审计行（需触发，任务卡禁止）。

## 六、交付物

| 文件 | 说明 |
| --- | --- |
| `REPORT_381R.md` | 本报告 |
| `DIFF_BACKFILL.txt` | 回灌逐行差异 + 前后哈希 + 行数对比 |
| `EVIDENCE\01-backfill-diff.txt` | 同 DIFF 副本（证据编号化） |
| `EVIDENCE\02-dryrun-after-backfill.txt` | 回灌后干跑原始输出（FAIL=0） |
| `EVIDENCE\03-check379-after-backfill.txt` | `check_379.ps1` 原始输出（FAIL=0） |
| `EVIDENCE\04-production-untouched.txt` | 生产三页/状态/审计/ACL/服务只读核对 |
| `backfill_381.ps1` / `recalc_379_sums.ps1` / `probe_prod_untouched.ps1` | 回灌、清单重算、零写入探针脚本 |
| `backup\apply_379.ps1.ORIG_1D07663F` | 回灌前原件字节备份 |
| `SHA256SUMS.txt` | 本轮稳定交付件哈希 |
| `CHECK_SELFCHECK.txt` / `GIT_STATUS.txt` | 双检记录与 Git 三面状态 |

## 七、收尾实测（提交/推送/镜像）

| 项 | 值 |
| --- | --- |
| 首个提交 | 34cd92d [G22-381] 379 应用池断言回灌（site→app 取值）+ 38 项清单重算 + 回灌后复验 FAIL=0 |
| 本次收尾 HEAD | 8b9f966 [G22-381] 双检记录回填（收尾复跑 PASS） |
| 推送 | 5285e80..8b9f966  main -> main，普通 push，无 force |
| 本地 / Gitea main | 8b9f9666（前 8 位；完整值仅本地保留）（一致），工作区 clean |
| GitHub 只读镜像 | https://github.com/weiwei52o/g22-ops.git 已同步到 8b9f966；push_mirror 最近 last_update 2026-12-25 22:15:09、last_error 为空 → **本轮镜像恢复成功**（G22-382 记录的 emote address is not allowed 已被用户侧处理，助手未改任何出站策略） |
| 双检 | check PASS、selfcheck PASS（详见 CHECK_SELFCHECK.txt） |
| 台账 | CHG-20261225-051、FIX-20261225-003、TEST-20261225-044、TODO-20261225-040；已 handoff |
| 交付目录占用 | 13 文件 / 约 396 KB |
