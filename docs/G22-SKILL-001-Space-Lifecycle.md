# G22-SKILL-001 空间生命周期管理与防无限膨胀规则（V2.3.7 → V2.3.8）

- 执行日期：2026-12-23
- 基线版本：V2.3.7（统一中心 D:\G22_CENTER 路径归一版）
- 目标版本：V2.3.8（统一中心路径归一 + 空间生命周期版）
- 任务性质：只补规则，不顺带清理或迁移现有约 24GB 历史归档

## 一、修改文件清单

| # | 文件 | 改动前 | 改动后 | 说明 |
| --- | --- | --- | --- | --- |
| 1 | `…\user_skills\g22-permanent-memory\SKILL.md` | 108,223 B / SHA256 `5FDCAB73…` | 115,735 B / SHA256 `649E4415…` | 新增 §53（53.1–53.8）；§0.0 第 12 条铁律；§16 补 space_maint；frontmatter/H1/§0.0 版本号升 2.3.8 |
| 2 | 同目录 `config.json` | 14,541 B / `2B7CD7C4…` | 16,843 B / `19F7FC18…` | `skill_version=2.3.8`；两处 `migration_package` 指向 v2.3.8 包；新增 `space_lifecycle` 机器块；`skill_supplement` 追加本轮说明 |
| 3 | 同目录 `scripts\mem.ps1` | 72,165 B / `6C71758D…` | 74,233 B / `E831AD6A…` | `baseline` 增空间生命周期段；`selfcheck` 增空间条款检查段（config.space_lifecycle + SKILL 关键词 + AGENTS 指向） |
| 4 | `D:\G22_CENTER\06_Documentation\AGENTS.md` | 44,551 B / `4B724012…` | 45,989 B / `C3BBFF87…` | 标题升 V2.3.8；顶部增 V2.3.8 说明；§8 边界新增空间生命周期硬规则五条 |
| 5 | `D:\G22_CENTER\03_Project_Memory\技术知识库\G22-Permanent-Memory-v2.3.8-Full.txt` | —（新） | 267,664 B / `1CE19E1F…` | skillseal 自动生成的完整迁移包（5 项内嵌 + 逐文件 SHA256） |
| 6 | legacy 镜像 `C:\Users\youyou\.codebuddy\skills\g22-permanent-memory` | 旧版 | 同步 SKILL.md / config.json / scripts\mem.ps1 | selfcheck「镜像与主副本一致」通过 |
| 7 | `_registry\skill_seal.json` | v2.3.7 | v2.3.8（封版 2026-12-23 16:04:23，5 文件） | 封条 |

备份与回滚点：

- 改前基线备份：`D:\G22_CENTER\03_Project_Memory\Skill历史版本\v2.3.7_20261223_160212\`（含 manifest.txt）
- 改后基线备份：`D:\G22_CENTER\03_Project_Memory\Skill历史版本\v2.3.8_20261223_160445\`
- 回滚方式：把 v2.3.7 备份目录的 4 个文件整目录回填到主副本与镜像，重跑 `mem.ps1 skillseal` 重封 v2.3.7

## 二、规则变更说明（只补缺失，不改既有）

新增 **SKILL §53 空间生命周期管理**，八个小节：

1. **53.1 新增文件五分类（强制）**：现役资产 / 原版母本 / 必要备份 / 历史归档 / 临时产物。不能分类＝D 类，登记 + 保留 + 待人工裁定；既不默认永久保留，也不默认删除；分类冲突按更保守一类管。
2. **53.2 防重复备份**：不因小改复制整包；优先文件级备份 + 变更清单 + SHA256；整包备份必须写明必要性/位置/替代方案；已有原版母本不再造同类母本；同哈希≠可删（运行依赖副本、三分服 data_0000x、隔离区回滚件必须保留）。
3. **53.3 临时产物生命周期**：收尾五类必查（临时解包 / 构建中间产物 / 重复崩溃转储 / 临时数据库与导出 / 过期日志与诊断），确认无用途、无引用、无恢复价值后清理，删前留清单、删后核空间。
4. **53.4 历史归档管理**：每份归档必须具备来源、版本/日期、用途、保留理由四要素；同一对象只留「最后可用 + 唯一可回滚」两份；唯一可恢复版本永不删；外置是降盘首选、不是删除。
5. **53.5 任务结束空间增量记录**：涉及新增/复制/解包/构建/备份的任务，`log` 必记五字段（新增文件数与占用 / 临时文件是否清理 / 是否产生重复副本 / 是否替换旧版本 / 最终空间变化）；普通代码分析、只读检索、纯文档任务不做全盘扫描。
6. **53.6 三层分工**：规则层＝§53；执行层＝`05_Tools\Scripts\_tools\space_maint.ps1`（默认 DryRun，`-Apply` 才删，UTF-8 **BOM**）；调度层＝计划任务 `G22_SPACE_MAINT`（每日 04:30，退出码非 0 即异常）。脚本白名单只碰三类，永不碰正式服务端/客户端/仓库/`_db`/`_attach`/`_quarantine`/`_dist`/`_dump`/junction。
7. **53.7 禁止事项**：不删结构性重复、原版母本、唯一回滚点、SQL 在用文件；不为凑容量删有价值资料；不通配符批量删；不跨项目代管（g20s2 / luoqiG28 / Tools）。
8. **53.8 验收口径**：分类与容量、重复副本判定、临时产物结论、空间前后值、check/selfcheck PASS、涉代码时按 §51 提交推送。

配套改动（不改变功能语义，只做登记与自检）：

- §0.0 增第 12 条铁律「新增文件必分类、任务结束必记账」，铁律总数据此改为十二条（原 11 条原文未动）。
- §16 命令速查补 `space_maint.ps1` 一行（默认 DryRun，`-Apply` 才删）。
- `config.json` 新增 `space_lifecycle` 机器块（五分类、五字段、禁删清单、脚本/任务路径与调度、基线审计结论）。
- `mem.ps1 baseline` 打印五分类、执行层脚本、计划任务；`selfcheck` 新增「空间生命周期（V2.3.8 §53）」段，config 字段缺失、五分类数量不为 5、SKILL 七个关键词缺失、AGENTS 无 §53 指向，任一即 FAIL。
- `AGENTS.md` §8 边界新增空间生命周期硬规则五条并指向 §53。

**未做**：未改 §1–§52 任何既有条款；未改 `space_maint.ps1` 行为、未改 `G22_SPACE_MAINT` 配置；未触碰正式游戏资产、数据库、SQL 物理路径；未启动/停止任何服务；未清理或迁移 `07_Archives` 约 24GB 历史归档。

## 三、验证结果

| 项目 | 结果 |
| --- | --- |
| `mem.ps1 check` | **PASS**（事件流 2396 条可解析，指纹全部一致） |
| `mem.ps1 selfcheck` | **PASS**（含新增空间段 12 项全绿；封条 v2.3.8 5 文件一致；镜像一致；台账↔事件流 14 条无重号） |
| `config.json` JSON 合法性 | PASS（`ConvertFrom-Json` 可解析，`skill_version=2.3.8`） |
| `mem.ps1` 语法解析 | PASS（PowerShell Parser，无错误） |
| Skill 版本一致性 | SKILL frontmatter / H1 / §0.0 / config / 封条 均为 2.3.8 |
| 版本基线 | `Skill历史版本\v2.3.8_20261223_160445` 存在 |
| 迁移包 | `G22-Permanent-Memory-v2.3.8-Full.txt` 267,664 B，已封入封条 |
| 台账 | `SKILL-20261223-004`（11 版本记录）、`CHG-20261223-024`（03 变更） |
| 空间增量 | 新增迁移包 +267,664 B；skillseal 追加的 `v2.3.8-Full-r2.txt`（同大小、仅生成时间行不同）已删，保留件同哈希可查 |
| 正式环境 | 未启停服务；SQL 19 库 ONLINE、IIS 18085 HTTP 200（本轮未触碰，状态沿用 G22-280 收尾实测） |

## 四、Git 与回滚

- 仓库：`D:\G22_CENTER\04_Repository\g22-ops`（远程 `http://192.168.1.2:3000/wenwen/g22-ops.git`，main）
- 本轮提交内容：`root/AGENTS.md` 同步 V2.3.8、`docs/G22-SKILL-001-Space-Lifecycle.md` 本文件
- 回滚位置：`Skill历史版本\v2.3.7_20261223_160212\`；Git 侧回退到上一提交即可恢复仓库内文档与 AGENTS 副本
- 说明：Skill 主副本（`…\user_skills\g22-permanent-memory`）与 legacy 镜像不在 Git 管理范围，只受封条与历史版本备份保护

## 五、今后约束（一句话版）

新增文件先分五类，任务收尾记空间增量；不复制整包、不为凑数字删冗余；自动清理只走 `space_maint.ps1` + `G22_SPACE_MAINT`，规则只写在 §53。
