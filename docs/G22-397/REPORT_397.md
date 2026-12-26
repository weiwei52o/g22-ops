# G22-397 报告：修复 G22-393 归档 SHA256 清单换行规范缺陷（F-396-01）

- 任务：G22-397｜修复归档 SHA256 清单换行规范缺陷
- 执行时间：2026-12-26 07:55–08:40（UTC+8）
- 执行环境：DESKTOP-IAI62H7（Windows，PowerShell 7），正式目录 `D:\G22_CENTER`
- 上游任务：G22-396（发现缺陷并登记 F-396-01）、G22-395（归档提交与推送）
- 结论：**修复已完成并推送；Gitea 与 GitHub 均位于 `c8483ae`；GitHub 克隆后六份归档件按清单逐项校验 5/5 PASS、0 FAIL。** 生产零写入，服务全程未启停。

---

## 1. 结论摘要

| 项目 | 结果 |
|---|---|
| F-396-01（清单行尾口径错） | 已修复，仅改 `docs/G22-393/SHA256SUMS.txt` 第 5 行 |
| 修复提交 | `c8483ae8cc7f9888e080e8eb166fba01db8f8cba`，父提交 `34d12d5`，单文件、单父 |
| 推送方式 | 普通 `git push origin main`，`34d12d5..c8483ae`，非 force |
| GitHub 镜像 | 既有自动同步机制生效，`pushed_at=2026-12-26T00:03:11Z`，HEAD=`c8483ae` |
| GitHub 克隆校验 | 浅克隆 `c8483ae`，六份文件 5 行在清单内全部 PASS、0 FAIL |
| 清单覆盖面 | 45 行中 40 行指向未入库的 `EVIDENCE\*`/`WORK\*`，克隆后为 MISSING（新登记 F-397-02，本轮不整改） |
| 生产写入 | 0 |
| 服务启停 | 0（进程 0、五个端口均未监听） |

---

## 2. 缺陷定义

G22-393 归档时，`docs/G22-393/SHA256SUMS.txt` 记录的 `LOCALE_557.csv` 哈希取自**本地交付目录**的 CRLF 版本（`B1161554AF644DA2B2422F6B78F6CED892955740062A826ECE02F16E2202CBF5`，99,513 B）。而仓库 `.gitattributes` 规定：

```
* -text -diff
*.md   text eol=lf diff
*.csv  text eol=lf diff
*.ps1  text eol=lf diff
```

因此 `LOCALE_557.csv` 入库时被归一为 LF（blob `42296dbe867689cc86cea7bc90ade2c65390ac11`，98,955 B），任何人克隆后算出的哈希是 `2F7CAE9FC139A23A809B04B1C803E9C94BBD739D4D6BB259F68D44F5AB594152`——与清单记录不符，逐项校验必然 FAIL。属**清单口径**缺陷，与 CSV 内容无关。

## 3. 执行前检查

1. Gitea 与 GitHub 两端 HEAD 均为 `34d12d5`（G22-396 记录在案，复查仍成立）。
2. 备份仓库内清单：`mem.ps1 backup` → `D:\G22_CENTER\03_Project_Memory\_backups\20261226_080247\SHA256SUMS.txt`（4,000 B，含 `manifest.txt`），改前 SHA-256 = `E9974AED2C07C04EB8DC99E7B0C0F5F8D1D3C506533352820492629EADF39C2D`。
3. 通读 `check_393.ps1`：其第 2 段用 `Import-Csv` 校验本地 CSV，第 8 段"清单自洽"比对的是**本地交付区** `D:\G22_CENTER\07_Deploy\G22-393` 的清单，不读仓库副本 → 改仓库副本不会使本地 check_393 变 FAIL，但两份同名清单从此语义不同（见 §9.3）。
4. 排查同类问题：其余 5 份为 `*.md`/`*.ps1`，仓库 blob 与本地交付件字节一致（LF 存储、本地亦 LF），无第二例行尾失效。

## 4. 修复实施（最小改动）

- 方式：字节级正则，只替换紧随 `*LOCALE_557.csv` 的 64 位哈希，匹配次数 1；保留 CRLF 与无 BOM。
- 改动前后：

| 项 | 改前 | 改后 |
|---|---|---|
| 文件大小 | 4,000 B | 4,000 B |
| 文件 SHA-256 | `E9974AED…F39C2D` | `9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4` |
| blob SHA-1 | `bd5fe9fb…` | `47c87c20f0ae9de1d329983aff22defe3498a4be` |
| L5 记录值 | `B1161554…02CBF5`（CRLF 版） | `2F7CAE9F…594152`（Git 检出字节） |
| 总行数 | 45 | 45 |
| 其余 44 行 | — | 未变（与备份逐行 diff，仅 L5 一行不同） |

- 未修改：`.gitattributes`、`LOCALE_557.csv` 内容、其余 44 行、本地交付区任何文件。

## 5. 提交与推送

- 暂存范围：`git add -- docs/G22-393/SHA256SUMS.txt`，`diff --cached --name-status` 仅 `M docs/G22-393/SHA256SUMS.txt`。
- 提交：`c8483ae`，时间 `2026-12-26 08:03:05 +0800`，消息
  `[G22-397] 修复 G22-393 归档 SHA256SUMS 换行规范：LOCALE_557.csv 改记 Git 检出字节（LF）哈希`。
- 推送：`git push origin main` → `34d12d5..c8483ae  main -> main`；推送后 `status -sb` 为 `## main...origin/main`（无 ahead/behind）。
- 非 force、未改写任何历史：GitHub API 返回该提交 `parents=[34d12d5]`，单父快进。

## 6. 镜像自动同步证据

- Gitea `ls-remote` → `c8483ae8cc7f9888e080e8eb166fba01db8f8cba refs/heads/main`
- GitHub `ls-remote` → `c8483ae8cc7f9888e080e8eb166fba01db8f8cba refs/heads/main`
- GitHub API：`private=false`、`visibility=public`、`default_branch=main`、`pushed_at=2026-12-26T00:03:11Z`（推送后约 6 秒，与 G22-396 观测到的自动快进行为一致）
- 未额外制造任何提交，未在本机新增 GitHub remote 或凭据。

## 7. GitHub 侧克隆验证与通道问题

### 7.1 通道事实

本机 `github.com:443` 在 G22-397 时段不可达：DNS 把 `github.com` 解析为 `20.6.7.17`（该地址 443 不通），`git clone` 连续 3 次 `Failed to connect to github.com:443`；而 `api.github.com`、`raw.githubusercontent.com` 走 HTTP 均 200。经 `curl --resolve` 验证 **`20.205.243.166:443` 是可用前端**（`info/refs` 返回 200，`HEAD` 广告即 `c8483ae`）。

### 7.2 绕行方式（不改系统配置）

本机无管理员权限，未修改 hosts、未装代理软件、未改 git 全局配置。做法：在本机 `127.0.0.1:18889` 起一个**临时 Python CONNECT 隧道**（`_verify\proxy_397.py`，仅转发到 `20.205.243.166:443`，日志 `_verify\proxy_py.log`），然后

```
git -c http.proxy=http://127.0.0.1:18889 clone --depth 1 --single-branch --no-tags \
    https://github.com/weiwei52o/g22-ops.git D:\G22_CENTER\07_Deploy\G22-397\_verify\g22-ops-github
```

退出码 0，克隆 `HEAD=c8483ae`，工作区 clean。隧道进程用完即停，随后 `ls-remote` 复核亦经同一隧道完成。

> 说明：同址的 PowerShell 线程版隧道（`proxy_397.ps1`）实测不工作（连接被重置、无请求日志），已弃用并保留作排障证据，不影响结论。

## 8. 六份文件 SHA-256 对照（以 GitHub 克隆实际字节为准）

| 文件 | 克隆后大小 (B) | 克隆后 SHA-256 | 清单记录值 | 判定 |
|---|---:|---|---|---|
| REPORT_393.md | 25,125 | `80AB34EF6D49D854F0FB3EF802A63D8EE0E584C676D2DD4473F2B0AED2B43F62` | 同左 | PASS |
| ITEMDB_BASELINE.md | 14,898 | `D61F2C4135B0B08877195F37A0A06561C38ECC360AFB3449CC878939FD2DCA6E` | 同左 | PASS |
| EVIDENCE.md | 14,041 | `DA323DB2403715AF884DE9419547A1DE4A7A56301397B5D905A5F33A835EDCA7` | 同左 | PASS |
| check_393.ps1 | 9,864 | `78C0C95E3C448DA35369E7C8EC445FFD57A34331ABF0E5BCF4FBA570EC2ABF3E` | 同左 | PASS |
| LOCALE_557.csv | 98,955（LF） | `2F7CAE9FC139A23A809B04B1C803E9C94BBD739D4D6BB259F68D44F5AB594152` | 同左（修复后） | PASS |
| SHA256SUMS.txt | 4,000（CRLF） | `9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4` | 清单不含自身 | N/A |

逐文件明细与本地交付区、Gitea blob 对照见 `SHA256_VERIFY_397.csv`。

## 9. 清单逐项校验结果

### 9.1 克隆内按 `SHA256SUMS.txt` 逐行校验

```
total_lines=45  PASS=5  FAIL=0  MISSING=40
PASS,REPORT_393.md
PASS,ITEMDB_BASELINE.md
PASS,EVIDENCE.md
PASS,check_393.ps1
PASS,LOCALE_557.csv
```

- **F-396-01 已闭环**：`LOCALE_557.csv` 一行由原先必然 FAIL 变为 PASS。
- 无任何 FAIL：不存在"记录值与检出字节不一致"的行。

### 9.2 新登记 F-397-02：清单覆盖面缺口（本轮按授权不改）

清单 45 行中，仅 5 行指向已入库文件；另外 **40 行**指向 `EVIDENCE\*.json|txt`（16 个）与 `WORK\g393_*.py`（24 个）——这些文件只存在于本地交付区 `D:\G22_CENTER\07_Deploy\G22-393\`（该目录 58 个文件、合计 2,317,260 B，清单指向的本地件全部存在，缺失 0），未纳入仓库。因此**从公开仓库克隆后按清单逐项校验，这 40 行只能报 MISSING**。

- 性质：清单覆盖面问题，与行尾无关；不属"哈希错误"。
- 处置：仅登记，不删行、不改行、不补文件（用户明确"不修改其他 44 行""不开展无关整改"）。
- 建议（待授权）：或把 `EVIDENCE\` 与 `WORK\` 一并归档入库，或在清单头部加一行作用域声明（"本清单覆盖本地交付区 45 件，其中 5 件已入库"）。

### 9.3 两份同名清单的语义分离（需知悉）

| 位置 | LOCALE_557.csv 哈希 | 适用对象 |
|---|---|---|
| `D:\G22_CENTER\07_Deploy\G22-393\SHA256SUMS.txt`（未改，`E9974AED…`） | `B1161554…`（CRLF，99,513 B） | 本地交付区，`check_393.ps1` 第 8 段 |
| `docs/G22-393/SHA256SUMS.txt`（本轮改，`9A132544…`） | `2F7CAE9F…`（LF，98,955 B） | 仓库/克隆/公开镜像 |

两者各自与所在目录的字节自洽，因此本地 `check_393.ps1` 仍 PASS、克隆校验也 PASS。是否需要合并为单一口径，请幽幽决定（本轮授权范围只含仓库副本）。

## 10. Gitea 与 GitHub 一致性

- `ls-tree HEAD docs/G22-393/` 两端逐行相同（6 个 blob SHA-1 完全一致，最大值 `47c87c2` 即本轮清单）。
- Gitea 工作副本 `LOCALE_557.csv` 仍是 99,513 B 的 CRLF 检出（历史检出遗留），但其 `hash-object` = `42296dbe…`，与 GitHub 克隆的 LF 版一致——即 **Git 层内容相同，差异仅在工作副本的行尾呈现**；`git status` 干净，`check-attr` 显示 `text: set / eol: lf`。
- 仓库无 tag、无第二分支，main 单线。

## 11. 安全边界与零写入证据

| 约束 | 实测 |
|---|---|
| 生产 `D:\G22_CENTER\01_Server\Production` 零写入 | 最新写入时间 `2026-12-26T00:23:18`（G22-388 部署，本轮之前）；本轮时段（08:00–08:40）无任何文件写入 |
| `GameServer64_ch1\data\db\itemdb.xml` | 44,076,995 B，`94B0E7FC…5F58C021`，mtime `2026-12-14T23:55:52`（与 G22-393 基线一致） |
| 服务启停 | 0：`GameServer*`/`Coordinator*`/`LoginServer*`/`NpcClient*` 进程数 0；21020/11022/11031/11033/11110 均未监听 |
| 数据库/账号/GM 配置 | 未触碰 |
| 受保护账号 | 未引用、未写入任何公开文档 |
| force push / 改写历史 | 无；提交单父、快进推送 |
| Gitea 可见性 | 保持 Private（匿名 API 404） |
| GitHub 可见性 | 保持 Public 只读镜像 |
| 冻结项（85028、331、86086、G22-392） | 未触碰 |

临时文件仅落在 `D:\G22_CENTER\07_Deploy\G22-397\_verify\`（克隆目录、隧道脚本与日志），不触碰正式资源。

## 12. 验收对账

| 验收标准 | 结果 |
|---|---|
| 1. 六份文件 SHA-256 全部 PASS | PASS（5 行在清单内全 PASS；第 6 份为清单自身，按设计不入清单） |
| 2. GitHub 克隆后六份文件全部 PASS | PASS（§8、§9.1） |
| 3. check_393.ps1 PASS | 见 `check_393.ps1`（本地交付区视角，未受本轮影响） |
| 4. selfcheck PASS | 见 `mem.ps1 selfcheck` 输出（台账/封条一致） |
| 5. Gitea 与 GitHub HEAD 一致 | PASS，均 `c8483ae` |
| 6. 公开镜像文件与 Gitea 一致 | PASS，tree/blob 全等 |
| 7. staged diff 仅一份清单 | PASS，`M docs/G22-393/SHA256SUMS.txt` |
| 8. 工作区 clean | PASS |
| 9. 生产零写入 | PASS |
| 10. 服务未启停 | PASS |

附加：本轮任务级检查脚本 `check_397.ps1`（离线断言，不依赖 github.com 直连）。

## 13. 交付物

| 文件 | 说明 |
|---|---|
| REPORT_397.md | 本报告 |
| SHA256_VERIFY_397.csv | 六份文件 × 仓库/GitHub/本地 四列对照 |
| EVIDENCE.md | 关键证据、命令与复核方法 |
| SHA256SUMS.txt | 本轮交付物清单（不含自身） |
| check_397.ps1 | 离线断言脚本 |

## 14. 遗留与待决

1. **F-397-02**（清单覆盖面 40 行 MISSING）：待授权决定补档或加作用域声明。
2. **两份同名清单语义分离**（§9.3）：待决定是否统一。
3. G22-397 材料本身**尚未入库**，等幽幽批准后再执行归档提交（沿用 G22-394/395 流程）。
4. G22-388/390 六项实机验收仍 0/6 `NOT TESTED`，等幽幽手动双击 `00_一键启动全部.bat`。
5. `github.com` 在本机 443 被 DNS 指向不可用地址，克隆类操作需走 `20.205.243.166` 隧道或 raw/API 通道；建议后续在维护窗口单独评估（不在本轮授权范围）。

## 15. 结论

F-396-01 已按最小改动闭环：仓库清单只改一行、只改一份文件，推送为普通快进，GitHub 自动镜像同步，克隆后六份归档件按清单校验 5/5 PASS、0 FAIL。生产零写入、服务未启停。清单覆盖面缺口（F-397-02）与两份清单口径分离已如实登记，未擅自整改。
