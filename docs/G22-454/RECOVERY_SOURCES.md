# G22-454｜可恢复原件清单、来源与哈希匹配结果

原则：**同名 + 同 SHA256 才算"可恢复原件"**；同名不同哈希 = "历史版本（备份件）"；字节数与哈希都对不上 = "无法确认来源"。
数据源：`evidence\E11_recover_sources_20bat.tsv`、`E07_prod_vs_repo_hash.tsv`、`E02_prod_bat_inventory.tsv`、`D:\G22_CENTER\07_Deploy\G22-450\evidence\E02/E03`（云索引快照，只复用落盘数据）。

## 1. 结论

- **20 支现役根 BAT：可恢复原件 = 全部可得（100%）**，且首选来源是 Gitea 权威仓库，逐支同哈希。
- **唯一缺失 BAT `10_频道进度监视.bat`：字节级原件 = 不可得（BLOCKED）**；只能得到 176 B（退役版，3 处同哈希）或 178 B（pause 修正版，1 处），与云索引记录的 200 B **均不等长**。
- **生产零写入**：本文件所有来源均只读列举，未复制、未覆盖任何文件。

## 2. 现役 20 支：同哈希副本矩阵

| BAT | 同哈希副本数 | 其中权威副本（Gitea `server_root`） | 其它位置 |
|---|---|---|---|
| 00 / 01 / 02 / 03 / 04 / 04b / 05 / 05b / 06 / 07 / 08 / 08b / 08c / 08d / 91 / 93 / 99（17 支） | 各 **3** | ✅ 各 1 | `07_Deploy\G22-396\_verify\g22-ops-github\server_root\`、`07_Deploy\G22-397\_verify\g22-ops-github\server_root\` |
| `09_停止全部服务端.bat` | **4** | ✅ | 另加 `08_Original_Backups\G22-330_repo_server_root_before\server_root\` |
| `清空日志.bat` | **6** | ✅ | 另加 `03_Project_Memory\_backups\20261130_npchouse_test\bat_pause_fix\`、`08_Original_Backups\G22-330_…\server_root\`、`08_Original_Backups\_origshop\docs_x\server\` |
| `Mabinogi_Server_Port_Rules.bat` | **4** | ✅ | 另加 `08_Original_Backups\G22-330_…\server_root\` |
| **合计** | **65 处**（17×3 + 4 + 6 + 4） | 20/20 | — |

补充同哈希来源（另一独立树）：`D:\g22\_newshop\server` 根 20 支与生产 **20/20 同哈希**（该树是 8 个 Junction 的目标，见 `STARTUP_DEPENDENCY.md` §4）。同哈希但**非独立介质**，不计入副本数。

## 3. 现役 20 支的权威哈希（恢复后必须逐项比对）

| BAT | Bytes | SHA256 |
|---|---|---|
| `00_一键启动全部.bat` | 239 | `1470631CAA260A27D8DE9ECA9CCB3F0A745D08A2947F71A18A3A096ACDA508D7` |
| `01_数据服_XMLDB.bat` | 342 | `3A6A598A43F9B1F38624DCE7D4F6FC52FA14FD52FD6796E634F37FA575D57745` |
| `02_消息服_Messenger.bat` | 368 | `29F8C0E16450F36FF0BCA2478DA049F6078413273891D9E36C9BAAAB6A6AE0EC` |
| `03_认证服_Authenticator.bat` | 367 | `A6BA44547C811A65DE5260269883743BDE99FAE19D85701ED7ABFA20A31C07FD` |
| `04_登录服_LoginServer.bat` | 426 | `A374E5D1F934490298325D6817AC43237F6DCD190E5616D07171902AC3A87633` |
| `04b_拍卖行_Auction.bat` | 479 | `516C38E78053ADCB1B70472EC27C2BC51F56807F053C207A095AA6DDADBE15E0` |
| `05_协调服_Coordinator.bat` | 399 | `85023C1062D3D095B0346DC50E8F726EC004B44C1F62B8D0E79A1542CCD89594` |
| `05b_商城_Redis_CashShop.bat` | 959 | `3821271A2A0CB317A9AA61D5E24DA3545EC55914399C8311A5BF018107963554` |
| `06_主频道_CH1.bat` | 479 | `1521E97C195D53233BC48CED7A8A27A07DC1BD960957E279280AFDB7F743C177` |
| `07_房屋服_HOUSE.bat` | 467 | `A57A80E3DF2E0E38BAC9A8903E72445875CF5C1177F65073B1E0B9100F975F40` |
| `08_NPC客端_CH1.bat` | 337 | `39FA810EC27269A001A940C7B5A6E36BF231F5CBE568D73C1D2D884DBC1109E6` |
| `08b_NPC客端_HOUSE.bat` | 354 | `0BFAB666B5AEBB4467AB5A683FBF87F5EE88A108973C234C5EEE5134279FF002` |
| `08c_NPC客端_CH2.bat` | 348 | `33E96D8E1586B1762C09EBAD7A2A09546D60B9A16B775CE3B538C5263C27A87E` |
| `08d_NPC客端_CH3.bat` | 348 | `9778C3260C5401462E96AA17E6B25A78223BBDF074F6EF4DF3566B6D029932CB` |
| `09_停止全部服务端.bat` | 384 | `D5E4C1760BF5EEB6F8D604E7B23DD395F9DA078ED26C51ECDD3BB13109E2BC22` |
| `91_频道诊断_带控制台日志.bat` | 204 | `7E8128609EFE87A9062ACB9E29F1C4B767068CC0210386C0B522A114B64C6BF8` |
| `93_diag_inner.bat` | 299 | `B4772FFE1980850158AE9A53D08B78E3480F5AC996B3AE9C988FD0706B83A811` |
| `99_绑定CPU核心.bat` | 210 | `A0F6F82CB196FE3151DD12EB99FA6C9DAC2F9BE4758FC8AFB849F293F9812283` |
| `清空日志.bat` | 3,981 | `F62402243C1B326BDD819E089570414EF56B570B317C4C30F807C21FB018093D` |
| `Mabinogi_Server_Port_Rules.bat` | 6,230 | `A6B7CF1D8D332BB702EDEDA778516EB474FC4A706918C37774E6E41A1BDBED65` |

## 4. 后备来源盘点（能否覆盖"整层丢失"）

| 位置 | 内含 bat/cmd | 与现役同哈希支数 | 定性 |
|---|---|---|---|
| `04_Repository\g22-ops\server_root`（Gitea/GitHub 双端） | 20 根 + 子目录 | **20/20** | **首选原件来源**（有 Git 历史、可审计） |
| `01_Server\Server_Backups` | 29 | 部分 | 备份件（含旧版） |
| `08_Original_Backups`（整层） | 66 | 3/20 同哈希 + 退役件 | 历史版本归档（迁移前母本），**不可当现役原件回灌** |
| `07_Deploy\G22-396\_verify` | 31 | 20/20 | 验证副本（同哈希） |
| `07_Deploy\G22-397\_verify` | 31 | 20/20 | 验证副本（同哈希） |
| `03_Project_Memory\_backups` | 42 | 含 `清空日志` 同哈希 | 过程快照 |
| `D:\g22\_newshop\server` | 49（根 20 + 子 29） | 20/20 | 同机另一棵 server 树（Junction 目标），**非独立介质** |
| `D:\天翼云盘\G22_ARCHIVE` | **0** | 0 | 目录内无 bat/cmd（云盘侧未参与本轮） |

## 5. 缺失件 `10_频道进度监视.bat` 的分类判定

| 候选 | Bytes | SHA256 | 与云索引 200 B 是否等长 | 分类 |
|---|---|---|---|---|
| 云索引 12-23 16:01 记录 | 200 | 索引无内容摘要 | — | **无法确认来源**（原件内容不可得） |
| `04_Repository\…\server_root\_deprecated\10_频道进度监视.bat` | 176 | `2B33BFC7C3A421EC71FFFA87506E6E36974ABD93411727CF24741E4566C80E76` | ❌ | **备份件（退役时版本）** |
| `08_Original_Backups\G22-330_repo_server_root_before\server_root\` | 176 | 同上（同哈希） | ❌ | 备份件（同哈希） |
| `08_Original_Backups\pre_migration_configs\` | 176 | 同上（同哈希） | ❌ | 备份件（同哈希） |
| `03_Project_Memory\_backups\20261130_npchouse_test\bat_pause_fix\` | 178 | `F85594D61AC0E9FCFC226FA82CA333B8C78F6135DC04AD85F080C799F0B37469` | ❌ | 备份件（另一版本，含 pause 修正） |

**判定**：
① 原件（200 B）**不可恢复**（无内容摘要、无等长副本）→ `BLOCKED`，不得伪造。
② 该 BAT 属 G22-330 主动退役（`MIGRATED`），生产根与所有根脚本**均无引用** → 恢复需求 **0**。
③ 若强行以 176 B 退役版回填，即"擅自恢复退役件"，属越界，本轮**不做**。

## 6. 恢复动作前置条件（若将来获授权）

1. 目标文件先算哈希 → 与 §3 表比对；不一致则**先停手**（说明现役件已被改写）。
2. 复制前建立独立备份点（如 `08_Original_Backups\G22-45x_before\`），记录改前哈希。
3. 复制后复算哈希，必须与 §3 完全一致。
4. 只还原**本次缺失的那一支**，不做"整目录覆盖"（避免把 12-23 之后的有意修改冲掉）。
5. 全程不启停服务、不执行 BAT；是否生效只能由"实际开服"验证（本轮禁止 → 仍为 NOT TESTED）。
