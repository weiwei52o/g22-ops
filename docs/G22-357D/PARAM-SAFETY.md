# G22-357D 参数定义、默认值与路径安全分析

对象：`deploy/G22-357/apply.ps1`、`deploy/G22-357/rollback.ps1`。所有行号对应当前入库版本（apply `311A0978…` / rollback `A44A57BE…`）。

## 1. 参数总表

### apply.ps1

| 参数 | 类型 / 约束 | 默认值 | 语义 |
|---|---|---|---|
| `-Env` | `[ValidateSet('ch1','house','both')]`，默认 `both` | `both` | 本次部署范围。决定参与校验与写入的登记表行；`both` 必须 6 行且每服各 3，单服必须该服恰好 3 行 |
| `-BaseDir` | `[string]` | `D:\G22_CENTER\01_Server\Production` | 生产根。目标文件 = `$BaseDir\GameServer64_<env>\data\script\<rel>` |
| `-Root` | `[string]` | `$PSScriptRoot` | 部署包根：读 `staged_sha256.csv`、读 `staged\<env>\<rel>`、创建 `apply_backup_<ts>` 与 `apply_log_<ts>.csv` |
| `-DryRun` | `[switch]` | `$false` | 只做登记表校验 + 前置校验 + 列计划，写完计划就 `exit 0`；不写文件、不建备份目录 |

### rollback.ps1

| 参数 | 类型 / 约束 | 默认值 | 语义 |
|---|---|---|---|
| `-Env` | `[ValidateSet('ch1','house','both')]`，默认 `both` | `both` | 回滚范围。先按此过滤登记表行，另一服**根本不在本次清单内** |
| `-Source` | `[string]` | 空 → 自动探测 | 回滚来源目录；为空时取 `$Root` 下最新 `apply_backup_*`，仍没有则取 `-OrigDir` |
| `-BaseDir` | `[string]` | `D:\G22_CENTER\01_Server\Production` | 生产根，同 apply |
| `-Root` | `[string]` | `$PSScriptRoot` | 部署包根（登记表来源） |
| `-OrigDir` | `[string]` | `D:\G22_CENTER\03_Project_Memory\_backups\20261225_G22-357` | 357A 阶段留存的改前备份目录，作为兜底来源 |
| `-DryRun` | `[switch]` | `$false` | 只判定每个目标是 `SKIP` / 可回滚 / `REFUSED` / `NOBACKUP`，不做复制 |

## 2. 全部引用位置（逐行）

### apply.ps1

| 行 | 内容 | 用途 |
|---|---|---|
| 16 | `[string]$BaseDir = 'D:\G22_CENTER\01_Server\Production',` | 参数声明与默认值 |
| 17 | `[string]$Root    = $PSScriptRoot,` | 参数声明与默认值 |
| 38 | `if (-not (Test-Path -LiteralPath $Root)) { … exit 4 }` | 部署根存在性（不合法直接 exit 4，零写入） |
| 39 | `$csvPath = Join-Path $Root 'staged_sha256.csv'` | 登记表定位 |
| 97 | `$live = Join-Path $BaseDir ($envDirMap[$r.env] + '\data\script\' + $r.rel)` | 现役目标路径（校验 + 写入 + 回滚判定共用） |
| 98 | `$stg  = Join-Path $Root ('staged\' + $r.env + '\' + $r.rel)` | staged 源路径 |
| 148 | `$bakDir = Join-Path $Root "apply_backup_$ts"` | 本次备份目录 |
| 215 | `$logPath = Join-Path $Root "apply_log_$ts.csv"` | 执行日志 |

### rollback.ps1

| 行 | 内容 | 用途 |
|---|---|---|
| 17 | `[string]$Source,` | 参数声明（无默认值） |
| 18 | `[string]$BaseDir = 'D:\G22_CENTER\01_Server\Production',` | 参数声明与默认值 |
| 19 | `[string]$Root    = $PSScriptRoot,` | 参数声明与默认值 |
| 20 | `[string]$OrigDir = 'D:\G22_CENTER\03_Project_Memory\_backups\20261225_G22-357',` | 兜底备份来源默认值 |
| 34 | `if (-not (Test-Path -LiteralPath $Root)) { … exit 4 }` | 部署根存在性 |
| 35 | `$csvPath = Join-Path $Root 'staged_sha256.csv'` | 登记表定位 |
| 55–58 | `if (-not $Source) { … -Filter 'apply_backup_*' … if (-not $Source) { $Source = $OrigDir } }` | 来源自动探测（最新备份优先，否则兜底） |
| 60 | `if (-not (Test-Path -LiteralPath $Source)) { … exit 4 }` | 来源存在性 |
| 61 | `Write-Host "回滚来源：$Source"` | 把实际使用的来源打印到屏幕（可审计） |
| 66 | `$live = Join-Path $BaseDir ($envDirMap[$r.env] + '\data\script\' + $r.rel)` | 目标路径 |
| 67 | `$src  = Join-Path $Source ($r.env + '__' + ($r.rel -replace '\\','_'))` | 备份文件名规则 `env__rel_下划线化` |

## 3. 路径安全分析

### 3.1 已被硬约束的部分

| 风险 | 现状 | 证据 |
|---|---|---|
| 写入白名单外的脚本（例如 `duanzaoshi.mint`） | 双脚本都有 `$allowRel` 三条白名单 + `$allowTagByRel` tag/rel 匹配表，越界即 exit 4 零写入 | T10 实测「rel 超出本次范围」exit 4；rollback L50–51 同款校验 |
| 相对路径穿越 `..` | 登记表校验阶段拒绝含 `..` 的 `rel`，也拒绝带盘符的 `rel` | apply 登记表范围校验段；rollback 同 |
| 单服误伤另一服 | `-Env` 过滤后另一服不在清单内 | T6a：house 无备份仍 PASS |
| staged 被篡改 | 逐文件校验 staged 存在 + `after_sha` + `after_bytes` | T1/T2 exit 1 零写入 |
| 生产已被改过（第三种哈希） | apply 前置拒绝；rollback 判 `REFUSED` 不覆盖 | T3 exit 1；T7 REFUSED |
| 备份本身可疑 | 备份哈希必须等于登记 `before_sha`，否则 `REFUSED` | T8 |
| 文件被独占导致半写 | 前置用 try/catch 收集为错误项整体中止；写入阶段失败即停并列三张清单 | T4 / T4b |

### 3.2 仍然开放、需要人盯的部分（如实登记）

`-BaseDir` 和 `-Root` 是**可覆盖参数**，脚本按传入值工作，本身不校验「是否等于生产路径」。这带来两个后果：

1. **误指风险**：若有人手工把 `-BaseDir` 指到别的服务器目录（例如 `D:\g22\_newshop\...` 那套历史目录或某个测试副本），脚本会照做，并把它当成生产。脚本只保证「按登记表校验+按登记表写入」，不保证「你指的那个目录就是你以为的那个」。
2. **沙箱即靠此实现**：357D 的 16 个用例正是用 `-BaseDir`/`-Root`/`-Source` 指向 `07_Deploy\G22-357D\_sim_*\`，才做到「写操作全在副本、生产只读」。所以这个口子是**有意保留**的测试能力，不能简单封死。

配套的缓解事实：

- 双脚本启动即打印 `回滚来源：…` 与环境范围；apply 在 `-DryRun` 与正式执行时都先打印 `计划 <env> <rel>` 清单，人工有肉眼复核点。
- 每次执行都在 `-Root` 下留 `apply_backup_<ts>` 与 `apply_log_<ts>.csv`，事后可追溯到底动了哪些文件。
- 本次任务书已明确「不擅自指定 `-BaseDir` 或 `-Root` 指向其他目录」；正式部署命令由用户/运维按默认值执行，不带这两个参数。

### 3.3 建议（不在本次授权范围内，仅登记）

若要进一步收紧，可增加 `-AllowNonDefaultBase` 开关：不显式带该开关时，`-BaseDir` 必须等于内置常量，否则 exit 4。这会同时改掉沙箱测试方式，属于下一次脚本变更，**本轮未做**。
