# G22-282 · 崩溃转储证据包（_dump 两份全量 DMP）

> 本文件是 5.86 GB 转储的**KB 级替代证据**：即使用户后续批准删除 DMP，本文件保留全部可得结论与判读方法。
> 生成时间：2026-12-23 16:45（G22-282 工作包 B）｜生成方式：本地只读解析（PowerShell 原始字节 + 分块内存扫描），未修改任何 DMP。
> 证据等级：头部/流结构/模块清单 = E2（脚本实测可复现）；"对应哪次故障" = E2（内存关键字 + 台账时间线互证）；"根因"沿用历史 FIX 的 E3/E4 结论。

## 1. 文件池（_dump 目录实际只有这两份）

| 文件 | 大小(B) | mtime | PID | 内部时间戳 |
| --- | --- | --- | --- | --- |
| `GameServer(x64).exe.22112.dmp` | 2,934,694,478 | 2026-12-18 20:39:22 | 22112 | 1797597559 = 2026-12-18 20:39:19 |
| `GameServer(x64).exe.33108.dmp` | 2,925,743,472 | 2026-12-21 21:02:15 | 33108 | 1797858132 = 2026-12-21 21:02:12 |
| 合计 | **5,860,437,950（5.46 GiB / 5.86 GB 十进制）** | | | |

路径：`D:\G22_CENTER\07_Archives\BuildArtifacts\_dump\`

## 2. 头部与流结构（MDMP）

| 项 | 22112 | 33108 |
| --- | --- | --- |
| 签名 / 流数 / DirRva | MDMP / 17 / 32 | MDMP / 17 / 32 |
| ExceptionCode | **0xC000000D**（STATUS_INVALID_PARAMETER） | **0xC000000D** |
| ExceptionAddress | **0x00007FF801D22464** | **0x00007FF801D22464** |
| ThreadList 线程数 | 1 | 1 |
| 线程 id | 29464 | 32932 |
| stackStart / stackSize / ctxSize | 0x147468 / 35,736 / 1,232 | 0x147468 / 35,736 / 1,232 |
| RIP / RSP | 0x00007FF801CAE0F4 / 0x147468 | 0x00007FF801CAE0F4 / 0x147468 |
| MiscInfo.ProcessCreateTime | 1601-01-18 16:51:01（无效值） | 同 |
| Memory64List 段数 | 22,678 | 22,125 |

### 关键判读①：头部异常上下文是报告器模板，不能当根因
两份 DMP 由不同时间的不同进程产生，却给出**完全相同的异常码、异常地址、栈指针、RIP、栈尺寸**，且 ProcessCreateTime 是 1601 年的空值 → 头部异常上下文由 `CrashReporter_64.dll` 统一填充，**异常地址 0x7FF801D22464 不落在任何已加载业务模块内**，无法据此定位崩溃函数。
⇒ 后续任何人再用"0xC000000D / 0x7FF801D22464"解释这两次崩溃，都是误读。

### 关键判读②：真实异常码在崩溃现场的 baseinfo.json 里
`D:\G22_CENTER\01_Server\Production\GameServer64_ch1\Dump\baseinfo.json`（2,098 B / 1,780 B / 99,414 B，均 2026-12-21 21:01:55）实测：
`EXCEPTION_CODE = c0000005`（访问违例）、`ACCOUNT_ID = Shenqi`、`CHAR_NAME = 频道1`、`PLAY_TIME = 40`、`UTC_INIT = 2026-12-21 21:01:15`、`UTC_CRASH = 2026-12-21 21:01:55`、`MEMORY_USAGE = 2,801,967,104`（2.8 GB，与 12-21 DMP 的完整内存段吻合）、`DUMP_TYPE_BITFLAG = 3`、`CRASH_BEHAVIOR_BITFLAG = 13`、`CR_VERSION = V1.3.0.12`。
`CrashReportLog.txt` 记录该报告器尝试上传到 `cr-asia.nexon.co.kr/?projectname=mabi_cngame`，返回 `Error !! CheckResponseCode[0] Result[4026531841]` 失败后 `DeleteFiles` → 本机只留下 mini dump + 这两份完整转储。

## 3. 模块清单与内存取证

- `ModuleListStream`：74 个模块。非系统模块全部位于 `D:\g22\_newshop\server\GameServer64_ch1\`：`GameServer(x64).exe`、`MintD64.dll`、`ServerBaseD64.dll`、`GameSystemD64.dll`、`CrashReporter_64.dll`、`ServiceHack.dll`、`ESLD64.dll`、`StandardD64.dll`、`SkillD64.dll`。
- 内存结构：`Memory64ListStream` 覆盖完整进程内存（约 2.9 GB，与 baseinfo 的 2.8 GB 吻合），无 `MemoryListStream`（type 5），另有 `ThreadInfoList`（2.1 MB）与 `HandleData`。
- 分块扫描前 960 MB 内存的关键字命中：

| 关键字 | 22112.dmp | 33108.dmp |
| --- | --- | --- |
| `GetRespawnList` | **4 次** | 0 次 |
| `youyou.mint` | 0 次 | **5 次** |
| `Shenqi` | 3 | 4 |
| `NpcInfo` | 27 | 27 |
| `MintD64` | 2 | 4 |

### 关键判读③：两份转储的归属已被内存内容坐实（不靠文件名）
- 22112 含 `GetRespawnList` 而 33108 不含 → 对应 2026-12-18 的"退役 stub `bool GetRespawnList` 漏 return 导致脚本编译 C128 退出"。
- 33108 含 `youyou.mint` 而 22112 不含 → 对应 2026-12-21 的"`youyou.mint` 反引号字符串未闭合 + 裸 LF 触发脚本 VM 链访问违例"。
- 两条故障的根因均已在历史任务中修复并验证，台账登记如下。

## 4. 与台账的对应关系（历史结论，非本轮新结论）

| DMP | 故障登记 | 修复 | 验证 |
| --- | --- | --- | --- |
| 22112（12-18 20:39） | `BUG-20261218-001`：CH1 引导期脚本编译 C128 退出，退役 stub `bool GetRespawnList` 漏 return | `FIX-20261218-001`（21:21 补 `return true`） | `TEST-20261218-037`（21:22 二轮全链路启动：CH1/HOUSE 0 error、12 端口 LISTEN、NpcClient 上线）= E3 |
| 33108（12-21 21:02） | `BUG-20261221-001`：CH1 频道启动 40 秒 c0000005 访问违例（MintD64 脚本 VM 链） | `FIX-20261221-001`（双端六表回滚、删 youyou.mint）→ `FIX-20261221-002`（21:33 定位反引号未闭合 + 裸 LF，修复版重落双端） | `TEST-20261221-029`（静态复核 PASS，标注非实机）+ 2026-12-22/23 服务持续在线无复发 |

- 台账事件流 `03_Project_Memory\_registry\events.jsonl` 中**不存在** "22112"/"33108" 字符串（DMP 文件名由进程 PID 生成，未回写台账），匹配必须靠时间戳 + 内存关键字。

## 5. 保留价值判定

| 维度 | 结论 |
| --- | --- |
| 头部异常上下文 | **无价值**（模板产物，两个不同崩溃给同一地址） |
| 真实异常码/现场参数 | **已转存**（baseinfo.json 2,098/1,780 B + 本文件） |
| 完整内存快照 | 有独立价值但**低**：两份崩溃的根因均已修复且服务无复发；同类现场可由 CrashReporter 再次产出 |
| 独有历史证据 | 无：脚本内容、模块清单、异常码、时间线均已有文字/代码级记录 |
| 磁盘成本 | 5.46 GiB（占 D 盘 202.29 GB 的 2.7%） |

**建议（交用户拍板，本任务不自行删除）**
1. 首选：批准删除两份 DMP，回收 5.46 GiB；证据由本文件 + baseinfo.json + 台账承担（本文件即"KB 级证据包"）。
2. 次选：仅保留 33108（对应最后一次真实崩溃、含脚本 VM 现场），删除 22112，回收 2.73 GiB。
3. 保守：两份都留，等下一次同类崩溃出现时再按"同内容多份只留一份"（SKILL §53.3）处理。

## 6. 复现方法（不依赖本文件的数值）

```powershell
# 头部：前 32 字节 = Signature(0..3) Version(4..7) Streams(8..11) DirRva(12..15) ...
$b=New-Object byte[] 32; $fs=[IO.File]::OpenRead($dmp); $null=$fs.Read($b,0,32); $fs.Close()
[Text.Encoding]::ASCII.GetString($b,0,4)              # MDMP
[BitConverter]::ToUInt32($b,8)                        # Streams
[BitConverter]::ToUInt32($b,20)                       # TimeDateStamp (unix)
# 流目录：DirRva 起每项 12 字节 (Type,Size,Rva)；type 9 = Memory64List（前 8 字节范围数，后 8 字节数据起始 RVA）
# 内存关键字：按 Memory64List 段逐段读前 960 MB，UTF-8/UTF-16 双编码匹配关键字
```
