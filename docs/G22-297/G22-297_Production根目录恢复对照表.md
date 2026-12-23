# G22-297 Production 根目录恢复对照表

云端基准：天翼云盘索引 `syncComplete.db`（索引时间 2026-12-23 16:01），`/01_Server/Production/` 一层共 **47** 项。

| # | 文件名 | 云端大小 | 当前大小 | 级别 | 状态 | 来源 / 说明 |
|---|---|---|---|---|---|---|
| 1 | `00_一键启动全部.bat` | 239 | 239 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\00_一键启动全部.bat |
| 2 | `01_数据服_XMLDB.bat` | 342 | 342 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\01_数据服_XMLDB.bat |
| 3 | `02_消息服_Messenger.bat` | 368 | 368 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\02_消息服_Messenger.bat |
| 4 | `03_认证服_Authenticator.bat` | 367 | 367 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\03_认证服_Authenticator.bat |
| 5 | `04_登录服_LoginServer.bat` | 426 | 426 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\04_登录服_LoginServer.bat |
| 6 | `04b_拍卖行_Auction.bat` | 479 | 479 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\04b_拍卖行_Auction.bat |
| 7 | `05_协调服_Coordinator.bat` | 399 | 399 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\05_协调服_Coordinator.bat |
| 8 | `05b_商城_Redis_CashShop.bat` | 959 | 959 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\05b_商城_Redis_CashShop.bat |
| 9 | `06_主频道_CH1.bat` | 479 | 479 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\06_主频道_CH1.bat |
| 10 | `07_房屋服_HOUSE.bat` | 467 | 467 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\07_房屋服_HOUSE.bat |
| 11 | `08_NPC客端_CH1.bat` | 337 | 337 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\08_NPC客端_CH1.bat |
| 12 | `08b_NPC客端_HOUSE.bat` | 354 | 354 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\08b_NPC客端_HOUSE.bat |
| 13 | `08c_NPC客端_CH2.bat` | 348 | 348 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\08c_NPC客端_CH2.bat |
| 14 | `08d_NPC客端_CH3.bat` | 348 | 348 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\08d_NPC客端_CH3.bat |
| 15 | `09_停止全部服务端.bat` | 384 | 384 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\09_停止全部服务端.bat |
| 16 | `10_频道进度监视.bat` | 200 |  | C-待云端取回 | 未恢复 | 路径替换后 176→200 不成立，内容在迁移后被实质改动；本机无 200B 版本 |
| 17 | `2017.07.12GM命令整理.txt` | 11583 | 11583 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\2017.07.12GM命令整理.txt |
| 18 | `91_频道诊断_带控制台日志.bat` | 204 |  | C-待云端取回 | 未恢复 | 同上，176 vs 204，差 28B 无法由路径替换解释 |
| 19 | `93_diag_inner.bat` | 299 |  | C-待云端取回 | 未恢复 | 路径替换后 243 vs 299，差 56B 无法解释 |
| 20 | `99_绑定CPU核心.bat` | 210 | 210 | B-路径重建（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\99_绑定CPU核心.bat |
| 21 | `_bind_affinity.ps1` | 6321 | 6321 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\_bind_affinity.ps1 |
| 22 | `_bind_affinity.ps1.bak_npcsplit_20261206_2110` | 2752 |  | C-待云端取回 | 未恢复 | 本机无副本 |
| 23 | `_start_all.ps1` | 6202 |  | C-待云端取回 | 未恢复 | 路径替换后 6146 vs 6202，差 56B；为核心启动链入口，必须取原文 |
| 24 | `_start_all.ps1.bak_20261208_login_first` | 5255 |  | C-待云端取回 | 未恢复 | 本机无副本 |
| 25 | `_start_all.ps1.bak_npcsplit_20261206_2110` | 4686 |  | C-待云端取回 | 未恢复 | 本机无副本 |
| 26 | `_start_login.ps1` | 3385 |  | C-待云端取回 | 未恢复 | 台帐登记 14:41 版 SHA e8e2b768…/3385B；旧版替换后仅 3327B，缺 58B（14:41 补丁内容） |
| 27 | `item60010031.mint` | 2120 | 2120 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\_migration\_tmp\g281\item60010031.mint |
| 28 | `Mabinogi_Server_Port_Rules.bat` | 6230 | 6230 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\Mabinogi_Server_Port_Rules.bat |
| 29 | `publish.zip` | 84666394 |  | C-待云端取回 | 未恢复 | 84.6MB 打包快照，本机无副本（publish 目录仍在） |
| 30 | `RCClient.reg` | 1028 | 1028 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\RCClient.reg |
| 31 | `RCServer.reg` | 1002 | 1002 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\RCServer.reg |
| 32 | `Redis-x64-3.2.100.zip` | 5051433 |  | C-待云端取回 | 未恢复 | 本机无副本（子目录 Redis-x64-3.2.100 目录仍在，可重新打包） |
| 33 | `SQL 代理脚本.sql` | 5277 | 5277 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\SQL 代理脚本.sql |
| 34 | `sqlbak最后备份.zip` | 37561018 |  | C-待云端取回 | 未恢复 | 本机无副本 |
| 35 | `sqlbak空数据库.zip` | 16534444 |  | C-待云端取回 | 未恢复 | 本机无副本 |
| 36 | `webshop` | 6414336 |  | C-待云端取回 | 未恢复 | 6.4MB 单文件打包件，本机无同尺寸副本（wwwroot\web\webshop 目录仍在） |
| 37 | `wwwroot.zip` | 61922171 |  | C-待云端取回 | 未恢复 | 61.9MB 打包快照，本机无副本 |
| 38 | `wwwroot1.zip` | 62188557 |  | C-待云端取回 | 未恢复 | 62.2MB 打包快照，本机无副本 |
| 39 | `充值系统源码.zip` | 5777642 |  | C-待云端取回 | 未恢复 | 本机无副本（充值系统源码 目录仍在） |
| 40 | `商城教程.txt` | 435 | 435 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\商城教程.txt |
| 41 | `排行榜服务器代码.zip` | 14208228 |  | C-待云端取回 | 未恢复 | 本机无副本（排行榜服务器代码 目录仍在） |
| 42 | `新版登录器和源码 仿官方样式.zip` | 26204968 |  | C-待云端取回 | 未恢复 | 本机无副本（同名目录仍在） |
| 43 | `架设.txt` | 1738 | 1738 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\08_Original_Backups\_origshop\docs_x\server\架设.txt |
| 44 | `清空日志.bat` | 3981 | 3981 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\清空日志.bat |
| 45 | `点卷.txt` | 172 | 172 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\点卷.txt |
| 46 | `物品-刷物用快速GM命令.txt` | 971297 | 971297 | A-原件（尺寸与云端索引一致） | 已恢复 | D:\G22_CENTER\04_Repository\g22-ops\server_root\物品-刷物用快速GM命令.txt |
| 47 | `说明_手动开服顺序.txt` | 3059 |  | C-待云端取回 | 未恢复 | 替换后 3035 vs 3059，差 24B 无法解释 |

## 统计

- 已恢复：**28** 项（A 原件 13 + B 路径重建 15），尺寸与云端索引**逐项一致**
- 未恢复：**19** 项（C 待云端），其中 **6** 项属"内容被改过、路径替换无法解释"，**13** 项本机无任何副本
- 36 个子目录：**0 变动**（文件数 264,820 前后一致）