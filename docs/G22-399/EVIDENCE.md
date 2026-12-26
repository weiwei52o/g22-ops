# G22-399 证据索引

- 采集日期：2026-12-26（UTC+8）
- 采集环境：DESKTOP-IAI62H7 / PowerShell 7 / git 2.56.1
- 证据等级：**F**=文件字节或哈希，**C**=命令输出，**L**=日志留档，**N**=网络响应（软证据）
- 原始日志：`D:\G22_CENTER\07_Deploy\G22-399\_work\`

---

## E1 F-397-02 · B 方案落地

| 编号 | 级别 | 证据 | 摘录 |
|---|---|---|---|
| E1-01 | F | `docs/G22-393/SHA256SUMS.txt` 未改 | 4,000 B，45 行，`9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4` |
| E1-02 | C | `docs/G22-393/` 目录内容 | 仍 6 个文件：check_393.ps1、EVIDENCE.md、ITEMDB_BASELINE.md、LOCALE_557.csv、REPORT_393.md、SHA256SUMS.txt；**无 EVIDENCE/、WORK/ 子目录** |
| E1-03 | F | `docs/G22-399/INTERNAL_ARCHIVE_393.csv` | 40 行数据，`INTERNAL_ONLY` 40/40；字段含 rel_path/size/sha256/相对存放路径/五分类/敏感性/建议 |
| E1-04 | C | 索引脱敏核验 | 全文无 `D:\G22_CENTER`（正则 `[A-Za-z]:\\G22_CENTER` 0 命中），路径改用 `07_Deploy\G22-393\…` 与 `<G22_CENTER>`/`<PROD>` 占位 |
| E1-05 | F | 40 项本地存在性 | 40/40 存在，SHA-256 与清单一致（`F-40-local`） |
| E1-06 | C | 内部归档区勘察 | `D:\G22_CENTER\07_Archives\` 已存在：_g20ref(50)、_launcher_fix_20261212(47)、BuildArtifacts(388)、Dev_Scratch(54)、launcher_backups_20261203(29)、客户端data补丁.rar(72,312,287 B)；**无 README/MANIFEST** |
| E1-07 | C | 40 项当前存放 | `D:\G22_CENTER\07_Deploy\G22-393\{EVIDENCE,WORK}`，不在任何 Git 工作树内 → 不会被 `git add` 与镜像机制捕获 |

**E1-08 敏感性专项（用户第 7 条）**

| 文件 | 字节 | 绝对路径命中 | 具体问题 |
|---|---:|---:|---|
| 03_exports.json | 1,255,655 | 0 | DLL 完整导出表（name/rva/ordinal 全量） |
| 04_code_xref.txt | 26,714 | 1 | `D:\G22_CENTER\01_Server\Production\GameServer64_ch1\StandardD64.dll` |
| 04b_func_disasm.txt | 14,244 | 1 | 同上路径 + 目标函数反汇编 |
| 02_binary_locale_strings.json | 39,454 | 1 | `c:\jenkins\build\china_x64_development\…`（原厂构建路径） |
| 14_four_state_chain.txt | 1,896 | 4 | `D:\G22_CENTER\07_Deploy\G22-392\MASTER\itemdb.xml`（未部署件路径） |
| 07/10/11 实现级文件 | 120,196 / 84,194 / 35,088 | 0 | 反汇编/伪代码本身即敏感 |

结论：**全部 `INTERNAL_ONLY`，不公开**（理由见 `SCOPE_393_SHA256SUMS.md` §4.1）。

## E2 G22-398 六份归档

| 编号 | 级别 | 证据 | 摘录 |
|---|---|---|---|
| E2-01 | C | 归档前目录预检 | `docs/G22-398/` 不存在 |
| E2-02 | C | 六份凭据形态扫描 | 0 命中（扫描口径：口令类键名、密钥类键名、GitHub 令牌前缀、私钥头、受保护账号数字） |
| E2-03 | C | 生产路径扫描 | 仅 `check_398.ps1` 1 处 `D:\G22_CENTER\01_Server\Production` 常量（与既有 `docs/G22-393/check_393.ps1` 同类，脚本固有） |
| E2-04 | F | 复制后校验 | 6/6 源/目标 SHA-256 相同 |
| E2-05 | F | index blob 复算 | `git cat-file blob :docs/G22-398/<f>` 6/6 与源件字节相同（.md/.csv 归一未改字节；.ps1/.txt 属 `-text` 不归一） |
| E2-06 | C | staged 范围 | 仅 6 个 `A`，全在 `docs/G22-398/` |
| E2-07 | C | 提交与推送 | `e97e3db53429711b5a05e6c62410b44b98219a1b`，父 `5cfa2a3`，推送 `5cfa2a3..e97e3db` |

## E3 换行规范

| 编号 | 级别 | 证据 | 摘录 |
|---|---|---|---|
| E3-01 | C | `.gitattributes` 原文 | `* -text -diff`；`*.md text eol=lf diff`；`*.csv text eol=lf diff`；`.gitignore`/`.gitattributes text eol=lf`；`*.pack/.pack1/.dll/.exe/.b64 binary` |
| E3-02 | C | `git check-attr text eol --` 实测 | `docs/G22-398/REPORT_398.md` → `text: set / eol: lf`；`docs/G22-398/ARCHIVE_MANIFEST_397.csv` → `set / lf`；`check_398.ps1` → `text: unset / eol: unspecified`；`SHA256SUMS.txt` → `unset / unspecified` |
| E3-03 | C | 结论 | **只有 .md/.csv/两个点文件归一为 LF；.ps1 与 .txt 不归一**（规范文档已据此修正早期表述） |
| E3-04 | F | `docs/G22-399/LINE_ENDING_POLICY.md` | 八条硬规则 + 判定流程 + 命令示例 + G22-393 案例复盘 |

## E4 安全边界

| 编号 | 级别 | 证据 | 实测 |
|---|---|---|---|
| E4-01 | F | 生产 itemdb | 44,076,995 B `94B0E7FC…5F58C021`，mtime 2026-12-14T23:55:52 |
| E4-02 | F | 10 个 FieldQuest .mint | 前缀哈希 10/10 一致 |
| E4-03 | C | 进程 | GameServer*/Coordinator*/LoginServer*/NpcClient* = 0 |
| E4-04 | C | 端口 | 21020/11022/11031/11033/11110 无监听 |
| E4-05 | C | Gitea 可见性 | 匿名 `GET /api/v1/repos/wenwen/g22-ops` → 404（Private 保持） |
| E4-06 | C | GitHub 可见性 | `private=false`、`visibility=public`、`default_branch=main` |

## E5 镜像

| 编号 | 级别 | 证据 | 摘录 |
|---|---|---|---|
| E5-01 | N | `GET /api/v1/repos/wenwen/g22-ops/push_mirrors` | `last_update=2026-12-26 09:12:38`，`last_error` 空；`interval=10m0s`，`sync_on_commit=true` |
| E5-02 | N | `POST .../push_mirrors-sync`（如需） | 与 G22-398 同一既有端点；未改配置 |
| E5-03 | N | `GET commits/main` | 与 Gitea HEAD 逐轮比对（见 §E5-04） |
| E5-04 | N | `GET contents/docs/G22-398`、`docs/G22-399` | 目录文件数分别 6、7 |
| E5-05 | N+F | raw 抽查 | `REPORT_398.md`、`F397_02_MISSING40_ASSESSMENT.md`、`check_398.ps1` 三份 SHA-256 与登记一致 |
| E5-06 | N | 推送后最终同步 | 手动触发一次 HTTP 200 后：`last_update=2026-12-26 09:14:29`、`last_error` 长度 0；`GET commits/main` = `a68fd757a90229fde0812a64ca4dd98c1776595a`，与当时 Gitea HEAD 同值 |
| E5-07 | N | 并发竞态如实登记 | 首次触发时自动任务同时推进，`last_error` 曾出现一次 `cannot lock ref 'refs/heads/main': is at a68fd75 but expected e97e3db`；结果 GitHub 已到 `a68fd75`，属竞态非故障，未 force、未删历史 |

## E6 未取证项（如实登记）

| 编号 | 内容 |
|---|---|
| E6-01 | 未取得新的 `git clone` 工作副本；GitHub 侧仍为 raw/Contents 公开读取（等价字节比对） |
| E6-02 | 本机 `github.com` DNS 仍不可用；未改 hosts/DNS、未建常驻代理 |
| E6-03 | 40 项未并入 `07_Archives`（未授权），本轮只登记索引与权限说明 |
| E6-04 | 报告内不含末次提交（即本报告所在提交）自身的哈希（自指不可能）；前序 `a68fd75`、`871d994` 已写入报告第 6 节，末次精确值见台账 `CHG-20261226-016` 与 `19_交接摘要.md` |
