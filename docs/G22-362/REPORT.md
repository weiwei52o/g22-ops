# G22-362 报告｜客户端 Pack1 纠正、残留清理、部署脚本最后收口、Mabinogi.dll 行为审查

日期：2026-12-25　执行环境：DESKTOP-IAI62H7（Windows / PowerShell 7.6.4）
结论一句话：**客户端母本 pack1 已换成官方 18,633,016（哈希逐字节一致，原件已备份可回滚）；两个下载残片已备份后删除；apply/rollback 的「异常后继续」已彻底堵死并在沙箱 26 个用例中验证；Mabinogi.dll 形成独立静态审查结论，未删未改；R1 仍为 UNTESTED。**

---

## 0. 本轮改动 / 未改动 / 风险 / 回滚（速览表）

| 项 | 实际动作 | 证据 |
| --- | --- | --- |
| 客户端母本 pack1 | 18,633,219 → **18,633,016**，SHA256 = `E404AC13…6C6690`（与官方件逐字节一致） | §1 |
| 母本其它 4 个 pack | **未动**（大小 + 修改时间逐项比对一致） | §1.3 |
| 两个 `.downloading` | 备份（哈希一致）后**删除**，正式文件未覆盖 | §2 |
| 服务器分发面四件 / 数据库 / 服务 | **完全未动**（未启停服务、未执行服务器 apply） | §5 |
| apply.ps1 / rollback.ps1 | 新版本落在 `07_Deploy\G22-362`，**未部署** | §3 |
| Mabinogi.dll | **只读静态分析**，未删除、未替换、未执行 | §4 |
| 新增风险发现 | 分发清单登记的 `SkillLevelDescription.china.txt` = 3,602,560 字节，而分发实体只有 **3,602,558** 字节 → 该文件每次启动都会下载失败 | §2.3 |
| R1（pack 层 itemdb 韩文） | 仍 **UNTESTED** | §6 |

回滚路径：
1. pack1：`D:\G22_CENTER\03_Project_Memory\_backups\20261225_110146\pack20250523.pack1`（18,633,219 / `F8E2E4B8…0BE37F`），复制回 `02_Client\Client\package\` 即还原。
2. 残片：`D:\G22_CENTER\03_Project_Memory\_backups\20261225_G22-362_residuals\`（两件 + MANIFEST.csv，哈希已核对）。
3. 脚本：362 版为新增文件，361 版原样保留在 `07_Deploy\G22-361`，删 362 目录即回到 361 状态。

---

## 1. A：客户端母本 pack1 修复

### 1.1 替换前（原件实测）
```
D:\G22_CENTER\02_Client\Client\package\pack20250523.pack1
字节数    : 18,633,219
SHA256    : F8E2E4B820DE56810312584439F3D09BA9CD9EFBD97B0CCE41687AEFAE0BE37F
修改时间  : 2026-12-15 02:08:11
```

### 1.2 来源（已核验官方分发件，未修改）
```
D:\g22\_newshop\server\_master\updates\package\pack20250523.pack1
字节数    : 18,633,016
SHA256    : E404AC137038652915845356051E24E20A2B47D64C37E087E66392016B6C6690
修改时间  : 2026-12-14 20:37:12
```
来源可信性依据（G22-361 已验）：该件与平行副本 `D:\G22_CENTER\01_Server\Production\_master` 同字节；对应 chunks 18 块 md5 全过、拼装 sha256 = 清单值；`files.txt` 清单登记的 size/sha 与实际件一致；签名 `files.txt.sig` 用现役公钥独立验签通过。

### 1.3 写入方式与结果（原子替换，非直写）
1. 备份原件 → `_backups\20261225_110146`（`manifest.txt` 记录原 SHA256，备份件回读哈希一致）。
2. 复制官方件到同目录临时件 `pack20250523.pack1.g22-362.tmp` → 回读 18,633,016 / `E404AC13…` 双达标。
3. `Move-Item -Force` 原子替换目标（同卷 rename，避免半写窗口）。
4. 目标回读：
```
字节数    : 18,633,016      PASS
SHA256    : E404AC137038652915845356051E24E20A2B47D64C37E087E66392016B6C6690   PASS（与官方件逐字节一致）
修改时间  : 2026-12-14 20:37:12（沿用官方件时间戳）
```
同一目录内其它 pack 的「大小 / 修改时间」前后对比（证据 `CLIENT-PACKAGE-pre.csv` / `CLIENT-PACKAGE-post.csv`）：

| 文件 | 字节 | 前后是否变动 |
| --- | --- | --- |
| 470_SQ.pack | 433,536,262 | 否 |
| gfx1_SQ.pack | 3,676,964,215 | 否 |
| gfx2_SQ.pack | 1,397,780,876 | 否 |
| material1_SQ.pack | 773,728,445 | 否 |
| pack20250523.pack1 | 18,633,219 → 18,633,016 | **是（本次目标）** |

### 1.4 关于用户实际客户端 `D:\MabinogiPotato`
本机不存在 `D:\MabinogiPotato`（`Test-Path` = False）；D 盘根下同名客户端目录只有 `D:\G22_CENTER\02_Client`、`D:\G22_ORIGINAL_ARCHIVE\Client`、`D:\Tools\g22cd`。按 §46.9，用户实机客户端在另一台有独显的电脑上，本机无法也不应越权覆盖 —— **未对任何第二份客户端做写操作**。若需要同步那台机，走测试启动器正常更新即可（其 pack1 会按清单被校验/替换）。

---

## 2. B：两个下载残片清理

### 2.1 操作前检查
- 相关进程：`Mabinogi* / Launcher* / G22* / Client*` 进程列表为空 → 无占用（且删除前逐件尝试备份读取均成功，证明未被独占）。
- 正式件完整性（未被覆盖）：
  - `data\local\xml\ItemDB.china.txt` = 8,593,169 / `E2302BF5BE9A18B51D4F1E7AEA4D173A9AAEEA16853E13498E8F25C504E9D625` = **清单登记值，完整**。
  - `data\local\xml\SkillLevelDescription.china.txt` = 3,602,558 / `662EB0DB…FCDB11`（**与清单 3,602,560 / B26CFEC4… 不符**，见 §2.3）。

### 2.2 备份与删除
| 残片 | 字节 | 修改时间 | SHA256 | 备份核验 |
| --- | --- | --- | --- | --- |
| ItemDB.china.txt.downloading | 8,593,264 | 2026-12-23 21:26:20 | `8BE071A5…1D375D` | 一致 |
| SkillLevelDescription.china.txt.downloading | 3,602,558 | 2026-12-23 21:26:22 | `662EB0DB…FCDB11` | 一致 |

备份位置：`D:\G22_CENTER\03_Project_Memory\_backups\20261225_G22-362_residuals\`（含 MANIFEST.csv）。
删除结果：两件 `Test-Path` = False；全客户端 `*.downloading` 计数 = **0**；正式文件仍在且未被改写（ItemDB 819 字节级差异不再存在，因为残片独立于正式件）。

### 2.3 新发现（未在本任务修复，按禁令只记录）
`launcher.log` 2026-12-23 原文：
```
21:26:22 resume fail (SkillLevelDescription.china.txt at 3602558): 远程服务器返回错误: (416) Requested Range Not Satisfiable。 -> restart
21:26:22 download incomplete SkillLevelDescription.china.txt got=3602558 want=3602560，保留残片供续传
```
服务器分发实体 `updates\data\local\xml\SkillLevelDescription.china.txt` = **3,602,558** / `662EB0DB…`，而 `Launcher\files.txt` 登记 = **3,602,560** / `B26CFEC4…` → **清单与实体不一致**，客户端每次启动都会认为该文件不完整并重试下载，永远失败（不影响游戏运行，但会持续刷日志与重试）。
处置建议（需单独授权，属服务器分发面改动）：要么按实体重算清单并重签，要么补回正确实体后再重算清单；两者都要走 "改 → 重算 chunks/清单/签名 → 验签 → 发布"。**本轮未改任何服务器文件。**

---

## 3. C：apply.ps1 / rollback.ps1 最后收口

### 3.1 361 的真实缺陷（复核确认）
361 的 `catch` 分支在「复制抛异常但回读目标已达 after」时把 `$stopReason` 置为 `$null`，循环继续 → **异常文件之后的后续文件仍被写入**。这正是复核指出的问题。

### 3.2 362 的修正点
| 编号 | 内容 |
| --- | --- |
| G1 | **任意复制/替换异常一律停止后续**：不管目标回读是 BEFORE / AFTER / 第三种 / 不可读，全部 `break`；「异常但已成」只登记该文件状态，绝不据此继续（新退出码 5） |
| G2 | 现役与备份的 BEFORE/AFTER 预检改为 **SHA256 与字节数同时比较**；只有哈希同侧但字节数不符 → 归 `THIRD_STATE` 并在输出里标注「（哈希=before/after 但字节数不符）」 |
| G3 | `UNREADABLE` / `MISSING` / `THIRD_STATE` 三态独立判定、独立文案、独立退出路径 |
| G4 | 采用**临时文件 + 双达标校验 + 原子替换**：先写 `<target>.__g22tmp`，哈希+字节数达标后 `Move-Item -Force` 原子替换；复制阶段异常时目标完全未被触碰（可判「未写入」）。保留 `-NoAtomic` 退回直写以便对比。风险对比见 §3.4 |
| G5 | 新增故障注入 `-FaultInjectCopyThrowAfterWrite N`（复制成功、目标已成后再抛异常）、`-FaultInjectRollbackThrowAfterWrite N`（回滚成功、目标已成 before 后再抛异常）；所有注入仅 `-Root` 含 `_sandbox` 时生效 |
| G6 | 退出码：`0` 全部完成 / `2` 状态不明 / `3` 未写入 / `4` 未处理（已停止）/ `5` 异常但已成（后续已停止） |
| G7 | 逐行自查 `continue`：apply 仅剩「本行已 ALREADY_AFTER 跳过」、rollback 仅剩「该侧无备份跳过」，两处都不是失败分支 |

### 3.3 沙箱验证：26 个用例（T01–T25 + T23b）
日志：`test-evidence/SANDBOX-TESTS.log`（91,475 B），测试台 `run_sandbox_tests.ps1`。测试配置说明：362 的 payload 与生产一致（after==before），因此逻辑测试用**合成配置**（生产四件各翻转 1 字节成 after），生产路径只作只读拷贝源。

| 用例 | 场景 | 期望 | 实测退出码 | 结果 |
| --- | --- | --- | --- | --- |
| T01 | staged 文件缺失 | 整体中止、零写入 | 1 | PASS |
| T02 | staged 哈希不符 | 整体中止、零写入 | 1 | PASS |
| T03 | 现役第三种状态 | 拒绝覆盖 | 1 | PASS |
| T04 | DryRun | 只读零写入 | 0 | PASS |
| T05 | 正常 Commit（双根 8 件，原子替换） | 全 AFTER | 0 | PASS |
| T06 | 重复 Commit 幂等 | 无写入 | 0 | PASS |
| T07 | 正常回滚（8 件） | 全 BEFORE | 0 | PASS |
| T08 | 单侧部署后只回滚 main | mirror 无备份跳过、不判失败 | 0 | PASS |
| T09 | 回滚遇第三种状态 | 拒绝覆盖 | 1 | PASS |
| T10 | 备份被篡改 | 拒绝回滚 | 1 | PASS |
| T11 | 目标被独占占用 | 中止、零写入 | 1 | PASS |
| T12 | 清单条目数被改 | 拒绝执行 | 1 | PASS |
| T13 | 写入后哈希不符（第 2 项） | 状态不明 + 停止 | 2 | PASS（快照：第 1 项 AFTER、第 2 项 THIRD、其余 BEFORE） |
| T14 | staged 预校验后被改（第 2 项） | 未写入 + 停止 | 3 | PASS |
| T15 | 非沙箱 + 故障注入 | 参数强制关闭 | 0 | PASS |
| T16 | 复制抛异常（第 2 项） | 未写入 + 停止，后续绝不写 | 3 | PASS（断言①② True） |
| T17 | 复制抛异常（第 5 项 main pack1） | 停止，第 6–8 项不写 | 3 | PASS（断言③④ True） |
| T18 | 备份阶段抛异常 | 整体中止、一次写入都没发生 | 1 | PASS |
| T19 | 回滚后哈希不符（第 2 项） | 停止 + 分类 | 2 | PASS |
| T20 | 回滚时目标被占用 | 拒绝回滚 | 1 | PASS |
| **T21** | **复制异常但目标已达 AFTER（第 2 项）** | **记「异常但已成」+ 立即停止，第 3 项起不动** | **5** | **PASS（断言⑤⑥ True）** |
| **T22** | **回滚异常但目标已达 BEFORE（第 2 项）** | **记「异常但已成」+ 立即停止，第 3 项起仍 AFTER** | **5** | **PASS（断言⑦ True）** |
| T23 | 清单 before_bytes 被改（哈希=before 但字节数不符） | 判 THIRD_STATE 拒绝、零写入 | 1 | PASS（快照全 BEFORE） |
| T23b | 清单 after_bytes 与 staged 实体不符 | staged 预校验即拒绝（字节数比较生效） | 1 | PASS |
| T24 | 现役缺失 | DryRun 提示、Commit 正常新建 | 0 | PASS |
| T25 | `-NoAtomic` 直写 | Commit + 回滚结果与原子路径一致 | 0 | PASS |

七条关键断言（全部 True）：
```
① 第3项仍为 BEFORE = True
② 第4项仍为 BEFORE = True
③ 第6项(mirror pack1) 仍为 BEFORE = True
④ 第8项(mirror chunks) 仍为 BEFORE = True
⑤ 第2项(mirror files.txt)已成 AFTER 且第3项(main sig)未继续 = True
⑥ 第3项(main files.txt.sig) 仍为 BEFORE = True
⑦ 第2项已成 BEFORE 且第3项仍 AFTER = True
```
全部用例结束后 `[临时件残留] = 0`，八件终态全部 BEFORE。

### 3.4 原子替换方案的取舍（G4）
- 采用理由：把「目标被写坏」的窗口从「整个复制过程（18 MB）」压缩到「一次同卷 rename」；复制阶段任何异常都发生在临时件上，目标字节不动，因此能给出「未写入」这种**可判定**结论，而不是全部退化成「状态不明」。
- 代价/风险（明写）：① 需要目标目录可写临时文件（同目录写，权限同目标）；② 磁盘需额外 1 份目标大小空间（pack1 约 18 MB，可接受）；③ 跨卷或目标被共享锁定时 `Move-Item` 会失败 —— 此时脚本按「异常一律停止」处理并回读目标状态，不会重复写入；④ rename 后若断电，可能只剩旧件或新件其中之一（不会出现半新半旧），符合"要么 before 要么 after"的期望。
- `-NoAtomic` 保留：便于在受限环境或对比测试时退回直写；直写的风险是复制中断时目标可能变成第三种状态，只能判「状态不明 + 人工调查」。

---

## 4. D：Mabinogi.dll 独立行为审查（只读、未执行、未上传）

证据：`test-evidence/MABINOGI-DLL-STATIC.txt`（自写 PE 解析器输出）+ `test-evidence/MABINOGI-DLL-DEEP.txt`（补充取证）；解析器源码 `scripts/MabinogiDllInspect.ps1.txt`（无第三方依赖，未联网）。

### 4.1 身份
| 项 | 值 |
| --- | --- |
| 大小 / SHA256 | 942,592 / `1D9C620F3AA2B085A496043AED599A6D97B4521BECBA23827979A06A8F2F6B84` |
| 类型 | 原生 x86 PE32 DLL（非 .NET），ImageBase 0x10000000，入口 0xEE8D3 |
| 导出模块名 | **dsound.dll**，12 个具名导出：DirectSoundCreate(8)、DirectSoundCaptureCreate(8)、DirectSoundEnumerateA/W、DirectSoundCaptureEnumerateA/W、DirectSoundFullDuplexCreate、DllCanUnloadNow、DllGetClassObject、GetDeviceID |
| 版本资源 | CompanyName `MabinogiPatch`、FileDescription `Fucker Mabinogi Patch`、OriginalFilename `dsound.dll`、FileVersion 1.0.0.1 |
| PDB | `E:\MabinogiCode\MabinogiPath\Release\dsound.pdb` |
| 签名 | **无 Authenticode**（数据目录 Security 项为空） |
| manifest | `asInvoker`（不请求管理员） |
| 节区熵 | .text 7.99（VSize 81,920 / Raw 33,280）、.rdata 7.64（Raw 900,096）→ 代码与数据区高度压缩或加密 |

### 4.2 调用面（静态导入只有 15 个函数，其余动态解析）
- 静态导入：`DisableThreadLibraryCalls`、`UnhookWindowsHookEx`、`CommandLineToArgvW`、CRT（MSVCP140/VCRUNTIME140/api-ms-win-crt-*）、`GetInterfaceInfo`（IPHLPAPI）、`GetMappedFileNameW`（PSAPI）、`RegDeleteKeyA`（ADVAPI32）。
- 字符串可见的动态解析面：`LoadLibraryA/W`、`GetProcAddress`、`VirtualAlloc`、`VirtualProtect`、`CreateThread`、`SetWindowsHookExW`、`CallNextHookEx`、`UnhookWindowsHookEx`。
- **未发现**：`WinExec`、`ShellExecute*`、`CreateProcess*`、`URLDownloadToFile`、`InternetOpen*`、`WinHttp*`、`WriteProcessMemory` 的字符串（注意：动态解析意味着"未发现"≠"不可能"，标 `UNKNOWN`）。
- 嵌入 PE 扫描：未发现可直接映射的子 PE；但 `.rdata` 900 KB 高熵，不排除加密载荷。

### 4.3 判断
1. **功能**：这是 DirectSound 的**代理/补丁 DLL**（导出名 dsound.dll、内嵌 `MabinogiPatch` 版本信息、带 SetWindowsHookEx/CallNextHookEx 与线程/内存操作）。典型用途是接管客户端音频初始化（例如修音频设备枚举、混音或采样率问题），并可能顺带做进程内 hook。属于私服自制补丁件，不是官方文件（PDB 路径 `MabinogiCode\MabinogiPath` 也说明是自建工程）。
2. **必要性**：`Launcher\files.txt` 以 `root/Mabinogi.dll|942592|1d9c620f…` 登记并在每次校验中强制下发 → **删除会被更新器拉回**；是否"运行时必需"无法在本机判定（§46.9 禁止在服务器上跑客户端），只能标 **UNTESTED**。因此结论是：**保留，不删不改不替换**。
3. **风险（如实列，不夸大也不淡化）**：
   - 未签名 + 自定义压缩/加密 → 静态可见面有限，行为**不能**从字节完全证明；属于"信任来源"型依赖。
   - 具备进程内代码执行能力（VirtualAlloc/VirtualProtect/CreateThread + hook API），若来源被替换则可做任意事；本轮以哈希钉住当前版本（清单已钉）。
   - 静态导入含 `RegDeleteKeyA`（删除注册表键），这是唯一"破坏性"静态导入，用途未知，值得在后续离线分析中重点关注。
   - 网络能力：只有 `GetInterfaceInfo`（枚举网卡），无 HTTP/WinSock 导入；但动态解析不可排除，标 `UNKNOWN`。
4. **替代方案**：无官方等价物可替代（官方 dsound.dll 不含 patch 逻辑）；若怀疑其行为，唯一可靠路径是**离线沙箱/虚拟机**内加载并在断网条件下观察，或做完整脱壳反编译 —— 两者都不在本任务范围（也不得在正式游戏环境加载）。当前建议：保留 + 哈希钉住 + 记录在案，另立"离线行为审查"任务。

---

## 5. 安全边界核对（逐条）
| 禁令 | 实际 |
| --- | --- |
| 不启停服务器 | 未启停任何服务/进程，未执行任何服务器 apply |
| 不改数据库 | 未连接、未修改 |
| 不碰受保护账号 | 未接触 `1111` / `123123` |
| 不改服务器分发四件 | 四件仅只读核对（`prod-state.txt`），未写入 |
| 客户端母本先备份 + SHA256 + 清单 + 回滚 | 已做，见 §1、§0 |
| 不删未审查的 Pack/资源 | 未删任何 pack；只删两个已确认的失败下载残片 |
| 不物理回收隔离区 | 隔离区 1,682.06 MB 全部原位保留 |
| Git 普通提交、不 force、不改历史 | 见 §7 |
| 不部署、不做正式游戏测试、不扩大清理范围 | 见 §6 |

---

## 6. 未完成的、必须如实标注的
1. **R1（pack 层 itemdb 键 48639/48640 仍韩文）**：仍 **UNTESTED**，需要一次实机 tooltip 证据，本轮不碰。
2. **§2.3 清单/实体 2 字节不一致**：本轮只记录，未改服务器分发面（属"不重新发布服务器文件"禁令范围）。
3. **Mabinogi.dll 运行时必要性**：UNTESTED（不能在服务器上跑客户端）；静态结论只到"功能归属 + 风险清单"。
4. **用户实机客户端 `D:\MabinogiPotato`**：本机不存在，未同步；需用户在实机走启动器更新。
5. 362 脚本**未部署**（本任务不含部署授权），生产仍用现役脚本。

## 7. 交付物清单
- `docs/G22-362/REPORT.md`（本文件）、`README.md`、`REVIEW-INDEX.md`、`SCRIPT-SHA256.csv`
- `scripts/`：`apply.ps1` / `rollback.ps1` / `run_sandbox_tests.ps1` / `verify.ps1` / `MabinogiDllInspect.ps1` / `PRE-PUBLISH-MANIFEST.csv`
- `test-evidence/`：`SANDBOX-TESTS.log`、`DIFF-apply-361-to-362.txt`、`DIFF-rollback-361-to-362.txt`、`MABINOGI-DLL-STATIC.txt`、`MABINOGI-DLL-DEEP.txt`、`CLIENT-PACKAGE-pre.csv`、`CLIENT-PACKAGE-post.csv`、`RESIDUAL-MANIFEST.csv`、`prod-state.txt`
