# G22-281 · 原版客户端与服务端母本识别及独立归档 —— 执行报告

- 任务号：G22-281
- 执行时间：2026-12-23
- 依据：G22-Permanent-Memory Skill **V2.3.8 §53**（空间生命周期管理：原版母本 / 历史归档 / 临时产物）
- 前置：G22-SKILL-001（§53 规则写入，提交 `b091b5e`）

---

## 一、结论摘要

| 对象 | 身份结论 | 处置 |
| --- | --- | --- |
| 服务端 | **项目起点母本** = `server新商城.part01/02/03.rar`（第三方「新商城」整合服务端发行包，**非 NEXON 官方原版**） | ✅ 已迁入 `D:\G22_ORIGINAL_ARCHIVE\Server`，哈希/大小/7z t 三重校验通过 |
| 客户端 | **UNKNOWN —— 项目内无独立未修改的官方客户端整包**；现役端是「NEXON 官方二进制（`Client.exe` 签名 Valid）+ 私服改包」；12-03 四卷包是**私服发行快照**，不是母本 | ⛔ 不迁移、不填充；`Client\` 内仅留 `CLIENT-MASTER-STATUS.md` 说明 |
| 24.90 GB 历史归档 | 已按 A/B/C/D/E 五类完成分类，给出保留理由与处理建议 | 只分类，**未删除任何文件**（除 A 类整包移出 G22_CENTER） |

> 核心原则落地：**宁可只迁移一份确认正确的，也不把错误版本当母本。**

---

## 二、服务端母本身份报告

### 2.1 证据链

| 证据 | 内容 |
| --- | --- |
| 来源可追溯 | 文件名 `server新商城.part01..03.rar`，落盘 `2026-10-26 18:34–18:35`；包内文件时间 2025-08-31 ～ 2025-11-11 |
| 完整性 | `7z t` → `Everything is Ok`；唯一 warning `There are data after the end of archive`（分卷尾部 83,848 B 元数据，非数据区损坏） |
| 规模 | 246,996 文件 / 4,255 目录；解压 33,285,588,620 B（30.99 GiB）；压缩 8,881,237,542 B |
| 内容结构 | `server\` 全树：AuctionServer、aura、Authenticator、CashShopRealCoupon、Coordinator64、DB_XMLServer、GameServer64_ch1/house、LoginServer64、MabiOpTool、MabiPacker、MessengerServer、各库 mdf/ldf、wwwroot.zip、publish.zip、sqlbak、GM 工具说明 |
| **同源证明** | 抽样 `server/item60010031.mint`（2,120 B）：包内 SHA256 `DDE7EF4A…E2FDA` 与现役 `01_Server\Production\item60010031.mint` **完全一致** |
| 后续差异 | 现役 Production 顶层与包内同构，另增 `_backups/_bak/_logs/_master/NpcClient_ch1..house/网关/充值系统源码/排行榜服务器/新版登录器及源码` 等 G22 后续项 |
| 为何不是官方原版 | 包内含 `MabiOpTool.exe.lnk`、`redis.lnk`、充值/排行榜/商城 .lnk、`商城教程.txt`、`架设教程`、`SQL 脚本.sql`，且带 2025-11-08 AuctionServer 崩溃 `.mdmp/.callstack.log` —— 典型第三方运行环境直接打包 |

### 2.2 迁移与校验

| 项 | 值 |
| --- | --- |
| 原路径 | `D:\G22_CENTER\07_Archives\server新商城.part0{1,2,3}.rar` |
| 现路径 | `D:\G22_ORIGINAL_ARCHIVE\Server\` |
| 方式 | 同盘 `Move-Item`（非复制+删除） |
| 迁移前记录 | `D:\G22_CENTER\_migration\_tmp\g281\pre_move.json` |
| 迁移后校验 | 三份大小与 SHA256 **完全一致**；新位置 `7z t` 再次 `Everything is Ok`（246,996 文件 / 4,255 目录） |

| 文件 | 字节 | SHA256 |
| --- | --- | --- |
| part01 | 3,221,225,472 | FC36D43A609D8911A21F1BD4B4BEBB5354C05D2A9D3AB08666ABAA02236B0E42 |
| part02 | 3,221,225,472 | F3C4D3478169EEBAAFF059656B45226186205F25E64CF7DD0FB662AB3F418CF2 |
| part03 | 2,468,225,796 | 65D486BB037CBE9BD889538A764245E2469518AD4057C430D85845E1C7A81B86 |

清单文件：`D:\G22_ORIGINAL_ARCHIVE\Server\SHA256SUMS.txt`；身份报告：`SERVER-MASTER-IDENTITY.md`。

---

## 三、客户端母本状态报告

### 3.1 结论：未确认（UNKNOWN），不迁移

项目内**不存在**一份“整包未修改的官方客户端”。逐项排除：

| 候选 | 字节 | 结论 |
| --- | --- | --- |
| `07_Archives\BuildArtifacts\_dist\20261203`（4 卷 zip） | 10,872,897,948 | **历史发行快照**。`安装说明.txt` 原文“幽幽服 G22 客户端 离线安装包（20261203，清单版本 1.2.74）”；本轮复验 4 卷 SHA256 与 `SHA256SUMS.txt` **全部 MATCH**（925d058f… / 03f0f0de… / c2cbf88f… / 963f6648…） |
| `02_Client\Client`（现役） | 11,016,464,830 / 1,696 文件 | 官方二进制 + 私服改包体：`G22Launcher.exe`（12-12）、`Mabinogi.dll`（12-04，NotSigned）、`features.xml.compiled`（11-27）、6 个 pack（470_SQ、gfx1/2_SQ、material1_SQ、pack20250523.pack1、zz2k_texture） |
| `01_Server\Production\_master\updates` | 10,307,952,460 / 1,787 文件 | 客户端**更新分发源**，与 02_Client 结构性重复，不是母本 |
| `07_Archives\客户端data补丁.rar` | 72,312,287 | 第三方 data 补丁（DungeonDB/贴图/pmg），非整包 |
| `08_Original_Backups\_quarantine\g247_pack_bak_20261222` | 4,562,669,958 / 35 文件 | pack 级**必要备份**（含 470_SQ.pack.bak、gfx1_SQ.pack.bak_shining 等，另有多枚 0 字节空壳），非整份母本 |
| `D:\MabinogiPotato`（历史 1.5.69 玩家端） | — | D 盘根已不存在，应已随 G22-278 归集进 02_Client |

### 3.2 可证的官方原件锚点

| 文件 | 字节 | 证据 |
| --- | --- | --- |
| `Client.exe` | 19,628,592 | **Authenticode 签名 Status=Valid**，签名者 `CN=NEXON Korea Corporation, O=NEXON Korea Corporation, L=Seongnam-si, S=Gyeonggi-do, C=KR`；FileVersion 1.0.0.1 / CompanyName NEXON KOREA / FileDescription Mabinogi；文件时间 2022-01-17；SHA256 `188BFB0C197B2A0D6D01572C79CE0F0B…` |

即：客户端**主程序确为官方原件**（未被重打包、签名未失效），但其外层 pack、data、DLL 与启动器清单均为私服改造，故“整套母本”无法成立。

### 3.3 为什么不把 12-03 包放进 Client\

1. 包内是私服客户端（含私服启动器、魔改 pack、私服 `urls.xml`），安装说明自述“幽幽服”。
2. 它是发行快照，价值在“某一版私服客户端能跑起来的证据”，属历史归档，应在 07_Archives 保留。
3. 放进 `Client\` 会让接手者误判已拿到原版母本，违背本任务最终原则。

### 3.4 取得真母本的可接受路径（未执行，需用户决策）

从官方渠道取同代（1.5.69 / 1.5.85）完整官方客户端安装包 → 校验官方签名与清单 → 登记 SHA256 → 再放入 `Client\`。此前该目录保持空。

---

## 四、24.90 GB 历史归档分类表

统计口径：迁移前 `07_Archives` 全量 26,731,823,495 B（24.90 GB）/ 579 文件；明细见 `G22-281-CLASSIFY.csv`（21 行，合计与总计逐字节吻合）。

| 类别 | 项数 | 字节 | 占比 | 保留理由 | 建议 |
| --- | --- | --- | --- | --- | --- |
| A 原版母本（项目起点） | 3 | 8,910,676,740 | 33.3% | 回滚到项目起点的唯一整包依据 | 已迁出至归档区，永久保留 |
| B 历史发行快照 | 3 | 10,972,079,533 | 41.0% | 某版私服客户端/启动器可运行证据、玩家取证、第三方 data 初始改动溯源 | 保留；`_dist\20261203`（10.13 GB）可在外部备份后删本地（对应 TODO-032） |
| C DMP 故障转储 | 1 目录 | 5,860,437,950 | 21.9% | `GameServer(x64).exe.22112/33108.dmp`，若崩溃根因未闭环仍有价值 | 保留待人工判断；确认已分析完毕再删 |
| D 临时构建/解包产物 | 12 | 928,257,348 | 3.5% | 均可由现役 pack/构建流程重新生成 | 登记清理候选（本轮未删） |
| E 开发残留/跨项目参考 | 2 | 60,371,924 | 0.2% | `_launcher_fix_20261212` 源码、`_g20ref` G20 对照件 | 保留；其 `bin/obj/out` 编译输出可清 |

**本轮未删除任何 07_Archives 文件**；唯一变动是 A 类整包移出到独立归档区。

---

## 五、空间变化（真实值，不以搬迁体积冒充释放）

| 指标 | 迁移前 | 迁移后 | 变化 |
| --- | --- | --- | --- |
| `07_Archives` | 26,731,823,495 B | 17,821,146,755 B | **-8,910,676,740 B**（账面移出） |
| `D:\G22_ORIGINAL_ARCHIVE` | 0 | 8,910,685,240 B / 7 文件 | +8.91 GB（新增归档区，含 4 个说明文件） |
| `D:\G22_CENTER` 全量 | — | 86,333,631,946 B（80.40 GB）/ 321,615 文件 | — |
| **D 盘剩余** | **87.05 GB** | **87.05 GB** | **0（同盘 Move，真实释放 0）** |

> 如实记录：本次是“归位”不是“瘦身”，磁盘可用空间没有任何增加。真正的空间回收仍取决于 TODO-031/032（外置 17.8 GB 归档与 Ghidra 工程等）。

---

## 六、引用修复

| 文件 | 修改 |
| --- | --- |
| `05_Tools\Scripts\_tools\orig_data_diff.ps1` | 第 4 行 `$Archive` 默认值 `D:\g22\server新商城.part01.rar` → `D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01.rar` |
| `04_Repository\g22-ops\tools\orig_data_diff.ps1` | 同上（仓库副本同步） |

其余脚本经全库检索，未见对 `server新商城` 的运行期引用（`07_Archives` 下仅历史一次性日志脚本提及，非依赖）。

---

## 七、保护与回滚

- 未修改现役客户端、服务端、数据库、正式配置；未启停任何服务；未建测试环境。
- 未触碰 SQL 在用文件、junction（`D:\g22\_newshop\server` → `01_Server\Production`）、结构性重复副本。
- 未删除任何唯一历史版本或唯一回滚点。
- 回滚路径：`D:\G22_ORIGINAL_ARCHIVE\Server\*.rar` → `Move-Item` 回 `D:\G22_CENTER\07_Archives\`（同盘瞬时，哈希清单已备）。
- 迁移前快照：`D:\G22_CENTER\_migration\_tmp\g281\pre_move.json`；临时样本 `item60010031.mint` 可随时清理。

---

## 八、验证结果

| 项 | 结果 |
| --- | --- |
| 服务端 3 分卷 迁移前后 SHA256 | 3/3 一致 ✅ |
| 归档位置 `7z t` | `Everything is Ok` ✅ |
| 12-03 客户端 4 卷哈希 vs 清单 | 4/4 MATCH ✅ |
| `Client.exe` Authenticode | Valid / NEXON Korea Corporation ✅ |
| IIS `http://127.0.0.1:18085/` | HTTP 200 / 7,225 B ✅ |
| SQL ONLINE 业务库 | 19 ✅ |
| 分类表合计 vs 07_Archives 迁移前 | 26,731,823,495 B 完全吻合 ✅ |
| `mem.ps1 check` / `selfcheck` | 见台账（双 PASS） |
| Git | 见提交号（工作区干净） |

---

## 九、未决（需用户拍板）

1. **TODO-031/032**：`07_Archives` 剩余 17.82 GB 是否外置云盘/离线盘后删本地（含 10.13 GB 发行快照 + 5.46 GB dmp）。
2. `_dump` 两个全量 dmp 是否仍有分析价值（G22-279 已删同哈希的另 2 个）。
3. 是否从官方渠道补一份真·客户端母本（项目内已证无留存）。

---

## 十、交付清单

| 文件 | 说明 |
| --- | --- |
| `D:\G22_ORIGINAL_ARCHIVE\README.md` | 归档区总说明与边界 |
| `D:\G22_ORIGINAL_ARCHIVE\Server\SERVER-MASTER-IDENTITY.md` | 服务端身份报告 |
| `D:\G22_ORIGINAL_ARCHIVE\Server\SHA256SUMS.txt` | 归档 SHA256 清单 |
| `D:\G22_ORIGINAL_ARCHIVE\Client\CLIENT-MASTER-STATUS.md` | 客户端未确认结论与证据 |
| `D:\G22_CENTER\06_Documentation\G22-281\G22-281-CLASSIFY.csv` | 24.90 GB 分类表（21 行） |
| `D:\G22_CENTER\06_Documentation\G22-281\G22-281-REPORT.md` | 本报告 |
