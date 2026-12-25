# G22-361 Pack1 回归官方版与分发脚本安全修正（整改报告）

> 起因：G22-360 复核意见（R2 应改用官方件；apply 异常后仍继续写入；客户端未受管件与隔离区台账待查）。
> 状态：**全部停在待发布状态，零生产写入；未部署、未启服、未改数据库、未碰受保护账号。**

## 0. 一句话结论

**R2 整改后待发布包与现役分发面四件逐字节完全相同**——也就是说这次整改的正确交付是「**不发布**」：现役分发面本来就是官方件、chunks 与签名都自洽，真正错的是客户端母本那份 +203 字节的副本。脚本侧已修好「异常后继续写入」，20 项沙箱用例全通过；`Mabinogi.dll` 的归属已查清（受管于清单 `root/Mabinogi.dll`，是私服自制补丁 dll）；隔离区 89 件全部有台账（88 件 MOVE 逐件哈希 PASS + 2 件已删账户 + 2 份台账自身）。

---

## 1. A：R2 改用官方版（18,633,016）

### 1.1 构建过程

| 步骤 | 做法 | 结果 |
| --- | --- | --- |
| pack1 | 直接取现役分发件 `_master\updates\package\pack20250523.pack1` | 18,633,016 B / `E404AC13…6C6690` |
| chunks | 用自写生成器对官方件重新生成（1 MiB / 块、`offset size md5`、LF、行尾换行） | 18 行 / 883 B / `BFADFF94…D39` |
| files.txt | 直接取现役清单（pack1 那一条本来就是官方值与官方哈希） | 177,797 B / `EB1B95FD…4885` |
| files.txt.sig | 用现役私钥重签（`-Version 1.5.99`，canonical = `G20S2-MANIFEST\n1.5.99\nsha256(files.txt)`） | 344 B / `3AE03D0C…881B` |

**四件与现役分发面 + 平行副本 `Production\_master` 三方逐字节相同（True/True/True/True）**，证据 `test-evidence/verify-361.txt` §1。

> 补充说明：RSA PKCS#1 v1.5 是确定性签名，同一 key + 同一 canonical 重签必然得到同一字节，所以「重签后 sig 与现役完全一致」本身也是一条验签正确性的侧证。

### 1.2 独立验签与负例

`test-evidence/verify-361.txt` §2/§3：Python 手工模幂 + DigestInfo 复验 → **待发布 sig = True**；三个负例（改清单 1 字节 / 改 sig 1 字节 / 改版本号）全部 **False**。清单自洽性：`package/pack20250523.pack1|18633016|e404ac13…` 与实际文件字节数、哈希完全一致（命中 1 行）。

### 1.3 Range 下载模拟

18 块逐块 md5 全通过，切片总字节 18,633,016 = 文件大小，拼装整包 sha256 = `E404AC13…6C6690` = 清单登记值（`verify-361.txt` §4）。

### 1.4 29 条资源内容核对（有无丢失修复）

官方件与母本两版目录**各 29 条，内容哈希 29/29 完全相同，仅单侧 0，内容不同 0**（`test-evidence/pack1-29-entries.txt`）。

→ **换回官方件不会丢失任何已确认的修复**；两版差异只在容器层（母本多 203 字节填充 + 3 个 offset 平移）。

### 1.5 现役症状的确证（为什么必须回官方件）

客户端 `launcher.log` 2026-12-23 21:26:23 原文：

```
sync: package/pack20250523.pack1 local=18633219 want=18633016 => download
BAK package/pack20250523.pack1
chunked fail: InvalidDataException: complete file hash mismatch
retry 1 for package/pack20250523.pack1
```

即：**每次启动都判定需下载 → 下到官方件后与本地母本（+203 版）哈希不符 → chunked fail → 重试**。整改方向正确，且整改动作是**改客户端母本、不动分发面**。

---

## 2. B：apply / rollback 的异常后停止修复

### 2.1 360 版真实缺陷

360 的 `apply.ps1` 在复制 `catch` 分支里对「未写入」「状态不明」两类都写了 `continue`，结果**异常文件之后的条目仍会被继续写入**——幽幽的复核意见成立。

### 2.2 361 版修正点

| 编号 | 修正 | 代码位置 |
| --- | --- | --- |
| F1 | 任一 pending / unknown **立即 break**，不再处理后续条目 | `$stopReason` + `break`（写入循环） |
| F2 | 成功判据 = **SHA256 且字节数**同时等于 after；只符其一 → 状态不明 | 写入后复核分支 |
| F3 | 异常分支同样要求「哈希 + 尺寸」双达标才算「异常但已成」 | `catch` 内三段判定 |
| F4 | 目标不可读（`UNREADABLE`）单独成态，绝不等同「未写入」 | `Get-Sha256`/`Get-Size` → `-2` 语义 |
| F5 | 备份阶段任何异常 → **throw 中止**（此时生产零写入），备份校验也加字节数 | 备份循环 try/catch |
| F6 | 新增注入 `-FaultInjectCopyThrow N` / `-FaultInjectBackupThrow N`，仅 `_sandbox` 生效 | 参数段 + 守卫 |
| F7 | 停止后把剩余条目单列为「**未处理（因前项失败已停止）**」，禁止冒充「未写入」 | 汇总段 + `exit 4` |

退出码语义：`0` 全部成功 / `2` 出现状态不明 / `3` 出现未写入 / `4` 有未处理项（停止）。

### 2.3 rollback 同步修正

- 任一「未回滚 / 状态不明」→ 立即停止后续回滚，剩余项单列「未处理（仍在 after）」；
- 结果分类固定四桶：已回滚 / 未回滚 / 状态不明 / 未处理（外加"该侧无备份跳过"）；
- 备份与目标**双向**校验（哈希 + 字节数）；目标缺失也拒绝回滚（不许在不明现场上覆盖）；
- 新增 `-FaultInjectPostCopy N`（仅沙箱）用于回滚落盘不一致测试。

### 2.4 20 项沙箱用例（原始日志 `test-evidence/SANDBOX-TESTS.log`，60,406 B）

| 用例 | 场景 | 期望 | 实测 |
| --- | --- | --- | --- |
| T01 | staged 缺失 | 整体中止零写入 | exit=1 |
| T02 | staged 哈希不符 | 整体中止零写入 | exit=1 |
| T03 | 现役第三种状态 | 拒绝覆盖零写入 | exit=1 |
| T04 | DryRun | 零写入 | exit=0 |
| T05 | 正常 Commit（双根 8 件） | 全 AFTER | exit=0，8/8 |
| T06 | 重复 Commit | 无写入 | exit=0 |
| T07 | 双侧回滚 | 全 BEFORE | exit=0，8/8 |
| T08 | 单侧部署后回滚 | 只回滚 main | exit=0，4 回滚 + 4 跳过 |
| T09 | 回滚遇第三种状态 | 拒绝覆盖 | exit=1，目标仍第三态 |
| T10 | 备份被篡改 | 拒绝回滚 | exit=1 |
| T11 | 目标被独占 | 不能校验即不能写 | exit=1，零写入 |
| T12 | 清单 3 条 | 拒绝执行 | exit=1 |
| T13 | 落盘后哈希不符（第2项） | 状态不明 + 停止 | **exit=2**，已写1/不明1/未处理6 |
| T14 | staged 预检后被改（第2项） | 拒绝复制 + 停止 | exit=3，已写1/未写1/未处理6 |
| T15 | 非沙箱 + 注入参数 | 守卫关闭 | exit=0 |
| **T16** | **复制抛异常（第2项）** | **判未写入 + 停止** | **exit=3，未处理6；断言①第3项 BEFORE=True ②第4项 BEFORE=True** |
| **T17** | **复制抛异常（第5项 = main pack1）** | **停止，第6-8项不写** | **exit=3，未处理3；断言③mirror pack1 BEFORE=True ④mirror chunks BEFORE=True** |
| **T18** | **备份抛异常（第2次）** | **整体中止零写入** | **exit=1，一次写入都没发生** |
| T19 | 回滚后哈希不符（第2项） | 停止并分类 | exit=3，已回滚1/未回滚1/未处理6 |
| T20 | 回滚时目标被占用 | 拒绝回滚保留现场 | exit=1 |

**「第 N 项失败后第 N+1 项绝不写入」有 4 条独立断言直接命中**（T16 ①②、T17 ③④，均为 True），并配合全树状态快照逐项核对。

### 2.5 测试台设计说明（重要，避免误读）

361 的待发布 payload 与生产**完全一致**（after == before），直接用它会全部 ALREADY_AFTER，测不出写入路径。因此逻辑测试用**合成测试配置**：把生产四件各翻转 1 字节当 after（因此"落盘注入"取 byte 20 而不是 byte 10，否则注回原值会让第三种状态退化成 before——这个坑本轮实际踩到并修正）。合成配置只为验证脚本行为，不改变任何真实清单。

---

## 3. C：客户端未受管文件

### 3.1 `Mabinogi.dll` 归属已闭合（推翻 360 的"待确认"）

| 项 | 值 |
| --- | --- |
| 路径 | `02_Client\Client\Mabinogi.dll` |
| 字节 / SHA256 | 942,592 / `1D9C620F3AA2B085A496043AED599A6D97B4521BECBA23827979A06A8F2F6B84` |
| PE 版本 | 1.0.0.1；CompanyName `MabinogiPatch`；FileDescription `Fucker Mabinogi Patch`；OriginalFilename `dsound.dll` |
| 数字签名 | **NotSigned（无签名）** |
| 清单对照 | **`root/Mabinogi.dll|942592|1d9c620f…` 完全一致** |

结论三条：
1. **它是受管文件**，不是游离件——清单里以 `root/` 前缀登记（清单用"安装根"布局，而母本目录把安装根文件直接放在 `Client\` 下），360 报告里"不在清单"的判断是路径映射误读，本轮纠正。
2. **来源 = 私服自制补丁 DLL**，伪装成 `dsound.dll` 的名字（`OriginalFilename=dsound.dll`），2023 年构建，**未签名**。这与"官方 Nexon 客户端文件"性质不同，不能当官方件对待。
3. **运行必需（由启动器分发），不可删**；因未签名且会随游戏进程加载，建议后续（非本任务）单独做一次"补丁 dll 用途/行为"审查。

同批 `launcher.ini`（2,851 / `7EF7033F…`）、`ijlxx.dat`（185,220 / `930C7DFA…`）同样命中 `root/` 清单值 → 受管、运行必需。`G22Launcher.exe` 本地 4,493,312（`8E65B8B5…`）≠ 清单 4,501,504（`939464…`）→ 本地是**旧版启动器**，下次同步会被更新，不属"非必要文件"。

### 3.2 两个 `.downloading`：确认无效，可安全清理

| 文件 | 字节 | mtime | SHA256 | 清单期望 |
| --- | --- | --- | --- | --- |
| `data\local\xml\ItemDB.china.txt.downloading` | 8,593,264 | 2026-12-23 21:26:20 | `8BE071A5…375D` | 8,593,169 / `e2302bf5…d625` |
| `data\local\xml\SkillLevelDescription.china.txt.downloading` | 3,602,558 | 2026-12-23 21:26:22 | `662EB0DB…FCDB11` | 3,602,560 / `B26CFEC4…B415` |

配套日志（`launcher.log`）同秒记录：`21:26:19 sync: data/local/xml/ItemDB.china.txt local=8593264 want=8593625 => download`、`21:26:21 ... SkillLevelDescription ... => download`、`21:26:23 chunked fail: InvalidDataException: complete file hash mismatch`。

结论：两个 `.downloading` 是 **2026-12-23 那次中断下载留下的半成品**（尺寸与哈希都不等于任何清单登记值，且比清单值一个偏大 95 字节、一个少 2 字节），**不是有效下载任务**，可安全清理（本轮按任务"确认后才允许清理"口径，只出结论、未删除）。

### 3.3 其余未受管件（保持 360 分类，修正 3 件）

- 日志/缓存，可清理但非必要：`launcher.log` 239,785、`verify_cache.txt` 204,816、`sync_last.txt` 74,148；
- 本地记录/配置：`version.dat`（9 B，`1.5.85` 旧值）、`settings.dat`（14 B）、`server.txt`（332 B）——运行期自动生成/读取，**不建议删**；
- 开发产物：`features.xml.compiled`（根）与 `data\features.xml.compiled` 各 72,599 B——散层特性开关编译件，删了可能退回 pack 默认档位，**保留**。

---

## 4. D：隔离区台账（89 件全覆盖）

隔离区 `…\_quarantine\g22-359_client_cleanup_20261225`：物理 **90 文件 / 1,763,766,814 B = 1,682.06 MB**（含 2 份台账 CSV；数据件 88 个 + 2 份台账 = 90）。

| 批次 | 台账 | 覆盖 | 哈希复核 |
| --- | --- | --- | --- |
| batch0 | `CLEANUP-MANIFEST.20261225.csv` | 51 MOVE + 2 DELETE | **51/51 SHA256+字节 PASS**，缺失 0 |
| batch1 | `server_updates_bak\MANIFEST.server_updates_bak.csv`（早期批次自带） | 37 MOVE（`470_SQ.pack.bak_*`、`gfx1/gfx2 chunks.bak_*`、`pack20250523.pack1.bak_*` 等） | **37/37 PASS** |
| 补记 | 两份台账 CSV 自身 | 2 件 | 已登记（`meta`） |

合并台账：`test-evidence/QUARANTINE-LEDGER.20261225.csv`（92 行 = 88 保留件 + 2 已删账户 + 2 台账自身），字段 `Batch/Action/Bytes/SHA256/OrigPath/CurPath/Verify`；核对脚本输出 `test-evidence/quarantine-ledger-run.txt`。

**Fail=0，MISSING=0，未覆盖=0**（89 件数据件全部有账）。物理回收：**未执行**，唯一 2K 母本 `package\zz2k_texture.pack`（1,201,639,561 B）原位保留。

---

## 5. E：安全边界落实

- 只读取证 + 本地构建待发布包；**未执行** `apply.ps1 -Commit`、未启停任何服务、未动数据库/游戏脚本/受保护账号；
- 生产六目标件全程保持原值（`test-evidence/prod-state.txt`：main/mirror 双根四件均 `AFTER（目标）`，因为整改后的目标值就等于现役值）；
- 改动前均已备份（360 的 `_backups\20261225_G22-360` 四件仍在；361 未覆盖生产所以无需新备份）；
- 普通 commit + push，无 force、无 rebase、无历史改写。

---

## 6. 交付物与结论边界

- 待发布包：`D:\G22_CENTER\07_Deploy\G22-361\payload\`（四件，与现役完全一致 → **实际无需发布**）；
- 脚本：`apply.ps1`（13,362 B）/ `rollback.ps1`（7,747 B）/ `verify.ps1`（1,658 B，只读）/ `run_sandbox_tests.ps1`（14,000 B）；
- 证据：见 `REVIEW-INDEX.md`。

**诚实边界**：
1. R2 的"发布"动作在整改后已无内容可发布；真正的整改落点是**客户端母本那份 pack1**，需在你/幽幽批准后另行替换（属客户端改动，本轮未做）。
2. R1（itemdb 48639/48640 在 pack 层仍是韩文）本轮未处理，仍 **UNTESTED**，需一次实机证据。
3. `Mabinogi.dll` 的**行为安全性**未审（只做了身份与归属），建议单独立项。
