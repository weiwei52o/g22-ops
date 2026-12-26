# G22-393 归档清单作用域说明（F-397-02 · B 方案）

- 文件：`docs/G22-399/SCOPE_393_SHA256SUMS.md`
- 生效日期：2026-12-26（G22-399）
- 适用对象：`docs/G22-393/SHA256SUMS.txt`（45 行，4,000 B，SHA-256 `9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4`）
- 结论先行：**这份 45 行清单是「本地完整交付区」的校验清单，不是「GitHub 公开仓库」的校验清单。公开仓库只承担其中 6 份材料；剩余 40 份为内部材料，不公开、不镜像。**

---

## 1. 两个口径，一份清单只能服务一个

| 口径 | 位置 | 内容 | 该用哪份校验依据 |
|---|---|---|---|
| **本地完整交付区** | `D:\G22_CENTER\07_Deploy\G22-393\` | 58 个文件：6 份归档件 + `EVIDENCE\` 16 件 + `WORK\` 36 件 | **`docs/G22-393/SHA256SUMS.txt`（45 行）** |
| **公开仓库归档** | `docs/G22-393/`（Gitea Private 主仓 + GitHub Public 只读镜像） | 6 个文件 | **`docs/G22-393/SHA256SUMS.txt` 中落在仓库里的那 5 行 + 归档目录固定哈希表（见 §3）** |

两次口径为什么数值不同，原因只有一条：**`.gitattributes` 的 `*.csv text eol=lf`** 让 `LOCALE_557.csv` 入库/检出为 LF（98,955 B），而本地原始交付区保留 CRLF（99,513 B）。因此同一个文件在两个口径下有两个正确哈希：

| 文件 | 本地 CRLF | Git 检出 LF |
|---|---|---|
| `LOCALE_557.csv` | 99,513 B `B1161554AF644DA2B2422F6B78F6CED892955740062A826ECE02F16E2202CBF5` | 98,955 B `2F7CAE9FC139A23A809B04B1C803E9C94BBD739D4D6BB259F68D44F5AB594152` |

（详细规则见 `docs/G22-399/LINE_ENDING_POLICY.md`。）

---

## 2. 45 行的实际构成

| 归属 | 行数 | 明细 |
|---|---:|---|
| 已入库、公开可校验 | 5 | `REPORT_393.md`、`ITEMDB_BASELINE.md`、`EVIDENCE.md`、`check_393.ps1`、`LOCALE_557.csv`（LF 版哈希） |
| 未入库、内部保留（`INTERNAL_ONLY`） | 40 | `EVIDENCE\` 16 件 + `WORK\` 24 件 py，合计 1,704,458 B |
| 清单自身 | — | `SHA256SUMS.txt` 不登记自身（45 行不含自己），避免自引用 |

因此在任何公开克隆上按 45 行逐项校验，**必然得到 `PASS=5 / FAIL=0 / MISSING=40`**。这个 40 不是"文件丢了"，也不是"哈希错了"，是**校验范围不匹配**——这正是本文档要消除的误读。

---

## 3. 公开仓库的正确校验方式

**不要**用 45 行清单去校验 `docs/G22-393/`。正确做法是下面二选一：

1. 跑 `docs/G22-393/check_393.ps1`（69 项断言，含 6 份固定哈希、EVIDENCE 存在性、89/8/81 行差异、生产 itemdb 基线等），期望 `PASS=69 FAIL=0`；
2. 或按下表逐件比对（这 6 个值就是公开面的权威值）：

| 文件 | 字节 | 公开面 SHA-256 |
|---|---:|---|
| REPORT_393.md | 25,125 | `80AB34EF6D49D854F0FB3EF802A63D8EE0E584C676D2DD4473F2B0AED2B43F62` |
| ITEMDB_BASELINE.md | 14,898 | `D61F2C4135B0B08877195F37A0A06561C38ECC360AFB3449CC878939FD2DCA6E` |
| EVIDENCE.md | 14,041 | `DA323DB2403715AF884DE9419547A1DE4A7A56301397B5D905A5F33A835EDCA7` |
| check_393.ps1 | 9,864 | `78C0C95E3C448DA35369E7C8EC445FFD57A34331ABF0E5BCF4FBA570EC2ABF3E` |
| LOCALE_557.csv | 98,955（LF） | `2F7CAE9FC139A23A809B04B1C803E9C94BBD739D4D6BB259F68D44F5AB594152` |
| SHA256SUMS.txt | 4,000 | `9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4` |

---

## 4. 40 份内部材料的处置（B 方案）

- **发布决定：`INTERNAL_ONLY`（一律不公开、不入库、不进镜像）。**
- **存放位置：就地保留在 `D:\G22_CENTER\07_Deploy\G22-393\`**（`EVIDENCE\`、`WORK\`），不复制、不移动、不在本轮新建存储体系。
- **索引：`docs/G22-399/INTERNAL_ARCHIVE_393.csv`**，40 行逐件登记 `rel_path / size / sha256 / 相对存放路径 / INTERNAL_ONLY / 五分类 / 敏感性 / 后续建议`。
- 索引内的路径已脱敏（用 `07_Deploy\G22-393\...` 相对形式与 `<G22_CENTER>`、`<PROD>` 占位符），不写本机绝对路径。

### 4.1 为什么这 40 件不公开（不是"嫌麻烦"，是有具体理由）

| 文件 | 具体问题 |
|---|---|
| `EVIDENCE\03_exports.json`（1,255,655 B） | `StandardD64.dll` **完整导出表**：全量 symbol/name + RVA + ordinal，等价于服务端二进制结构摘要 |
| `EVIDENCE\04_code_xref.txt`、`04b_func_disasm.txt` | 首行即含本机生产路径 `<G22_CENTER>\01_Server\Production\GameServer64_ch1\StandardD64.dll`，且附目标函数反汇编 |
| `EVIDENCE\07_itemdb_load_impl.txt`（120,196 B）、`10_mabiitem_handler.txt`（84,194 B）、`11_row_callback.txt` | 实现级反汇编/伪代码，可直接反推加载与名称解析逻辑 |
| `EVIDENCE\02_binary_locale_strings.json` | 含原厂构建路径 `c:\jenkins\build\china_x64_development\…`，暴露原始工程结构 |
| `EVIDENCE\14_four_state_chain.txt` | 含 `<G22_CENTER>\07_Deploy\G22-392\MASTER\itemdb.xml`（G22-392 未部署件）路径 |
| `WORK\g393_*.py`（24 件） | 分析脚本，本身无凭据；其中 `g393_dumpfn.py`/`exports.py`/`scan_bin.py` 会产出上述反汇编与导出表 |

一句话：**账号凭据类扫描是 0 命中，真正的暴露面是"二进制逆向材料 + 本机生产路径"，而公开镜像一旦推上去就撤不回来**（fork 与缓存无法回收）。

### 4.2 如果将来确实需要公开部分内容

按这个顺序做，且需单独授权：

1. 只挑文本类结论证据（`08_locale_invariants`、`09_classify_557`、`12_557_summary`、`13_baseline_diff`、`14_four_state_chain`、`15_b_diff8_table`、`16_b_comment81_table`、`05_callers`、`06_itemdb_loader`，合计约 63 KB）；
2. 剔除或改写其中的本机绝对路径（`DLL=…`、`<G22_CENTER>\…`）；
3. `03_exports.json` 若要公开，必须裁剪成"少量目标符号 + RVA 打码"版本，且**不能沿用原哈希**；
4. 在 `EVIDENCE.md` 顶部加"本目录含二进制逆向材料，仅用于复核，不得再分发"的使用声明；
5. 任何改动都会改变文件哈希，必须同步更新对应的清单行，不得"改了文件不改清单"。

---

## 5. 硬性约束（写入规范，长期有效）

1. `docs/G22-393/SHA256SUMS.txt` **保持 45 行、哈希 `9A132544…` 不变**；本文档不改它。
2. 40 份内部材料**永不进入 `docs/` 下任何目录**，不得因"想让 MISSING 归零"而补档。
3. 公开仓库的归档校验**只认 §3 的 6 行固定值或 `check_393.ps1`**。
4. 新增归档一律"新增新目录"，不回填历史目录（`docs/G22-393/` 冻结）。
5. 若清单与文件确实需要同步变更，走"改前备份 → 单行最小改 → 复算 → check/selfcheck → 台账"完整流程，并在报告中显式说明改的是哪一行、为什么。

---

## 6. 相关文件

| 文件 | 用途 |
|---|---|
| `docs/G22-393/SHA256SUMS.txt` | 本地完整交付区校验清单（45 行，冻结） |
| `docs/G22-393/check_393.ps1` | 公开面 69 项检查 |
| `docs/G22-399/INTERNAL_ARCHIVE_393.csv` | 40 份内部材料索引 |
| `docs/G22-399/LINE_ENDING_POLICY.md` | CRLF/LF 与清单口径规范 |
| `docs/G22-397/REPORT_397.md` | F-396-01 行尾缺陷修复记录（`B1161554…`→`2F7CAE9F…` 的来由） |
