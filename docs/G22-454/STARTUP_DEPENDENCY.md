# G22-454｜启动依赖关系与功能影响表

事实源：`Production\_start_all.ps1`（6,202 B）、`_start_login.ps1`（3,385 B）、`_bind_affinity.ps1`（6,321 B）、`00_一键启动全部.bat`（239 B）全文见 `evidence\E05_root_script_contents.txt`；被调 EXE 存在性见 `evidence\E06_entry_exe_check.tsv`；端口来自脚本内 `netstat`/等待逻辑。

## 1. 依赖图（实际执行顺序）

```
[00_一键启动全部.bat]
   └─ powershell -NoProfile -ExecutionPolicy Bypass -File _start_all.ps1
        │  (1) XMLDB.exe                          :13001
        │  (2) _start_login.ps1 ─ LoginServer2.exe :21000  (独立窗口; 最多 3 次重试; 须早于协调服)
        │  (3) MabiMessengerServer.exe             :8002
        │  (4) Authenticator_Console.exe           :15001
        │  (5) Auction.exe                         :11700  (须早于协调服/频道服)
        │  (6) Coordinator.exe                     :11110
        │  (7) redis-server.exe :8379 + MabinogiCashShop.exe :7189
        │  (8) GameServer(x64).exe  CH1            :21020 / :11022
        │  (9) GameServer(x64).exe  HOUSE          :11031 / :11033
        │  (10) 等 21020 & 11031 → ClientD.exe ×3   (ch1 / ch2 / ch3, 间隔 6s)
        └  (11) _bind_affinity.ps1  按端口重绑核  →  端口总览
```

关键前置（脚本注释中的历史修正，全部已在位，无需重建）：

- **登录服必须先于协调服**：否则协调服连接失败直接退出（`CHG-20261130-046`）。
- **拍卖行必须先于协调服**：协调服启动即主动连 `11700`，拍卖行未起则协调服自杀并导致频道服全退。
- **`_start_login.ps1` 必须 UTF-8 with BOM**；`-WindowStyle Hidden` + 重定向会让登录服卡死，现改为**可见控制台**（`CHG-20261210-005`）。
- **`setting:"file://…"` 必须作为单串传参**（数组传参会把参数拆坏）。
- HOUSE 的 NPC 客端由开关 `$ENABLE_HOUSE_NPC` 控制，当前 **$false（默认不启）**。

## 2. 端口占用表

| 端口 | 进程 | 缺失影响 |
|---|---|---|
| 13001 | XMLDB | 登录服首访库被拖住 → 21000 不开 → 全线不可登录 |
| 8002 | MabiMessengerServer | 消息/好友链异常 |
| 15001 | Authenticator_Console | 认证失败 |
| 21000 | LoginServer2 | 无法登录（NPC 客端也失去连接对象） |
| 11700 | Auction | 协调服启动失败 |
| 11110 | Coordinator | 频道服无法注册，CH1/HOUSE 退出 |
| 8379 | redis-server | 商城缓存缺失 |
| 7189 | MabinogiCashShop | 商城/充值页不可用（不影响开服） |
| 21020 / 11022 | GameServer CH1 | 无主线频道（能登录不能进） |
| 11031 / 11033 | GameServer HOUSE | 房屋频道不可用 |

## 3. 逐项影响矩阵

| BAT | 优先级 | 直接失败面 | 缺了之后的连锁反应 | 现在是否在位 |
|---|---|---|---|---|
| `00_一键启动全部.bat` | P0 阻断启动 | 无统一入口 | 只能手工按序点 01→08d，顺序易错 | ✅ 239 B |
| `01_数据服_XMLDB.bat` | P0 阻断启动 | 13001 | 登录服卡住 → 21000 不开 | ✅ 342 B |
| `02_消息服_Messenger.bat` | P0 阻断启动 | 8002 | 登录后消息异常 | ✅ 368 B |
| `03_认证服_Authenticator.bat` | P1 影响登录 | 15001 | 认证流程失败 | ✅ 367 B |
| `04_登录服_LoginServer.bat` | P1 影响登录 | 21000 | 无法登录 | ✅ 426 B |
| `04b_拍卖行_Auction.bat` | P0（协调服前置） | 11700 | 协调服退出 → CH1/HOUSE 全退 | ✅ 479 B |
| `05_协调服_Coordinator.bat` | P0 阻断启动 | 11110 | 频道服无法注册 | ✅ 399 B |
| `05b_商城_Redis_CashShop.bat` | P3 | 8379 / 7189 | 商城页、充值推送不可用 | ✅ 959 B（**第 25 行文案有误**，见 FIX-1） |
| `06_主频道_CH1.bat` | P0 阻断启动 | 21020 / 11022 | 无主线频道 | ✅ 479 B |
| `07_房屋服_HOUSE.bat` | P2 影响游戏功能 | 11031 / 11033 | 房屋频道不可用 | ✅ 467 B |
| `08_NPC客端_CH1.bat` | P2 影响游戏功能 | — | ch1 场景 NPC 行为缺失 | ✅ 337 B |
| `08b_NPC客端_HOUSE.bat` | P3 默认不启 | — | 无影响（开关关闭） | ✅ 354 B |
| `08c_NPC客端_CH2.bat` | P2 影响游戏功能 | — | ch2 场景 NPC 行为缺失 | ✅ 348 B |
| `08d_NPC客端_CH3.bat` | P2 影响游戏功能 | — | ch3 场景 NPC 行为缺失；**且依赖 Junction 资源** | ✅ 348 B |
| `09_停止全部服务端.bat` | P1 运维 | — | 无法正常停服，需手工 taskkill | ✅ 384 B |
| `91_频道诊断_带控制台日志.bat` | P3 工具 | — | 失去前台诊断能力；**误运行会在关闭窗口时停掉 CH1** | ✅ 204 B |
| `93_diag_inner.bat` | P3 工具 | — | 同上（被 91 调用） | ✅ 299 B |
| `99_绑定CPU核心.bat` | P3 | — | 无法按端口重绑核（性能影响） | ✅ 210 B |
| `清空日志.bat` | P3 危险 | — | 无影响；**存在误双击删日志风险** | ✅ 3,981 B |
| `Mabinogi_Server_Port_Rules.bat` | P3 危险 | — | 无影响；**重复运行会追加 30 条防火墙规则** | ✅ 6,230 B |
| `10_频道进度监视.bat` | P9 无影响 | — | 该监控已由其它链承担，生产根无引用 | ❌ 缺失（已退役） |

## 4. Junction 依赖（生产非自持部分）

| Junction | 目标 | 现状 | 断链后果 |
|---|---|---|---|
| `NpcClient_ch3\BlackCipher` | `D:\g22\_newshop\server\NpcClient_ch1\BlackCipher` | 可达 | NPC ch3 客端资源缺失 → 起不来 |
| `NpcClient_ch3\ChinaIA` | `…\NpcClient_ch1\ChinaIA` | 可达 | 同上 |
| `NpcClient_ch3\package` | `…\NpcClient_ch1\package` | 可达 | 同上 |
| `NpcClient_ch3\System` | `…\NpcClient_ch1\System` | 可达 | 同上 |
| `wwwroot\web\img` | `…\wwwroot\web\book\img` | 可达 | 网页图片 404 |
| `wwwroot\web\Launcher` | `…\_master\Launcher` | 可达 | 启动器自更新断 |
| `wwwroot\web\updates` | `…\_master\updates` | 可达 | **客户端在线更新全断** |
| `wwwroot\web\book\china` | `…\wwwroot\web\china` | 可达 | 中国区页面 404 |

外部树只读核对：顶层 71 项、49 支 BAT、`.cmd` 0；**根 20 支与生产 20/20 同哈希**。故当前不构成缺口，但属**单点依赖**（生产目录不含这些内容的实体副本）。

## 5. 结论

- 启动链**静态完整**：入口、脚本、10 个 EXE、11 个端口、前置顺序全部在位且与仓库同哈希。
- **"能启动 / 能登录 / 能游玩" = NOT TESTED**：采集时进程 0、端口全 CLOSED（`E12`），任务卡禁止启停，不得据此写 PASS。
- 唯一"缺失 BAT"是已退役件 `10_频道进度监视.bat`，**无影响**；其云索引原件（200 B）字节不可得。
