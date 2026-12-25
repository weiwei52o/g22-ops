# G22-357F｜部署脚本写入失败保护补强（不部署）

- 定位：**G22-357D 的脚本补强版**。357D 解决「前置校验缺口 + 单服回滚边界」，357F 解决「写入失败后的状态误判 + 预校验与复制/备份之间的竞态 + 生产路径误指定」。
- 只改 `apply.ps1`、`rollback.ps1`；三项 `.mint`、staged 包、登记表、`verify.ps1`、`build_staged.ps1` 未动。
- 生产零写入：六目标哈希仍全部等于登记 `before_sha`；未启停服务、未改数据库。
- **本任务不代表部署授权**；`apply.ps1` / `rollback.ps1` 均未对生产执行（只跑过 `-DryRun`）。

## 文件

| 文件 | 说明 |
|---|---|
| `G22-357F_部署脚本写入失败保护补强报告.md` | 主报告：改动逐项、退出码语义、写入时序、15 类模拟 + 6 份 DryRun 结论、边界与回滚方案 |
| `REVIEW-INDEX.md` | GitHub 在线复核直达索引（逐份文件链接） |
| `DIFF-apply.ps1.unified.diff` | apply 相对 357D 的完整 diff（+196/−36） |
| `DIFF-rollback.ps1.unified.diff` | rollback 相对 357D 的完整 diff（+22/−1） |
| `SCRIPT-SHA256.csv` | 七文件字节数与 SHA256 |
| `PARAM-SAFETY.md` | `-BaseDir`/`-Root`/`-AllowCustomPath` 定义、全部引用、误指定后果与三道防线 |
| `TEST-EVIDENCE-INDEX.md` | 证据逐份说明与复跑方式 |
| `scripts/` | apply / rollback / simF / simFR 四份全文（`.txt` 后缀保字节原样） |
| `test-evidence/` | 30 份证据（DryRun 6、故障模拟 15、快照与汇总） |

## 关键哈希

- `apply.ps1`：19,767B / `0F4D3BC927F69DEC003F15DE98F512189254F162B4BBF3B0DB3A2B87D4B444B5`（UTF-8 无 BOM、纯 LF、AST 0 错）
- `rollback.ps1`：7,878B / `4A7913D5E7E79CF6F7ED0026CF6DFDCE8395F226A970E779A1B0BD2B7DE8E009`（同规格）
- 回退目标（357D 版）：apply 11,020B `311A0978…`、rollback 6,555B `A44A57BE…`，备份在 `03_Project_Memory\_backups\20261225_080957\`
