# 排除清单（G22-249 基线）

审计口径：先"关键词疑似扫描"，再对**全部文件**做真密钥裁决（只认真实口令/密钥字面量；属性赋值、`reader.GetString()`、`<REDACTED>` 占位一律判误报）。最后对已入仓的全部文件再做一次**整仓复扫**，命中即剔除。

最终纳入 **1251** 个文件 / 4426.7 KB；排除 **84** 个。

## 一、含真实凭据，未纳入

| 源文件（相对 D:\g22） | 字节 | 命中（值已屏蔽） |
| --- | --- | --- |
| `_newshop\server\架设.txt` | 1738 | SQL sa口令明文 |
| `_newshop\server\NpcClient_ch1\NPCAccount.xml` | 241 | sa口令明文 |
| `_newshop\server\NpcClient_ch1\NPCClient.xml` | 6221 | SQL sa口令明文 |
| `_newshop\server\wwwroot\web\App_Code\GuestBookTypes.cs` | 14651 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_newshop\server\wwwroot\web\Chronicle\chronicle.aspx` | 2967 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_newshop\server\wwwroot\web\Chronicle\ranking.aspx` | 4300 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_newshop\server\wwwroot\web\dl.ashx` | 18437 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_newshop\server\wwwroot\web\dungeonboard\dungeonboard.aspx.cs` | 5787 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_newshop\server\wwwroot\web\gm\default.aspx` | 166924 | 第三方密钥:g22-gm… |
| `_newshop\server\wwwroot\web\gm\dl.aspx` | 25926 | sa口令明文; 连接串口令:<REDACTED>; sa账号; 第三方密钥:g22-dl… |
| `_newshop\server\wwwroot\web\gm\dlzip.aspx` | 6036 | sa口令明文; 连接串口令:<REDACTED>; sa账号; 第三方密钥:g22-dl… |
| `_newshop\server\wwwroot\web\gm\RechargeAdmin.aspx.cs` | 21152 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_newshop\server\wwwroot\web\guild\Web.config` | 2316 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_newshop\server\wwwroot\web\Rank\web.config` | 597 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_newshop\server\wwwroot\web\Register\Web.config` | 2848 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_newshop\server\wwwroot\web\web.config` | 7025 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_newshop\server\wwwroot\web\webshop\recharge\PayNotify.aspx.cs` | 4726 | 第三方密钥:g22pay… |
| `_newshop\server\wwwroot\web\webshop\recharge\QuickConfirm.aspx.cs` | 8988 | 第三方密钥:g22qc-… |
| `_newshop\server\wwwroot\web\webshop\shop\PaymentConfirm.aspx.cs` | 15236 | 连接串口令:<REDACTED> |
| `_newshop\server\wwwroot\web\webshop\Web.config` | 626 | sa口令明文; 连接串口令:<REDACTED>; 连接串口令:<REDACTED>; sa账号 |
| `_newshop\server\wwwroot\web\youyou\Web.config` | 501 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_append_034.py` | 2378 | sa口令明文 |
| `_tools\_check_134.py` | 836 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_clean_zztest_20261203.ps1` | 1039 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_del5_backup_20261203.ps1` | 1473 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_del5_run_20261203.ps1` | 1989 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_diag_charitems.py` | 1535 | sa口令明文 |
| `_tools\_diag_itemtables.py` | 749 | sa口令明文 |
| `_tools\_diag_pocket.py` | 1280 | sa口令明文 |
| `_tools\_diag_pocket8.py` | 970 | sa口令明文 |
| `_tools\_diag_shape.py` | 798 | sa口令明文 |
| `_tools\_dump_shop.ps1` | 1448 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_dump_webshop.ps1` | 818 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_find_facehair.py` | 480 | sa口令明文 |
| `_tools\_g22_ex10.ps1` | 1253 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_g22_ex12.ps1` | 1219 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_g22_ex7.ps1` | 1027 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_g22_ex8.ps1` | 1981 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_make_npc_split.py` | 1484 | sa口令明文 |
| `_tools\_map_card.py` | 1599 | sa口令明文 |
| `_tools\_map_card2.py` | 1565 | sa口令明文 |
| `_tools\_pet_db_stat.py` | 777 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_pet_groups.py` | 2428 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_pet_trim_cand.py` | 1814 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_boxes.ps1` | 1493 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_card_20261203.ps1` | 1328 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_card10_20261203.ps1` | 1269 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_card11_20261203.ps1` | 1080 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_card2_20261203.ps1` | 1550 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_card3_20261203.ps1` | 632 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_card4_20261203.ps1` | 1436 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_card5_20261203.ps1` | 765 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_card6_20261203.ps1` | 917 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_card7_20261203.ps1` | 950 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_card8_20261203.ps1` | 1401 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_card9_20261203.ps1` | 907 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_orders.ps1` | 1183 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_otherdb.ps1` | 802 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_shop_schema.ps1` | 572 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_today_accounts_20261203.ps1` | 898 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_q_weiwei_20261203.ps1` | 940 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_send_mail_official4.ps1` | 2877 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_send_test_mail.ps1` | 3391 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_send_test_mail.py` | 3612 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_test_register_card_20261203.ps1` | 1745 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\_verify_clean_1283_20261203.ps1` | 2163 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\开服自检.ps1` | 7488 | sa口令明文 |
| `_tools\账号首注送20000点券_20261203.ps1` | 1367 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\backup_db.ps1` | 5883 | sa口令明文 |
| `_tools\db_index_maintenance.ps1` | 3429 | sa口令明文 |
| `_tools\elev3.ps1` | 1236 | sa口令明文 | SQL sa口令明文 |
| `_tools\elev4.ps1` | 1117 | sa口令明文 |
| `_tools\fill_chronicle_info_20261201.ps1` | 5717 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\g22_db_backup.ps1` | 5175 | sa口令明文; 连接串口令:<REDACTED>; sa账号 |
| `_tools\g22_preflight_check.ps1` | 2587 | sa口令明文 |
| `_tools\launcher_signing\发布启动器.ps1` | 9924 | sa口令明文 |
| `_tools\mem_sample.ps1` | 3550 | sa口令明文 |
| `_tools\migrate_db.ps1` | 2257 | sa口令明文 |
| `_tools\migrate_db2.ps1` | 3146 | sa口令明文 |
| `_tools\migrate_db3.ps1` | 3647 | sa口令明文 |
| `_tools\repair_iis_newshop.ps1` | 2522 | sa口令明文 |
| `简易教程.txt` | 4364 | SQL sa口令明文 |
| `g22_sql2022_named.ps1` | 969 | SQL sa口令明文 | 字面量:SAPWD参数已屏蔽 | 字面量:PWD=<REDACTED> |
| `g22_sql2022.ps1` | 927 | SQL sa口令明文 | 字面量:SAPWD参数已屏蔽 | 字面量:PWD=<REDACTED> |

## 二、整类排除

| 类别 | 范围 | 原因 |
| --- | --- | --- |
| 数据库文件 | `*.mdf / *.ldf / sqlbak* / _db*` | 运行数据库，二进制且含玩家账号数据 |
| 运行数据 XML | `**\data\**（61,185 个，约 2,787 MB）` | itemdb/race/monster/skill 等游戏数据表，属"内容"而非"代码"，且体积超限 |
| 二进制资源 | `*.pack / *.dll / *.exe / *.png / *.dds …` | 大型资源与成品，单文件远超 5MB；pack 走签名分发链路而非 Git |
| 备份与隔离 | `*.bak_* / *.restored* / _backups / _quarantine / _bak / _snapshots` | 备份与隔离件，无版本管理价值 |
| 日志 | `*.log / ErrorLogs / logs / UserNofify-Log.txt（5.8MB）` | 运行日志 |
| 启动器私钥 | `_tools\launcher_signing\priv.xml` | RSA 私钥，绝不能入库 |
| 第三方 SDK / 一次性抽取件 | `_tools\dotnet-sdk / _rarcheck / _pkx / _modified / _petrebirth_backup` | 第三方产物与临时解包 |
| 成品安装包 | `*.zip / *.rar / G22登录器.zip / 客户端data补丁.rar` | 二进制发布物 |
| 客户端运行日志 | `NpcClient_*\000_*.txt 等` | NPC 客户端日志 |

## 三、含凭据但已脱敏入库的例外（2 个）

`dl.ashx`（客户端更新分发入口）与根 `web.config`（连接串汇总）承载关键逻辑，原始文件不入库；`templates/` 下放脱敏副本，所有口令/账号/密钥替换为 `<REDACTED>`，入库前用同一套正则复扫确认零命中。**模板不可部署**，只用于读懂结构与 diff。

## 四、待决（下一步，不在本轮范围）

1. `_tools` 下数十个维护/查询/诊断脚本含 `sa` 口令明文（`_q_*.ps1`、`_diag_*.py`、`backup_db.ps1`、`db_index_maintenance.ps1`、`g22_db_backup.ps1`、`migrate_db*.ps1`、`开服自检.ps1`、`mem_sample.ps1`、`g22_preflight_check.ps1`、`repair_iis_newshop.ps1` 等），其中 `db_index_maintenance.ps1`、`g22_db_backup.ps1` 是计划任务的实际执行体。要入库需先把连接串改为读取库外统一配置（如 `_tools\db.conf`，该文件本身不入库），属独立改造任务。
2. 各子站点 `Web.config`（`webshop` / `guild` / `Register` / `Rank` / `youyou`）与 `Chronicle\*.aspx`、`gm\*.aspx` 同理，建议后续统一走配置外置 + 占位符化。
3. `gm\default.aspx`、`gm\dl.aspx`、`gm\dlzip.aspx`、`webshop\recharge\PayNotify.aspx.cs`、`QuickConfirm.aspx.cs` 内含第三方 token（`g22-gm…` / `g22-dl…` / `g22pay…` / `g22qc-…`），建议改成读 `appSettings` 后再入库。
4. `config\npcclient_ch1\NPCAccount.xml` / `NPCClient.xml`、`root\简易教程.txt`、`server_root\架设.txt`、`root\g22_sql2022*.ps1`、`tools\elev3.ps1`、`tools\launcher_signing\发布启动器.ps1` 因含 sa 口令/SAPWD 字面量被剔除；`config\` 下的 NPCClient 配置若要在库内保留，需先改写为 `%G22_DB_PWD%` 占位并同步改生产读取方式（本轮不做）。

