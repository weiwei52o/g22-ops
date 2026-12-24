# G22-357D 目录索引（部署与回滚脚本安全补强）

| 内容 | 文件 |
|---|---|
| 复核报告（结论、对照表、模拟结果、遗留） | `G22-357D_部署与回滚脚本安全补强报告.md` |
| apply.ps1 改前→改后 unified diff | `DIFF-apply.unified.diff` |
| rollback.ps1 改前→改后 unified diff | `DIFF-rollback.unified.diff` |
| 脚本哈希登记（改前/改后 字节+SHA256） | `SCRIPT-SHA256.csv` |
| 改后脚本全文（供在线复核） | `scripts/apply.ps1.txt`、`scripts/rollback.ps1.txt` |
| 22 份测试证据与判读要点 | `TEST-EVIDENCE-INDEX.md`、`test-evidence/` |
| 敏感信息检查 | `SENSITIVE-CHECK.txt` |

关键哈希：
- apply.ps1 `311A09780FF5C04C5A62D655E295129FB713BA321BBA756AA4C085BE93E11961`
- rollback.ps1 `A44A57BE219FF234D7FA9BA8C1ACCF5FB4CF57EE92266F8DE953A35395F3E9C4`

状态：脚本补强完成，等待复核。**未执行 apply.ps1 / rollback.ps1，未部署、未启停服务。**
