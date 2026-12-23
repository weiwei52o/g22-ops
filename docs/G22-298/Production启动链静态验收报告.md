# Production 启动链静态验收报告

- 对象：`D:\G22_CENTER\01_Server\Production`
- 时间：2026-12-23 23:xx
- 方式：**纯静态分析**。未执行任何 `.bat` / `.ps1`，未启动任何服务进程
- 结论：**调用链完整，13/13 服务入口在位，路径零旧残留，可进入实机验收（需用户批准）**

---

## 一、调用链全景

```
00_一键启动全部.bat
  └─ powershell -File ...\Production\_start_all.ps1        [存在 6,202B]
       ├─ 1    XMLDB        DB_XMLServer\XMLDB.exe            :13001
       ├─ 1.5  Login        经 _start_login.ps1 → LoginServer64\LoginServer2.exe  :21000
       ├─ 2    Messenger    MessengerServer\MabiMessengerServer.exe    :8002
       ├─ 3    Authenticator Authenticator\Authenticator_Console.exe   :15001
       ├─ 3.5  Auction      AuctionServer\Auction.exe         :11700
       ├─ 5    Coordinator  Coordinator64\Coordinator.exe     :11110
       ├─ 5    Redis        Redis-x64-3.2.100\redis-server.exe   :8379
       ├─ 5    CashShop     publish\MabinogiCashShop.exe      :7189
       ├─ 6    CH1          GameServer64_ch1\GameServer(x64).exe   :21020/11022
       ├─ 7    HOUSE        GameServer64_house\GameServer(x64).exe :11031/11033
       ├─ 9    NpcClient_ch1/ch2/ch3  NpcClient_ch*\ClientD.exe
       └─ 绑核  _bind_affinity.ps1                            [存在 6,321B]
```

---

## 二、文件完整性

### 2.1 `_start_all.ps1` 中 Start-Svc 调用的 13 个服务入口

| 服务 | 目录 | 可执行文件 | 结果 |
|---|---|---|---|
| XMLDB | DB_XMLServer | XMLDB.exe | ✅ |
| Messenger | MessengerServer | MabiMessengerServer.exe | ✅ |
| Authenticator | Authenticator | Authenticator_Console.exe | ✅ |
| Auction | AuctionServer | Auction.exe | ✅ |
| Coordinator | Coordinator64 | Coordinator.exe | ✅ |
| Redis | Redis-x64-3.2.100 | redis-server.exe | ✅ |
| CashShop | publish | MabinogiCashShop.exe | ✅ |
| CH1 | GameServer64_ch1 | GameServer(x64).exe | ✅ |
| HOUSE | GameServer64_house | GameServer(x64).exe | ✅ |
| NpcClient_ch1 | NpcClient_ch1 | ClientD.exe | ✅ |
| NpcClient_ch2 | NpcClient_ch2 | ClientD.exe | ✅ |
| NpcClient_ch3 | NpcClient_ch3 | ClientD.exe | ✅ |
| NpcClient_house | NpcClient_house | ClientD.exe | ✅ |

**13 存在 / 0 缺失。**

### 2.2 其他被引用对象

| 对象 | 状态 |
|---|---|
| `_start_login.ps1`（A 级原件） | ✅ 存在，3,385 B |
| `_bind_affinity.ps1`（A 级原件） | ✅ 存在，6,321 B |
| `Redis-x64-3.2.100\redis.conf` | ✅ |
| `LoginServer64\LoginServer2.exe` | ✅ |
| `_logs`（日志目录） | ✅ 存在 |

### 2.3 编号 bat 的工作目录

| bat | `cd /d` 目标 | 结果 |
|---|---|---|
| 01_数据服_XMLDB | `...\DB_XMLServer` | ✅ |
| 02_消息服_Messenger | `...\MessengerServer` | ✅ |
| 03_认证服_Authenticator | `...\Authenticator` | ✅ |
| 04_登录服_LoginServer | `...\LoginServer64` | ✅ |
| 04b_拍卖行_Auction | `...\AuctionServer` | ✅ |
| 05_协调服_Coordinator | `...\Coordinator64` | ✅ |
| 05b_商城_Redis_CashShop | `...\Redis-x64-3.2.100`、`...\publish` | ✅ ✅ |
| 06_主频道_CH1 | `...\GameServer64_ch1` | ✅ |
| 07_房屋服_HOUSE | `...\GameServer64_house` | ✅ |
| 08_NPC客端_CH1 | `...\NpcClient_ch1` | ✅ |
| 08b_NPC客端_HOUSE | `...\NpcClient_house` | ✅ |
| 08c_NPC客端_CH2 | `...\NpcClient_ch2` | ✅ |
| 08d_NPC客端_CH3 | `...\NpcClient_ch3` | ✅ |
| 93_diag_inner | `...\GameServer64_ch1` | ✅ |
| 99_绑定CPU核心 | `...\Production` | ✅ |
| 91_频道诊断 | `%~dp0`（批处理变量，非路径） | ✅ 不适用 |

**16 个 cd 目标全部有效，0 缺失。**

---

## 三、路径核验

| 检查项 | 结果 |
|---|---|
| 18 个根目录 bat 中 `D:\g22\_newshop` 残留 | **0 处** |
| `_start_all.ps1` 的 `$root` | `D:\G22_CENTER\01_Server\Production` ✅ |
| `_start_all.ps1` 的 `$log` | `...\Production\_logs` ✅ |
| `_start_login.ps1` 的 `$root`/`$log` | 均指向 Production ✅ |
| `_start_login.ps1` 内 `D:\RE_Tools` 残留 | 0（已归一为 `05_Tools\Utilities\RE_Tools`） |
| `09_停止全部服务端.bat` | 按进程名 taskkill 10 个进程，**明确排除 AbioticFactorServer** ✅ |
| `00_一键启动全部.bat` 的调用目标 | `...\Production\_start_all.ps1`，该文件已存在 ✅ |

---

## 四、启动顺序与依赖

与源码注释中记录的实测结论逐条对齐：

| 顺序约束 | 源码依据 | 静态可行性 |
|---|---|---|
| 登录服必须先于协调服 | `[CHG-20261208-002]` 协调服启动即连 21000，连不上直接退出 | ✅ 步骤 1.5 在协调服之前，且带 3 次重试 |
| 拍卖行必须先于协调服 | `[CHG-20261130-046]` 协调服会主动连 11700 | ✅ 步骤 3.5 在前 |
| XMLDB 先稳定再起登录服 | `[CHG-20261208-006]` 工作集稳定判断 | ✅ `_start_login.ps1` 有 300s 稳定等待 |
| 参数必须拼单串 | `[CHG-20261208-003]` PS5.1 数组传参会套引号，登录服卡 11MB 僵尸 | ✅ `$joined = ($argList -join ' ')` |
| 频道服冷启动 8–10 分钟不可杀 | 自检保护壳机制 | ✅ 步骤 9 最多等 900s 再看 21020/11031 |
| NPC 客端按账号三分 | `[CHG-20261206-031]` 消除 51 区域内存溢出 | ✅ ch1/ch2/ch3 三个独立进程 |
| 房客端默认关闭 | `[CHG-20261130-045]` 房屋组 LoadField=false | ✅ `$ENABLE_HOUSE_NPC = $false` |

**未发现顺序倒置或缺失依赖。**

---

## 五、残留风险（静态层面）

| 风险 | 说明 | 影响 |
|---|---|---|
| `说明_手动开服顺序.txt` 缺失 | 仅人工查阅口径，不参与执行 | 无功能影响，但缺一份操作说明 |
| `10_频道进度监视.bat` 缺失 | 辅助监视；且它引用的 `D:\g22\_tools\watch_ch01.ps1` 本机亦不存在 | 无功能影响 |
| 3 项 B 级重建件无哈希背书 | `_start_all.ps1`、`91`、`93` | 尺寸精确吻合但无法证明与原文逐字节相同；如需 100% 确定仍需云端原文 |
| `05_Tools\Scripts\_tools` 整体缺失 | G22-296 记录的更早批次损失，与启动链无关 | 不影响开服；`开服自检.ps1` 等运维脚本不可用 |

---

## 六、验收结论

- 文件齐全：**是**（启动链所需 100% 在位）
- 调用路径正确：**是**（0 处旧路径残留）
- 启动顺序正确：**是**（与 7 条实测变更记录逐条对齐）
- 参数与工作目录正确：**是**
- 引用不存在的脚本：**否**（仅 2 个非执行类辅助件缺失）
- 与现有服务目录结构一致：**是**（13 个服务目录全部实测存在）
- 服务器状态：**保持关闭**，未执行任何脚本

**可以进入实机启动验收，等待用户批准。**
