# G22-399 执行报告：归档治理收尾与换行规范统一

- 任务编号：G22-399
- 执行时间：2026-12-26（UTC+8）
- 仓库：`D:\G22_CENTER\04_Repository\g22-ops`（main）↔ Gitea `http://192.168.1.2:3000/wenwen/g22-ops.git`（Private）↔ GitHub `weiwei52o/g22-ops`（Public 只读镜像）
- 授权范围：F-397-02 按 B 方案落地、`docs/G22-398/` 归档、换行规范新增、普通 Git 提交与推送、既有镜像机制同步
- 未授权且未执行：生产部署、服务启停、实机验收、数据库/现役脚本改动、受保护账号操作、force push、历史改写、hosts/DNS 改动、常驻代理

---

## 1. 三件事的完成情况

| 事项 | 状态 | 产物 |
|---|---|---|
| ① F-397-02 采用 B 方案 | **完成** | `docs/G22-399/SCOPE_393_SHA256SUMS.md`（作用域说明）+ `docs/G22-399/INTERNAL_ARCHIVE_393.csv`（40 项索引） |
| ② G22-398 六份材料归档 | **完成** | `docs/G22-398/` 六份，提交 `e97e3db`，已推送 `5cfa2a3..e97e3db` |
| ③ CRLF/LF 清单规范固化 | **完成** | `docs/G22-399/LINE_ENDING_POLICY.md`（八条硬规则 + 判定流程 + 案例复盘） |

---

## 2. F-397-02 · B 方案落地

### 2.1 作用域定义（写进 `SCOPE_393_SHA256SUMS.md`）

| 口径 | 位置 | 内容 | 校验依据 |
|---|---|---|---|
| 本地完整交付区 | `07_Deploy\G22-393\` | 58 文件（6 归档件 + EVIDENCE 16 + WORK 36） | `docs/G22-393/SHA256SUMS.txt` 全部 45 行 |
| 公开仓库归档 | `docs/G22-393/` | 6 文件 | 该目录 6 行固定哈希表，或 `check_393.ps1`（69 项） |

由此明确规定：**任何公开克隆上按 45 行逐项校验，必然得到 `PASS=5 / FAIL=0 / MISSING=40`，这是"校验范围不匹配"，不是文件缺失或哈希错误。**

### 2.2 45 行清单保持不动

- `docs/G22-393/SHA256SUMS.txt` 仍 4,000 B、45 行、SHA-256 `9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4`，**本轮一个字节未改**。
- `docs/G22-393/` 目录仍只有 6 个文件，**未新增 `EVIDENCE/`、`WORK/` 子目录**。

### 2.3 40 项内部归档索引

`docs/G22-399/INTERNAL_ARCHIVE_393.csv`，40 行，字段：
`seq / rel_path / size_bytes / sha256 / storage_location_rel / publish_decision / file_class / sensitivity / recommendation / reason`

- `publish_decision` 全部为 `INTERNAL_ONLY`；
- `file_class` 按 §53 五分类：`EVIDENCE\` 16 件 =「历史归档（复核证据）」；`WORK\` 24 件 =「临时产物（可复现工具）」；
- `recommendation`：13 件 `ARCHIVE_LATER`（结论类证据 + 核心脚本），27 件 `KEEP_AS_IS`；
- 索引内路径已脱敏（`07_Deploy\G22-393\…` 相对形式、`<G22_CENTER>`、`<PROD>` 占位），**不写本机绝对路径**。

### 2.4 敏感性专项（用户第 7、8 条要求）

对 `03_exports.json` 与全部反汇编/导出材料单独核查，结论：**一律不公开**。

| 文件 | 字节 | 具体问题 | 判定 |
|---|---:|---|---|
| `03_exports.json` | 1,255,655 | `StandardD64.dll` 完整导出表：全量 `name` + `rva` + `ordinal`，等价于服务端二进制结构摘要 | **高，禁止公开** |
| `04_code_xref.txt` | 26,714 | 首行含本机生产路径 `<G22_CENTER>\01_Server\Production\GameServer64_ch1\StandardD64.dll` | 中高，禁止公开 |
| `04b_func_disasm.txt` | 14,244 | 同路径 + 目标函数完整反汇编 | 中高，禁止公开 |
| `07_itemdb_load_impl.txt` | 120,196 | 加载函数实现级反汇编 | 中高，禁止公开 |
| `10_mabiitem_handler.txt` | 84,194 | 名称处理函数实现级反汇编 | 中高，禁止公开 |
| `11_row_callback.txt` | 35,088 | 行回调实现 | 中，禁止公开 |
| `02_binary_locale_strings.json` | 39,454 | 含原厂构建路径 `c:\jenkins\build\china_x64_development\…` | 中，禁止公开 |
| `14_four_state_chain.txt` | 1,896 | 含 `<G22_CENTER>\07_Deploy\G22-392\MASTER\itemdb.xml`（G22-392 未部署件） | 中，禁止公开 |
| 其余 32 件 | — | 文本结论证据与 py 分析脚本，无凭据 | 低，仍按 B 方案不公开 |

补充：账号/口令/令牌/私钥类扫描在这 40 件中 **0 命中**（G22-398 已核，本轮复核一致）。真正的暴露面是"二进制逆向材料 + 本机生产路径"，且公开后不可撤回。

### 2.5 内部归档位置与权限（用户第 9 条：不自行新建存储体系）

| 项 | 说明 |
|---|---|
| 现有内部归档区（已存在，非新建） | `D:\G22_CENTER\07_Archives\`（569 文件，含 `_g20ref`、`BuildArtifacts`、`Dev_Scratch`、`launcher_backups_20261203`、`_launcher_fix_20261212` 及 1 个大 rar；**无 README/MANIFEST**） |
| 40 项当前实际存放 | `D:\G22_CENTER\07_Deploy\G22-393\`（`EVIDENCE\`、`WORK\`）——本地工作区，**不在 Git 仓库内、不接任何镜像** |
| 本轮是否搬迁 | **否**。只做索引与状态登记，未复制、未移动、未新建目录（避免 1,704,458 B 副本与空间记账副作用） |
| 可见性 | 仅本机文件系统可读；Gitea 仓库与 GitHub 镜像均不含这些文件（`docs/G22-393/` 只有 6 件，已核） |
| 权限与自动同步 | 该路径不属任何 Git 工作树，不会被 `git add` 扫到；镜像只同步 Gitea 仓库内容，因此**不会自动同步到 GitHub** |
| 若将来要并入 `07_Archives` | 需单独授权：目标建议 `07_Archives\_G22-393_evidence\`，复制 1,704,458 B 并登记空间增量；本轮未执行 |

---

## 3. G22-398 六份材料归档（已完成）

### 3.1 归档前检查

| 检查项 | 结果 |
|---|---|
| 目标目录 `docs/G22-398/` | 归档前不存在（无覆盖） |
| 六份存在性 | 6/6 齐全 |
| 内容与敏感信息 | 六份「凭据赋值形态」扫描 **0 命中**；`check_398.ps1` 含 1 处 `D:\G22_CENTER\01_Server\Production` 常量（与既有 `docs/G22-393/check_393.ps1` 同类，属脚本固有，非新增暴露面） |
| 原件是否修改 | **未修改**（源件字节与哈希保持 G22-398 验收时状态） |
| 复制后校验 | 6/6 源/目标哈希相同 |
| 索引 blob 校验 | `git cat-file blob :docs/G22-398/<f>` 落盘复算，6/6 与源件**字节级相同**（`.md/.csv` 归一为 LF 未改字节，`.ps1/.txt` 属 `-text` 不归一） |
| staged 范围 | 6 个 `A`，全部在 `docs/G22-398/`，无 `M`/`D` |

### 3.2 六份哈希（归档值 = 源件值）

| 文件 | 字节 | SHA-256 |
|---|---:|---|
| REPORT_398.md | 15,830 | `CDF3FA975F5DA5307B400F97B75F7874CC11F0CDB377257DFED35B6A9EBAF9E2` |
| ARCHIVE_MANIFEST_397.csv | 2,836 | `269BC7A7F29D0F736B9389337303FCD0E5DD0B71BBC385085D644B3B38530B37` |
| F397_02_MISSING40_ASSESSMENT.md | 12,390 | `9E25F773756B6C4E3B91084CA82555F11C01DE8F4C4508E6FC7A1E425DECB4EC` |
| check_398.ps1 | 13,398 | `45A52B1566CDAE6E3C0C08BC177F021673D945AE2380FDB4E427D99E52AB2A8C` |
| EVIDENCE.md | 8,583 | `36D4FE481923C89E7B448E0BD89627EFD7A61E44FE7B20BE1433E9D4B8324F52` |
| SHA256SUMS.txt | 427 | `B47091F83302046E67BB95779B0D1E61B5E18C1F966FA0BB15EB99D3452AB9BD` |

> 注意：`docs/G22-398/SHA256SUMS.txt` 登记的是 `docs/G22-398/` 里那五份的哈希（不含自身），与本地 `07_Deploy\G22-398\` 的清单同为 427 B 且内容一致——本例中两份清单**恰好同值**，因为 398 这批文件的行尾在归一前后没有变化。这不改变规范：口径仍按 `LINE_ENDING_POLICY.md` 分开定义。

### 3.3 提交与推送

| 项 | 值 |
|---|---|
| 提交 | `e97e3db53429711b5a05e6c62410b44b98219a1b`，父 `5cfa2a3` |
| 信息 | `[G22-398] 归档 G22-398 六份验收材料到 docs/G22-398/（执行报告/归档清单/F-397-02 建议/证据/清单/检查脚本）` |
| 推送 | `5cfa2a3..e97e3db  main -> main`（普通快进，非 force） |
| 状态 | `## main...origin/main`，工作区 clean |

---

## 4. CRLF/LF 规范（`LINE_ENDING_POLICY.md`）

覆盖用户要求的 8 条，另附判定流程、命令例、案例复盘。核心内容：

1. 本地原始交付区保留原始格式，不做行尾转换；
2. 仓库遵循 `.gitattributes`；
3. 仓库内 `SHA256SUMS.txt` 记「Git 检出后实际字节」；
4. 本地清单记「本地实际字节」；
5. 两份清单不得混用；
6. 不得为对齐哈希去改原始交付文件；
7. Clone 验收必须在实际检出文件上执行；
8. 公开归档与本地完整交付区分别定义校验范围。

### 4.1 本轮顺带纠正的一个易错认知（重要）

写规范时逐条核对了 `.gitattributes` 原文，确认实际规则是：

| 规则 | 覆盖 | 效果 |
|---|---|---|
| `* -text -diff` | 其余全部，**含 `*.ps1`、`*.txt`** | 不归一，入库字节 = 工作副本字节 |
| `*.md  text eol=lf diff` | Markdown | 归一为 LF |
| `*.csv text eol=lf diff` | CSV | 归一为 LF |
| `.gitignore` / `.gitattributes` | 两个点文件 | 归一为 LF |

也就是说：**只有 `.md`/`.csv`/两个点文件会被归一；`.ps1` 与 `.txt` 清单不归一。** 早期描述里曾把 `*.ps1` 也算进 LF 白名单，本轮在规范文档中已按原文修正，并给了 `git check-attr text eol -- <path>` 的实测方法。

（这也解释了为什么 `docs/G22-393/LOCALE_557.csv` 是 LF 而 `check_397.ps1` 保持原样：前者命中 `*.csv text eol=lf`，后者命中 `* -text`。）

---

## 5. 本轮新增文件（`docs/G22-399/`）

| 文件 | 说明 |
|---|---|
| REPORT_399.md | 本报告 |
| SCOPE_393_SHA256SUMS.md | 45 行清单作用域说明（B 方案核心） |
| INTERNAL_ARCHIVE_393.csv | 40 项内部归档索引 |
| LINE_ENDING_POLICY.md | CRLF/LF 与清单口径规范 |
| EVIDENCE.md | 证据索引 |
| check_399.ps1 | 本轮检查脚本 |
| SHA256SUMS.txt | 上述文件哈希清单（不含自身） |

**未修改**：`.gitattributes`、`docs/G22-393/` 全部、`docs/G22-397/` 全部、`docs/G22-398/` 全部（399 只新增目录）。

---

## 6. Git 提交记录（本轮四次）

| 序 | 提交 | 父 | 内容 | 推送 |
|---|---|---|---|---|
| 1 | `e97e3db` | `5cfa2a3` | `docs/G22-398/` 六份新增 | `5cfa2a3..e97e3db` |
| 2 | `a68fd75` | `e97e3db` | `docs/G22-399/` 七份新增 | `e97e3db..a68fd75` |
| 3 | `871d994` | `a68fd75` | 修正 `EVIDENCE.md` 自持措辞（原括号内直写扫描模式字面串，被 `S-scan-cred` 自匹配记为 1 命中）+ 同步清单 | `a68fd75..871d994` |
| 4 | 末次（本报告定稿、检查链断言收紧、清单同步） | `871d994` | 补记提交链与镜像实测、把 `G-head-parent` 改为 `G-399-chain`（祖先判定 + `e97e3db..HEAD` 范围判定） | `871d994..HEAD` |

> 第 4 号为本次提交本身，哈希无法自指；精确值以 `git log -1 --pretty=%H`、台账 `CHG-20261226-016` 与 `19_交接摘要.md` 为准。

---

## 7. GitHub 镜像

| 项 | 值 |
|---|---|
| 机制 | Gitea push mirror `remote_mirror_aL5UO68cXV`，`interval=10m`，`sync_on_commit=true` |
| 本轮首次观察 | `last_update=2026-12-26 09:12:38`，`last_error` 空（成功一次） |
| 手动触发 | `POST /api/v1/repos/wenwen/g22-ops/push_mirrors-sync` → HTTP 200（第一次触发与自动任务并发，产生一次 `PushRejected ... is at a68fd75 but expected e97e3db`；结果为 GitHub 已到 `a68fd75`，属并发竞态，非仓库故障） |
| 当轮同步结果（`a68fd75` 时点） | `last_update=2026-12-26 09:14:29`，`last_error` 长度 0；GitHub `commits/main` = `a68fd757a90229fde0812a64ca4dd98c1776595a`，与当时 Gitea HEAD 完全一致 |
| 时点声明 | 本报告为 2026-12-26 09:17 前后时点快照，不回填后续提交；核验时 Gitea/GitHub 的 HEAD 与 `push_mirrors` 状态以 `git log -1 --pretty=%H` 与 Gitea API 实测为准 |
| 目录核验 | `GET contents/docs/G22-398` = 6 个文件；`GET contents/docs/G22-399` = 7 个文件（`EVIDENCE.md, INTERNAL_ARCHIVE_393.csv, LINE_ENDING_POLICY.md, REPORT_399.md, SCOPE_393_SHA256SUMS.md, SHA256SUMS.txt, check_399.ps1`） |
| 处置原则 | 只在 GitHub 未跟随既有 `sync_on_commit`/10 分钟周期时用既有端点触发；**不改配置、不改 interval、不建代理、不改 hosts/DNS** |
| 校验 | `GET commits/main` 取 HEAD；`GET contents/docs/G22-398` 与 `docs/G22-399` 目录清单；raw 固定 ref 逐件比对哈希 |

---

## 8. 安全边界核对

| 约束 | 实测 |
|---|---|
| 生产零写入 | itemdb 44,076,995 B `94B0E7FC…5F58C021`，mtime 2026-12-14T23:55:52 |
| 服务未启停 | 游戏类进程 0；端口 21020/11022/11031/11033/11110 无监听 |
| 数据库/现役脚本 | 未触碰 |
| 受保护账号 | 未使用、未写入公开文档（扫描 0 命中） |
| force push / 历史改写 | 未使用，全部为普通快进（`5cfa2a3..e97e3db..a68fd75..871d994`） |
| 未审核内部材料 | 40 件一件未推（`docs/G22-393/` 仍 6 文件） |
| G22-393 既有归档 | 未改（清单 `9A132544…`、目录 6 文件） |
| 冻结项 | 85028 / 331 / 86086 / G22-392 均未解冻、未改动 |

---

## 9. 遗留（等待复核）

| 编号 | 内容 |
|---|---|
| L-399-01 | 40 件是否最终并入 `07_Archives\_G22-393_evidence\`（需授权，涉及 1,704,458 B 副本与空间记账） |
| L-399-02 | `07_Archives` 无 README/MANIFEST，归档区缺少索引文件（本轮未擅自新建，建议后续统一治理） |
| L-399-03 | 本机 `github.com` DNS 仍指向不可达地址，`git clone` 型取证受限；只记录，不改网络 |
| L-399-04 | G22-388/390 六项实机验收仍 0/6 NOT TESTED，等幽幽手动启服 |
| L-399-05 | `check_398.ps1` 内仍硬编码 `5cfa2a3` 与 `c8483ae`，本轮不追改（其职责已完成），后续如需重跑由 `check_399.ps1` 承担 |
