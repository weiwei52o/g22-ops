# G22-357F 证据索引（逐份说明）

全部证据位于本目录 `test-evidence/`。写入类用例一律在沙箱副本（`07_Deploy\G22-357F\_simF_<HHmmss>\`）执行，生产目录只读。

## 汇总表

| 文件 | 内容 |
|---|---|
| `F-TREE-HASH-EQUALITY.csv` | F 系列（11 例）exit 码 / 全树是否相等 / 变更条目数 |
| `RB-SUMMARY.csv` | rollback 专项（4 例）exit 码与判定 |
| `PROD-SIX-HASH-BEFORE.txt` | 生产六目标哈希核对（全部 = 登记改前哈希）+ 进程快照 |

## 路径保护

| 文件 | 内容 |
|---|---|
| `PF1_path_guard.txt` | 不带 `-AllowCustomPath` 指沙箱：apply/rollback 各 exit 4 的完整输出 |
| `SNAP-PF1_before.txt` / `SNAP-PF1_after.txt` | 该用例前后全树哈希（逐文件 `相对路径|SHA256`） |

## 写入失败与竞态（apply）

| 文件 | 内容 |
|---|---|
| `F1_move_locked.txt` | B1 窗口内目标被 `FileShare.None` 抢占 → Move 失败 → exit 5，列「状态不明」，未误列「未写入」，锁释放后现役仍 = 改前哈希 90EA7F39…，临时件保留待查 |
| `F1b_tmp_tampered.txt` | B0 窗口篡改 `*.g22tmp-*` → 3e-2 拦下 → exit 5，生产**未被替换**（现役仍 90EA7F39…），临时件已删 |
| `F2_staged_changed.txt` | A 窗口篡改 ch1 staged effecttool → exit 2，仅停止、未复制；前两个已写入目标如实列「已写入」 |
| `F3_live_changed.txt` | A 窗口把现役改成第三方内容 → exit 3，拒绝覆盖，第三方哈希 23F02C6C… 现场保留 |
| `F4_postwrite_tamper.txt` | C 窗口（替换后校验前）篡改目标 → exit 3，归入「状态不明」，`误列未写入=False` |
| `F5_prerename_change.txt` | B 窗口（`$lb3` 守卫前）篡改现役 → exit 3，命中「拒绝覆盖」，临时件保留 |
| `F7_live_unreadable.txt` | 现役被独占锁 → 前置校验即 exit 1，生产零写入（连备份目录都未产生副作用） |
| `R1_staged_missing.txt` | staged 缺文件 → exit 1（357D 回归） |
| `R2_scope_violation.txt` | 登记表加 `duanzaoshi` 越界行 → exit 4（357D 回归） |

## 正常路径闭环

| 文件 | 内容 |
|---|---|
| `F6_normal_both.txt` | both 部署 exit 0 → both 回滚 exit 0 |
| `F6_FILE-TRACE.csv` | 六目标三次快照状态（before → after → before） |
| `SNAP-F6_0_before.txt` / `SNAP-F6_1_after_apply.txt` / `SNAP-F6_2_after_rollback.txt` | 三阶段全树哈希，0/2 完全相等 |

## rollback 专项

| 文件 | 内容 |
|---|---|
| `RB1_single_env.txt` | both 部署后只回滚 ch1：exit 0，ch1 回改前、house 保持改后（单服边界不误伤） |
| `RB2_third_hash.txt` | 目标改成第三种哈希：exit 1 REFUSED，现场保留 |
| `RB3_missing_backup.txt` | 删掉一份备份：exit 1 PARTIAL，该文件保持改后哈希，未乱动 |
| `RB4_dryrun.txt` | `-DryRun`：exit 0，全树哈希不变 |

## 真实现役 DryRun（只读，零写入）

| 文件 | 结果 |
|---|---|
| `F0_apply_dryrun_both.txt` / `_ch1` / `_house` | 全 exit 0，打印 6/3/3 个计划目标 |
| `F0_rollback_dryrun_both.txt` / `_ch1` / `_house` | 全 exit 0 |

## 复跑方式

```powershell
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-357F\simF.ps1    # F/PF/R 系列
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-357F\simFR.ps1   # RB 系列（需先有 _simF_* 目录）
```

复跑会新建一个 `_simF_<HHmmss>` 沙箱并**覆盖**本目录同名证据文件；若只需复核，请以本次提交的版本为准。
