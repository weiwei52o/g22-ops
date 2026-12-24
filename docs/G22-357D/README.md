# G22-357D 目录索引（部署与回滚脚本安全补强）

**本目录是 `docs/G22-357A/` 的脚本补强版本**：357A 交付的是最初 2,773B / 1,909B 的两份部署脚本 + 三项 `.mint` 修复材料；复核指出 D1（apply 不校验 staged）与 D2（rollback 无环境范围、单服回滚被另一服拖成 FAIL）后，本目录交付重写后的 11,020B / 6,555B 两脚本及其全部测试证据。357A 旧材料**原样保留、未覆盖未删除**。

| 内容 | 文件 |
|---|---|
| **独立复核直达索引（先看这个）** | `REVIEW-INDEX.md` |
| 复核报告（结论、对照表、模拟结果、遗留） | `G22-357D_部署与回滚脚本安全补强报告.md` |
| apply.ps1 改前→改后 unified diff | `DIFF-apply.unified.diff` |
| rollback.ps1 改前→改后 unified diff | `DIFF-rollback.unified.diff` |
| 脚本哈希登记（改前/改后 字节+SHA256） | `SCRIPT-SHA256.csv` |
| 改后脚本全文（供在线复核） | `scripts/apply.ps1.txt`、`scripts/rollback.ps1.txt` |
| 16 项故障模拟完整记录 | `SIMULATION-LOG.md` |
| 六种 DryRun 完整输出 | `DRYRUN-6.md` |
| 全树哈希一致性与 T11 闭环 | `TREE-HASH-EVIDENCE.md` + `test-evidence/TREE-HASH-EQUALITY.csv`、`T11_FILE-TRACE.csv` |
| `-BaseDir` / `-Root` 参数与路径安全分析 | `PARAM-SAFETY.md` |
| 43 份测试证据与判读要点 | `TEST-EVIDENCE-INDEX.md`、`test-evidence/` |
| 可复现测试脚本 | `scripts/sim.ps1.txt`、`scripts/simE.ps1.txt` |
| 敏感信息检查 | `SENSITIVE-CHECK.txt` |

关键哈希：
- apply.ps1 `311A09780FF5C04C5A62D655E295129FB713BA321BBA756AA4C085BE93E11961`（11,020B）
- rollback.ps1 `A44A57BE219FF234D7FA9BA8C1ACCF5FB4CF57EE92266F8DE953A35395F3E9C4`（6,555B）
- 改前（= 357A 版）：apply `4AF2874E…`（2,773B）、rollback `89573ED9…`（1,909B）

状态：脚本补强完成，等待幽幽重新复核。**未执行 apply.ps1 / rollback.ps1，未部署、未启停服务。**
