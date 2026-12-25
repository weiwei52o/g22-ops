# G22-357F 参数安全分析（-BaseDir / -Root / -AllowCustomPath）

## 1. 参数定义与默认值

| 脚本 | 参数 | 默认值 | 作用 |
|---|---|---|---|
| apply.ps1 | `-Env` | `both` | 目标范围：both=6 个（ch1+house×3）、ch1/house=3 个 |
| apply.ps1 | `-BaseDir` | `D:\G22_CENTER\01_Server\Production` | 生产根；现役文件 = `$BaseDir\<GameServer64_ch1\|house>\data\script\<rel>` |
| apply.ps1 | `-Root` | `$PSScriptRoot`（脚本所在目录） | 部署包根；读 `staged_sha256.csv`、`staged\`，写 `apply_backup_<ts>\`、`apply_log_<ts>.csv` |
| apply.ps1 | `-DryRun` | 关 | 只校验+列计划，不建备份目录、不写任何文件 |
| apply.ps1 | `-AllowCustomPath` | 关 | 允许 `-BaseDir`/`-Root` 取非默认值（仅供沙箱测试） |
| rollback.ps1 | `-Env` | `both` | 同上 |
| rollback.ps1 | `-Source` | 自动取 `$Root` 下最新 `apply_backup_*`，否则 `-OrigDir` | 回滚来源目录 |
| rollback.ps1 | `-BaseDir` | 同上 | 生产根 |
| rollback.ps1 | `-Root` | `$PSScriptRoot` | 部署包根 |
| rollback.ps1 | `-OrigDir` | `D:\G22_CENTER\03_Project_Memory\_backups\20261225_G22-357` | 兜底回滚来源（原始改前件） |
| rollback.ps1 | `-DryRun` / `-AllowCustomPath` | 关 / 关 | 同上 |

## 2. 全部引用位置

apply.ps1（行号为当前版本）：

- L24 `[string]$BaseDir = 'D:\G22_CENTER\01_Server\Production'`
- L25 `[string]$Root = $PSScriptRoot`
- L52-61 默认值比对 + 拒绝执行块
- L64-65 生效路径回显（含「默认生产路径 / 自定义路径」标记）
- L67 `Test-Path $Root`（不存在 → exit 4）
- L68 `$csvPath = Join-Path $Root 'staged_sha256.csv'`
- L125 `$live = Join-Path $BaseDir (...)` ← **唯一拼接生产路径的地方**
- L126 `$stg = Join-Path $Root ('staged\' + ...)`
- L176 `$bakDir = Join-Path $Root "apply_backup_$ts"`
- L370 `$logPath = Join-Path $Root "apply_log_$ts.csv"`

rollback.ps1：

- L19-21 三个路径参数、L27-44 默认值比对/拒绝/回显
- L55-56 `$Root` 存在性与登记表
- L77-79 `$Source` 自动选取（`$Root` 下最新 `apply_backup_*`，否则 `$OrigDir`）
- L87 `$live = Join-Path $BaseDir (...)` ← 唯一拼接生产路径的地方

## 3. 误指定后果与防线

| 参数被误改成 | 后果（无防线时） |
|---|---|
| `-BaseDir` 指向别的目录树 | apply 会往该目录写 3/6 个 `.mint`；rollback 会把备份覆盖到该目录的同名文件 |
| `-Root` 指向别的目录 | apply 会读错登记表（可能读到不相干 CSV）、把备份与日志写到别处；rollback 会从错误来源取备份 |

三道防线（本版全部生效）：

1. **默认值比对**：`Normalize-Dir`（`GetFullPath` + 去尾 `\` + 小写）后与硬编码默认值比较，容忍大小写与尾斜杠差异，避免「看起来一样却不相等」绕过。
2. **显式开关**：任一非默认且未带 `-AllowCustomPath` → 打印 `BaseDir / 默认值 / Root / 默认值` 四项，`exit 4`，**在任何文件操作之前**（连 `Test-Path $Root` 都没执行）。
3. **生效路径回显**：正常运行时先打印 `生效路径：BaseDir=…；Root=…；Env=…；默认生产路径 / 自定义路径（-AllowCustomPath 已确认，沙箱/测试）`，复核者可一眼确认作用域。

## 4. 沙箱测试能力未被破坏

所有写入类用例均通过显式 `-AllowCustomPath` + 沙箱 `-BaseDir`/`-Root` 运行（F1/F1b/F2/F3/F4/F5/F6/RB1-RB4），说明加固未牺牲测试流程。沙箱证据见 `test-evidence/`。

## 5. 残留风险（如实记录）

- 防线只覆盖「路径参数」，不覆盖「在默认生产路径下误跑」。后者由任务书流程（部署须单独授权）与 `-DryRun` 先行约束兜底。
- `-OrigDir` 兜底来源未纳入默认值比对（它是回滚来源、不写生产），但其内容仍受「备份哈希必须 = 登记改前哈希」校验，可疑备份一律 REFUSED。
