# G22-331R-4 报告：R-3 第二轮（B 时点）原始证据入仓补齐

> 轮次：G22-331R-4（R-3 补正轮，只补齐证据入仓，不重跑任何监视/服务器脚本，不改任何既有脚本）
> 日期：2026-12-29（UTC+8）　基线 HEAD：`902c5c55d60e764c162afbcfe7de040ee241716f`（R-3 收口提交 B）

## 1. 背景与缺口

G22-331R-3 在提交 B（`902c5c5`）上实际执行过第二轮双检（`final2` 轮），并在交付目录写下了
`logs\final2_check.log`、`logs\final2_selfcheck.log`、`logs\final2_three_end.txt` 三份原始证据；
但提交 B 只入仓了 A 时点（`final` 轮）的两份日志 + `CHECK.log` + A 时点三端回执，**B 时点三件未入仓**。
本轮的缺口与 `154e49c` 时 R-2 的 `final_three_end.txt` 未入仓属同类。

## 2. 本轮动作与结果

| 步骤 | 动作 | 结果 |
| --- | --- | --- |
| 1 | 从 `07_Deploy\G22-331R-3\logs\` 取 3 份原件（只读，不改字节） | 见 §3 哈希表 |
| 2 | 计算 SHA256 / 大小并与入仓后副本、GitHub blob 三方比对 | 3/3 完全一致（`evidence\E02_GH_BLOB_COMPARE.txt`） |
| 3 | 原字节补入仓库 `docs/G22-331R-3/logs/`（`.gitignore` 的 `**/logs/` 命中，`git add -f`） | 提交 C `9ac1fd98…` 的 3 个 A（新增）条目 |
| 4 | 更新 `RECEIPTS.md`：§4 改为「A 时点 / B 时点严格分离」表，新增 §5 说明 B 时点三件入仓 | 旧 `RECEIPTS.md` 哈希 `8688200F…BB7F` 记录在 `CORRECTION_LOG.md`，新哈希进入 `SHA256SUMS.txt` 对应行 |
| 5 | 提交 C 推 Gitea、GitHub；再提交 D 把本轮回执放进 `docs/G22-331R-3/r4_receipts/` 并推送 | 回执见 `logs\push_receipt_C.txt`、`logs\three_end_at_C.txt`、`logs\push_receipt_D.txt`、`logs\three_end_at_D.txt` |

## 3. B 时点三件原始证据（交付原件 = 仓库 = GitHub）

| 文件 | 时点 | 字节 | SHA256 | Git blob |
| --- | --- | --- | --- | --- |
| `logs\final2_check.log` | B（`# head=902c5c55…`；`started=2026-12-29T14:36:25`；`RESULT PASS=22 FAIL=0 SKIP=0`） | 2401 | `8A2D8B87A56E0093188714FC07785F74E7B830EE631EBEA160966BB5A581AC34` | `0fa71c8b8c507baeb099f15712faa8f280ab31b6` |
| `logs\final2_selfcheck.log` | B（校验对象 `final2_check.log`；`SELFCHECK RESULT PASS=12 FAIL=0`） | 1130 | `6FD446E319421FC44FC161722A506F06D8A4C8576B2025E07C5F35540C607887` | `3e065931cb9aba362294d102e65c169da5da6dfb` |
| `logs\final2_three_end.txt` | B（captured 14:36:24 +08；三端 main=`902c5c55…`；`三端 main 一致 = YES`） | 781 | `60B2B40C9179C01D402378CB33329E14CF5EF26E7954B82990FDBD8930F09D81` | `55819073ffa9c31c05284453bf2bf728374ca9b4` |

GitHub contents API（`?ref=9ac1fd98…`）返回的 `size` 与 `sha`（blob）与上表逐项一致，原始回显在 `logs\three_end_at_C.txt`。

## 4. A 时点 / B 时点口径（与 RECEIPTS.md §4 对齐）

| 轮次 | 时点 | 执行 HEAD（日志头 `# head=`） | 日志 |
| --- | --- | --- | --- |
| `final` | **A 时点**（交付提交 `b68243c` 当次） | `b68243ccf1ac02f0b9149f41ba44b02a005298f3` | `logs\final_check.log`、`logs\final_selfcheck.log`（拼成 `CHECK.log`） |
| `final2` | **B 时点**（收口提交 `902c5c5` 当次） | `902c5c55d60e764c162afbcfe7de040ee241716f` | `logs\final2_check.log`、`logs\final2_selfcheck.log` |

- `CHECK.log` 只由 **A 时点 final 轮**两份日志拼接，**不代表 B 提交上的执行结果**；B 时点结论只以 `final2_*` 为准。
- 本轮未重跑任何双检/服务器/监视脚本；三份日志是 2026-12-29 14:36:25～14:36:29 的原始执行产物，本轮零改动字节。

## 5. 提交链与三端

| 提交 | 内容 | 说明 |
| --- | --- | --- |
| `9ac1fd9831925cc64b44587d6cd5d575c7305f15`（C） | A：`docs/G22-331R-3/logs/final2_check.log`、`final2_selfcheck.log`、`final2_three_end.txt`；M：`docs/G22-331R-3/RECEIPTS.md`、`docs/G22-331R-3/SHA256SUMS.txt` | 既有证据零删除；两个 M 是任务第 4 步「更新 RECEIPTS.md」与其哈希登记的自洽需要，旧哈希留档于 `CORRECTION_LOG.md`、`evidence\E01_B_TIME_EVIDENCE_HASHES.txt` |
| D（本条回执文件入仓提交） | A：`docs/G22-331R-3/r4_receipts/**`（本轮报告、更正记录、证据、C 的 push 与三端回执） | 纯新增；D 自身的 push 回执与三端回执保存在交付目录 `logs\push_receipt_D.txt`、`logs\three_end_at_D.txt` |

- push：`git push origin main` 与 `git push github main` 对 C 均 exit 0（`902c5c5..9ac1fd9  main -> main`）；D 的 push 回显见 `logs\push_receipt_D.txt`。
- 三端 main：C 时点捕获为 `三端 main 一致 = YES`（`logs\three_end_at_C.txt`）；D 时点捕获见 `logs\three_end_at_D.txt`。
- tag：本地 30 个 tag 未动，未新建、未移动、未重建（R-3 门禁 C-04/C-19 于 HEAD=C 复跑 PASS）。

## 6. 回归核对（只读）

在提交 C 上复跑 R-3 既有只读门禁（脚本未作任何修改）：`check.ps1` → **PASS=22 FAIL=0 SKIP=0，EXIT=0**，全文落盘 `evidence\E04_R3_GATE_AT_C.txt`；其中 C-08（改动均在 `docs/G22-331R-3/**`，outside=0）、C-13（SHA256SUMS 12/12）、C-14（覆盖 12/12）、C-18（三端 main 同 `9ac1fd9`）均 PASS。该次门禁输出仅作回归核对证据，原 `CHECK.log` 与 A/B 两份日志均未被改写。

## 7. 结论（PASS / BLOCKED / NOT TESTED）

- **PASS**：B 时点三件原始证据哈希/大小与交付原件逐字节一致，已入仓并进入 GitHub（blob 三方一致）；`RECEIPTS.md` 已区分 A/B 时点；三端 main 同步；既有 tag 与 R-1/R-2 交付内容零改动。
- **BLOCKED**：无（本轮范围内）。
- **NOT TESTED**：未重跑双检、未启停任何服务、未进游戏、未做任何实机验证（本轮边界不允许，也非本轮目标）。

## 8. 边界声明

只读生产；未改 `youyou.mint`、`shangdian.mint`、ItemDB、数据库；未启停服务器；未运行 BAT/CMD；未进游戏；未碰 1111/123123；未改 `check.ps1`/`selfcheck.ps1`/`run_check.ps1`/`make_manifest.ps1`；未改 R-1/R-2 正式交付内容；未移动/重建 tag；未使用 force/amend/rebase/reset。
