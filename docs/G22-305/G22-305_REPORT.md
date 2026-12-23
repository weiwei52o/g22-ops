# G22-305 正式环境 CH1 故障定位与根因排查

- 任务编号：G22-305
- 执行时间：2026-12-24 00:39 ~ 01:20
- 执行性质：**只读取证**（未修改任何正式文件、未启停任何进程、未删除任何日志或缓存）
- 环境：DESKTOP-IAI62H7，`D:\G22_CENTER\01_Server\Production`（唯一正式环境）

---

## 0. 结论速答（九问）

| # | 问题 | 结论 | 证据等级 |
|---|---|---|---|
| 1 | 启动失败 / 启动后崩溃 / 运行中卡死 | **启动成功后被要求终止，退出期崩溃**（不是启动失败，不是卡死） | E1 静态 + 日志 |
| 2 | 故障准确时间 | 启动 00:37:57 → 终止 00:38:33 → 崩溃 00:38:39~40，进程存活 **42 秒** | E1 |
| 3 | 最后正常日志 / 第一条异常日志 | 正常：`[00:38:21] CELLandmarkProp::Initialize: ErrinLand Landmark initialized.`<br>异常：`[00:38:33] CScheduler3::thdProcess(869): Schduler SetTerminated Event result(0)` | E1 |
| 4 | 最先异常的进程 | **CH1 自身**（内部脚本编译失败触发自我终止）；外围 8 个服务全程存活 | E1 |
| 5 | 与 G22-300/303/304 是否有直接证据关联 | **与 G22-300 有直接关联**（`comDamage.mint`）；**与 G22-303/304 无关联** | E1 |
| 6 | 外围服务是否正常 | **正常**，8/8 存活且响应，端口全部监听 | E1 |
| 7 | 数据损坏 / 玩家数据风险 | **未发现任何证据**（0 人在线、无 DB 错误、`.error`/`.cri` 全空） | E1 |
| 8 | 最小修复方案 | 给 `comDamage.mint` 补 **UTF-8 BOM**（两服各 1 个文件，+3 字节） | E1 静态 |
| 9 | 修复需重启 CH1 还是全量重启 | **只需重启 CH1**（脚本编译发生在频道服启动期），外围服务无需动 | E1 |

---

## 1. 故障时间线（2026-12-24，本机时间 UTC+8）

### 1.1 外围服务启动（正常，均存活至今）

| 时间 | 服务 | PID | 端口 | 当前状态 |
|---|---|---|---|---|
| 00:31:57 | XMLDB | 12600 | 13001 | 存活 / Responding |
| 00:31:59 | Messenger | 10772 | 8002 | 存活 / Responding |
| 00:32:02 | Authenticator | 10076 | 15001 | 存活 / Responding |
| 00:32:05 | LoginServer2 | 10660 | 21000 | 存活 / Responding |
| 00:32:11 | Auction | 888 | 11700 | 存活 / Responding |
| 00:32:19 | Coordinator | 12056 | 11110 / 11200 | 存活 / Responding |
| 00:32:24 | Redis | 11516 | — | 存活 |
| 00:32:26 | MabinogiCashShop | 3364 | 7189 | 存活 / Responding |
| — | IIS（System） | — | 18085 | 存活 |

> 启动方式：按编号 bat 逐个手动启动（非 `00_一键启动全部.bat`）。判据：`_logs\` 目录无今日 `CH1.log`，`_start_all.ps1` 会把 stdout 重定向到该文件。

### 1.2 CH1 本次（唯一一次）启动过程

| 时间 | 事件 | 出处 |
|---|---|---|
| 00:37:54 | 创建 `Log\*20261224.txt`（均为 2 B 空） | 文件时间 |
| 00:37:56 | `CScheduler3 Child Thread Started` | `Log\Common\Log20261224.init` |
| 00:37:57 | 进程初始化（dump 记录 `UTC_INIT`） | `Dump\baseinfo.json` |
| 00:38:00 | PingCheck 启动 | `Log\PingCheck\20261224.txt` |
| 00:38:02 | **生成 `E3524E6E448BD0B509DD074151F0362F.code`（69,062 B）**＝`xinshou.mint` 编译产物 | `.code` 文件时间 |
| 00:38:21 | **`CELLandmarkProp::Initialize: ErrinLand Landmark initialized.`（最后一条正常日志）** | `Log20261224.noti` |
| **00:38:33** | **`CScheduler3::thdProcess(869): Schduler SetTerminated Event result(0)`（第一条异常）** | `Log20261224.noti` |
| 00:38:39 | CrashReporter 启动，写 `CrashReportLog.txt`，生成 `mabi_cngame.dmp`（99,734 B） | `Dump\*` |
| 00:38:40 | mini dump 完成；上传 Nexon 崩溃服失败（`Result[4026531841]`＝0xF0000001） | `CrashReportLog.txt` |
| 00:38:40 | WER ID=1000：`GameServer(x64).exe` 崩于 **ntdll.dll 0x112464，异常 0xc000000d**（PID 0x2F14=12052） | Windows 应用程序日志 |
| 00:38:55 | WER ID=1000：同一 PID 崩于 **StandardD64.dll +0x623D00，异常 0xc0000005** | Windows 应用程序日志 |

### 1.3 与昨日（12-23）正常基线对照

| 日期 | 启动 → Landmark 耗时 | Landmark 之后 |
|---|---|---|
| 12-23 20:28:59 | 22 秒 | 正常常驻数小时 |
| 12-23 20:45:39 | 36 秒 | 正常常驻 |
| 12-23 22:50:51 | 26 秒 | 22:52:44 首次 OnLogin，正常运行至 23:12 |
| **12-24 00:37:57** | **24 秒（正常）** | **12 秒后 SetTerminated** |

> 结论：**启动速率与正常日完全一致**，卡点不在依赖服务、不在资源加载慢，而在 Landmark 之后的脚本编译阶段。
> 昨日三次运行数小时，`.noti` 中**从未出现 `Schduler SetTerminated`** —— 今天这条即异常起点。

---

## 2. 原始证据

### 2.1 CH1 今日日志全量（除 init/noti 外全部为空）

```
Log\Default\20261224.txt            2 B（空）
Log\Error\20261224.txt              2 B（空）
Log\Network\20261224.txt            2 B（空）
Log\PacketCnt\20261224.txt          2 B（空）
Log\CSAuthModule\20261224.txt       2 B（空）
Log\PingCheck\20261224.txt          2 B（空）
Log\Common\Log20261224.init       162 B（1 行：Child Thread Started）
Log\Common\Log20261224.noti       340 B（含 SetTerminated）
```

**关键**：`.error`、`.cri` 完全为空 → 程序**内部没有检测到任何错误**，是"被要求终止后再崩"，而非"运行中出错"。
对照 BUG-20261130（house 服同类故障）：**mint 编译错误只打印到控制台 stdout，不写 `.error` 文件**。而本次 CH1 由 `06_主频道_CH1.bat` 单独启动，控制台独立、stdout 不落盘 → 报错文本不可见。

### 2.2 崩溃现场（minidump 解析结果）

`Dump\mabi_cngame.dmp`（99,734 B）：

```
异常线程      ThreadId 7544 (0x1D78)
线程总数      1（仅崩溃线程；其余线程已在 shutdown 中被回收）
异常码        0xC0000005（Access Violation）
异常地址      0x1143D00 = StandardD64.dll 基址 + 0x623D00（与 WER 记录一致）
访问类型      读（Info[0]=0），访问地址 0x0（Info[1]=0）→ 空指针解引用
```

`Dump\baseinfo.json`：

```
EXCEPTION_CODE  c0000005        CRASH_BEHAVIOR_BITFLAG  13
UTC_INIT        2026-12-24 00:37:57   DUMP_TYPE_BITFLAG  3
UTC_CRASH       2026-12-24 00:38:39   PLAY_TIME          42 秒
MEMORY_USAGE    2.92 GB / PEAK 3.36 GB
CHAR_NAME       频道1           OS 19045 / i5-13600K ×6
```

dump 内环境快照另证：

```
命令行   "GameServer(x64).exe" setting:"file://data/features.xml=Regular, China"
窗口标题 G22-CH01        SESSIONNAME  RDP-Tcp#1（远程桌面会话）
USERNAME youyou          COMPUTERNAME DESKTOP-IAI62H7
进程缓解 terminateonheapcorruption（堆损坏即终止）已启用
```

> `terminateonheapcorruption` 解释了 **0xC000000D（ntdll fast-fail）**：进程内检测到堆损坏后立即终止，不做任何善后。这是"崩溃的第二段"，不是首因。

### 2.3 进程与端口（取证时刻实测）

```
CH1       进程不存在            21020 未监听   11022 未监听
house     进程不存在            11031 未监听   11033 未监听
NpcClient 未启动
其余 8 服务 + IIS：全部存活，端口全部监听
```

### 2.4 文件完整性（与 G22-304 登记哈希逐项比对，15/15 全部一致）

| 文件 | 大小 | SHA256 前缀 | 结果 |
|---|---|---|---|
| ch1 `data\db\NPC.xml` | 4,307,364 | e82ac48e… | OK |
| house `data\db\NPC.xml` | 4,307,360 | d514b518… | OK |
| 两服 `data\db\NpcInfo.xml` | 1,078,246 | 38feb04f… | OK |
| 两服 `Zhengzong\xinshou.mint` | 149,764 | 680839f9… | OK |
| 两服 `Event\Item\item50100950.mint` | 2,790 | bbe09947… | OK |
| 两服 `Event\Item\item60010031.mint` | 2,790 | a4e6912d… | OK |
| `_master\updates\...\ItemDB.china.txt` | 8,593,205 | 5f398a57… | OK |
| 客户端 `data\local\xml\ItemDB.china.txt` | 8,593,205 | 5f398a57… | OK |
| `Launcher\files.txt` / `.sig` | 177,797 / 344 | ed0fa666… / 0c83c5fa… | OK |
| `Launcher_dev\files.txt` / `.sig` | 177,901 / — | 49984c74… / 2ee01285… | OK |
| 客户端 `verify_cache.txt` | 204,816 | a0bca07a… | OK |

> G22-303/304 交付的所有文件完好，**未损坏、未被回滚、未被篡改**。

---

## 3. 根因链（核心）

### 3.1 定位方法

1. `.error`/`.cri` 全空 → 排除运行期逻辑错误、DB 错误、资源加载错误
2. 启动节奏与正常日一致 → 排除依赖服务、网络、权限、路径
3. 故障签名（Landmark 后 12 秒 + `SetTerminated` + ntdll `0xC000000D` + StandardD64 `0xC0000005`）与台账 **BUG-20261129-001（ch1）**、**BUG-20261130-001（house）** 完全一致
4. BUG-20261130 的已定位根因是：**mint 脚本编译失败 → 服务器自我终止**（原案是 `disabled_panel.mint` 双 BOM）
5. 据此转向"哪个 mint 脚本编译失败"，用 `.code` 缓存产物反查

### 3.2 关键判据：今天只编译成功 1 个脚本

`cache\script_cache\` 下今日（12-24）更新的 `.code` 共 **1 个**：

```
00:38:02  69,062 B  E3524E6E448BD0B509DD074151F0362F.code  ← xinshou.mint
```

而 `comDamage.mint` 的缓存产物 `40835B2942EA46FE8E0E5050AC6E7A59.code`（47,865 B）**时间仍停在 12-23 22:50:57**，今天**没有重新生成**。

`comDamage.mint` 的 mtime = **12-23 23:21:51**，晚于缓存记录 → **今天启动时必须重编译，但没有产物** → 编译未成功。

### 3.3 决定性差异：编码

全库 8,607 个 mint 脚本中，**"无 BOM + UTF-8 中文字符串字面量"的文件只有 1 个**：

```
data\script\dungeon2\comDamage.mint    （2 处中文字符串字面量）
```

对比实证：

| 文件 | 文件头 | 中文字符串字面量 | 今日编译 | 结果 |
|---|---|---|---|---|
| `Zhengzong\xinshou.mint` | `EF BB BF`（**UTF-8 BOM**） | **189 处**（"骑士团执事：新来的旅行者…"） | 00:38:02 产出 69,062 B | **成功** |
| `dungeon2\comDamage.mint` | `2F 2F 2F 2F`（**无 BOM**） | 2 处（`"命中！造成 "`、`" 点伤害"`） | **无产物** | **失败** |

`comDamage.mint` 字符证据（原始字节）：

```
L1262  string _dmgdesc = "命中！造成 " + ToString(_damage) + " 点伤害";
         UTF-8 字节：E5 91 BD E4 B8 AD EF BC 81 … E7 82 B9 E4 BC A4 E5 AE B3
         GBK 解码：  鍛戒腑锛侀�犳垚 … 鐐逛激瀹�   ← 非法多字节序列
```

### 3.4 为什么"改前能跑、改后才炸"

| 版本 | mtime | 中文字符串字面量 | 中文出现位置 | 编译结果 |
|---|---|---|---|---|
| 改前（备份 `20261223_232100\comDamage.mint`） | 12-23 21:48 | **0 处** | 仅注释（726 个汉字） | 22:50:57 成功产出 47,865 B `.code` |
| 改后（G22-300 落地） | 12-23 23:21 | **2 处** | **字符串字面量** | 今日无产物 → 失败 |

- 注释内容被词法分析器**跳过**，UTF-8 中文注释不影响编译 → 改前一直正常
- **字符串字面量**必须被逐字节解析，无 BOM 时按 ANSI（cp949/GBK）读取 → UTF-8 中文成为**非法多字节序列** → 词法错误
- G22-300 于 12-23 23:21 落地，**晚于当日最后一次启动（22:50）**，因此**从未经过任何一次编译验证**；今天 00:37 是它第一次被编译

### 3.5 完整因果链

```
G22-300 在 comDamage.mint 的字符串字面量中写入 UTF-8 中文（文件无 BOM）
  ↓
12-24 00:37:57 CH1 启动，进入脚本预编译阶段
  ↓
00:38:02 xinshou.mint（UTF-8 带 BOM）编译成功，产出 .code
  ↓
编译器继续处理 comDamage.mint（本次唯一其余待编译脚本）
  ↓
字符串字面量遇非法多字节序列 → 词法错误（控制台报错，不写 .error）
  ↓
00:38:33 编译阶段失败收口 → 请求终止：Schduler SetTerminated Event result(0)
  ↓
00:38:39 退出/析构路径中发生内存破坏 → CrashReporter 抓 dump（c0000005 @ StandardD64+0x623D00，空指针读）
  ↓
00:38:40 Windows fast-fail（堆损坏终止策略）→ ntdll 0xC000000D
```

### 3.6 与历史 BUG 的关系

| 台账条目 | 故障签名 | 已定位根因 | 与本次关系 |
|---|---|---|---|
| BUG-20261129-001（ch1，两次） | Landmark 后约 12 秒 SetTerminated + 同双异常 | **未定位**（当时怀疑 NPC 脚本链接） | **本次为该 BUG 的根因定案** |
| BUG-20261130-001（house，多次） | Landmark 后 15~20 秒 SetTerminated | mint 编译失败（双 BOM） | 同机制，本次为第二个实例 |

> 结论：**"Landmark 后 SetTerminated + ntdll c000000d + StandardD64 c0000005"是 mint 编译失败的固定签名**，本次首次在 CH1 上完成根因闭环。

---

## 4. 与 G22-300 / 303 / 304 的关联判定

| 变更 | 是否关联 | 证据 |
|---|---|---|
| **G22-300 `comDamage.mint`** | **直接关联（根因）** | 该文件是唯一"12-23 22:50 后修改 + 编码不合法 + 今日无编译产物"的脚本 |
| G22-300 `xinshou.mint` | 无 | UTF-8 带 BOM，今日 00:38:02 编译成功（69,062 B `.code`） |
| G22-300 `_xinshou` 换 questnpc 外观 | 无 | `NPC.xml` 哈希与登记一致；`.error` 无解析错误；崩溃点在编译阶段早于 NPC 实例化 |
| G22-303 礼箱脚本 + 发布链 | 无 | 两服 `item50100950/60010031.mint` 均为 `FF FE`（UTF-16LE），12-23 12:09，已被 22:50 那次编译通过；`files.txt`/`sig`/`verify_cache.txt` 哈希全对 |
| G22-304 six 项改动 | 无 | 15 个文件哈希 15/15 一致；`youyou.mint`（`FF FE`）、`NpcInfo.xml` 均无异常 |

---

## 5. 影响范围与数据风险

### 5.1 影响范围

| 项 | 状态 |
|---|---|
| CH1（主频道） | **无法开服**（每次启动必然在编译阶段自终止）→ P0 |
| house（房屋频道） | **同样带缺陷**（`comDamage.mint` 两服同哈希 65,282 B / `86c3c893…`），下次启动同样会崩 |
| 外围 8 服务 | 不受影响，全程健康 |
| 客户端 | 不受影响（服务端脚本，不下发客户端） |
| 玩家 | 本次崩溃时 **0 人在线**（`Log20261224.noti` 无任何 OnLogin / OnLogout 记录） |

### 5.2 数据风险评级：**无**

- 崩溃发生在**启动阶段**，玩家角色数据尚未进入可写状态
- 无任何 DB 错误、无 `IInventory::AddItem` 类异常（昨日 `.cri` 里那种）
- `Log\Default`、`Error`、`Network`、`CSAuthModule` 全空
- XMLDB 独立存活，未受影响

### 5.3 附带发现（非故障，如实记录）

Windows 应用程序日志在 00:35:01/00:35:02 有 3 条 WER ID=1001，声称 `Auction.exe` / `Coordinator.exe` / `LoginServer2.exe` 崩于 `ESLD64.dll +0x1027A7`（0xC0000005）。**经三重排除，判定不是本次真实崩溃**：

1. 三个进程当前全部存活且 Responding
2. 它们的 StartTime（00:32:05~00:32:19）晚于或接近事件时间，无法自证
3. 这三条**只有 ID=1001（报告提交）没有 ID=1000（Application Error）**，且各服务目录今日**无任何新 dump**（最新 dump 为 12-23 22:44 及更早）

→ 属 WER 队列延迟上报的历史报告残留，不作为根因证据。

---

## 6. 最小修复方案（尚未执行，待批准）

### 6.1 方案（推荐 A）

| 项 | 内容 |
|---|---|
| 目标文件 | `GameServer64_ch1\data\script\dungeon2\comDamage.mint`<br>`GameServer64_house\data\script\dungeon2\comDamage.mint` |
| 改法 | **仅在文件头补 3 字节 UTF-8 BOM（`EF BB BF`）**，正文 65,282 字节一字不改 |
| 改后大小 | 65,285 B（两服一致） |
| 依据 | `xinshou.mint` 同为 UTF-8+BOM 且含 189 处中文字符串，今日编译成功 —— 已被同版本编译器验证 |
| 风险 | 极低（不动正文，不涉及任务/数值/逻辑） |

**备选方案**（仅当 A 失败时）：
- B：把 2 处中文字符串改写为 GBK 字节（保持无 BOM）
- C：整文件转 UTF-16LE + BOM（mint 原生格式，改动字节最多但最保险）
- D：回滚 `comDamage.mint` 到 12-23 21:48 版本（放弃 G22-300 中文飘字，回到纯数字飘字）

### 6.2 执行前置（本轮未做）

1. 备份两服原件到 `_backups\20261224_G22-305\`，记录改前 SHA256
   - ch1 / house 现役均为 65,282 B / `86c3c893…`（G22-304 已登记）
2. 改后记录 SHA256，确认两服字节一致
3. 删除或失效对应旧 `.code` 缓存（`40835B2942EA46FE8E0E5050AC6E7A59.code`）—— **待定**：是否必须删需先验证；建议不删，让编译器依据 mtime 自动重编

### 6.3 回滚方案

- 把备份原件覆盖回去（65,282 B / `86c3c893…`），哈希校验通过即完成回滚
- 缓存 `.code` 无需回滚（编译器按 mtime 重编）
- 回滚不涉及数据库、不涉及客户端、不涉及发布链

### 6.4 重启要求

- **只需重启 CH1**（`06_主频道_CH1.bat` 或 `91_频道诊断_带控制台日志.bat`）
- **不需要全量重启**：外围 8 服务健康，无需中断
- **强烈建议首次用 `91_频道诊断_带控制台日志.bat`**：它把 stdout 重定向到 `_logs\ch1_console.log`，下次若再失败可以直接看到 `token ? (failed)` 一类的编译报错原文，补上本次唯一的证据缺口
- house 服当前未启动，修复文件后随下次正常启动生效

### 6.5 验证标准（实机）

| # | 验证项 | 判据 |
|---|---|---|
| 1 | CH1 常驻 | 启动后 5 分钟进程仍在，21020/11022 持续监听 |
| 2 | 无 SetTerminated | `Log\Common\Log20261224.noti` 无 `Schduler SetTerminated` |
| 3 | 编译产物出现 | `cache\script_cache\` 下 `comDamage.mint` 对应新 `.code`（mtime 为启动时刻） |
| 4 | 有 CDungeon/OnLogin 后续日志 | 出现 `CGuildWarMgr::OnBegin` 一类正常后续（昨日基线有） |
| 5 | 伤害飘字 | 狐狸等怪物命中时显示"命中！造成 XXX 点伤害"，数值随实际伤害变化，无乱码、无原始标签 |
| 6 | house 服 | 下次启动同样常数驻 |

---

## 7. 本轮执行边界声明

| 边界 | 执行情况 |
|---|---|
| 修改正式文件 | **0 个** |
| 启停/结束进程 | **0 次**（未启动、未停止、未 taskkill） |
| 修改数据库 / 角色数据 | **0 次** |
| 删除日志 / 缓存 / 临时文件 | 仅删除**本轮自建**的 `%TEMP%\g22_305_*.py` 解析脚本（11 个），未触碰任何服务端文件 |
| 使用测试服 / 隔离环境 | **未使用** |
| 未验证项标注 | 见下方 PENDING |

### PENDING（需实机，本轮无法完成）

| # | 项 | 原因 |
|---|---|---|
| P1 | 编译错误原文（`token ? (failed)` 及行号） | 本次 CH1 由 `06_主频道_CH1.bat` 启动，stdout 不落盘；需下次用 `91_` 诊断版复现 |
| P2 | 补 BOM 后能否编译成功 | 需实际修改后启动验证 |
| P3 | 中文飘字在客户端的实际显示效果 | 需进游戏打怪验证（依赖 P2 通过） |
| P4 | 00:38:33 终止的具体触发者（内部编译错误收口 vs 外部干预） | 控制台关闭事件不留系统日志；但 `.error` 全空 + 终端无 taskkill + 启动脚本无 kill 逻辑，**指向内部编译失败收口** |

---

## 8. 磁盘与临时文件

- D 盘取证前后：可用 105.51 GB / 已用 96.78 GB（**本轮只读，未产生净增**；较 G22-304 记录的 111.20 GB 下降的 5.7 GB 来自本轮之前的服务运行日志与 dump 增长，非本任务造成）
- 本轮新增：仅 `docs\G22-305\G22-305_REPORT.md` 一个文件

---

## 9. 一句话结论

**CH1 不是硬件/网络/配置问题，也不是被强杀：G22-300 在 `comDamage.mint` 的字符串字面量里写入了 UTF-8 中文，而该文件没有 BOM，mint 编译器按 ANSI 解析时遇到非法字节导致编译失败，服务器按既有机制自我终止，并在退出析构路径中发生堆损坏 fast-fail + 空指针崩溃。补 3 字节 BOM 即可，只需重启 CH1。**
