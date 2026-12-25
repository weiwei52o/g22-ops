# G22-360 客户端分发修复与清理收尾（主报告）

> 任务书：G22-360（A 实机验证准备 / B 分发修复 / C 清理复核 / D 隔离区管理 / E 安全要求）
> 执行环境：Windows 本机 `client:582478:4316053213289242`（DESKTOP-IAI62H7，PowerShell 7.6.4）
> 结论一句话：**R2 分发修复已做成「待发布包」并逐项验证通过，未落生产、未启停服务、未发布；R1 只能记 UNTESTED，缺一次实机证据。**
> 本任务**不包含**部署授权、分发发布授权、启服授权。

---

## 0. 任务边界与执行状态

| 项 | 状态 | 说明 |
| --- | --- | --- |
| A R1 实机验证准备 | 完成（结论 UNTESTED） | 双包 itemdb 差异取证已出硬结论；未启服、未判 PASS |
| B R2 分发修复 | 完成（停在待发布） | chunks/files.txt/sig 已重建并离线验证；未落生产 |
| C 客户端清理复核 | 完成（只分类不删） | 五包审计复核 + 剩余非必要文件四分类 |
| D 隔离区管理 | 完成（不回收） | 1,682.06MB / 89 件全保留；51 件清单逐件哈希复核通过 |
| E 安全要求 | 满足 | 改前备份、逐项 SHA256、回滚方案、check/selfcheck、Gitea→GitHub 同步 |
| 部署 / 发布 / 启停服务 / 改数据库 | **未执行** | 严格按红线 |

生产六个目标文件（4 个分发件 × 主根/镜像根）当前全部保持**改前哈希**，证据见 `test-evidence/prod-state-before.txt`。

---

## 1. A：R1 实机验证准备（UNTESTED）

### 1.1 两个 pack 内 itemdb 的差异（硬结论）

| 来源 | 字节数 | SHA256 | 行数 | 键数 |
| --- | --- | --- | --- | --- |
| `470_SQ.pack` 内 `local\xml\itemdb.china.txt` | 8,593,625 | `053af0c5dab3c60346afb46c0422dd2f743defe64f4807457cbecec9b74c563f` | 98,344 | 72,076 |
| `pack20250523.pack1` 内 `local\xml\ItemDB.china.txt` | 8,318,876 | `bd42f323b1f3ba1e96b42a45cd4d6a32788d27a397fb32906cb34ca922cd7e81` | 95,506 | 71,903 |
| 散层 `data\local\xml\ItemDB.china.txt`（358 修复后） | 8,593,169 | `e2302bf5be9a18b51d4f1e7aea4d173a9aaeea16853e13498e8f25c504e9d625` | — | — |

- 键集：仅 470 有的键 173 个，仅 pack1 有的键 **0** 个，共有 71,903 个；**共有键中值不同 8,754 个**（例：键 10000 在 470 为 `(临时)` 半角括号、在 pack1 为 `（临时）` 全角）。差异键全表：`07_Deploy\G22-360\_work\extract\diff-keys.txt`。
- 两份均 UTF-8 BOM，**均不含「伊维卡」中文名**。

### 1.2 与 358 修复的关系

- 键 `48639`（名称）/ `48640`（说明）在 470 与 pack1 里**都是韩文原文**：
  - 48639 = `이웨카의 수정 구슬`
  - 48640 = `이웨카의 빛과 마나를 듬뿍 머금은 수정 구슬. …`（180 字节）
- 同表相邻键 `48641` 在两包里都是中文 `宠物口哨盒` → 说明这两个 pack 的语言层是「**部分汉化、存在缺口**」的版本，不是全韩文，也不是全中文。
- 358 的修复落在**散层** `data\local\xml\ItemDB.china.txt`，48639 已是中文「伊维卡的结晶珠」。
- 按既定加载口径（pack 优先、data 兜底），pack 层的韩文有**覆盖**散层中文的可能 → R1 很可能是真问题，但这需要一条实机证据，**本轮不得判 PASS**。

**反方向证据（必须一起看）**：用户日常用中文名指认这件道具；若 pack 层严格优先且覆盖名称，游戏内名称也应是韩文。因此实机必须**同时观察「名称」和「说明」**是否同层生效，才能区分「pack 全覆盖」与「名称走 data、说明走 pack」这类分层生效。

### 1.3 下次正式游戏测试步骤（供用户执行，本轮不代跑）

1. 按 `00_一键启动全部.bat` 正常顺序起服（不改脚本、不用并行版 ps1）。
2. 登录 → 敦巴伦 `_youyou` 商店 → 找到售价 400,000,000 的那格（`youyou.mint` 第 112 行 `AddItemEx(tabname, id:92392 count:1 price:400000000)`）。
3. 记录三件事并截图：**道具名称显示文字**、**道具说明全文**、**是否有问号/空白/韩文**。
4. 若名称中文而说明韩文 → 判定为「名称走散层、说明被 pack 覆盖」，修复方向是 pack 内**等长原地**补丁（`local\xml\ItemDB.china.txt` 与 `local\ItemDB.china.txt` 两条都要看）。
5. 若名称与说明都是中文 → R1 不成立，直接关闭。
6. 若名称与说明都异常（韩文或问号）→ 需再查 `pack20250523.pack1` 与 `470_SQ.pack` 的加载先后。

**本轮状态：UNTESTED。** 没有实机证据，不作任何 PASS 判定。

---

## 2. B：R2 分发修复（停在待发布）

### 2.1 问题实质（与 359 口径需修正的地方）

| 位置 | 字节数 | SHA256 | 性质 |
| --- | --- | --- | --- |
| 服务端分发目录 `updates\package\pack20250523.pack1` | 18,633,016 | `e404ac137038652915845356051e24e20a2b47d64c37e087e66392016b6c6690` | **官方件**，与现役 `files.txt` 与 `chunks` 完全自洽 |
| 客户端母本 `02_Client\Client\package\pack20250523.pack1` | 18,633,219 | `f8e2e4b820de56810312584439f3d09ba9cd9efbd97b0cce41687aefae0be37f` | 比官方件多 203 字节 |

**修正**：359 报告里写的「分发版是 18,633,219」不成立。实际是**补丁版只在客户端母本、分发面仍是官方件**，清单与 chunks 也都是官方件的。所以 R2 的实质是「**母本与分发面不一致**」，不是「分发件被写坏」。

### 2.2 两版 pack1 的 29 条目录逐条对撞（关键结果）

用自写解析器（`flag` 允许 `0x00`、名称字段按 16 字节对齐）完整解出目录表：**29 条，逐条解密解压后内容哈希 29/29 完全相同**（明细：`test-evidence/pack1-entries-table.txt`）。

唯一差异是**容器层**：

- 在 `db\urls.xml` 数据区之前插入 **203 字节**（数据区相对偏移 7,365,723 = 绝对 7,369,403；回溯出的公共后缀 11,263,613 字节从插入点之后整体对齐）；
- 其后所有字节整体后移 203；
- 目录表里 `db\urls.xml`、`local\ItemDB.china.txt`、`local\xml\ItemDB.china.txt` 三个 `offset` 字段各 +203；
- `dsize` 18,629,336 → 18,629,539（+203）；
- 表头首处差异在第 524 字节（CRC/尺寸类字段）。

**结论**：补丁版与官方版在**内容层面等价**，差异只是容器布局（多 203 字节中间填充 + 三个偏移量平移）。

### 2.3 重建产物（待发布）

| 产物 | 字节 | SHA256 | 生成方式 |
| --- | --- | --- | --- |
| `payload\pack20250523.pack1` | 18,633,219 | `F8E2E4B8…0BE37F` | 从客户端母本原样拷贝（保留「补丁内容」，不重打包） |
| `payload\pack20250523.pack1.chunks` | 883 | `D6BF1958…A042F2` | 自写生成器按 1 MiB 切块、每块 md5，18 行，末行 `17825792 807427` |
| `payload\files.txt` | 177,797（与现役**字节数相同**） | `111AB20C…4F664F06` | 现役清单**只改 1 行**（`package/pack20250523.pack1` 的 size/sha），其余 1,638 行、3 行表头注释、LF 换行全部保持原样 |
| `payload\files.txt.sig` | 344 | `C6A0A29F…85EB31E` | 用现役私钥重签，`version.txt` 不变（1.5.99） |

**chunks 生成器已被反证**：对现役 5 个包逐个复算 chunks，**5/5 与现役文件逐字节相同**（`test-evidence/chunks-regen-proof.txt`）→ 格式（`offset size md5`、1 MiB、末块余量、LF、结尾换行）与官方发布工具一致。

### 2.4 签名与验签

- canonical 公式：`"G20S2-MANIFEST\n" + version.txt + "\n" + sha256hex(files.txt 原始字节)`，RSA PKCS#1 v1.5 / SHA-256，sig 文件 = 256 字节签名的 Base64（无换行）。
- 双锁自验（私钥派生公钥 + 启动器内嵌公钥 `launcher_pubkey.b64`）**均通过**。
- 另有独立第三方实现（Python 手工模幂 + DigestInfo 拼装）复验：待发布 sig = **True**，现役 sig = **True**，篡改 1 字节后 = **False**（`test-evidence/offline-integrity.txt` 第 1 段）。

### 2.5 启动器下载/校验/version.dat 逻辑（静态取证）

从 `G22Launcher.exe` 字符串（`test-evidence/launcher-mechanism-strings.txt`）确认：

- 清单与签名：`Launcher/files.txt`、`Launcher/files.txt.sig`、`Launcher/version.txt`、`G20S2-MANIFEST`、`MANIFEST REJECT: `、`VerifyManifestSignature`；
- 分块下载：`DownloadToChunked`、`ApplyChunks`、`DownloadRange`、`.chunks`、`.chunked.tmp`、`chunk outside file`、`empty chunk manifest`、`range incomplete`、`range md5 mismatch`；
- 校验：`size check failed`、`complete file hash mismatch`、`hash check failed expect= got=`、`VerifyFile`/`VerifyData`/`VerifyCachePut`；
- version.dat：`version.dat written: `、`version.dat WRITE FAILED: `、**`atomic version.dat write failed`**（→ 原子写）；
- 替换保护：`.pack.bak`、`.pack1.bak`、`atomic replace failed`、`LOCKED`、`REPAIRED`、`delete-sync` + `Launcher/removed.txt`。

**因此**：`version.txt` 保持 `1.5.99` 不需要升版本——启动器对每个清单条目做 size/hash 级校验，只有 pack1 一行的 size/sha 变了，客户端只会重下这一个包（见 2.6）。本地 `version.dat` 实测为 `1.5.85`（旧值），属本地记录件，不影响清单校验。

> 注：359 描述「`_master\Launcher\files.txt` 与 `wwwroot\web\Launcher\files.txt` 是硬链接」不准确。实测 `files.txt` 只有一个硬链接（`fsutil hardlink list` 仅一条），真实关系是 **`wwwroot\web\Launcher` 与 `wwwroot\web\updates` 都是 Junction → `D:\g22\_newshop\server\_master\*`**，IIS 出站面就是这个 `_master`。另有一份**内容完全相同的平行副本** `D:\G22_CENTER\01_Server\Production\_master`（2,197 文件 / 9.9 GB，两处四件哈希逐一相同），本轮脚本默认**双根同时写且各自校验**，避免只改一侧。

### 2.6 离线完整性验证（发布后会发生什么）

按待发布清单对客户端母本逐行核对（1,639 条）：

- 已是最新：1,630 条；
- 需下载：9 条 —— `data/local/xml/recordbookquest.china.txt`（36,040）、`data/local/xml/SkillLevelDescription.china.txt`（3,602,560）、`G22Launcher.exe`（4,501,504）、`movie/.../knight.wmv`、`movie/.../ninja.wmv`（哈希不符）、`root/G22Launcher.exe`、`root/ijlxx.dat`、`root/launcher.ini`、`root/Mabinogi.dll`（母本无 `root\` 安装根，属目录布局差异）；
- **`package/pack20250523.pack1` 不在需下载列表**——因为母本本身就是新版，这正是本次要消除的不一致。

chunk 级模拟：18 块逐块 Range 读取 + md5 全通过，拼装 18,633,219 字节，整包 sha256 = `F8E2E4B8…0BE37F`，与清单登记**一致**（`test-evidence/offline-integrity.txt` 第 3 段）。

### 2.7 待发布包位置与脚本

`D:\G22_CENTER\07_Deploy\G22-360\`：

- `payload\`（4 件，见 2.3）
- `apply.ps1`（默认 DryRun；`-Commit` 才落盘；写前 staged/现役双向校验；写后逐文件复核；第三种哈希一律拒绝）
- `rollback.ps1`（按备份目录回滚；只回滚有备份的一侧；第三种哈希拒绝覆盖）
- `verify.ps1`（纯只读状态核查）
- `PRE-PUBLISH-MANIFEST.csv`（4 件 before/after 字节数与 SHA256）

### 2.8 需要人工决策的点（本报告不代替决定）

1. **203 字节来历不明**：内容层面与官方件等价，但这段字节来源没有证据链。按任务书「保留现有补丁内容」→ 发布母本版；按既定红线「pack 改包必须等长原地补丁、禁止包尾追加」→ 这个母本件本身就不是等长原地补丁产物（总长 +203、内部整体后移）。
2. 两个可选路径：
   - **路径 A（任务书口径）**：发布 `18,633,219`，消除母本与分发面不一致；
   - **路径 B（红线口径）**：回退为官方 `18,633,016`，`files.txt`/`chunks` 保持官方值不动，同样能消除不一致，且完全符合等长原地补丁规范。
   两条路径都已具备可执行材料；**需要用户/幽幽选一条**，本轮不替你选。

---

## 3. C：客户端清理复核（只分类，不删）

### 3.1 五包审计复核

沿用 `docs/G22-359/PACK-AUDIT.md` 的结论（五包各自必要、跨包同路径 21 条全部是官方补丁覆盖设计、删任何一包都会缺资源或回退汉化层）。

**本次修正一处口径**：359 记 `pack20250523.pack1` 为「25 条」，那是旧解析器丢弃 `flag=0x00` 条目后的结果。本次改用接受 `0x00` 的解析器，实解 **29 条**（多出 `db\fieldquestclient.xml`、`db\itemdb.xml`、`db\layout2\login\loginscene.xml` 等 6 条被漏掉的条目，其中 2 条此前完全不可见）。「25 条」应作废，改记 29 条。

### 3.2 客户端母本现状

- 总计：**1,647 文件 / 9.04 GB**；
- 体积构成：`package` 6,008.8 MB（5 个包）、`movie` 1,572.8 MB、`mp3` 1,492.4 MB、`data` 87.8 MB、`BlackCipher` 31.4 MB、`download` 5.0 MB、`system` 1.3 MB、`ChinaIA` 0.3 MB；
- **不在 `files.txt` 受管清单内的文件仅 12 件 / 13.17 MB**（其余 1,635 件全部在清单内，属分发受管件）。

### 3.3 剩余非必要文件：四分类（逐件，不凭文件名猜）

| 类别 | 文件 | 字节 | 判定依据 |
| --- | --- | --- | --- |
| **更新必需（临时残留）** | `data\local\xml\ItemDB.china.txt.downloading` | 8,593,264 | 启动器 `.downloading` 半成品命名；与清单期望值（8,593,169）不同 → 上次同步被中断的证据，不可当正式资源 |
| **更新必需（临时残留）** | `data\local\xml\SkillLevelDescription.china.txt.downloading` | 3,602,558 | 同上；清单期望 3,602,560，差 2 字节（截断） |
| **运行生成（日志/缓存，可再生）** | `launcher.log` | 239,785 | 启动器日志 |
| **运行生成** | `verify_cache.txt` | 204,816 | 启动器校验缓存（`VerifyCachePath`/`VerifyCachePut`） |
| **运行生成** | `sync_last.txt` | 74,148 | 上次同步摘要 |
| **运行生成** | `settings.dat` | 14 | 本地设置 |
| **运行生成** | `version.dat` | 9 | 本地版本记录（当前 `1.5.85`） |
| **本地配置（运行必需）** | `launcher.ini` | 2,851 | 启动器配置（含 `client_dir` 等） |
| **本地配置（运行必需）** | `server.txt` | 332 | 服务器地址 |
| **运行/调试必需（待确认）** | `Mabinogi.dll` | 942,592 | 客户端主 dll，**不在清单**：要么是本地调试版本，要么是分发遗漏。不得删除；需与分发面 `root/Mabinogi.dll` 对哈希后再定 |
| **开发/构建产物** | `features.xml.compiled`（根） | 72,599 | 特性开关编译产物，`pack1` 内也有同名件；根目录这份是散层覆盖用 |
| **开发/构建产物** | `data\features.xml.compiled` | 72,599 | 同上（散层） |

**结论**：12 件里没有一件可以「仅凭文件名」判无用。可安全清理的只有 2 个 `.downloading` 半成品（13.19 MB 级的截断残留，重下即可再生），其余 10 件都要么参与运行、要么是调试/配置件，**本轮一律不动**。建议把 `Mabinogi.dll` 的归属作为下一个小任务（与 `root/Mabinogi.dll` 对哈希）。

---

## 4. D：隔离区管理（全保留，不回收）

- 隔离区：`D:\G22_CENTER\08_Original_Backups\_quarantine\g22-359_client_cleanup_20261225`
- 实际：**89 文件 / 1,763,766,814 字节 = 1,682.06 MB**（与 359 记账一致）
- 清单 `CLEANUP-MANIFEST.20261225.csv`：53 行 = 51 件 MOVE + 2 件 DELETE
  - 51 件 MOVE **逐件重算 SHA256 + 字节数全部一致 → 51/51 通过**，合计 1,309,424,746 字节（1,248.76 MB）；
  - 登记但缺失：**0**。
- **发现**：隔离区里另有 **38 件 / 433.30 MB** 实体文件**不在该清单登记**（`server_updates_bak\` 下的 `470_SQ.pack.chunks.bak_*` 等更早批次）。即：清单只覆盖了这批，前面批次的登记在别处或未登记。
  - 建议（本轮不执行）：补一份 `CLEANUP-MANIFEST.batch1.csv`，把这 38 件也纳入哈希台账，然后再谈任何物理回收。
- 2K 母本唯一副本 `package\zz2k_texture.pack`（1,201,639,561 字节）**保留原位**。
- 物理回收：**未执行**，且不建议在本轮执行（清单覆盖不全，先补台账）。

---

## 5. E：安全与可回滚

### 5.1 改前备份

已备份现役 4 件到 `D:\G22_CENTER\03_Project_Memory\_backups\20261225_G22-360\`：

| 文件 | 字节 | SHA256 |
| --- | --- | --- |
| `files.txt` | 177,797 | `EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885` |
| `files.txt.sig` | 344 | `3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B` |
| `pack20250523.pack1.chunks` | 883 | `BFADFF94C086001E8B24F8E1B89E3756037D1C5A6B9D9F540245D7693DB9DD39` |
| `version.txt` | 6（`1.5.99`） | `E7A843F014DEFB431582FC1FA918FCAECC9D493F39E70BFEED342025C80CDFEE` |

`apply.ps1 -Commit` 还会在真正写入前再自动备份一份带时间戳的（含前一节 4 件 × 双根），并先验备份哈希再动生产。

### 5.2 回滚方案

`pwsh -NoProfile -File rollback.ps1 -BackupDir <apply 打印的目录> -Commit`，逐件校验「目标=after」「备份=before」后回滚，回滚后逐件复核 before 哈希；第三种哈希一律拒绝覆盖。

### 5.3 脚本自身的安全设计（本轮新增）

- 写前：staged 4 件存在性 + 字节数 + SHA256；清单相对路径集合必须严格等于四文件范围；现役逐个判 BEFORE / ALREADY_AFTER / THIRD_STATE / UNREADABLE；
- 写中：**复制前再算一次源哈希**（关「预校验→复制」窗口）；复制后**重新读目标**再判（不凭 Copy-Item 是否抛异常下结论）；
- 异常态：`UNREADABLE`（目标被独占占用/无权限）单独成态，既不算「未写入」也不算「已写入」，直接中止且不回写；
- 出现第三种哈希 → 立即停止后续写入，汇总里分开报「已写入 / 未写入 / 状态不明」，退出码区分（0 成功 / 2 状态不明 / 3 未写入）。
- 故障注入开关（`-FaultInjectStagedBeforeCopy` / `-FaultInjectPostCopy`）**只在 `-Root` 命中 `_sandbox` 时生效**，非沙箱路径强制归零（T15 已验）。

### 5.4 沙箱 15 项测试

见 `test-evidence/SANDBOX-TESTS.log`，逐项命令、退出码与前后状态快照齐全：

| 用例 | 场景 | 期望 | 实测 |
| --- | --- | --- | --- |
| T01 | staged 文件缺失 | 整体中止、零写入 | exit=1，全 BEFORE |
| T02 | staged 哈希不符 | 整体中止、零写入 | exit=1，全 BEFORE |
| T03 | 现役第三种哈希 | 拒绝覆盖、零写入 | exit=1，main 全 BEFORE |
| T04 | DryRun | 零写入 | exit=0 |
| T05 | 正常 Commit（双根 8 件） | 全 AFTER | exit=0，8/8 AFTER |
| T06 | 重复 Commit | 无写入、正常退出 | exit=0「全部 ALREADY_AFTER」 |
| T07 | 正常回滚（双侧） | 全 BEFORE | exit=0，8/8 |
| T08 | 单侧部署后回滚 | 只回滚有备份侧 | exit=0，4/4 回滚 + 4 跳过 |
| T09 | 回滚遇第三种哈希 | 拒绝覆盖 | exit=1，目标仍为第三态 |
| T10 | 备份被篡改 | 拒绝回滚 | exit=1，目标仍 AFTER |
| T11 | 目标被独占占用 | 精确识别、不误报 | exit=1，中止且零写入（UNREADABLE） |
| T12 | 清单被改成 3 条 | 拒绝执行 | exit=1 |
| T13 | 复制后落盘不一致 | 判「状态不明」并停止 | exit=2，状态不明=1，后续项未写 |
| T14 | staged 预校验后被改 | 拒绝复制并停止 | exit=3，仅首件写入 |
| T15 | 非沙箱路径 + 注入参数 | 参数强制关闭 | exit=0，守卫生效 |

---

## 6. 未完成 / 待决策（诚实清单）

1. **R1 仍是 UNTESTED**：需要一次实机观察（名称与说明是否同层生效）。
2. **R2 未发布**：待发布包停在 `07_Deploy\G22-360`；2.8 的两条路径需要拍板。
3. **`Mabinogi.dll` 归属未定**（不在清单，942,592 B）。
4. **隔离区 38 件缺台账**，补台账前不建议任何物理回收。
5. **平行副本 `Production\_master` 9.9 GB**：与 `_newshop\server\_master` 内容一致但物理独立，是否合并/改为 Junction 需另立任务（不在 360 范围）。
6. 359 遗留：母本 2K 唯一副本最终删/留（`TODO-20261225-017` 仍在列，本轮按任务书全保留）。
