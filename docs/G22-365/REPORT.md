# G22-365｜G22-364 发布前最终复核（独立证据复核）

- 复核对象：G22-364「R3 双项分发一致性修复包」（待发布态）
- 复核性质：**只读独立复核**。不执行 `apply.ps1 -Commit`，不改生产分发文件，不启停服务器，不动 `Launcher_dev` / `Launcher_pub`。
- 复核时间：2026-12-25 12:40 前后（本地 UTC+8）
- 复核工作目录：`D:\G22_CENTER\07_Deploy\G22-365\`（`audit.ps1` + `AUDIT.txt`）

## 0. 结论

| 维度 | 结论 | 依据 |
|---|---|---|
| 三个待发布文件完整性 | **PASS** | 字节数、SHA256 现算全部与 G22-364 登记值一致；`files.txt` 无 BOM、LF、1,642 行 |
| 正式目标 BEFORE 状态 | **PASS** | 三处生产现役哈希 = 包内 `.BEFORE` 三件，逐字节相同；mtime 未被触碰 |
| 签名 | **PASS** | 启动器公钥验签 True（256B 签名 / 344B 单行 Base64 / 无 CRLF）；篡改 1 位 → False |
| 清单一致性 | **PASS** | 1,639 条：现役 2 条不一致 → 只换清单 1 条 → 换清单+实体 **0 条** |
| 部署/回滚脚本 | **PASS（附风险）** | 见 §7、§8；风险已逐条列出，未发现阻断级缺陷 |
| 真实客户端端到端更新 | **BLOCKED（未执行）** | 需用户在其带独显的电脑上经测试启动器拉取，本轮按边界不做；方案见 §9 |
| R1 游戏内验收 | **UNTESTED** | 未启服、未进游戏；判据见 §10 |

**总判定：技术复核 PASS，可提交幽幽独立复核并申请发布授权；实机两项（端到端更新、R1 游戏内）为 BLOCKED/UNTESTED，不得以沙箱与模拟结果冒充。**

## 1. 独立复核方法（不复用 364 结论）

- 自写 `audit.ps1`（只读）：现算三件哈希/字节数/编码/行数；现算生产现役三处哈希；逐条重算 1,639 行清单（size→sha 两段）；自写 canonical 做签名验证与篡改负例；逐行比对 `files.txt`；逐行比对 `npcinfo` 两版；抓三通道快照。
- **编码/行数检测口径（G22-366 修订）**：先按 BOM 分型（UTF-8 `EF BB BF` / UTF-16LE `FF FE` / UTF-16BE `FE FF` / UTF-32 / 无 BOM 且严格 UTF-8 校验），再用**探测到的真实编码解码**，统计 `CRLF|CR|LF` 换行序列得行数；字节级 `0x0A/0x0D` 只作原始标记展示，**不再用字节级 LF 数量冒充行数**（旧版错误见 §14）。
- 独立实现签名验证，**不调用** G22-364 的 `verify.ps1`；两者结果一致才写 PASS。
- HTTP 层只读探针（匿名）：`GET /dl.ashx/<token>/Launcher/version.txt` 与 `Launcher/files.txt`、`updates/...`。
- 全程未写任何生产文件；产出证据：`AUDIT.txt`（本报告 §2–§6 全部数值均取自它）。

## 2. 三个待发布文件（现算）

| 文件 | 目标路径（生产） | 字节 | SHA256 | 形态 |
|---|---|---|---|---|
| `payload\files.txt` | `_master\Launcher\files.txt` | 177,797 | `7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA` | UTF-8 无 BOM、LF=1642、CRLF=0、1,642 行、以换行结尾 |
| `payload\files.txt.sig` | `_master\Launcher\files.txt.sig` | 344 | `4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9` | 单行 Base64，无 CR/LF；解码 256B |
| `payload\npcinfo.china.txt` | `_master\updates\data\local\xml\npcinfo.china.txt` | 71,648 | `C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59` | **UTF-16LE + BOM（FF FE）**，与客户端母本逐字节一致 |

> 编码说明（G22-366 修订后的正确口径）：`npcinfo.china.txt` 头两字节 `FF FE` → **UTF-16LE 带 BOM**；解码后 35,823 字符、换行序列 CRLF×3,288 → **3,289 行**。部署是**字节级整件覆盖**，不做转码，因此编码不会漂移；但任何"另存为 UTF-8"的操作都会破坏哈希，部署流程必须只用脚本复制。
>
> ⚠ 与本报告初版（G22-365）的差异：初版把该文件记为 `BOM=False / lines=3344`，那是**字节级 0x0A 计数冒充行数**导致的错误，检测方法已于 G22-366 修正，详见 §14；**字节数与 SHA256 不受影响，全部原值。**

## 3. 正式目标的 BEFORE 状态（现算，且与回滚件逐字节相等）

| 目标 | 字节 | 现役 SHA256（= BEFORE） | mtime |
|---|---|---|---|
| `_master\updates\data\local\xml\npcinfo.china.txt` | 71,648 | `06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0` | 2026-12-02 12:32:08 |
| `_master\Launcher\files.txt` | 177,797 | `EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885` | 2026-12-25 10:02:04 |
| `_master\Launcher\files.txt.sig` | 344 | `3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B` | 2026-12-25 10:02:04 |

`payload_rollback\` 三件 `files.txt.BEFORE` / `files.txt.sig.BEFORE` / `npcinfo.china.txt.BEFORE` 的哈希与上表**逐项相等** → 回滚件即"当前生产状态"的快照，回滚可精确复原（不是"更早的第三版"）。

## 4. 签名验证（启动器公钥，独立实现）

- canonical = `G20S2-MANIFEST\n<version>\n<sha256hex(files.txt)>`；RSA PKCS#1 v1.5 / SHA-256；签名 256B。
- 现役 `version.txt` = `1.5.99`（本地文件 `31 2E 35 2E 39 39`，6 B，无换行；HTTP 匿名拉取同样返回 6 B `1.5.99`，两者逐字节一致）。
- **新包**：`sha=7b263966…23eda`，签名 256B，`VerifyData = True`。
- **现役**：`sha=eb1b95fd…d2885`，签名 256B，`VerifyData = True`（说明现役分发面签名本身没坏，问题只在清单登记值）。
- **篡改负例**：把新清单第 200 字节翻转 1 位 → `VerifyData = False`（预期）。
- 签名文本形态合规：344 B 单行、无 CR、无 LF（启动器按整串 Base64 解码，带换行会解析失败）。

## 5. 清单一致性（1,639 条，size→SHA256 两段比对，现算）

| 组合 | 条目 | 不一致 | 明细 |
|---|---|---|---|
| 现役清单 vs 现役实体 | 1,639 | **2** | `npcinfo` HASH_DIFF（`c9acbff1` vs `06e8efec`）、`SkillLevelDescription` SIZE `3602560→3602558` |
| 新清单 + 包内 npcinfo 实体（部署后模拟） | 1,639 | **0** | — |
| 新清单 + 现役实体（仅换清单） | 1,639 | **1** | 仅 `npcinfo` HASH_DIFF（待实体覆盖） |
| `files.txt` 逐行差异 | 1,642 行 | **1 行** | L943：`3602560\|B26CFEC4…` → `3602558\|662EB0DB…`；其余 1,641 行逐字节相同 |
| `npcinfo` 两版内容差异 | 3,289 行 | **1 行** | L467：`469\t村民` → `469\t莱恩` |

结论：本包**只有这两处改动**，部署后全清单零不一致；不存在第三处被顺带改动的条目。

**5.1 客户端母本（`D:\G22_CENTER\02_Client\Client`）核对（本轮新取）**

| 文件 | 母本 | 包内/目标 | 判定 |
|---|---|---|---|
| `data\local\xml\npcinfo.china.txt` | 71,648 B `C9ACBFF1…46D59` | 包内同值 | 母本**已是** R3-b 正确实体，无需改客户端 |
| `data\local\xml\SkillLevelDescription.china.txt` | 3,602,558 B `662EB0DB…CDB11` | `updates` 实体同值 | 母本**已是** R3-a 正确实体，实体本身无需修，只需修清单登记 |

即：两项不一致都只存在于**分发面**（`_master\Launcher\files.txt` 与 `_master\updates\...npcinfo`），客户端母本早就正确 → 本包方向正确，不需要碰客户端母本，也不存在"改母本再回灌"的链路。

## 6. 1.5.99 规则、主通道逻辑与 dev/pub 差异

**6.1 version.txt 不升的复核**
- 服务端代码事实：`dl.ashx` 第 77–81 行把 `Launcher/version.txt` 放在**鉴权之前**直接下发（匿名可取），所以它只是"展示/记录用版本"。启动器日志原文（`02_Client\Client\launcher.log`）：`版本号本身不触发下载，下面只按清单逐条比体积/md5，同步完成后才改写 version.dat`。
- 因此 `version.txt` 保持 `1.5.99` 不影响下发行为；`files.txt.sig` 的 canonical 第二段必须与它一致，本包正是按 1.5.99 重签 → 复核通过。
- **风险提示**：这意味着本轮发布对客户端"看起来什么都没变"（版本号不变），只能靠逐条清单比对生效；排障时不要用"版本号没动"判断"没更新"。

**6.2 主通道更新逻辑**
- `dl.ashx` 常量 `MASTER = D:\g22\_newshop\server\_master`；`MapToFile` 只允许两个前缀（第 275–294 行）：`Launcher/`（dev 时优先 `Launcher_dev`）、`updates/`（dev 时优先 `updates_dev`），并**显式拒绝含 `..` 的路径**。
- 未授权请求：`Launcher/files.txt` → 改发 `files.boot.txt`（295 B）；其余 → 403（本轮实测：匿名 `updates/...npcinfo` = 403，`Launcher/files.txt` = 200/295 B，`version.txt` = 200/6 B）。
- 鉴权通过后（`valid token` + `X-G22-FP` 指纹匹配）才走真清单/真文件；`ServeFile` 带 `Accept-Ranges`、206/416、`Cache-Control: no-store`，支持断点续传（这解释了历史上 `resume fail 416` 的报错来源：客户端按旧清单的 3,602,560 请求，服务器实体只有 3,602,558 → 416）。
- 物理面只有一份：`wwwroot\web\Launcher` = Junction → `_master\Launcher`；`D:\g22\_newshop\server` = Junction → `Production`。写 `_master` 即生效。

**6.3 `Launcher_dev` / `Launcher_pub` 历史差异（本轮不动）**

| 通道 | files.txt | 行数 | version | npcinfo 行 | SkillLevel 行 | mtime |
|---|---|---|---|---|---|---|
| `Launcher`（对外） | 177,797 | 1,642 | 1.5.99 | `c9acbff1…`（已对） | `3602560\|B26C…`（待修） | 2026-12-25 10:02 |
| `Launcher_dev`（dev_channel=1） | 177,901 | 1,643 | 1.5.97 | `06e8efec…`（村民版） | `3602560\|B26C…` | 2026-12-24 00:15 |
| `Launcher_pub`（最后发布快照） | 177,661 | 1,641 | 1.5.70 | `06e8efec…` | `3602560\|B26C…` | 2026-12-07 23:17 |

差异不只是这两项：行数（1643/1641 vs 1642）、版本（1.5.97/1.5.70）、以及其他条目内容均不同 → 它们是**独立历史快照**，不是主通道镜像。把主通道清单直接盖过去，等于把 1.5.99 的全部历史差异一次性推给 dev 账号，属独立议题，需单独授权与单独造包。

## 7. 部署前检查、部署步骤、回滚步骤

**7.1 部署前检查（人工逐项勾，任何一项不符即停）**
1. `pwsh -File D:\G22_CENTER\07_Deploy\G22-364\apply.ps1`（DryRun）→ 必须打印三项 `BEFORE`、`[守卫]`，退出码 0。
2. 生产三处哈希 = §3 表（若已被他人改动，apply 预检会以"第三种状态"拒绝，不要强行绕过）。
3. `_master\Launcher\version.txt` 仍为 `1.5.99`（否则预检失败）。
4. 确认 `_master\updates\...\npcinfo.china.txt` 未被玩家下载占用（见风险 R-03）。
5. 记录 D 盘可用空间、当前 `_backups` 状况。

**7.2 部署步骤（获授权后执行）**
1. `pwsh -File apply.ps1 -Commit` → 期望退出码 0，三项 `DONE`。
2. 备份产物：`_master\_backups\<时间戳>_G22-364\`（脚本自动建，逐项回读哈希 = BEFORE）。
3. `pwsh -File verify.ps1` → 期望 `verify PASS`，三项 `AFTER`，清单↔实体 0 不一致。
4. 匿名探针：`GET .../Launcher/version.txt` 仍 `1.5.99`；`GET .../Launcher/files.txt`（无 token）仍 295 B boot 清单（证明鉴权层未被破坏）。
5. 记录三项新 mtime 与 SHA256 进台账。

**7.3 回滚步骤**
1. `pwsh -File rollback.ps1`（DryRun）→ 三项应为 `AFTER`。
2. `pwsh -File rollback.ps1 -Commit` → 退出码 0，三项回 `BEFORE`（顺序 sig → files.txt → npcinfo，反向写）。
3. `pwsh -File verify.ps1` → 三项 `BEFORE`、清单回到"2 条不一致"的原始已知状态。
4. 若 rollback 也异常：直接用 `payload_rollback\*` 三个 `.BEFORE` 手工覆盖 + 逐项算哈希核对；`_backups\<ts>_G22-364\` 为第二份保险。
5. 回滚后重算 `files.txt.sig` 与 `files.txt` 配对（现役 sig 3AE03D0C 对现役清单验签 True，已在 §4 验证）。

## 8. 脚本独立复核结论与未覆盖风险

**8.1 复核通过的设计点**
- 默认 DryRun，必须 `-Commit`；预检阶段零写入（预检失败退出码 1）。
- 目标哈希必须 ∈ {BEFORE, AFTER}，第三种状态直接拒绝；暂存件必须等于 AFTER。
- 写入用"同目录临时件 → 校验哈希+字节 → `[IO.File]::Replace`（3 次重试）→ 再校验"，正式路径**禁止** `-NoAtomic`。
- 任意异常立即 `break`，后续项不处理；异常后回读目标判 `DONE/NOT_WRITTEN/UNKNOWN`，退出码分层（0/1/2/3/5）。
- 备份逐项回读哈希必须等于 BEFORE，否则中止。
- 沙箱 16 用例 + 1 负例自检实证了上述行为（含 3 条文件占用注入）。

**8.2 未覆盖风险（逐条，均未在本轮消除）**

| 编号 | 风险 | 影响 | 证据/来源 | 处置建议 |
|---|---|---|---|---|
| R-01 | `files.txt` 与 `files.txt.sig` 之间有一个毫秒级窗口，期间客户端可能拿到"新清单 + 旧签名" → 验签失败 | 极少数并发拉取会报 `MANIFEST REJECT`，重试即恢复 | apply 写入顺序（npcinfo → files.txt → sig） | 选低峰执行；失败客户端重开启动器即可；不引入多文件事务 |
| R-02 | 脚本无并发互斥锁 | 两个实例同时 apply 会互相破坏 | 代码无 mutex | 部署时只跑一个实例；建议后续加锁文件 |
| R-03 | 若玩家正下载 `npcinfo.china.txt`，`[IO.File]::Replace` 可能因共享锁失败 | 脚本停止、进入部分更新态（可回滚） | 未实测（不能写生产） | 低峰部署；失败即 rollback；观察 `_logs` |
| R-04 | `Launcher_dev` / `Launcher_pub` 仍旧（`06e8efec` 村民版 + 旧 SkillLevel 行） | dev 账号持续拉到旧实体；dev 通道会重现 416/重复下载 | §6.3 | 另立任务单独造包并授权 |
| R-05 | 备份目录写在 `_master\_backups\` | 需确认不会被 HTTP 暴露 | `dl.ashx` 第 275–294 行只允许 `Launcher/`、`updates/` 前缀并拒绝 `..` → **不可达**（复核确认安全） | 保持现状；不必迁出 |
| R-06 | 回滚件是包内静态 `.BEFORE`，不是运行时 `_backups` | 部署后又有人改文件时，rollback 会覆盖该改动 | rollback 预检要求当前哈希 ∈ {BEFORE, AFTER}，第三种状态会拒绝 | 保持；不要手工改生产 |
| R-07 | `version.txt` 不变 → 客户端"看不出更新" | 排障误判"没生效" | §6.1 | 以清单逐条比对与 mtime 为准 |
| R-08 | 真实客户端端到端（下载→校验→`version.dat` 写入→进游戏）未验证 | 若启动器对 UTF-16 文件或 416 边界行为有差异，只有实机能暴露 | 未执行 | 按 §9 执行，不得用沙箱结论替代 |
| R-09 | R1（12-15 三条技能修炼语法修复）游戏内效果未验证 | 文案/语法是否真的正确显示未知 | 未启服 | 按 §10 判据验收 |
| R-10 | 沙箱用例未覆盖"目标被只读 ACL 拒绝""磁盘写满" | 极端环境下行为未知 | 沙箱仅注入共享锁 | 记录为已知未覆盖，不阻塞 |

## 9. 真实客户端端到端更新验证方案（待授权执行）

**前置**：用户在**自己那台带独显的电脑**上操作；服务端不需要启停（IIS 站点与分发面独立于游戏服进程）。

**已知启动器日志格式（取自母本客户端 `launcher.log`，作为观察锚点）**：
```
version remote=1.5.97 local=1.5.85 localRaw=EF BB BF 31 2E 35 2E 38 35 (9 B)
版本不一致：本地 1.5.85 -> 服务器 1.5.97；版本号本身不触发下载，下面只按清单逐条比体积/md5，同步完成后才改写 version.dat
manifest items=1640 bytes=10901061294
sync: <相对路径> local=<体积> want=<体积> => skip | download
chunked fail: InvalidDataException: complete file hash mismatch
download hash check failed <名> expect=<md5>
```
`version.dat` 形态 = UTF-8 BOM + ASCII 版本串（9 B），只有同步完成后才改写。

1. **部署前后对照基线**：部署前在该机记录 `Client\version.dat`（字节 + 哈希）、`Client\verify_cache.txt`、`Client\launcher.log` 末尾 50 行、`Client\launcher.ini`。
2. 服务端执行 §7.2（获授权）。
3. **启动启动器**（不改客户端任何文件），日志应出现：
   - `version remote=1.5.99`（本包不升版本，若该机已是 1.5.99 则无"版本不一致"行，属正常）；
   - `manifest items=1641`、清单拉取成功（无 `MANIFEST REJECT`）；
   - 对 `data/local/xml/npcinfo.china.txt`、`data/local/xml/SkillLevelDescription.china.txt` 出现 `sync: ... => download` 或 `=> skip`（该机若已是最新则为 skip，同样合格）；
   - 结束后 `version.dat` 变为 BOM + `1.5.99`（9 B），且**不再**出现 `chunked fail`、`download hash check failed`、`resume fail 416`。
4. **本地比对**：该机 `Client\data\local\xml\npcinfo.china.txt` 的 SHA256 必须 = `C9ACBFF1…46D59`；`SkillLevelDescription.china.txt` = `662EB0DB…CDB11`（若客户端此前已是该版本，则表现为"跳过下载"，同样合格）。
5. **第二次启动**（幂等验证）：日志应显示无差异、零下载、不重复写 `version.dat`。
6. **失败判据**：出现 `MANIFEST REJECT` 且重试两次仍失败 / 反复 416 / 下载后校验不过 → 判 FAIL，立即 `rollback.ps1 -Commit` 并回传日志。
7. 证据回传：`launcher.log`、`verify_cache.txt`、`version.dat` 时间戳、两文件哈希。

## 10. R1 游戏内验收标准（待授权执行，当前 UNTESTED）

R1 = 12-15 三条技能修炼语法修复（`SkillLevelDescription.china.txt`，净 −2 字节）在游戏内是否正确显示。

| 编号 | 验收点 | 通过判据 |
|---|---|---|
| R1-a | 技能修炼窗口文案不出现 `xml.xxx` 键名或 `?` | 打开技能 → 修炼/训练说明，三条被改项显示完整中文句子 |
| R1-b | 三条被改项的语法通顺、无重复词/断句错 | 与 12-15 修改前的截图对照，逐条朗读可读 |
| R1-c | 数值/条件未被改动 | 与 `662EB0DB` 之前的回滚件 `B26CFEC4` 逐行 diff 只有那 3 行文本变化（已在 G22-363 取证） |
| R1-d | 其余技能条目无回归 | 随机抽查 ≥5 个其他技能修炼说明，与验收前一致 |

判定：R1-a/b/d 全部通过才可把 R1 从 `UNTESTED` 升为 `E4 通过`；任一不通过按 `FAIL` 记录并回滚。

## 11. 本轮边界与零写入证明

- `apply.ps1 -Commit` **未执行**；生产三处 mtime 仍为 `2026-12-25 10:02:04` / `2026-12-02 12:32:08`（与 G22-364 收尾时一致）。
- 未启停任何服务；未连接数据库；未创建/使用任何授权 token；未触碰 `1111` / `123123`。
- 未修改 `Launcher_dev` / `Launcher_pub`（§6.3 数值即现场快照）。
- HTTP 仅做匿名只读探针（version.txt 200/6B、files.txt 200/295B boot、updates 403）。
- Git：普通提交，无 force、无历史改写。

## 12. 证据附件

| 文件 | 内容 |
|---|---|
| `AUDIT.txt` | 本次独立审计全量输出（现算哈希、签名、清单、逐行 diff、三通道、脚本哈希） |
| `audit.ps1` | 审计脚本（只读，可直接重跑） |

G22-364 侧证据（同一批已入库）：`docs/G22-364/`（REPORT、PRE-PUBLISH-MANIFEST、CHANNEL-DIFF、R3-BEFORE-AFTER、MANIFEST-DIFF、SIGNATURE-VERIFY、SANDBOX-TESTS.log、manifest-checks、scripts）。

## 13. 三方 HEAD

本报告与证据（`REPORT.md` / `AUDIT.txt` / `audit.ps1` / `SHA256-TABLE.csv`）作为**单个普通提交**推送到 Gitea `main`，再经 Gitea Push Mirror 同步 GitHub 只读镜像。

- 本地 HEAD = `origin/main` = GitHub `main`（三方一致，`git ls-remote` 实值见本轮汇报与 `19_交接摘要.md` 顶部条目）
- 提交方式：普通 `push`，无 `--force`、无历史改写
- 生产目录未 `git init`、未 checkout/reset；仓库仅为受控副本

## 14. G22-366 修订记录（编码/行数检测口径修正，不掩盖旧错误）

**14.1 旧检测错在哪（G22-365 初版 `audit.ps1` 第 23–28 行）**

```powershell
$bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)   # 只判 UTF-8 BOM
... 字节级统计 0x0A / 0x0D ...
$lines = $lf; if ($b[$b.Length-1] -ne 0x0A) { $lines++ }                                # 用字节级 LF 数冒充行数
```

三处错误：
1. **BOM 只认 UTF-8**：`npcinfo.china.txt` 是 `FF FE`（UTF-16LE），旧逻辑返回 `BOM=False` —— 错。
2. **行数用字节级 `0x0A` 计数**：UTF-16LE 下每个字符占 2 字节，`0x0A` 既可能是换行符低字节，也可能是别的汉字低字节（如 `U+310A`），实测该文件字节级 `0x0A`=3,343 → 旧输出 `lines=3344` —— 错。
3. **同一份输出自相矛盾**：初版 `AUDIT.txt` 第 6 行写 `lines=3344`，第 42 行（`ReadAllLines` 自动识别 BOM）写 `行数 new=3289 old=3289` —— 同一文件两个行数，未做交叉校验即发布，属方法论缺陷。

**14.2 影响范围（已逐项界定，不扩大也不缩小）**

| 受影响 | 不受影响 |
|---|---|
| `AUDIT.txt` 第 1/2/6/7 段的 `BOM=`、`lines=` 展示值；本报告 §2 的编码注 | 全部字节数与 SHA256、清单 1,639 条比对、签名验证、逐行 diff、三通道、脚本哈希 |
| 修正前 `lines=3344`（npcinfo） | 修正前后**九件哈希逐项一致**（见 14.4）→ §0 结论、§3–§6 数值、§7–§10 方案**均不变** |

**14.3 修正后的检测方法**

1. BOM 分型：`EF BB BF`→UTF-8、`FF FE`→UTF-16LE、`FE FF`→UTF-16BE、`FF FE 00 00`/`00 00 FE FF`→UTF-32；无 BOM 时用**严格 UTF-8 试解码**（非法则标 `NOT_VALID_UTF8` 交人工），UTF-16 长度奇数标 `ODD_BYTE_LENGTH`。
2. 用探测到的真实编码解码，统计 `CRLF | 单独CR | 单独LF` 换行序列 → 行数；末字符非换行则 +1。
3. 字节级 `0x0A`/`0x0D` 仍打印，但显式标注为「原始字节标记、非行数」。

修正后 `npcinfo.china.txt` 实测：`BOM=UTF-16LE(FF FE)`、解码后 **35,823 字符**、`CRLF=3,288`、**3,289 行**；字节级 `0x0A=3,343`、`0x0D=3,334`（仅标记）。文件**未转码、未另存**，哈希不变。

**14.4 九件重新现算对账（`AUDIT.txt` §9，机器判定）**

| 组 | 文件 | 字节 | SHA256 一致性 |
|---|---|---|---|
| payload | files.txt / files.txt.sig / npcinfo.china.txt | 177,797 / 344 / 71,648 | 3/3 `bytes一致=True sha一致=True` |
| BEFORE | files.txt.BEFORE / sig.BEFORE / npcinfo.china.txt.BEFORE | 177,797 / 344 / 71,648 | 3/3 一致 |
| 生产现役 | Launcher\files.txt / files.txt.sig / updates\...npcinfo | 177,797 / 344 / 71,648 | 3/3 一致 |

**14.5 文件修订哈希（旧 → 新，完整表见 `SHA256-REVISION.csv`）**

| 文件 | 修订前 | 修订后 |
|---|---|---|
| `audit.ps1` | 9,089 B `C5D4059B120F1C4FDF16A7C93763BD8A44B8CF14FD813FE8AF1A8C226655AB54` | 15,968 B `433E4425C2CF88023660F19FF595950854CA860C0C7832FC7262DD27FE280F7B` |
| `AUDIT.txt` | 4,925 B `E426D6607036D9F4F89E487C4EE970983C064CCF47BD1E8DA9DB3872A1F03297` | 7,862 B `D7CE3A48BF29C4F4A8EC14C440B985CDC6DDB8525C0AF40625DCC0B177AF002A` |

**14.6 边界**：本轮只改 G22-365 审计材料（`audit.ps1` / `AUDIT.txt` / `REPORT.md` / 本表）。未改 G22-364 发布包任何文件（三件哈希仍与 14.4 一致）、未执行 apply/rollback Commit、未写生产、未启停服务、未连库、未动 `Launcher_dev`/`Launcher_pub`、未 force push。结论仍为**待复核、生产零写入**。
