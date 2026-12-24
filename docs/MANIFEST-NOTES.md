# MANIFEST 判读说明（MANIFEST-NOTES）

> 配套文件：`docs/MANIFEST.csv`（1,251 行；列 `Dst,Src,Bytes,SHA256,SameAsSource,WeakHits`）。
> 本文由 G22-342 加，用来回答一个反复出现的误读：**"按 MANIFEST 核对，怎么会有 1,000 多件'生产缺失'？"**
> 结论先说：MANIFEST 是 **2026-12-23 01:02 的基线快照**，它的 `Src` 记的是**当时的路径**；那 1,000 多件不是生产丢了文件，而是**生产有意不再保留的历史归档件**。

## 1. `Src` 列是历史路径，不是现役路径

MANIFEST 建立时（G22-249 基线，2026-12-23 01:02）生产根还是 `D:\g22`。2026-12-24 的目录归集（G22-278/279/280）之后路径变了，MANIFEST 没有跟着改（也**不应**直接改，见第 4 节）。

| `Src` 里的旧路径 | 现在的等价位置 |
| --- | --- |
| `D:\g22\_newshop\server\…` | `D:\G22_CENTER\01_Server\Production\…` |
| `D:\g22\_tools\…` | `D:\G22_CENTER\05_Tools\Scripts\_tools\…`（且**只剩 13 项现役**） |
| `D:\g22\…`（根脚本） | `D:\G22_CENTER\…`（多数已不存在；启动统一走 `server_root\` 的 00/编号 bat） |

`D:\g22` 现存的只是 junction 兜底（`_backups`/`_logs`/`_secrets`/`_tools`/`_newshop\server`），按旧路径 `Test-Path` 可能为真，但**它指向的是同一批现役文件**，不能用来证明"历史件还在"。

## 2. 三种核对结果怎么读

| 结果 | 判据 | 处理 |
| --- | --- | --- |
| `SAME` | 仓库文件 SHA256 = 现役文件 SHA256 | 正常，无需动作 |
| `DIFF` | 两边都存在但哈希不同 | 先判"谁新"：现役件（`ServerInfo.ini`、`launcher/*`、被后续迭代的报告）以**现役为准**回灌仓库；仓库件被手工改错才反向回灌 |
| `PROD-MISSING` | MANIFEST 登记过、仓库有、**生产当前无对应** | **不等于数据丢失**。按类别归档：`tools` 历史诊断脚本（生产按 `CHG-20261224-004` 只留 12 项核心运维 + `health\`）、`deploy` 旧发布包、`docs` 仅仓库留存的报告、`root` 旧根启动脚本、`server_root\_deprecated` 退役件 |
| `REPO-MISSING` | 生产有、仓库无 | **这才是真缺陷**，要立刻补进仓库。G22-342 复核结果：**0 件** |

## 3. G22-342 复核结论（2026-12-24）

- 受控文件：1,989 件 / 40.34 MB。
- 逐文件三方核对（仓库 vs 现役 vs MANIFEST 登记哈希）后，以"仓库 vs 现役"为准的矩阵：`SAME 474`、`DIFF 0`、`PROD-MISSING 1,504`、`NO-COUNTERPART 11`。
- 复核前有 5 处 `DIFF`，全部是"仓库快照过期"，已按现役回灌：
  1. `config\gameserver_ch1\ServerInfo.ini`（差异仅 `ASSET=` 行路径）→ `7FB2ECF1…`
  2. `launcher\files.txt` → `437A7C7F…`；3. `launcher\files.txt.sig` → `B5FF3045…`；4. `launcher\version.txt` 1.5.97 → **1.5.98**（`3C2E526E…`）
  5. `docs\G22-305\G22-305_REPORT.md` 旧版 19,579 B → 29,335 B（`DD6A668F…`）
- 未登记在 MANIFEST 的 739 件：`docs` 355、`deploy` 300、`tools` 53、`wwwroot` 18、根文档 8、`server_root` 2、`templates` 2、`.gitattributes`/`.gitignore`。原因：MANIFEST 只登记"生产侧有源"的件；根文档、脱敏模板、`docs/<任务>/` 增量报告、`deploy` 历史包属仓库侧治理产物，不属"生产镜像"范围。

## 4. 为什么不重写 `Src` 列

MANIFEST 的价值在于"当时登记了什么、哈希是多少"，是**基线证据**。就地改 `Src` 会让"这行当初登记的是哪个路径"永久丢失，且 1,251 行改写风险远大于收益。

所以现在的做法是：**MANIFEST 保持原样 + 本文说明映射 + 新增核对结果另存 `06_Documentation\G22-342\G22-342-REPO-VS-PROD.csv`**。如果要让 MANIFEST 变成"活清单"，应新建 `MANIFEST-V2.csv`（带 `SrcNow`、`Status`、`CheckedAt` 列）而不是覆盖原件——该动作需单独批准。
