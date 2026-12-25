# G22-367｜G22-366 最终复核 + dev/pub 只读收敛盘点

- 任务性质：**只读调查 + 沙箱级测试脚本补充**；不部署、不发布、不改任何通道。
- 执行时间：2026-12-25（本机 Windows / PowerShell 7.6.4）
- 结论一句话：**A 段编码边界 PASS（20/20，负例可判 FAIL）；B 段三通道盘点完成，dev 通道已实质失效、pub 通道不可达且已漂移，建议退役而非修复；C 段 G22-364 六件与五脚本全部复核一致，生产分发面当前处于"清单已改、实体未跟"的半应用状态（2 处不一致），建议：prod 部署、dev 先退役，整体仍停待复核。**

---

## 0 结论速览

| 段 | 内容 | 判定 |
|---|---|---|
| A | 编码/行数探测边界（20 用例 + 负例注入） | **PASS**（20/20；负例 19/20 → 退出码 1，证明断言有效） |
| A-回溯 | G22-365/366 版 `Get-TextShape` 在同一批样本上的表现 | **发现缺陷**：无 BOM 非 UTF-8 / UTF-16 奇数长度仍给出行数（`lines=1`），调用方无法区分可信与乱码 |
| B | 三通道（Launcher / Launcher_dev / Launcher_pub）只读盘点 | **完成**：Launcher=唯一有效通道；dev=实质失效；pub=不可达历史快照 |
| B-签名 | 三通道"自己的清单+版本号+签名"自洽 | **3/3 自洽**（各自 verify=True） |
| C | G22-364 六件 + 五脚本 + 12 项行为断言 | **全 PASS**（与 G22-365 记录逐项一致） |
| C-现状 | 生产分发面 1,639 条清单 ↔ 实体 | **2 条不一致**（npcinfo 哈希、SkillLevelDescription 体积）→ 正是 364 待修项 |
| 建议 | 最终建议 | **prod：部署（待授权）；dev：退役（需单独授权）；pub：归档** |
| Git | 三方 HEAD | 本地 = Gitea = `d759f6b`；**GitHub 仍 `27e2331`，镜像同步 BLOCKED**（见 §9） |

生产分发面本轮**零写入**、服务器启停 **0 次**、未 apply / 未 rollback、未连库、未使用测试服。

---

## 1 范围与安全边界

- 只读对象：`D:\G22_CENTER\01_Server\Production\_master\{Launcher,Launcher_dev,Launcher_pub,updates,updates_dev}`、`wwwroot\web\dl.ashx`、`D:\G22_CENTER\07_Deploy\G22-364\*`。
- 本轮新增/修改仅限 `D:\G22_CENTER\07_Deploy\G22-367\` 与本目录（`docs/G22-367/`）。
- 未执行：`apply.ps1 -Commit`、`rollback.ps1`、任何服务启停、数据库连接、`-NoAtomic` 对正式路径操作、复制/删除任何通道文件。
- 未使用测试服/隔离服（G22-364 自带沙箱测试本轮**不重跑**，只做静态复核 + 引用其已入库日志，避免"隔离环境"边界争议）。

---

## 2 A 段：编码与行数探测的边界复核

### 2.1 旧实现的问题（可复现）

`docs/G22-365/audit.ps1` 的 `Get-TextShape`：无 BOM 且严格 UTF-8 解码失败时，只写一句 `strictNote='NOT_VALID_UTF8'`，然后**退回非抛异常的 UTF-8 解码继续算行数**；UTF-16 奇数长度同理。结果见 `LEGACY-COMPARISON.log`：

| 样本 | 旧实现 bomKind | 旧实现 lines | 旧实现有没有"不可信"标记 | G22-367 实现 |
|---|---|---|---|---|
| 04_gbk_nobom.txt（GBK 字节，无 BOM） | none | **1** | 只有 note 文本，无字段 | `UNKNOWN` / trusted=False / lines=n/a |
| 05_utf8_truncated.txt（截断三字节序列） | none | **1** | 同上 | `UNKNOWN` / False / n/a |
| 11_utf16le_odd.txt（UTF-16 奇数长度） | UTF-16LE | **1** | 同上 | `UTF-16LE` / False / n/a |
| 12_empty.txt（空文件） | none | 0 | 无 | `EMPTY` / True / 0 |

即：**旧实现会给出一个看起来完全正常的行数**（`lines=1`），审计报告完全可能据此判 PASS。这正是任务书 A.1/A.2 要求修掉的点。

### 2.2 新实现规则（`TextShape367.ps1`，唯一实现，两个调用方共同 dot-source）

1. **BOM 分型顺序固定**：4 字节（UTF-32LE `FF FE 00 00` / UTF-32BE `00 00 FE FF`）→ 3 字节（UTF-8 `EF BB BF`）→ 2 字节（UTF-16LE `FF FE` / UTF-16BE `FE FF`）。顺序不可换，否则 `FF FE 00 00` 会被当 UTF-16LE（NUL 进正文，行数全错）。
2. **无 BOM** → 严格 UTF-8 试解码；失败即 `Encoding='UNKNOWN'`、`Trusted=$false`、`Chars/Lines` 一律 `$null`（**不猜 GBK / 不猜无 BOM 的 UTF-16**）。
3. **UTF-8 带 BOM 但 BOM 后有非法字节** → 同样 `UNKNOWN`（严格解码二次校验）。
4. **UTF-16 正文非偶数字节 / UTF-32 正文非 4 的整数倍** → `Trusted=$false`、不给行数（note 记 `ODD_BYTE_LENGTH`）。
5. **空文件** → `Encoding='EMPTY'`、trusted、`Lines=0`；**BOM-only** → trusted、`Lines=0`。
6. 行数 = 解码后 `CRLF / 单独 CR / 单独 LF` 换行序列数（末尾非换行 +1）；字节级 `0x0A/0x0D` 只作原始标记。

### 2.3 20 个用例与预期（全部 PASS）

见 `ENCODING-BOUNDARY-TESTS.log`。摘录：

| 用例 | 预期编码 | 预期 trusted | 预期行数 | 实测 | 结果 |
|---|---|---|---|---|---|
| 01 UTF-8 BOM + CRLF | UTF-8 | True | 2 | 一致 | PASS |
| 02 无 BOM ASCII | UTF-8(noBOM) | True | 2 | 一致 | PASS |
| 03 无 BOM 中文 | UTF-8(noBOM) | True | 2 | 一致 | PASS |
| 04 GBK 无 BOM | **UNKNOWN** | **False** | **n/a** | 一致 | PASS |
| 05 截断三字节 | UNKNOWN | False | n/a | 一致 | PASS |
| 06 UTF-8 BOM + 非法正文 | UNKNOWN | False | n/a | 一致 | PASS |
| 07 UTF-16LE + BOM | UTF-16LE | True | 2 | 一致 | PASS |
| 08 UTF-16BE + BOM | UTF-16BE | True | 2 | 一致 | PASS |
| 09 UTF-32LE + BOM | **UTF-32LE** | True | 2 | 一致（未被误判 UTF-16LE） | PASS |
| 10 UTF-32BE + BOM | UTF-32BE | True | 2 | 一致 | PASS |
| 11 UTF-16 奇数长度 | UTF-16LE | **False** | n/a | 一致 | PASS |
| 12 空文件 | EMPTY | True | 0 | 一致 | PASS |
| 13 单独 CR | UTF-8(noBOM) | True | 3（LoneCR=2） | 一致 | PASS |
| 14 末尾无换行 | UTF-8(noBOM) | True | 2 | 一致 | PASS |
| 15 末尾 LF | UTF-8(noBOM) | True | 2 | 一致 | PASS |
| 16 末尾 CRLF | UTF-8(noBOM) | True | 2 | 一致 | PASS |
| 17 CRLF+CR+LF 混合 | UTF-8(noBOM) | True | 4（LoneCR=1） | 一致 | PASS |
| 18 仅 UTF-8 BOM | UTF-8 | True | 0 | 一致 | PASS |
| 19 仅 UTF-16LE BOM | UTF-16LE | True | 0 | 一致 | PASS |
| 20 仅 UTF-32LE BOM | UTF-32LE | True | 0 | 一致 | PASS |

- 正常跑：`SUMMARY total=20 pass=20 fail=0` → **退出码 0**。
- **负例注入**（`-InjectFailure`，故意把 09 的期望行数改成 3）：`SUMMARY total=20 pass=19 fail=1` → **退出码 1**，`FAILED CASES: 09_utf32le_bom.txt`。证明断言不是"永远 PASS"的空壳。见 `NEGATIVE-TEST.log`。

### 2.4 对 G22-366 结论的影响

G22-366 的**实测数值不受影响**（现有被审对象只有 UTF-8 无 BOM 与 UTF-16LE+BOM 两类，均能被正确判定：`npcinfo`=UTF-16LE/3,289 行、`files.txt`=UTF-8/1,642 行、`files.txt.sig`=UTF-8/1 行）。受影响的是**方法学**：旧实现遇到未知编码会静默给出可信假象。G22-365/366 的审计材料保持原样不改（历史证据），修正只落在 G22-367。

---

## 3 B 段：dev/pub 三通道只读盘点

### 3.1 通道核心文件（完整表见 `CHANNEL-FILES.csv`）

| 通道 | files.txt | 条目 | version.txt | cleanup.txt | removed.txt | boot 清单 |
|---|---|---|---|---|---|---|
| **Launcher**（对外） | 177,797 B `EB1B95FD…2885` 12-25 10:02:04 | 1,639 | `1.5.99`（6 B，无尾换行） | 370 B `E3963B04…6D3B` + `.sig` 344 B | 482 B `78A681A5…421C`（11 行，含 zz2k 授权） | 295 B `4E032315…2505` + `.sig` |
| **Launcher_dev** | 177,901 B `49984C74…8DF1` 12-24 00:15:43 | 1,640 | `1.5.97`（**7 B，带尾 LF**） | 370 B（与生产同哈希） | 372 B `EA6CC709…26A0`（9 行，**无 zz2k**） | 缺失 |
| **Launcher_pub** | 177,661 B `60B15C63…C651` 12-07 23:17:22 | 1,638 | `1.5.70`（6 B） | **缺失**（`.sig` 也缺） | **缺失** | 缺失 |

补充事实：
- 三份 `files.txt` 均 **UTF-8 无 BOM**、trusted、行数可核（1,642 / 1,643 / 1,641，含 3 行注释）。
- `Launcher_dev\version.txt` 带尾换行、其余不带 → 签名 canonical 走 `Trim()` 所以不影响验签，但**格式不一致本身是漂移痕迹**。
- `Launcher\cleanup.txt.sig` 无对应 dev 副本；`Launcher_dev\cleanup.txt` 与生产**同哈希**，所以 dev 缺 sig 时回落生产 sig 仍然有效（内容相同）。

### 3.2 三通道签名自洽（全 PASS）

用启动器公钥 `tools/launcher_signing/launcher_pubkey.b64`，canonical = `G20S2-MANIFEST\n<该通道 version.Trim()>\n<sha256hex(该通道 files.txt)>`：

| 通道 | sig 字节 | verify | canonical sha |
|---|---|---|---|
| Launcher | 256 | **True** | `eb1b95fd…2885` |
| Launcher_dev | 256 | **True** | `49984c74…8df1` |
| Launcher_pub | 256 | **True** | `60b15c63…c651` |

→ 三个通道**各自内部是合法的**（不是"签名坏了"），问题在**签名背后指向的实体**（§3.4）。

### 3.3 三通道清单差异（完整 1,644 行见 `CHANNEL-DIFF.csv`）

唯一路径 1,644 条，分类：

| 分类 | 条数 | 含义 |
|---|---|---|
| ALL_SAME | 1,594 | 三通道完全一致 |
| PUB_DIFF | 40 | Launcher = dev，仅 pub 不同（pub 停在 12-07） |
| LAUNCHER_DIFF | 4 | dev = pub，仅 Launcher 不同（**本次修复相关**） |
| ALL_DIFF | 1 | 三者都不同（ItemDB） |
| NOT_IN_PUB | 3 | pub 缺（后来新增的 NPC 图） |
| NOT_IN_LAUNCHER | 2 | Launcher 已删（`G22Launcher.exe` 旧路径、`zz2k_texture.pack`） |
| NOT_IN_DEV | 0 | — |
| ONLY_LAUNCHER | 0 | — |

关键项：

| 相对路径 | Launcher | Launcher_dev | Launcher_pub |
|---|---|---|---|
| `data/local/xml/npcinfo.china.txt` | 71,648 `C9ACBFF1…`（新） | 71,648 `06E8EFEC…`（旧） | 71,648 `06E8EFEC…` |
| `data/local/xml/recordbookquest.china.txt` | 36,040 `7B67AC73…` | 36,232 `11BC4BDB…` | 36,232 `11BC4BDB…` |
| `package/470_SQ.pack` | `3737E6B7…` | `AB1D0213…` | `AB1D0213…` |
| `package/pack20250523.pack1` | `E404AC13…` | `FB6EF868…` | `FB6EF868…` |
| `data/local/xml/ItemDB.china.txt` | 8,593,169 `E2302BF5…` | 8,593,205 `5F398A57…` | 8,318,512 `4682C342…` |
| `G22Launcher.exe` / `root/G22Launcher.exe` | 4,501,504 `93946419…` | 同 Launcher | 4,490,000 `AE9D8DA2…` |
| `package/zz2k_texture.pack` | **已从清单移除** | 1,201,639,561 `1DBFD230…` | 1,201,639,561 `1DBFD230…` |

### 3.4 清单 ↔ 实体（体积全量；<1 MiB 逐件哈希；≥1 MiB 只比体积）

| 通道 | 实体根 | 条目 | 缺失 | 体积不符 | 哈希不符 | 结论 |
|---|---|---|---|---|---|---|
| Launcher | `updates` | 1,639 | 0 | **1** | **1** | 2 条断链（见 §3.5），其余 1,637 条一致 |
| Launcher_dev | `updates_dev` | 1,640 | **1,640** | 0 | 0 | `updates_dev` **目录为空（0 文件）** → dev 覆盖层完全无实体 |
| Launcher_pub | `updates` | 1,638 | 2 | 31 | 7 | pub 是 12-07 快照，与现役实体已大面积漂移 |

实测抽样（`updates` 现役实体）：ItemDB `E2302BF5…` / recordbookquest `7B67AC73…` / pack1 `E404AC13…` / 470_SQ `3737E6B7…` / G22Launcher `93946419…` / `zz2k_texture.pack` **不存在**。
→ dev/pub 清单里登记的是**上一代哈希**，这些实体在 `updates` 里已经不存在。

### 3.5 生产分发面当前的实际状态（重要）

`updates` 现役 vs `Launcher\files.txt` 现役：

| 文件 | 清单登记 | 实体实际 | 结果 |
|---|---|---|---|
| `npcinfo.china.txt` | 71,648 / `C9ACBFF1…` | 71,648 / `06E8EFEC…` | **哈希不符**（体积相同，最难发现） |
| `SkillLevelDescription.china.txt` | 3,602,560 / `B26CFEC4…` | 3,602,558 / `662EB0DB…` | **体积不符** → 直接被判 SIZE_DIFF |

即：**清单已经提前更新到"修复后"状态，实体还停在旧版**。任何触发这两个文件校验的客户端都会拿到"清单说新、服务器给旧"的结果（npcinfo 体积相同只有哈希不同，会表现为反复重下 / 校验失败）。这不是 364 引入的问题，是 364 要收敛的现状。

### 3.6 通道可达性（`wwwroot\web\dl.ashx`）

`MapToFile(rest, dev)`（L272–297）：

```csharp
if (rest.IndexOf("..") >= 0) return null;
if (rest.StartsWith("Launcher/")) { ... dev ? MASTER\Launcher_dev\lrel : MASTER\Launcher\lrel ... }
if (rest.StartsWith("updates/"))  { ... dev ? MASTER\updates_dev\rel  : MASTER\updates\rel  ... }
return null;
```

`dev` 来自 `dbo.g22_dl.dev_channel`（L346–361），`bool dev = authorized && devCh;`（L71）。

| 通道 | 能否被 HTTP 取到 | 依据 |
|---|---|---|
| `Launcher` | 能（默认路径） | `Launcher/` 前缀 |
| `Launcher_dev` | **能——作为覆盖层**：仅当 `File.Exists` 命中才用，否则回落 `Launcher` | L279–284 |
| `updates_dev` | 能（同上覆盖层，但目录为空 → 永远回落 `updates`） | L289–294 |
| `Launcher_pub` | **完全不可达** | 代码无 `Launcher_pub` 分支 |

**这就是 dev 通道的真实风险**：只要库里还有一个 `dev_channel=1` 的授权码，该客户端会拿到 `1.5.97` 的 dev 清单（自洽、能验签通过），但其登记的实体哈希全部对不上回落的现役实体 → 逐文件 404/哈希失败；更糟的是 dev 清单仍列 `zz2k_texture.pack`（1.2 GB，实体已删）→ 该客户端会尝试下载一个不存在的 1.2 GB 文件。

### 3.7 历史残留

| 通道 | 文件总数 | 历史残留（`.bak*` / `_corrupt_` / `_empty_` / `.prepub`） | 占用 |
|---|---|---|---|
| Launcher | 300 | 286 | 20.7 MB |
| Launcher_dev | 67 | 62 | 4.8 MB |
| Launcher_pub | 75 | 72 | 3.4 MB |

- 最新残留：`files.txt.sig.bak.20261225_100204`（12-24 16:23）等，属正常备份命名，但**全部位于可被 `Launcher/` 前缀直接取到的目录**（`MapToFile` 不做文件白名单），历史清单/签名可被匿名按名下载（信息面小，仅哈希与体积，非凭据）。
- `_master\_push_state.txt` = `resume|2026-12-04 23:15|1.5.15|开启推送`，`_push_log.txt` 最后一条也是 2026-12-04 → **早已停用的推送工具状态文件，版本号与现役 1.5.99 完全脱节**。
- `_master\_backups` **不存在**（G22-364 apply 提交时才创建）。

### 3.8 dev/pub 收敛方案（只给方案，本轮不动任何通道）

**方案 A（推荐）：目录级退役，零代码改动。**
把 `Launcher_dev` 改名（如 `Launcher_dev.retired_20261225`）后，`MapToFile` 的 `File.Exists` 全部落空 → dev 码自动回落生产 `Launcher`/`updates`，等于"dev 通道 = 生产"，不会再有旧哈希与 1.2 GB 幽灵下载。`updates_dev`（空目录）同批归档。
- 前置：确认 `dbo.g22_dl` 无在用 `dev_channel=1`（需 DB 授权，本轮不连库 → **UNKNOWN**）。
- 副作用：若仍有开发者依赖 dev 通道推未发布内容，会失去独立通道（当前它本来就是坏的，副作用小于现状）。
- 同时归档 `_push_state.txt` / `_push_log.txt`（陈旧状态，易误导）。

**方案 B（不推荐）：修复 dev。** 以现役 `Launcher` 清单为基线重建 `Launcher_dev` 清单+签名，并把全部差异实体落进 `updates_dev`（含 4 个 pack 级大件，需数 GB 复制）。成本高、维护双份实体，收益仅是保留一个当前无人使用的通道。

**方案 C（最小动作）：保持现状 + 显式标注。** 在台账与 `_master` 放一份 `CHANNEL-STATUS.txt` 说明"dev 通道已失效"，风险=命中 dev 码的客户端 100% 更新失败。

**Launcher_pub**：不可达且已漂移（31 体积 / 7 哈希 / 2 缺失），建议**整目录归档改名**（`Launcher_pub.archive_20261207`）或至少标注"历史快照，禁止作为发布源"。它不参与任何分发链路，动它风险最低，但仍需单独授权。

---

## 4 C 段：G22-364 部署前复核

### 4.1 六件复算（与 G22-365 记录逐项一致，`DEPLOY-PREFLIGHT.csv`）

| 件 | 字节 | SHA256 | 结果 |
|---|---|---|---|
| `payload\files.txt` | 177,797 | `7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA` | PASS |
| `payload\files.txt.sig` | 344 | `4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9` | PASS |
| `payload\npcinfo.china.txt` | 71,648 | `C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59` | PASS |
| `payload_rollback\files.txt.BEFORE` | 177,797 | `EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885` | PASS |
| `payload_rollback\files.txt.sig.BEFORE` | 344 | `3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B` | PASS |
| `payload_rollback\npcinfo.china.txt.BEFORE` | 71,648 | `06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0` | PASS |

关系校验：
- 三个 `.BEFORE` 与**生产现役三件逐一相同**（files.txt / sig / npcinfo 全部 `same=True`）→ 回滚件是"当前真实状态"，可回滚。
- `payload` 三件与 `.BEFORE` 三件互不相同（预期）。
- `payload\files.txt.sig` 对 `payload\files.txt` + 现役 `version.txt=1.5.99` 验签 **True**（sig 256 B / Base64 344 B 无换行）。

### 4.2 五脚本哈希（与 G22-365 记录一致）

| 脚本 | 字节 | SHA256 | 结果 |
|---|---|---|---|
| `apply.ps1` | 8,874 | `ECF772843032DC5969D790F2C098EE040078EE0A74F31BC0EAC402B93D2D3FE0` | PASS |
| `rollback.ps1` | 6,437 | `704D7E6DDDDF220327BA81E5BB820C11D8B7F99B5CD2DFAF11666A9815BA7DF6` | PASS |
| `verify.ps1` | 5,192 | `3B0AD4B11ED7A494A9657958ABB9BC367A3AD8500FCA3B3E66F34BE55DC75EF0` | PASS |
| `run_sandbox_tests.ps1` | 12,172 | `E20CE8DFA7A1B8D773EC99EC2A4D83CEAD72117C9CD28FA5D88E84E1B52C12E3` | PASS |
| `work\check_manifest.ps1` | 1,953 | `32687682B0D46C9C6CE23D881DF2F683E22707870608204C1AA209C6D32717D2` | PASS |

### 4.3 脚本行为静态断言（12 项全 PASS，见 `AUDIT.txt` §6b）

1. `apply.ps1` / `rollback.ps1`：`if ($NoAtomic -and -not $isSandbox) { throw }` → **正式路径禁用 `-NoAtomic`**（G22-367 要求保留的"正式路径保护"已具备）。
2. `apply.ps1` 预检强制 `version.txt = 1.5.99`（不升版本；不符即退出 1、零写入）。
3. 目标必须 **BEFORE / AFTER 二态**，第三种状态拒绝执行。
4. 写前**备份 + 备份哈希复校**（不符即停）；备份目录 `_master\_backups\<时间戳>_G22-364`。
5. 原子替换用 `[IO.File]::Replace`（3 次重试，200 ms 间隔），先落同目录 `.__g22tmp` 再替换。
6. 任一异常 → `[停止] 后续项不再处理`（退出码 3/5 区分"零写入"与"部分写入"）。
7. 存在 `UNKNOWN` 状态 → 退出码 2。
8. `rollback.ps1` 回滚源哈希必须等于 BEFORE；顺序与 apply 相反（sig → files.txt → npcinfo）。
9. `verify.ps1` 含**签名篡改负例**（改 1 字节验签必须 False）。
10. 写入顺序：`npcinfo 实体 → files.txt → files.txt.sig`（内容先行、清单后置、签名最后）。
11. 回滚顺序与 apply 严格相反。
12. G22-364 自带沙箱台 16 用例（T01–T16，含"故意错误期望应判 FAIL"的负例自检），已入库日志 `docs/G22-364/SANDBOX-TESTS.log` 汇总 `用例数=16 PASS=16 FAIL=0`（本轮未重跑，仅引用已入库件）。

### 4.4 部署是否牵动客户端签名清单与更新链路

- **牵动，且只牵动一处锚点**：`Launcher\files.txt` + `Launcher\files.txt.sig` 是启动器唯一的清单锚点；`version.txt` 不变（1.5.99），所以**不会触发"版本变化"分支**，客户端靠逐文件 `size+sha256` 比对触发下载。
- `cleanup.txt` / `removed.txt` / `files.boot.txt` **完全不动**（364 不涉及删除授权、不涉及匿名 boot 清单）。
- `updates\data\local\xml\npcinfo.china.txt` 是玩家下载实体，`updates` 目录是唯一被 `/updates/` 前缀服务的实体根（dev 覆盖层为空 → 实际就是它）。
- 现有客户端侧缓存（`version.dat`/本地文件哈希）由启动器自行按清单比对，**没有服务端 `verify_cache`**；这一点由 `dl.ashx` 只做文件服务、无缓存写回可证（`Cache-Control: no-store`）。

### 4.5 风险清单

| 编号 | 风险 | 等级 | 说明 / 缓解 |
|---|---|---|---|
| R-01 | 实体与清单的毫秒~秒级窗口：npcinfo 已换、files.txt 仍旧 | 低 | 顺序本身正确（内容先行）；窗口内命中该文件的客户端会校验失败重试。建议低峰执行 |
| R-02 | 清单与签名不同步窗口（约 9–13 ms 量级） | 低 | 旧 sig 对新清单验签必失败 → 客户端拒用清单、保持旧状态，重试即恢复 |
| R-03 | **dev 通道仍是旧清单（1.5.97，npcinfo 旧哈希）** | **中高** | 364 部署后 prod 修好，dev 码客户端仍拿旧清单且实体对不上（§3.6）。建议先退役 dev 再部署，或明确"dev 不修" |
| R-04 | 不升 `version.txt` → 日志看起来"没更新" | 中（认知） | 验收必须看 `launcher.log` 的 `manifest items=` 与逐文件下载/校验行，而不是版本号 |
| R-05 | 无并发锁 | 低 | 预检二态（BEFORE/AFTER）能拦住"被别人改过"的情形；部署期内禁止任何人手工改 `Launcher\files.txt*` |
| R-06 | 玩家正在下载导致 `File.Replace` 失败 | 低 | 已有 3 次重试；仍失败则退出码 3/5，按 §4.7 回滚 |
| R-07 | 回滚件是"部署前静态快照" | 低 | 回滚预检要求目标必须 BEFORE/AFTER，若期间又有别的变更会直接拒绝，不会覆盖未知状态 |
| R-08 | 备份与生产同盘（`_master\_backups`） | 低 | 磁盘内备份，不防盘损；本轮只要求可回滚，异地备份是另一议题 |
| R-09 | `updates` 里仍有 286+62+72 个历史残留文件（且可被匿名按名下载） | 低 | 信息面（哈希/体积）非凭据；建议后续单独做残留清理任务 |
| R-10 | 磁盘空间未测 | 极低 | 本次写入 3 个文件合计约 250 KB 量级 |
| R-11 | 端到端与 R1 游戏内验收仍未做 | 中 | 364 只解决"分发一致性"；R1 三条技能修炼语法修复是否生效必须在有独显的客户端验证，见 §4.8 |
| R-12 | `--` dev 码是否存在（DB `dev_channel`）离线不可知 | 中 | 标 **UNKNOWN**；处置见 §3.8 方案 A 前置条件 |

### 4.6 部署步骤（**待授权，本轮不执行**）

```
# 0) 前置：确认无人在改 Launcher\files.txt*；记录三件 BEFORE 哈希（应等于 365/367 记录值）
# 1) 干跑
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-364\apply.ps1            # 期望退出码 0，三项均 BEFORE
# 2) 静态验证（只读）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-364\verify.ps1           # 期望 "verify PASS"
# 3) 正式提交（唯一写动作）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-364\apply.ps1 -Commit    # 期望退出码 0，三项 DONE
# 4) 部署后复算（只读）
#    files.txt     期望 7B263966…3EDA
#    files.txt.sig 期望 4DD3B44F…CAA9
#    npcinfo       期望 C9ACBFF1…6D59
#    并重跑 check_manifest.ps1（覆盖模拟改为真实：Override 参数留空）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-364\work\check_manifest.ps1 -Manifest D:\G22_CENTER\01_Server\Production\_master\Launcher\files.txt -UpdatesRoot D:\G22_CENTER\01_Server\Production\_master\updates
#    期望 entries=1639 mismatches=0
```

### 4.7 回滚步骤（**待授权**）

```
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-364\rollback.ps1            # 干跑
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-364\rollback.ps1 -Commit    # 期望退出码 0，三项回到 06E8EFEC / EB1B95FD / 3AE03D0C
```

### 4.8 验收步骤

技术侧（本机可做，只读）：
1. 三件部署后哈希 = 期望值（§4.6 第 4 步）。
2. `check_manifest.ps1` → `entries=1639 mismatches=0`。
3. `verify.ps1` → `verify PASS`（注意其规范值写死 1.5.99，与本包一致）。
4. `dl.ashx` 取 `Launcher/files.txt` 与 `updates/data/local/xml/npcinfo.china.txt`，比对响应字节与哈希（`Cache-Control: no-store`，带 `X-G22-FP` 指纹头才走鉴权分支）。

实机侧（R1 判据沿用 G22-365 §10，需用户在带独显的客户端执行，本轮 **BLOCKED-UNTESTED**）：
- R1-a：`launcher.log` 出现 `manifest items=1639` 且 npcinfo / SkillLevelDescription 各下载一次后校验通过，无 `chunked fail`。
- R1-b：`SkillLevelDescription.china.txt` 本地体积变成 **3,602,558**、哈希 `662EB0DB…`。
- R1-c：`npcinfo.china.txt` 本地哈希变成 `C9ACBFF1…`，游戏内"新手接待员"显示为**莱恩**（G22-303/304 结果保持）。
- R1-d：技能修炼窗口三条语法修复点显示正常（G22-363 的 12-15 三条）。

---

## 5 最终建议

**结论：`需要修复（dev 通道）+ 可部署（prod 包）`，两者分离处理。**

1. **prod（G22-364）→ 建议部署**，但**先处置 dev**：
   - 技术前置全部 PASS（六件、五脚本、签名、回滚件=现役、行为断言 12 项）。
   - 现状是"清单已新、实体仍旧"的半坏状态（2 条断链），部署是**收敛而非新增变更**。
   - 部署前置：按 §3.8 方案 A 归档 `Launcher_dev`（或先确认 DB 无 `dev_channel=1`），否则 R-03 会把"修好 prod、dev 仍坏"的状态固化。
2. **dev → 建议退役（方案 A：目录改名归档）**，需单独授权（会移动 `_master\Launcher_dev`，属 A2 级写操作）。
3. **pub → 建议归档/标注**（不可达历史快照），风险最低，可并入同一授权。
4. **R1 游戏内验收**仍需用户在有独显的客户端执行，本轮保持 **BLOCKED-UNTESTED**，不得用模拟替代。

---

## 6 交付物与哈希

| 文件 | 字节 | SHA256 |
|---|---|---|
| `AUDIT.txt` | 17,501 | `D397B8685AC03B8D3C16F015CA309EC20CE6962E3836B3D1DB5BCC32CA612CE8` |
| `audit367.ps1` | 15,847 | `C661BEFCBA651A1C058CDA0192068765226EF3633276463EAA0284BD53D7ED29` |
| `TextShape367.ps1` | 5,174 | `3EBEC475FC255CAD491889D412A6D80D31DA074386485031924DE38FE70FB069` |
| `encoding_boundary_tests.ps1` | 7,084 | `D908E6C069FF25229F72E2EBADB3E15571A3CCB2BB6287EBC12DA2FEF332EC73` |
| `ENCODING-BOUNDARY-TESTS.log` | 2,163 | `89E62EA22B2198B99363BB2A6EDA54378906089E049CDE1D35D6D64C77A532D4` |
| `NEGATIVE-TEST.log` | 2,462 | `BD13CA0C0FE9931E91CF7118AE2F86A9CFF870E55C95C6079FDB8D2E8625B9B8` |
| `legacy_textshape_check.ps1` | 4,121 | `56B49AADF856153511911DA51F12DCAED457012C70DBA8508D7994BF9B4D2B4B` |
| `LEGACY-COMPARISON.log` | 1,378 | `3558585E2C39E6BA469181D4EF99563BC44576F63F068635B09C45D414A26052` |
| `gen_tables.ps1` | 5,826 | `E1F15C96C984DE865E6446517FEBD497663CA4B170FC74A74F44F0FBDEB4AA65` |
| `CHANNEL-FILES.csv` | 3,215 | `C7D812512B88E96967A4FF784F06785AC7A70C545BE3F8D56B3A17DD1DD93C0E` |
| `CHANNEL-DIFF.csv` | 444,913 | `470C176DB3177F4FAABEAC4CFA75C3E4E07F3374EB0BA5E74F74CB45B9F28737` |
| `DEPLOY-PREFLIGHT.csv` | 2,074 | `AAEAD89457A05399C0877D2A940DA0CA7A397C7830A6E9A934C6BD84C8365B28` |
| `REPORT.md` | 自指，无法自洽 | 以 `SHA256-TABLE.csv` 内的值 + 提交 blob 为准 |

（同目录另有 `SHA256-TABLE.csv`，逐件列 bytes/sha256，作为独立复核锚点；它自指不入表。`REPORT.md` 因自指不在此列固定值，核验方式：`git show <commit>:docs/G22-367/REPORT.md | sha256sum` 与 `SHA256-TABLE.csv` 对照。）

---

## 9 Git 三方状态与镜像同步异常（BLOCKED，非本任务可修）

**三方 HEAD**

| 位置 | HEAD | 状态 |
|---|---|---|
| 本地 `D:\G22_CENTER\04_Repository\g22-ops` | `d759f6b4ff52659cb023a1e7653b7da6daec7eec` | 已提交（14 文件，2,082 insertions） |
| 内网 Gitea `192.168.1.2:3000/wenwen/g22-ops` | `d759f6b4ff52659cb023a1e7653b7da6daec7eec` | **已同步**（`27e2331..d759f6b  main -> main`） |
| GitHub `weiwei52o/g22-ops` | `27e2331c8ca9a3124b42472c3e1726456e8c5aa7` | **滞后一轮，未同步** |

**镜像同步失败证据（Gitea push mirror `remote_mirror_aL5UO68cXV`）**

```
GET  /api/v1/repos/wenwen/g22-ops/push_mirrors
  last_update = 2026-12-25 16:52:32
  last_error  = performPush(code) failed: remote address is not allowed:
                migration/cloning from 'github.com' is not allowed.

POST /api/v1/repos/wenwen/g22-ops/push_mirrors-sync   -> 422 Unprocessable Entity（重试 3 次，间隔 3s/45s，均同）
```

- 同日前一次同步在 `16:50:36` 成功（即 G22-366 的 `27e2331` 那次），说明**镜像通道本身没坏、token 没失效**，故障发生在这两分钟之间。
- `GET /api/v1/user` → `wenwen` / `is_admin=true`；`GET /api/v1/settings/repository` → `mirrors_disabled=false`、`migrations_disabled=false`；Gitea 版本 `28.5.0`。**仓库级配置与全局开关均未关闭**，所以问题落在 Gitea 主机对目标地址的解析/白名单判定。
- 本机侧旁证：`https://api.github.com/repos/weiwei52o/g22-ops/commits/main` 可通（200，sha=`27e2331…`），但 `git ls-remote https://github.com/...` 与本机直连 `github.com:443` 均 `Connection was reset` —— 本机网络到 github.com 的 git 端点不通，**不能作为备用推送路径**。
- **UNKNOWN**：NAS 侧 `app.ini` 的 `[migrations] ALLOWED_DOMAINS` / `ALLOW_LOCAL_NETWORKS`、以及 NAS 上 `github.com` 的 DNS 解析结果（是否被 hosts 改到内网/被污染）。这些都在 Gitea 主机（192.168.1.2）上，本轮无权限、也不在本任务硬性边界内，**未做任何改动**。

**结论与后续动作（需用户/幽幽在 NAS 侧执行，助手不代改）**

1. 在 Gitea 主机确认 `github.com` 解析是否为公网地址（`nslookup github.com`、检查 `/etc/hosts`）；
2. 若 `app.ini` 设了 `[migrations] ALLOWED_DOMAINS`，确认含 `github.com`；`ALLOW_LOCAL_NETWORKS` 保持默认；
3. 修好后在 Gitea 页面点一次 "Sync"（或重跑 `POST push_mirrors-sync`），GitHub 应变为 `d759f6b`；
4. 在同步恢复前，**GitHub 公共镜像落后一轮提交**，对外审查以 Gitea `d759f6b` 为准。


## 7 未完成项与 UNKNOWN

**未完成（事实）**
1. R1 游戏内三项语法修复的实机效果 —— **NOT TESTED**，需带独显客户端。
2. 真实客户端端到端更新（下载→校验→进游戏）—— **NOT TESTED**，同上。
3. `Launcher_pub` 归档、`Launcher_dev` 退役 —— 需单独授权，本轮只出方案。
4. 286/62/72 件历史残留清理 —— 不在本任务范围。

**UNKNOWN（不猜）**
1. `dbo.g22_dl` 中是否仍有 `dev_channel=1` 的授权码 —— 未连库（硬性限制）。
2. 玩家侧当前是否已在因 §3.5 的两条断链报下载失败 —— 需服务端访问日志或玩家反馈，本轮未取。
3. `Launcher_pub` 当初的用途与是否曾被任何工具读取 —— 代码里无分支，历史意图无证。
4. 客户端是否有额外的清单/文件校验缓存（如 `verify_cache`）—— 启动器源码不在本机可读范围，标 UNKNOWN。

## 8 复现命令

```powershell
cd D:\G22_CENTER\07_Deploy\G22-367
pwsh -NoProfile -File .\encoding_boundary_tests.ps1                 # 20/20 PASS, exit 0
pwsh -NoProfile -File .\encoding_boundary_tests.ps1 -InjectFailure  # 19/20, exit 1（负例）
pwsh -NoProfile -File .\legacy_textshape_check.ps1                  # 旧实现缺陷证据
pwsh -NoProfile -File .\gen_tables.ps1                              # 三张 CSV
pwsh -NoProfile -File .\audit367.ps1                                # AUDIT.txt，exit 0
```
