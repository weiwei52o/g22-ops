# G22-357D 六种 DryRun 完整输出（both / ch1 / house × apply / rollback）

全部在 **真实现役路径** `D:\G22_CENTER\01_Server\Production` 上以 `-DryRun` 只读执行；
脚本：`apply.ps1`（`311A0978…`）、`rollback.ps1`（`A44A57BE…`）；解释器 `pwsh -NoProfile`。

## 结论先行

| 项 | 结果 |
|---|---|
| 六次 DryRun 退出码 | 6/6 = 0 |
| apply 计划文件数 | both 6、ch1 3、house 3，路径全部落在白名单三条 rel 内 |
| rollback 判定 | 6 个目标全部 `SKIP 已是改前状态` → **生产确实未打补丁** |
| 是否有任何写入 | 无。DryRun 分支在写盘前 `exit 0`，未创建 `apply_backup_*` |

## 1. `apply.ps1 -Env both -DryRun`

```
apply 前置校验 PASS：6 个目标（-Env both）
  计划 ch1    Zhengzong\castlenpc\tailormgr.mint
  计划 house  Zhengzong\castlenpc\tailormgr.mint
  计划 ch1    Zhengzong\itemnpc\effecttool.mint
  计划 house  Zhengzong\itemnpc\effecttool.mint
  计划 ch1    Zhengzong\xinshou.mint
  计划 house  Zhengzong\xinshou.mint

DryRun：仅校验与列计划，未写入任何文件、未创建备份目录。
```

退出码 0。原文：`test-evidence/V1_apply_dryrun_both.txt`

## 2. `apply.ps1 -Env ch1 -DryRun`

```
apply 前置校验 PASS：3 个目标（-Env ch1）
  计划 ch1    Zhengzong\castlenpc\tailormgr.mint
  计划 ch1    Zhengzong\itemnpc\effecttool.mint
  计划 ch1    Zhengzong\xinshou.mint

DryRun：仅校验与列计划，未写入任何文件、未创建备份目录。
```

退出码 0。原文：`test-evidence/V1_apply_dryrun_ch1.txt`

## 3. `apply.ps1 -Env house -DryRun`

```
apply 前置校验 PASS：3 个目标（-Env house）
  计划 house  Zhengzong\castlenpc\tailormgr.mint
  计划 house  Zhengzong\itemnpc\effecttool.mint
  计划 house  Zhengzong\xinshou.mint

DryRun：仅校验与列计划，未写入任何文件、未创建备份目录。
```

退出码 0。原文：`test-evidence/V1_apply_dryrun_house.txt`

## 4. `rollback.ps1 -Env both -DryRun`

```
回滚来源：D:\G22_CENTER\03_Project_Memory\_backups\20261225_G22-357
环境范围：both（本次 6 个目标）

SKIP     ch1 Zhengzong\castlenpc\tailormgr.mint 已是改前状态，无需回滚
SKIP     house Zhengzong\castlenpc\tailormgr.mint 已是改前状态，无需回滚
SKIP     ch1 Zhengzong\itemnpc\effecttool.mint 已是改前状态，无需回滚
SKIP     house Zhengzong\itemnpc\effecttool.mint 已是改前状态，无需回滚
SKIP     ch1 Zhengzong\xinshou.mint 已是改前状态，无需回滚
SKIP     house Zhengzong\xinshou.mint 已是改前状态，无需回滚
rollback: DryRun PASS（未改动任何文件）
```

退出码 0。原文：`test-evidence/V2_rollback_dryrun_both.txt`

## 5. `rollback.ps1 -Env ch1 -DryRun`

```
回滚来源：D:\G22_CENTER\03_Project_Memory\_backups\20261225_G22-357
环境范围：ch1（本次 3 个目标）

SKIP     ch1 Zhengzong\castlenpc\tailormgr.mint 已是改前状态，无需回滚
SKIP     ch1 Zhengzong\itemnpc\effecttool.mint 已是改前状态，无需回滚
SKIP     ch1 Zhengzong\xinshou.mint 已是改前状态，无需回滚
rollback: DryRun PASS（未改动任何文件）
```

退出码 0。原文：`test-evidence/V2_rollback_dryrun_ch1.txt`

## 6. `rollback.ps1 -Env house -DryRun`

```
回滚来源：D:\G22_CENTER\03_Project_Memory\_backups\20261225_G22-357
环境范围：house（本次 3 个目标）

SKIP     house Zhengzong\castlenpc\tailormgr.mint 已是改前状态，无需回滚
SKIP     house Zhengzong\itemnpc\effecttool.mint 已是改前状态，无需回滚
SKIP     house Zhengzong\xinshou.mint 已是改前状态，无需回滚
rollback: DryRun PASS（未改动任何文件）
```

退出码 0。原文：`test-evidence/V2_rollback_dryrun_house.txt`

## 判读要点

1. apply 三次 DryRun 证明**登记表与真实生产现状对得上**：6 个目标的现役哈希都等于 `before_sha`，staged 的哈希都等于 `after_sha`。若任一不符，前置校验会以 exit 1 中止并列错误项（见 `SIMULATION-LOG.md` T1–T3）。
2. rollback 三次 DryRun 的 6 个 `SKIP` 是**生产未部署的反证**：如果 357 三项修复已经被写入生产，这里应显示「可回滚」而非「已是改前状态」。
3. 两次脚本都没有自动创建 `apply_backup_*` 目录，说明 DryRun 分支确实在写盘之前退出。
