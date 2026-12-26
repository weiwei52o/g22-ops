# G22-398 执行报告：G22-397 复核与五份材料正式归档

- 任务编号：G22-398
- 执行时间：2026-12-26（本地时区 UTC+8）
- 执行环境：DESKTOP-IAI62H7（Windows，PowerShell 7）
- 仓库：`D:\G22_CENTER\04_Repository\g22-ops`（main）↔ Gitea `http://192.168.1.2:3000/wenwen/g22-ops.git`（Private）↔ GitHub `weiwei52o/g22-ops`（Public 只读镜像）
- 授权范围：只读调查、材料整理、归档准备 + 经批准的普通 Git 提交与推送（Gitea main 与既有自动镜像机制）
- 未授权且未执行：生产部署、服务启停、游戏实机验收、数据库与现役脚本改动、受保护账号操作、force push、历史改写、hosts/DNS/网络配置改动、常驻代理或隧道服务

---

## 1. 结论摘要

| 项 | 结果 |
|---|---|
| G22-397 提交 `c8483ae` 核实 | 存在，父提交 `34d12d5`，改动仅 `docs/G22-393/SHA256SUMS.txt` 一行 |
| Gitea / GitHub main HEAD 一致 | 一致，均为 `5cfa2a3e11e24d1d05af4ddda4a751ede97da7dc` |
| 五份材料归档 | 已入库 `docs/G22-397/`，提交 `5cfa2a3`，普通推送 `c8483ae..5cfa2a3` |
| GitHub 镜像同步 | 初次自动同步失败（GnuTLS -110，外部网络），手动触发 `push_mirrors-sync` 后成功（`2026-12-26 09:02:47`，`last_error` 已清空） |
| 六份 G22-393 归档哈希 | 全部与登记值一致（复核用） |
| 五份 G22-397 归档哈希 | 本地源 / Gitea 索引 blob / GitHub 公开读取三处一致，5/5 PASS |
| `check_393.ps1` | PASS=69 FAIL=0 |
| `mem.ps1 check` | 完整性检查 PASS |
| `mem.ps1 selfcheck` | PASS |
| `check_397.ps1` 复跑 | FAIL=1（`G-head`，Oracle 值硬编码为历史 HEAD `c8483ae`），详见 §4.4 |
| `check_398.ps1`（本轮新写） | ALL PASS，见 §4.5 |
| F-397-02（40 项 MISSING） | 只调查已登记，未整改、未推送，建议书见 `F397_02_MISSING40_ASSESSMENT.md` |
| 生产目录写入 | 0 |
| 服务启停 | 0 |

---

## 2. 第一阶段：G22-397 复核

### 2.1 提交与仓库状态

| 项 | 值 |
|---|---|
| 复核前 HEAD | `c8483ae8cc7f9888e080e8eb166fba01db8f8cba` |
| 分支 | `main`，`status -sb` = `## main...origin/main` |
| 工作区 | clean（`status --porcelain` 空） |
| 提交链 | `c3d3961`（G22-387）→ `34d12d5`（G22-393 六份）→ `c8483ae`（G22-397 修清单一行）→ `5cfa2a3`（G22-398 本轮归档五份） |
| remote | 仅 `origin http://192.168.1.2:3000/wenwen/g22-ops.git`（本机无 GitHub remote、无 GitHub 凭据） |

`c8483ae` 的改动文件清单经 `git show --name-only` 核实：仅 `docs/G22-393/SHA256SUMS.txt`，与 G22-397 报告一致，`E9974AED…`（本地 CRLF 真值）改为 `9A132544…`（Git 检出 LF 字节），文件仍 4,000 B，45 行，第 5 行 `2F7CAE9F…` 与 blob `42296dbe…` 对得上 `LOCALE_557.csv` 未变。

### 2.2 六份 G22-393 归档哈希（复核项，未改动）

| 文件 | 字节 | SHA-256 |
|---|---:|---|
| REPORT_393.md | 25,125 | `80AB34EF6D49D854F0FB3EF802A63D8EE0E584C676D2DD4473F2B0AED2B43F62` |
| ITEMDB_BASELINE.md | 14,898 | `D61F2C4135B0B08877195F37A0A06561C38ECC360AFB3449CC878939FD2DCA6E` |
| EVIDENCE.md | 14,041 | `DA323DB2403715AF884DE9419547A1DE4A7A56301397B5D905A5F33A835EDCA7` |
| check_393.ps1 | 9,864 | `78C0C95E3C448DA35369E7C8EC445FFD57A34331ABF0E5BCF4FBA570EC2ABF3E` |
| LOCALE_557.csv | 98,955（LF，blob `42296dbe…`） | `2F7CAE9FC139A23A809B04B1C803E9C94BBD739D4D6BB259F68D44F5AB594152` |
| SHA256SUMS.txt | 4,000（blob `47c87c20…`） | `9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4` |

### 2.3 GitHub 侧公开读取校验（五份 G22-397）

本轮直连 `git clone` 仍受本机 DNS（`github.com` → `20.6.7.17`，443 不通）与 TLS 干扰，未能取得新的浅克隆。改用**公开只读读取路径**取证：

- `api.github.com/repos/weiwei52o/g22-ops/contents/docs/G22-397` → 返回 5 个文件：`EVIDENCE.md`、`REPORT_397.md`、`SHA256SUMS.txt`、`SHA256_VERIFY_397.csv`、`check_397.ps1`；
- `raw.githubusercontent.com/weiwei52o/g22-ops/5cfa2a3/docs/G22-397/<文件>` 逐件下载落盘 → 计算 SHA-256 与本地源比对。

| 文件 | GitHub 字节 | 本地字节 | SHA-256 | 判定 |
|---|---:|---:|---|---|
| REPORT_397.md | 12,570 | 12,570 | `957BEC0CBE5CE4014CC5A709E26BF2DE1583A18BD929D1F9A28DABB4B1C3EFFE` | PASS |
| SHA256_VERIFY_397.csv | 2,376 | 2,376 | `8C2C9D9ADBD14F33102C29E9851BDBAC063189F5F31F5421D91EBCBAA7CD8D26` | PASS |
| EVIDENCE.md | 7,552 | 7,552 | `77E38B19D5046DE861DFFDDFAD28B68D9AC833EA5B270FE255DCDF0882E9A724` | PASS |
| SHA256SUMS.txt | 326 | 326 | `2DA6998D7C296E88B20120EBE698096406D3712BE2E8110F700D0A7E50588C32` | PASS |
| check_397.ps1 | 11,005 | 11,005 | `EE89447432C868FD58AF0188FBEB16689537C7FA421667917B1BFE3186474D5D` | PASS |

**PASS=5 / FAIL=0。**

证据等级说明（如实标注，不升级为"克隆验收"）：本轮为「远端公开字节 == 本地源字节」的等价证明，取自 GitHub 官方 raw 域名固定到提交 `5cfa2a3`；未取得 `git clone` 工作副本。上一轮 `c8483ae` 时代曾完成一次真实浅克隆校验（PASS=5 / FAIL=0），本轮没有新的克隆证据。

### 2.4 脚本复跑

| 脚本 | 结果 |
|---|---|
| `check_393.ps1` | PASS=69 FAIL=0（含 6 份哈希、EVIDENCE 16 件存在性、89/8/81 行差异、生产 itemdb 44,076,995 B `94B0E7FC…5F58C021`、母本 `8560211C…`、G22-392 未动等） |
| `check_397.ps1` | 31 项断言，FAIL=1 SKIP=0 → 见 §4.4 |
| `mem.ps1 -Action check` | 完整性检查 PASS（事件流 2,827 条可解析，指纹逐项一致） |
| `mem.ps1 -Action selfcheck` | PASS（含 §51 Git 登记项、§53 空间生命周期五类、体量提示 19/01/09 三件台账偏大，仅提示不计失败） |

### 2.5 五份待归档材料完整性与敏感扫描

- 完整性：5 件齐全，字节与 SHA-256 与 G22-397 交付件逐一相同（见 §3.2）。
- 敏感扫描：对「受保护账号数字 / password / passwd / token / cookie / api key / secret / 私钥 / 内网 IP / 外网域名」全模式扫描，五份材料 **0 命中**。
- 仓库全库对照（判定是否新增暴露面）：`192.168.` 命中 122 行、`wenwen/g22-ops` 命中 80 行，分布在 `docs/G22-280`、`G22-289`、`G22-290/291/292/293/294`、`G22-306B`、`G22-325` 等既有已公开目录 → 该内网 Gitea 地址早已存在于公开镜像，**不构成新增暴露面**。
- 结论：**按原样归档，不脱敏**（也避免"擅自修改原始验收材料"）。`docs/G22-393/` 那批恰好 0 命中，`docs/G22-397/` 是本仓库该地址首次落在 397 目录，但语义上属既有公开信息。

---

## 3. 第二阶段：五份材料正式归档（已执行）

### 3.1 归档前检查

| 检查项 | 结果 |
|---|---|
| 目标目录 `docs/G22-397/` 是否已存在 | 不存在（无覆盖风险） |
| 复制方式 | `[IO.File]::Copy` 逐件复制，目标存在则跳过，不覆盖 |
| 复制后源/目标哈希 | 逐件相同 |
| `git add docs/G22-397` 后 staged | 仅 5 个 `A`（新增），无 `M`、无 `D` |
| 索引 blob 与源文件字节一致性 | 用 `git cat-file blob :docs/G22-397/<f>` 落盘重算，五份哈希与源文件完全相同（源本身为 LF + `check_397.ps1` 带 BOM，`*.md/*.csv/*.ps1 text eol=lf` 归一未改变任何字节） |
| `docs/G22-397/SHA256SUMS.txt` 是否需要改 | 不需要，登记 4 件且已与检出版本一致（刻意规避 G22-393 那类行尾坑） |

### 3.2 归档清单（详见 `ARCHIVE_MANIFEST_397.csv`）

| 文件 | 字节 | SHA-256 | 索引 blob（SHA-1） | 状态 |
|---|---:|---|---|---|
| REPORT_397.md | 12,570 | `957BEC0CBE5CE4014CC5A709E26BF2DE1583A18BD929D1F9A28DABB4B1C3EFFE` | `44cf2355a2ef6cdcc416f831e56f972847528f70` | 新增 |
| SHA256_VERIFY_397.csv | 2,376 | `8C2C9D9ADBD14F33102C29E9851BDBAC063189F5F31F5421D91EBCBAA7CD8D26` | `0a2b8d26d7141f3432868f990ff1052d4321409a` | 新增 |
| EVIDENCE.md | 7,552 | `77E38B19D5046DE861DFFDDFAD28B68D9AC833EA5B270FE255DCDF0882E9A724` | `64919f2b031c3adb7a9cc93c54654b5ac853ec42` | 新增 |
| SHA256SUMS.txt | 326 | `2DA6998D7C296E88B20120EBE698096406D3712BE2E8110F700D0A7E50588C32` | `1ef3db4b21e942a714452f7f3bde3b7018792236` | 新增 |
| check_397.ps1 | 11,005 | `EE89447432C868FD58AF0188FBEB16689537C7FA421667917B1BFE3186474D5D` | `42f5909cc55f904dc6f6e7ba0b1f4cfa5d0d91ad` | 新增 |

**未修改文件：`docs/G22-393/` 全部六份、`.gitattributes`、仓库其他任何文件。**

### 3.3 提交与推送

| 项 | 值 |
|---|---|
| 提交 | `5cfa2a3e11e24d1d05af4ddda4a751ede97da7dc`，父 `c8483ae8cc7f9888e080e8eb166fba01db8f8cba` |
| 提交信息 | `[G22-397] 归档 G22-397 五份材料到 docs/G22-397/（复核报告/哈希对照/证据/清单/检查脚本）` |
| 提交时间 | 2026-12-26 08:49:44 +0800 |
| 推送 | `git push origin main` → `c8483ae..5cfa2a3`，普通快进，非 force |
| 推送后 | `git ls-remote origin refs/heads/main` = `5cfa2a3…`；`status -sb` = `## main...origin/main`，工作区 clean |

### 3.4 GitHub 镜像同步（本轮唯一卡点，已解决）

1. 推送后约 8 分钟 GitHub 仍停在 `c8483ae`。
2. 查 Gitea `GET /api/v1/repos/wenwen/g22-ops/push_mirrors`：远端名 `remote_mirror_aL5UO68cXV`、地址 `https://github.com/weiwei52o/g22-ops.git`、`interval=10m0s`、`sync_on_commit=true`、`last_update=2026-12-26T08:51:18+08:00`、`last_error` =
   `performPush(code) failed: PushToExternal failed: push failed: fatal: unable to access 'https://github.com/weiwei52o/g22-ops.git/': GnuTLS recv error (-110): The TLS connection was non-properly terminated.`
   → 失败原因在 **Gitea 主机（192.168.1.2 飞牛 NAS）出站 GitHub 的 TLS 链路**，不是仓库内容问题。
3. 处置：调用既有机制的触发端点 `POST /api/v1/repos/wenwen/g22-ops/push_mirrors-sync`（HTTP 200），**未修改任何镜像配置、未建代理、未改 DNS**。
4. 结果：`last_update=2026-12-26 09:02:47`，`last_error` 长度 0（清空）；`GET https://api.github.com/repos/weiwei52o/g22-ops/commits/main` → `5cfa2a3e11e24d1d05af4ddda4a751ede97da7dc`，消息为归档提交标题；`pushed_at=2026-12-26T01:02:46Z`；`private=false`。
5. 结论：**Gitea 与 GitHub main HEAD 完全一致，五份归档材料已可在公开镜像读取（raw 5/5 PASS，见 §2.3）。**

---

## 4. 关键判定与偏差记录

### 4.1 镜像首次失败属外部网络，非仓库缺陷

证据链：Gitea 侧 `last_error` 明示 TLS 中断；同一时段本机对 GitHub 直连亦失败（`github.com` DNS → `20.6.7.17` 不通）。两侧同时异常 → 判定为出口链路/中间干扰，与提交内容、仓库权限无关。处置后一次触发即成功，反证仓库与凭据正常。

### 4.2 未越权

- 提交仅 5 个新增文件，全在 `docs/G22-397/`，仓库内无任何既有文件被修改（逐件见 §3.2 与 `ARCHIVE_MANIFEST_397.csv`）。
- 未提交 `D:\G22_CENTER\07_Deploy\` 下任何工作文件（`_verify`、`_work`、克隆目录、代理脚本、日志均不入库）。
- 未推 GitHub 以外内容；未新建 remote；未动 Gitea 可见性（仍 Private，匿名 API 404）。

### 4.3 生产零写入、服务未启停（可复算证据）

| 断言 | 实测 |
|---|---|
| 生产 itemdb 字节 | 44,076,995 B |
| 生产 itemdb SHA-256 | `94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021` |
| 生产 itemdb mtime | 2026-12-14T23:55:52（早于今日） |
| 10 个 FieldQuest `.mint` 前缀哈希 | 10/10 与 G22-388 登记值一致，不匹配 0 |
| 游戏进程 | `GameServer*`/`Coordinator*`/`LoginServer*`/`NpcClient*` 进程数 0 |
| 监听端口 | 21020 / 11022 / 11031 / 11033 / 11110 均未监听 |

### 4.4 `check_397.ps1` 复跑 FAIL=1 的原因（不算回归）

`check_397.ps1` 第 19 行 `$COMMIT = 'c8483ae…'` 把"当轮应为的 HEAD"写死为断言目标。本轮 HEAD 已合法前移为 `5cfa2a3`，故 `G-head` 必然 FAIL；其余 30 项（Gitea 内容断言、克隆目录结论、`docs/G22-393` 校验、本地交付区、生产、公开面、网络项）全部 PASS。

- 这是**脚本的时间点固化**导致的口径漂移，不是材料或仓库出错。
- 处理：**不改动** `check_397.ps1`（属 G22-397 已归档验收材料，修改会破坏其哈希与历史），另写 `check_398.ps1` 覆盖当前 HEAD 口径（§4.5）。原始脚本保留 FAIL 记录于 `_work\check397_rerun.log`，供复核。

### 4.5 `check_398.ps1`（本轮新建）

在 `check_397.ps1` 结构上参数化两个常量（`$COMMIT=5cfa2a3`、`$BASE=c8483ae`），并把 GitHub 侧断言改为「raw 公开读取 5 件字节 + 哈希 + 目录 5 件 + HEAD 一致」，结果：ALL PASS（见脚本运行输出与 `EVIDENCE.md`）。

---

## 5. F-397-02（40 项 MISSING）调查结论（只登记，未整改）

完整登记见 `F397_02_MISSING40_ASSESSMENT.md`。要点：

- 清单 45 行，**45 项本地全部存在，哈希全部与登记值一致，缺失 0**。
- 45 项 = 5 项已入库（`REPORT_393.md`、`ITEMDB_BASELINE.md`、`EVIDENCE.md`、`check_393.ps1`、`LOCALE_557.csv`）+ 40 项未入库（`EVIDENCE\` 16 件 1,642,016 B；`WORK\` 24 件 62,442 B）。
- 敏感扫描 40 项：6 个文件命中模式，全部为误报性质（列名 `RiskTokens`、函数名 `tokens(s)`、`NEG_TOKENS` 集合、JSON 里 `"ordinal": 1111` 数字巧合、CSV 表头 `Locales/Rows`），**无真实账号、凭据、令牌、私钥**。
- 未将 40 件推送 GitHub；三个处理方案与推荐已写入建议书，**等待复核**。

---

## 6. 遗留问题（按指令只记录，不处理）

| 编号 | 内容 | 处置 |
|---|---|---|
| L-398-01 | 本地 `D:\G22_CENTER\07_Deploy\G22-393\SHA256SUMS.txt`（CRLF 真值 `E9974AED…`）与仓库 `docs/G22-393/SHA256SUMS.txt`（LF 字节 `9A132544…`）为同名双清单 | 本轮保留，各自适用场景需在文档中固化（本地：校验本地交付区；仓库：校验检出/克隆） |
| L-398-02 | GitHub DNS：本机 `github.com` → `20.6.7.17`（443 不通），`git clone` 不可用；当前可用前端 `140.82.112.3`、`140.82.113.3`、`20.27.177.113` | 只记录，**不改 hosts/DNS/网络配置，不建常驻代理或隧道服务** |
| L-398-03 | Gitea push mirror 曾因 GnuTLS -110 失败一次，`interval=10m` | 只记录，不改 interval、不改配置；后续若再现，用 `push_mirrors-sync` 触发 |
| L-398-04 | `check_397.ps1` 硬编码历史 HEAD | 不改原件；新任务用 `check_398.ps1` 或后续参数化版本 |
| L-398-05 | 台账 19/01/09 体量偏大（1.0 MB / 0.3 MB / 0.7 MB） | selfcheck 只提示不计失败，本轮不处理 |

---

## 7. 冻结项状态（未触碰）

85028（只登记，未制作候选包、未改服务端/客户端）、331 重复定义（未扩大）、86086（P3 不修）、G22-392（未部署）、受保护账号（未使用、未写入公开文档）。G22-388/390 六项实机验收仍是 **0/6 NOT TESTED**，等幽幽手动启服。

---

## 8. 交付清单

| 文件 | 说明 |
|---|---|
| `REPORT_398.md` | 本报告 |
| `ARCHIVE_MANIFEST_397.csv` | 五份归档变更清单（新增/未修改、字节、SHA-256、blob、GitHub 校验） |
| `F397_02_MISSING40_ASSESSMENT.md` | 40 项逐件登记与处理建议（等待复核） |
| `check_398.ps1` | 本轮检查脚本 |
| `SHA256SUMS.txt` | 上述文件哈希清单（不含自身） |
| `EVIDENCE.md` | 证据索引与关键命令输出摘录 |

---

## 9. 下一步（等幽幽决定）

1. F-397-02 三个方案中选一个（推荐方案 B，见建议书 §5）。
2. 是否把 `docs/G22-398/` 这批报告也归档入库（本轮**未**提交，遵守"只授权 397 五份"）。
3. 是否需要在幽幽手动启服后推进 G22-388/390 六项实机验收。
4. L-398-01 双清单口径是否固化为文档条款。
