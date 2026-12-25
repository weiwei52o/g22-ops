# docs 总目录（G22 运维仓库公开文档区）

本目录是 `g22-ops` 的文档区，承载 G22「幽幽服」运维与整改的过程材料。内容分三层：

| 层 | 位置 | 说明 |
|---|---|---|
| 常驻基线文档 | 本目录根下 `G22_MOD_*`、`G22_OFFICIAL_DIFF.md`、`CREDENTIALS.md`、`EXCLUDED.md`、`MANIFEST-NOTES.md`、`G22-SKILL-001-Space-Lifecycle.md` | 魔改总台账、官方差异、凭据规范（只写规则不写值）、入库排除清单 |
| 专题知识 | `architecture/`、`database/`、`gameplay/`、`operations/`、`known-issues/` | 结构化知识库，长期维护 |
| 任务目录 | `G22-2xx/` `G22-3xx/` | 按任务号归档的报告、diff、脚本副本与测试证据 |

## 近期任务目录（与当前工作直接相关）

| 任务 | 目录 | 内容 |
|---|---|---|
| **G22-357F** | [`G22-357F/`](G22-357F/README.md) | 部署脚本**写入失败保护补强**：写失败后重读目标哈希、第三种哈希列「状态不明」、替换前再校验临时件、`-AllowCustomPath` 生产路径保护 |
| **G22-357E** | 本文件 + [`G22-357D/REVIEW-INDEX.md`](G22-357D/REVIEW-INDEX.md) | 补齐 357D 独立复核材料：16 项故障模拟、六种 DryRun、全树哈希证据、参数安全分析 |
| **G22-357D** | [`G22-357D/`](G22-357D/README.md) | 部署/回滚脚本安全补强（apply 写前 staged 校验、rollback 单服边界） |
| **G22-357A** | [`G22-357A/`](G22-357A/README.md) | 357 三项 `.mint` 修复的部署前专项复核与在线复核索引 |
| G22-345 | `G22-345/` | 公开镜像与安全验收 |
| G22-342 | `G22-342/` | 仓库完整性治理与文档整改 |
| G22-317 | `G22-317/` | 高危物品逻辑修复包（staged） |
| G22-315 | `G22-315/` | FieldQuest 部署与实机验收 |

## 357A 与 357D 的关系（易混点，先看这段）

- `G22-357A/` = **部署前专项复核**：对象是 357 三项 `.mint` 修复包 + 最初那两份 2,773B / 1,909B 的 `apply.ps1`、`rollback.ps1`。里面有三项 `.mint` 的改前/改后代码（`code/`）、三份 unified diff（`diff/`）、`STATIC-CHECK.txt`、`staged_sha256.csv`、`APPLY-SCOPE.csv`、`FAILURE-PATHS`。
- `G22-357D/` = **357A 的脚本补强版本**：只重写 `apply.ps1`（→11,020B）与 `rollback.ps1`（→6,555B），修掉 D1（不校验 staged）与 D2（无 `-Env`、单服回滚被另一服拖成 FAIL）。三项 `.mint` 一个字节没动。
- 因此复核 357D 时，脚本看 `G22-357D/`，`.mint` 改动看 `G22-357A/code/` 与 `G22-357A/diff/`；两份目录的 `staged_sha256.csv` 是同一套六行登记。
- `G22-357F/` = **357D 的脚本再补强版**：只改 `apply.ps1`（→19,767B）与 `rollback.ps1`（路径保护，→7,878B），解决「写失败后状态误判」与「预校验→复制/备份之间被改」两个新风险；仍未部署，三项 .mint 依旧零改动。
- 当前待复核脚本以 `G22-357F/` 为准（`deploy/G22-357/` 同步为 357F 版）；357D / 357A 材料原样保留供对照。

## 复核入口

- 357F 全材料直达链接：[`G22-357F/REVIEW-INDEX.md`](G22-357F/REVIEW-INDEX.md)
- 357D 全材料直达链接：[`G22-357D/REVIEW-INDEX.md`](G22-357D/REVIEW-INDEX.md)
- 357A 全材料直达链接：[`G22-357A/REVIEW-INDEX.md`](G22-357A/REVIEW-INDEX.md)

## 口径提醒

- 静态检查 PASS ≠ 实机验收 PASS；「部署成功（文件已落盘）」≠「功能验收成功」。
- 本仓库是 Gitea `wenwen/g22-ops` 的公开只读镜像，**不含**数据库、玩家数据、完整游戏资源与任何凭据明文。
- 任何目录里的 `apply.ps1` / `rollback.ps1` 都只是待复核脚本，仓库里没有「已部署」的授权含义。
