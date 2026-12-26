# G22-398 证据索引

- 采集日期：2026-12-26（UTC+8）
- 采集环境：DESKTOP-IAI62H7，PowerShell 7，git 2.56.1（`C:\Program Files\Git\cmd\git.exe`）
- 证据等级口径：**F**=文件字节/哈希，**C**=命令输出，**L**=日志留档，**N**=网络响应（软证据，受链路影响）
- 所有原始日志留档于 `D:\G22_CENTER\07_Deploy\G22-398\_work\`

---

## E1 Gitea 侧提交事实

| 编号 | 级别 | 证据 | 摘录 |
|---|---|---|---|
| E1-01 | C | `git rev-parse HEAD` | `5cfa2a3e11e24d1d05af4ddda4a751ede97da7dc` |
| E1-02 | C | `git rev-parse --abbrev-ref HEAD` | `main` |
| E1-03 | C | `git status -sb` | `## main...origin/main`（工作区 clean） |
| E1-04 | C | `git log --pretty='%H %ad %s' -3` | `5cfa2a3` 2026-12-26 08:49:44 `[G22-397] 归档 G22-397 五份材料到 docs/G22-397/…`；`c8483ae` 08:03:05 修 393 清单；`34d12d5` 05:54:26 归档 393 六份 |
| E1-05 | C | `git rev-list --parents -n 1 5cfa2a3` | 父 = `c8483ae8cc7f9888e080e8eb166fba01db8f8cba` |
| E1-06 | C | `git show --name-only --pretty=format: HEAD` | 5 个文件，全部 `docs/G22-397/`：EVIDENCE.md、REPORT_397.md、SHA256SUMS.txt、SHA256_VERIFY_397.csv、check_397.ps1 |
| E1-07 | C | `git ls-tree -l HEAD docs/G22-397/` | blob 分别为 `64919f2b…`(7,552)、`44cf2355…`(12,570)、`1ef3db4b…`(326)、`0a2b8d26…`(2,376)、`42f5909c…`(11,005) |
| E1-08 | C | `git remote -v` | 仅 `origin http://192.168.1.2:3000/wenwen/g22-ops.git`（fetch/push），无 GitHub remote |
| E1-09 | C | `git ls-remote origin refs/heads/main` | `5cfa2a3e11e24d1d05af4ddda4a751ede97da7dc refs/heads/main`（推送已生效，非 force） |
| E1-10 | F | 仓库工作副本 vs 源件 | 五份 字节+SHA-256 双相同（`G-five-eq-source` PASS） |

## E2 GitHub 公开镜像

| 编号 | 级别 | 证据 | 摘录 |
|---|---|---|---|
| E2-01 | N | `GET /api/v1/repos/wenwen/g22-ops/push_mirrors`（首次，Gitea 侧） | `last_update=2026-12-26T08:51:18+08:00`，`last_error=performPush(code) failed: PushToExternal failed: … GnuTLS recv error (-110): The TLS connection was non-properly terminated.`，`interval=10m0s`，`sync_on_commit=true`，远端 `remote_mirror_aL5UO68cXV` → `https://github.com/weiwei52o/g22-ops.git` |
| E2-02 | N | `POST /api/v1/repos/wenwen/g22-ops/push_mirrors-sync` | HTTP 200（用 Gitea 既有触发端点，未改任何配置） |
| E2-03 | N | 同 E2-01（触发后复查） | `last_update=2026-12-26 09:02:47`，`last_error` 长度 **0**（清空 = 本次推送成功） |
| E2-04 | N | `GET https://api.github.com/repos/weiwei52o/g22-ops` | `private=false`，`visibility=public`，`default_branch=main`，`pushed_at=2026-12-26T01:02:46Z` |
| E2-05 | N | `GET https://api.github.com/repos/weiwei52o/g22-ops/commits/main` | `sha=5cfa2a3e11e24d1d05af4ddda4a751ede97da7dc`，消息 `[G22-397] 归档 G22-397 五份材料到 docs/G22-397/…` |
| E2-06 | N | `GET .../contents/docs/G22-397` | 5 个文件：EVIDENCE.md、REPORT_397.md、SHA256SUMS.txt、SHA256_VERIFY_397.csv、check_397.ps1 |
| E2-07 | N+F | `GET raw.githubusercontent.com/weiwei52o/g22-ops/5cfa2a3/docs/G22-397/<文件>` ×5 | 五份字节与本地源逐一相同，SHA-256 5/5 PASS（见下表） |
| E2-08 | N | 单文件带 `?ref=<40位sha>` 的 Contents API | 返回 404；无 ref 参数与 `?ref=main` 均正常 → 为接口参数行为，不影响取证（改用 raw 固定 ref `5cfa2a3`） |

**E2-07 明细（GitHub 公开字节 → SHA-256）**

| 文件 | 字节 | SHA-256 |
|---|---:|---|
| REPORT_397.md | 12,570 | `957BEC0CBE5CE4014CC5A709E26BF2DE1583A18BD929D1F9A28DABB4B1C3EFFE` |
| SHA256_VERIFY_397.csv | 2,376 | `8C2C9D9ADBD14F33102C29E9851BDBAC063189F5F31F5421D91EBCBAA7CD8D26` |
| EVIDENCE.md | 7,552 | `77E38B19D5046DE861DFFDDFAD28B68D9AC833EA5B270FE255DCDF0882E9A724` |
| SHA256SUMS.txt | 326 | `2DA6998D7C296E88B20120EBE698096406D3712BE2E8110F700D0A7E50588C32` |
| check_397.ps1 | 11,005 | `EE89447432C868FD58AF0188FBEB16689537C7FA421667917B1BFE3186474D5D` |

落盘副本：`D:\G22_CENTER\07_Deploy\G22-398\_verify\gh_read_398\`

## E3 脚本复跑

| 编号 | 级别 | 证据 | 摘录 | 日志 |
|---|---|---|---|---|
| E3-01 | C+L | `check_393.ps1` | `G22-393 check: PASS=69 FAIL=0 合计 69 项`，exit 0 | `_work\check393_rerun.log` |
| E3-02 | C+L | `check_397.ps1`（原件，未改） | 31 项断言，**FAIL=1**（仅 `G-head`：实际 `5cfa2a3` ≠ 脚本内固化 `c8483ae`），SKIP=0 | `_work\check397_rerun.log` |
| E3-03 | C+L | `mem.ps1 -Action check` | `完整性检查：PASS`（事件流 2,827 条可解析，指纹逐项一致） | `_work\mem_check.log` |
| E3-04 | C+L | `mem.ps1 -Action selfcheck` | `完整性检查：PASS` / `selfcheck: PASS`，exit 0 | `_work\mem_selfcheck.log` |
| E3-05 | C+L | `check_398.ps1`（本轮新建） | 见 §E3-05 运行结果 | `_work\check398.log` |

**E3-02 判定**：FAIL 项来自脚本把"当轮 HEAD"写成常量（第 19 行 `$COMMIT = 'c8483ae…'`），属时间点固化的口径漂移，不是材料或仓库回归；其余 30 项全 PASS。原件按"不擅自修改已归档验收材料"原则未改，改由 `check_398.ps1` 承担当前 HEAD 口径。

**E3-05 `check_398.ps1` 断言组**

- D：6 件交付齐全
- G：`G-head`/`G-clean`/`G-parent`/`G-files-scope`/`G-pushed`/`G-index-blob`/`G-five-eq-source`/`G-five-sums`
- C：`C-393-sums`/`C-393-csv`（以 index blob + `cat-file -s` 判定检出版字节）/`C-393-count`/`C-no-40push`
- L：`L-local-csv`/`L-local-sums393`/`L-f39702-local`（40/40）
- P：`P-itemdb`/`P-itemdb-mtime`/`P-10files`/`P-noproc`/`P-noport`
- S：`S-scan-cred`（真实凭据形态）/`S-no-traversal`/`S-gitea-private`，附 `[INFO] S-scan-neutral`
- N（软判）：`N-gh-public`/`N-gh-head`/`N-gh-dir397`/`N-raw-five`

## E4 生产零写入与服务未启停

| 编号 | 级别 | 证据 | 实测 |
|---|---|---|---|
| E4-01 | F | 生产 itemdb `GameServer64_ch1\data\db\itemdb.xml` | 44,076,995 B，`94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021`，mtime `2026-12-14T23:55:52` |
| E4-02 | F | 10 个 FieldQuest `.mint`（ch1/house 各 5 件） | 前缀哈希 10/10 与 G22-388 登记值一致 |
| E4-03 | C | `Get-Process GameServer*/Coordinator*/LoginServer*/NpcClient*` | 进程数 **0** |
| E4-04 | C | `Get-NetTCPConnection -State Listen` on 21020/11022/11031/11033/11110 | 监听端口 **无** |

## E5 F-397-02（40 项 MISSING，只调查）

| 编号 | 级别 | 证据 | 摘录 |
|---|---|---|---|
| E5-01 | F | 清单 45 项逐项存在性+哈希 | 45/45 本地存在，45/45 哈希与登记一致，缺失 0 |
| E5-02 | F | 分组体量 | `EVIDENCE\` 16 件 1,642,016 B；`WORK\` 24 件 62,442 B；合计 1,704,458 B |
| E5-03 | C | 敏感扫描（40 项） | 6 个文件命中，全部误报：`03_exports.json` 的 `"ordinal": 1111`、`g393_a.py` 的 `NEG_TOKENS={"!korea","korea"}`、`g393_a2.py` 的 `def tokens(s)`、`g393_a5.py` 的 `"RiskTokens"`、`LOCALE_557.csv`/`REPORT_393.md` 的 `Locales`/`Rows` 列名 |
| E5-04 | C | 未整改证据 | `docs/G22-393/` 仍 6 个文件，无 `EVIDENCE\`/`WORK\` 子目录；`docs/G22-393/SHA256SUMS.txt` 仍 `9A132544…` |

## E6 归档前检查留痕

| 编号 | 级别 | 证据 | 摘录 |
|---|---|---|---|
| E6-01 | C | 目标目录预检 | 归档前 `docs/G22-397/` 不存在（无覆盖风险） |
| E6-02 | C | `git add docs/G22-397` 后 `status --porcelain` | 仅 5 行 `A`，无 `M`/`D` |
| E6-03 | F | 索引 blob 落盘重算 | `git cat-file blob :docs/G22-397/<f>` 五份 SHA-256 与源件相同（LF+BOM 归一未改字节，故 `SHA256SUMS.txt` 无需改） |
| E6-04 | C | 仓库全库暴露面对照 | `192.168.` 122 行、`wenwen/g22-ops` 80 行已存在于 `docs/G22-280…G22-325` 等既有公开目录 → 397 目录写入内网地址不构成新增暴露面，按原样归档不脱敏 |

## E7 已知偏差与未取证项（如实登记）

| 编号 | 内容 |
|---|---|
| E7-01 | 本轮**未取得** `git clone` 形式的新克隆；GitHub 侧证据为 raw/Contents 公开读取（等价字节比对）。上一轮 `c8483ae` 时代有真实浅克隆 PASS=5/FAIL=0 记录 |
| E7-02 | Gitea push mirror 首次同步失败（GnuTLS -110），经既有触发端点重试成功；未改 interval、未改配置 |
| E7-03 | `check_397.ps1` 原件在 `5cfa2a3` 下必 FAIL 1 项（`G-head`），保留原样 |
| E7-04 | 本机 `github.com` DNS 指向不可达地址，`git clone` 直连不可用；本轮未改 hosts/DNS，未建常驻代理 |
| E7-05 | `docs/G22-398/` 六份交付件**未提交入库**（本轮授权仅 397 五份） |
