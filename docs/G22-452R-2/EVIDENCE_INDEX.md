# G22-452R-3 证据索引（POST-TAG 原始证据补齐）

本文件说明 G22-452R-2 遗留的 POST-TAG 证据缺口如何被补齐：**只做原样纳入与索引入账，未重跑、未改写任何 PASS/FAIL 字面**。

## 1. 缺口的性质

- `E05_post_tag_verify.txt`、`E05_post_tag_verify_attempt1.txt` 与 POST-TAG selfcheck 段，均由 `c283373` 提交并推送 tag **之后**执行产生，因此不可能出现在 `c283373` 自身的内容里。
- R-2 当时把 `E05` 声明为"提交后产物不入清单"，属于**口径合理但归档不全**：文件真实存在却没入仓，复核侧只能看报告不能看原件。
- 本轮核实：本机交付目录内两份 E05 原件完整，时间戳、`HEAD`、退出码、逐项结果均在，故按"原始证据存在"分支处理（不是重跑冒充）。

## 2. 证据清单（本地 `G22-452R-2\evidence\`，已镜像至 `docs/G22-452R-2/evidence\`）

| 文件 | 大小(B) | SHA256 |
|---|---:|---|
| `E01_git_chain.txt` | 1,561 | `EF93CEFE2999A1B83186F55D2CCF71E473D04F468646A7A669DF435CFC2E477B` |
| `E02_remote_lsremote.txt` | 561 | `1E556D2D22CCCDF49F1DD84BC30BB466DEB7B85169608FF150924A81E0B68444` |
| `E03_github_api.txt` | 296 | `9987587E0FE50ADA168567B3096F7CF0067F9BC183B1F077524E8317B60FF13F` |
| `E04_corrections.txt` | 2,961 | `6A47351CA29FBFC811D4FEEB865F790C2AEA043078EE10AB54652BED40748973` |
| `E05_post_tag_verify_attempt1.txt` | 1,983 | `CDDC7340D22FC142A9206DD172BFC832EF2BD465F3F81232D4D5140FAABA4F13` |
| `E05_post_tag_verify.txt` | 1,849 | `ABBD8290149866406736704004D141BEFEA74E5F975851C6ABA87B6748B3BC9A` |

## 3. 执行时点与结果（来自 CHECK.log 原始段，未改动）

| 时间 | 门禁 | HEAD | 结果 | 退出码 |
|---|---|---|---|---|
| 2026-12-28 23:07:34 | CHECK | `99264b7` | PASS=64 FAIL=0 | 0 |
| 2026-12-28 23:07:37 | SELFCHECK(PRE-TAG) | `99264b7` | PASS=29 FAIL=0 | 0 |
| 2026-12-28 23:09:19 | POST-TAG VERIFY（attempt1） | `c283373` | PASS=9 FAIL=2（GitHub 443 连接重置） | 1 |
| 2026-12-28 23:10:12 | POST-TAG VERIFY（复跑） | `c283373` | POST-TAG VERIFY PASS，PASS=11 FAIL=0 | 0 |
| 2026-12-28 23:11:22 / 23:12:14 / 23:16:10 / 23:17:13 / 23:18:16 | SELFCHECK(POST-TAG) ×5 | `c283373` | PASS=27 FAIL=2（同上网络原因） | 1 |
| 2026-12-28 23:20:06 | SELFCHECK(POST-TAG) | `c283373` | PASS=29 FAIL=0 | 0 |

## 4. 未做的事

- 未重跑 R-2 的 POST-TAG 门禁来"生成"证据；本轮 R-3 自己的 POST-TAG 结果另存为 `E05b_post_tag_verify_g22-452-final-r3.txt`，不覆盖 R-2 原件。
- 未修改 `REPORT.md` / `DOCUMENT_CORRECTIONS.md` / `ROLLBACK.md` 中任何字面（三处文档修正成果保持 R-2 原样）。
- 未新增、未移动、未覆盖任何既有 tag；`g22-452-final`=`ed2b067`、`-r1`=`99264b7`、`-r2`=`c283373` 全部原指向不动。

## 5. 遗留说明

- R-3 自身的 POST-TAG 段同样是"tag 推送之后"的产物，与 R-2 同一性质；本轮已把它写成独立文件并登记在 CHECK.log 索引中，是否随下一轮提交由幽幽决定。
- 生产、ACL、服务、云盘、账号 1111/123123 全程零操作。
