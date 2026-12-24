# 排除在版本管理之外的文件清单（G22-250）

> 本清单记录**为什么某个仍在生产使用的文件不能被纳入 Git**，以及它的当前保管方式。
> 新增排除项必须在此登记，不得静默排除。

## A. 程序不支持外部凭据引用（改则不可运行）

| 文件 | 内容性质 | 排除原因 | 保管方式 |
| --- | --- | --- | --- |
| `_newshop\server\NpcClient_ch1\NPCClient.xml` | NPC 机器人账号 `npc001` 的游戏登录口令 | NPCClient.exe 按固定文件名直接解析，无 include/env/凭据提供者机制；改成外部引用会启动失败 | 生产原样保留；口令已登记进 DPAPI 凭据库 `NpcAccountPassword` 备查 |
| `_newshop\server\NpcClient_ch2\NPCClient.xml` | 同上 | 同上 | 同上 |
| `_newshop\server\NpcClient_ch3\NPCClient.xml` | 同上 | 同上 | 同上 |
| `_newshop\server\NpcClient_house\NPCClient.xml` | 同上 | 同上 | 同上 |
| `_newshop\server\NPCAccount.xml` | 同上（NPC 账号口令） | 同上 | 同上 |

> 注意：`<password>` 是**游戏登录口令**，不是数据库口令。不属"数据库凭据外置"范畴。

## B. 本身就是改密/修复工具（内容即两套口令）

| 文件 | 排除原因 |
| --- | --- |
| `_tools\elev3.ps1` | 改密工具，正文以"旧口令→新口令"形式持有明文，外置后失去用途 |
| `_tools\elev4.ps1` | 同上 |
| `_tools\repair_iis_newshop.ps1` | IIS 修复工具，内含新旧两套口令对照 |

保管：生产原样保留；不进 Git；如需使用请人工临时输入口令。

## C. 一次性安装器 / 与运行无关

| 文件 | 排除原因 |
| --- | --- |
| `g22_sql2022.ps1` / `g22_sql2022_named.ps1` | SQL Server 2022 一次性安装脚本，含安装期 SAPWD 与机器绑定路径，重跑会改变实例状态 |
| `_tools` 下 15 个 `.py` 诊断脚本 | Python 侧需独立的 DPAPI 通道（ctypes 调 CryptUnprotectData）才能读凭据库，改造收益低；本轮未做，仍排除 |
| `简易教程.txt` / `架设.txt` / `架设和修改\架设.txt` | 一次性文档，含示例口令，不属代码 |

## D. 服务端组件私有配置（不在 g22-ops 白名单内，仅登记）

`Authenticator\Config.xml`、`DB_XMLServer\Config.xml`、`MessengerServer\MabiMessengerServer.exe.config`、`Redis-x64-3.2.100\*.conf`、`publish\appsettings.json`、`排行榜服务器代码\...\appsettings.json`、`CashShopRealCoupon\appsettings.json`、`__DumpEventLog\DumpEventLog.ini` 等——
这些是各服务端组件自己的配置，多数由组件私有解析器读取，且不属于本仓库管理范围（`server_root` 仅收录列入白名单的项）。本轮**只登记不改**。

## E. 历史备份/审计目录（不在改造范围）

`_origshop`、`_audit`、`_g20ref`、`_backup*`、`_restore_wwwroot`、`_tmp_dl.aspx*` 等历史快照仍含明文口令，属历史证据，不删不改不入库。

## F. 永不入库的"活"文件（哪怕已外置）

- `D:\g22\_secrets\g22.secrets.json`（DPAPI 密文 + 口令本体）
- `wwwroot/web/**/secrets/*.config`（生成物，含真实口令）
- 任何 `*.pfx` / `*.snk` / `私钥` / `Windows 凭据` 导出物

## G. 已知但仍存在明文的文件（用户明确不修）

- `PaymentConfirm.aspx.cs` 第 42 行的 `password=123456` 只是**脱敏显示用的过期字面量**，不参与连接；本轮已改为正则遮蔽，不再出现该字符串。
- 历史文档类（`架设.txt` 等）中的示例口令属文档内容，按"用户不吹毛求疵"口径保留。

## H. G22-316 审计大件（体积超限，按 §51.4 不入库）

- `06_Documentation\G22-316\_work\ops.csv`：20.4 MB（133,700 行道具/货币操作抽取）。入库版本已改存生成脚本 `_work\scan_ops.ps1`，可原样重跑复现；同目录 `rule_hits2/3.csv`、`removeitem_singlearg.csv`、`deepcheck\*.csv` 已入库。