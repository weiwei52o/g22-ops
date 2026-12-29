# G22-331R-2 前后差异与 SHA256（本轮零修改既有文件，只新增 R-2 材料）

本轮任务卡第一句即为「只补证据和文档，不扩大修改范围」「本轮原则上不改任何现有文件」。
以下逐项核对「开工前 = 开工后」的哈希（sha256），并列出本轮新增物的哈希（全表见 `evidence\E09_NEW_FILES_SHA256.txt` 与 `SHA256SUMS.txt`）。

---

## 1. 既有文件「前 = 后」核对（均为本轮实测，见 E06）

| 对象 | 开工前 SHA256 | 本轮实测 SHA256 | 一致 | 受保护范围 |
| --- | --- | --- | --- | --- |
| 331R-1 交付目录全部 23 项（SHA256SUMS 逐行） | 331R-1 `SHA256SUMS.txt` 记录值 | 23/23 全部相同（ok=23 diff=0 missing=0） | ✅ | 不改 331R-1 任何文件 |
| 生产 `05_Tools\Scripts\_tools\watch_ch01.ps1` | `91c9e111af9d260c3e1e171aef82694e49d9907f63bc17e995b06d967672af05`（R-1 落位件） | 同左（18,783 B，mtime 2026-12-29 13:32:08 未变） | ✅ | 不删不回滚 |
| 仓库 `tools\watch_ch01.ps1` | 同上 `91c9e111…` | 同左 | ✅ | — |
| 331R-1 payload | 同上 `91c9e111…` | 同左 | ✅ | — |
| 落位前旧版（备份，12,396 B） | `1874736b5f95341907c7026eec9f6fed72fb998a24108038b050c24085b3b8f5` | 同左 | ✅ | — |
| 退役旧 bat `server_root\_deprecated\10_频道进度监视.bat` | `2b33bfc7c3a421ec71fffa87506e6e36974abd93411727cf24741e4566c80e76` | 同左（176 B；Production 根与 `_tools` 均无副本） | ✅ | — |
| tag `g22-331r1-final` 对象 | `60d897b6af15c3127c7b00a39b1993edda015c33`（→ f68325d） | 同左 | ✅ | 不动 tag |
| 全部 29 个 tag（含 331r1） | E03 §[5] 列表 | 本轮 check C-04 逐项比对 0 变化（`evidence\E08_TAGS_BEFORE.txt`） | ✅ | 不动历史 |

## 2. 关于 331R-1 `REPORT.md` 的“更新报告前后差异”

- 本轮**没有改** 331R-1 的 `REPORT.md`（哈希 `ABA1DA0D414CC08F38E2A6EE83EA56D710D70A6AA1A7438AF105FF67959ABF58`，与 331R-1 `SHA256SUMS.txt` 记录值逐字相同，见 E06 复核），R-1 报告原文一字未动。
- 本轮所有结论写在**新目录** `G22-331R-2\`：`REPORT.md` / `AUTH_CHECK.md` / `GIT_CHAIN.md` / `E08_SCOPE.md` / `BEFORE_AFTER.md` / `ROLLBACK.md`。所以「前后差异」= 只有新增，没有覆盖。
- 若将来幽幽要求修改 R-1 报告（例如把 R-1 §4 末段的“不落位等于不修”改写），按经验库做法应是**追加勘误段**而不是覆盖原文；本轮不代做。

## 3. 本轮新增文件 SHA256（快照）

（只列关键值；全量见 `evidence\E09_NEW_FILES_SHA256.txt`，该文件在提交前由脚本生成为 40+ 行；最终 `SHA256SUMS.txt` 覆盖全部稳定件）

| 文件 | SHA256 |
| --- | --- |
| `evidence\E01_TASK_CARD_331R1.md`（= vm 原始任务卡逐字节） | `acf28e66e2b3b82c6a4e84e311692a88b8f4b901a536a3f00b9f6563a8b8d674` |
| `evidence\E04_E08_RECEIPT.txt`（内含 E08 原件 sha） | 见 `SHA256SUMS.txt` |
| `evidence\E03_GIT_CHAIN.txt` | 见 `SHA256SUMS.txt` |

## 4. 台账（本轮收尾追加，不改历史行）

- `03_Project_Memory\_registry\events.jsonl`：追加一条 `CHG-20261229-003`（G22-331R-2）；旧行不动。
- `19_交接摘要.md`：顶部追加 R-2 段落；旧文不动。