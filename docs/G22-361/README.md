# G22-361 目录说明

| 文件 | 内容 |
| --- | --- |
| `REPORT.md` | 整改报告（A 官方版回归 / B 脚本停止策略 / C 客户端未受管件 / D 隔离区台账 / E 安全边界） |
| `REVIEW-INDEX.md` | GitHub 直达复核索引 |
| `PRE-PUBLISH-MANIFEST.csv` | 361 四件 before/after（**before == after**，见报告 §1） |
| `SCRIPT-SHA256.csv` | 脚本 + payload 的字节数与 SHA256 |
| `scripts/` | `apply.ps1` / `rollback.ps1` / `verify.ps1` / `run_sandbox_tests.ps1` 全文（`.txt` 保持字节） |
| `test-evidence/` | 20 项沙箱日志、分发链验证、29 条对撞、Mabinogi.dll 取证、下载残留日志、隔离区台账与生产状态 |

## 与 360 的关系

- **360**：把母本那份 +203 字节 pack1 做成"待发布包"，方向是"让分发面追母本"。
- **361**：按复核意见反过来——**回归官方 18,633,016**，结果与现役分发面四件逐字节相同，故**无内容可发布**；真正的落点是替换客户端母本那份 pack1（待批准，属客户端改动）。
- 脚本：361 修掉 360 版「复制异常后仍继续写后续文件」的缺陷，新增 4 条"第 N 项失败后第 N+1 项绝不写入"的直接断言。
