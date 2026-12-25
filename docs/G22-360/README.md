# G22-360 目录说明

| 文件 | 内容 |
| --- | --- |
| `REPORT.md` | 主报告（A/B/C/D/E 五块 + 诚实未完成清单） |
| `REVIEW-INDEX.md` | GitHub 直达复核索引（全部材料逐个链接） |
| `PRE-PUBLISH-MANIFEST.csv` | R2 待发布 4 件的 before/after 字节数与 SHA256 |
| `SCRIPT-SHA256.csv` | 脚本与 payload 的字节数、SHA256 总表 |
| `scripts/` | `apply.ps1` / `rollback.ps1` / `verify.ps1` / `run_sandbox_tests.ps1` 全文（`.txt` 保持字节） |
| `test-evidence/` | 沙箱 15 项日志、pack1 29 条对撞、chunks 复算、清单 diff、离线验证、启动器机制串、客户端/隔离区证据 |

## 一句话定位

- **R2 已备好但未发布**：待发布包在 `D:\G22_CENTER\07_Deploy\G22-360\`（payload 4 件 + 三脚本），生产零写入。
- **R1 只是准备**：双包 itemdb 差异已查清（48639/48640 在两个包里都是韩文），但**没有任何实机证据**，记 UNTESTED。
- **C/D 只做分类与核对**：没删任何文件、没动隔离区一个字节。
