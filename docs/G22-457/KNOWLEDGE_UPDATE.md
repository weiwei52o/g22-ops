# G22-457 知识档案更新说明（工作包 A 落地记录）

本文件说明：G22-456 的生产改动与事故，**以什么形式、写进了哪些知识档案/台账文件**，以及本轮固化了哪些可复用技术经验。

## 1. 写入原则

- 只走 `mem.ps1 log` / `mem.ps1 hash`，**不手工 Append 台账**（SKILL V2.3.5 §49.7：手工 Append 会制造重号与脱账）。
- **追加不覆盖**：不修改 `07_Deploy\G22-455\`、`07_Deploy\G22-456\` 任何历史交付文档；不修改 `03`/`05`/`08` 既有条目正文。
- 不改 `D:\G22_CENTER\01_Server\Production` 下任何文件（本轮零写入，见 `E04`/`E06`）。

## 2. 实际写入的文件与位置

| 文件 | 变更方式 | 内容 |
| --- | --- | --- |
| `03_Project_Memory\03_修改变更记录.md` | `mem.ps1 log -Type change` 追加 | `CHG-20261229-001`：G22-456 四处定点修正的完整变更条目（前后哈希、大小、四条改动原文、Junction、备份、回滚、测试、证据、备注） |
| `03_Project_Memory\05_失败尝试与纠正记录.md` | `mem.ps1 log -Type failure` 追加 | `FAIL-20261229-001`：`rd` 别名事故 + 根因 + 纠正 + 预防 |
| `03_Project_Memory\08_测试验收记录.md` | `mem.ps1 log -Type test` 追加 | `TEST-20261229-001`：`40000019` 名称映射否定结论与 455 I-05 誤标勘误 |
| `03_Project_Memory\02_历史工作总账.md` | 同上三条各追加 1 行 | 三条编号总账行（含文件列表、结果、专项台账指针） |
| `03_Project_Memory\每日工作日志\<当日>.md` | 同上三条各追加 1 行 | 三条时间戳日志行 |
| `03_Project_Memory\_registry\events.jsonl` | 同上三条各追加 1 条 | 三条事件记录（唯一真源） |
| `03_Project_Memory\_registry\hashes.json` | `mem.ps1 hash -Path` 更新 2 条 | 两条 `youyou.mint` 指纹由 `8fc4daba…ffcf2` 更新为 `91377d44…62fef`，备注指向 `CHG-20261229-001` |

## 3. 登记后自检结果

| 检查 | 登记前 | 登记后 |
| --- | --- | --- |
| `mem.ps1 baseline` 快速完整性 | FAIL（2 项：ch1/house 的 `youyou.mint`） | **PASS**（`E03`） |
| `mem.ps1 check` | — | 退出码 `0`，输出 `完整性检查：PASS` |

## 4. 本轮固化的技术经验（可复用）

1. **PowerShell 别名优先于同名函数**：脚本内不得把辅助函数命名为 `rd`/`ri`/`rm`/`del`/`copy`/`move` 等内置别名；456 因此删掉自己产出的 `CHECK.log` 与 `SHA256SUMS`。读取文本的辅助函数统一命名 `ReadTxt`。
2. **`mem.ps1 log -Files` 多路径的坑**：一次传多个路径时，台账会把它们记成一段带引号的字符串，`Update-Stamp` 的 `Test-Path` 因此跳过，指纹不会重整。可靠做法是 `mem.ps1 hash -Path <单文件>` 逐个登记。
3. **Mabinogi pack 条目名在包头是明文**：pack 头部索引（`LH` 字节，起始 512）里条目名以 Latin1 + NUL 结尾存放，紧跟零填充与 24 字节元数据（seed/zero/off/csize/usize/isc）。因此**只读判定某资源是否在包内**，不需要解包 3.6 GB 的 gfx1，也不需要 python——只读 `LH` 字节头部即可（本包 `collect_evidence.ps1` 的 `Get-PackEntries` 即此实现）。
4. **名称键 ≠ 名称**：`itemdb.xml` 的 `Text_Name1` 存的是 `_LT[xml.itemdb.<key>]` 形式的**文本键引用**，真实名字必须回 `ItemDB.china.txt` 取（pack 优先、`data\` 松散表兜底）。判定某 ItemID「是不是某件商品」，必须走「节点 → 键 → 键的文本」三步，不能用键名或相邻 ID 推断。
5. **pack 内文本以 pack 为准**：`470_SQ.pack` 内 `local\xml\ItemDB.china.txt`（解码 8,593,625 B，`053AF0C5…C563F`）与松散表（8,593,132 B，`7446FC66…E926`）**不同文件**，同键同值但字节不同；引用「客户端读到的文本」时应以 pack 解码件为准。

## 5. 未写入的部分（需要你拍板）

- **不改 skill 脚本**：`mem.ps1` 的 `Update-Stamp` 多路径缺陷只登记不修（未获授权）。
- **不写 `D:\g20s2\docs\G20魔改知识档案.md`**：456 的改动按既有偏好应同步进该文件，但 457 任务卡未点名，且该文件属 G20S2 知识档案、跨项目写入需授权，故本轮不写，留作遗留项。
- **455 I-05 的误标**：不改 455 文档，仅在本轮 `TEST-20261229-001` 与 `ITEM_40000019_AUDIT.md` 记明。
