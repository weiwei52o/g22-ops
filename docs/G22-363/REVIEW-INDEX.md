# G22-363 复核索引（REVIEW-INDEX）

一句话：**R3-a 根因＝"实体已改、清单未重算"（3,602,558/662EB0DB 是正确实体，3,602,560/B26CFEC4 是修复前回滚件）；另发现同源 R3-b（npcinfo 清单新实体旧、同尺寸潜伏）；测试台改为 28 条自动断言 + 负例自检，连跑两轮 28/28 PASS，生产分发面零写入。**

## 按"要验证什么"找文件

| 你要确认 | 看这里 |
|---|---|
| R3 根因结论与证据链 | `REPORT.md` §1 |
| 实体候选对照（8 份，含可信等级） | `CANDIDATES.csv` |
| 全清单体检的 2 条不一致 | `MANIFEST-SWEEP.csv` |
| R3-b（npcinfo）判定 | `REPORT.md` §2 |
| 测试台自动断言是否真跑过 | `test-evidence/SANDBOX-TESTS.log`（28/28 PASS）、`test-evidence/SANDBOX-TESTS-run1.log`（第二轮复跑） |
| 测试台是否真能抓错 | `test-evidence/NEGATIVE-SELFTEST.log`（4/4 命中，NEGATIVE-PASS） |
| 生产分发面是否被写过 | `test-evidence/PROD-HASH.csv`（6 件前后 sha/bytes/mtime 全 same） |
| 脚本改了什么、改了多少 | `DIFF-apply.txt`、`DIFF-rollback.txt` |
| 脚本/附件的哈希 | `SCRIPT-SHA256.csv` |
| 脚本原文（可读副本） | `scripts/*.ps1.txt` |

## 关键数字

- 实体：`3,602,558` / `662EB0DBF425A9796A6ABAF2A41830DBAF771990393F767C4FE9478F65FCDB11`（现役，正确）
- 清单登记：`3,602,560` / `B26CFEC41200FCA34DB83BDAFE0DE440B54B92447B5B3D5EE8668E8B8372B415`（修复前版本）
- 差异行：16848 / 16852 / 26300，仅 3 行，净 −2 字节，数值与文案零改动
- 台账条目：CHG-20261215-013（任务号 G22-016）
- 清单体检：1,639 条，不一致 2 条（R3-a SIZE_DIFF、R3-b HASH_DIFF）
- 测试台：28 用例 / 两轮 28-0 / 生产变化 0 / 负例 4-4
- apply.ps1 `DE930351…DB16`（18,165 B）、rollback.ps1 `AA19F4FF…B17F`（12,116 B）、run_sandbox_tests.ps1 `BBF08315…FB9D`（29,778 B）

## 明确未做（避免误读）

- 未改 `files.txt`、未重签 `.sig`、未更新 `version.txt`、未改 `updates` 任何实体
- 未执行生产 apply/rollback，未生成新发布包
- R3-a / R3-b 的修复动作**均未执行**，只出方案（待单独授权）
- R1 仍 UNTESTED；`ERROR_ALREADY_EXISTS` 根因 UNKNOWN（只做症状加固）
