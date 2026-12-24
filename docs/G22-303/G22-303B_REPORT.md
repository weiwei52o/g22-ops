# G22-303B 报告：运维工具恢复、新手接待员更名「莱恩」、正式环境验收前置

- 日期：2026-12-24
- 任务书：G22-303 后续部分（同编号 12-23 批次的 `G22-303_REPORT.md` 为点券礼箱+禁用内存采样，保留不动）
- 执行环境：DESKTOP-IAI62H7（Windows，`client:582478:4316053213289242`），正式环境 `D:\G22_CENTER`
- 服务端状态：**全程未启停**（CH1 PID 13536，2026-12-24 09:19:02 起，21020/11022 LISTENING；Auction 304 / LoginServer2 2096 / Coordinator 11064 均在位）
- 台账：`CHG-20261224-004`（运维恢复）、`CHG-20261224-005`（改名）、`TODO-20261224-003` 完成、`TODO-20261224-005` 新建

---

## 一、阶段一：恢复 `D:\G22_CENTER\05_Tools\Scripts\_tools`（已完成）

### 1.1 恢复前状态

| 项 | 事实 |
| --- | --- |
| `05_Tools` 内容 | 仅 `Utilities`（2,281 文件 / 4,985.60 MB，LastWriteTime 2026-12-23 21:05） |
| `05_Tools\Scripts` | `Test-Path` = **False**（整棵目录不存在） |
| 5 个计划任务失败 | `G22_数据库每日备份` 12-24 04:00 `0xFFFD0000`；`G22_每日维护` 05:00 `0xFFFD0000`；`G22_SPACE_MAINT` 04:30 `0xFFFD0000`；`G22_数据库索引维护` 最后成功 12-20 03:30（`0x00000000`）；`G22_内存采样` Disabled |
| 任务动作（账户 `S-1-5-21-...-1002`） | 均指向 `D:\G22_CENTER\05_Tools\Scripts\_tools\{backup_db,daily_maintenance,space_maint,db_index_maintenance,mem_sample}.ps1` |

根因（E1）：任务动作指向的脚本文件不存在 → `powershell -File` 找不到文件 → 非 0 退出（`0xFFFD0000`）。

### 1.2 恢复源比对

| 源 | 内容 | 结论 |
| --- | --- | --- |
| `04_Repository\g22-ops\tools\` | 1,117 文件 + 4 子目录 | 5 个任务脚本齐全；与 08 备份 6 个共同文件**逐字节一致** |
| `08_Original_Backups\pre_migration_configs\G22-278\G22_CENTER\05_Tools\Scripts\_tools\` | 11 文件 | 唯一有 `run_backup.cmd` 的源 |

### 1.3 实际恢复的 12 个文件（约 66 KB）

| 文件 | 字节 | SHA256 |
| --- | --- | --- |
| `backup_db.ps1` | 6,308 | `212268aeeaf17fecc20d26810df2fbe4191bf0ebbd6c4e753fb178c6e54da40b` |
| `daily_maintenance.ps1` | 3,456 | `347f533b99a2b3e901aa9320f483280e840eeefe40f2159120faa9431e2a9328` |
| `space_maint.ps1` | 8,528 | `aafcf4e7868310411e3e769b4a13b251a022d36ec7d7afb2b82f6a0aad52ce4b` |
| `db_index_maintenance.ps1` | 3,888 | `edf8edb67729475f033d4c303aec16b7613a6924ec9928f161eb5c912e98144f` |
| `mem_sample.ps1` | 3,952 | `5b7460316f8d56955de1fd9c13925ee2050eff146ca60c6d1f9e7af48970b9e7` |
| `g22_secrets.ps1` | 4,143 | `0e8904e09e5e4c3527adc1f398961563a449b361603660af52788c49fc3756c1` |
| `server_health.ps1` | 6,015 | `807f40810017886445c083d8beec72f6081ccc23c4a4ea51528afdfbe4d7abad` |
| `run_backup.cmd` | 252 | `50c545e073e895167bb1a0465c5e0d2c21f97be434c47403c86bb81c2b3bcdbf` |
| `g22_db_backup.ps1` | 5,577 | 源同仓库（与 08 一致） |
| `开服自检.ps1` | 7,888 | 源同仓库（与 08 一致） |
| `g22_preflight_check.ps1` | 2,989 | 源同仓库（与 08 一致） |
| `g22_secrets_admin.ps1` | 14,375 | 源同仓库（与 08 一致） |

### 1.4 校验

- **AST 语法校验**：`[System.Management.Automation.Language.Parser]::ParseFile()` 对 7 个 ps1 全部 **0 错误**（零执行）。
- **哈希**：每个恢复文件 SHA256 与源一致（同源复制，未改内容）。
- **未执行任何脚本**（SQL 备份/删除类仍属 A3）；未手动触发任何计划任务；未修改任务定义。
- **未复制**仓库 1,100+ 一次性历史脚本（历史归档类，仓库留存即可，§53.1）。

### 1.5 遗留问题（需用户拍板，本轮**未**处理）

4 个脚本内部仍写死旧路径，而 `D:\g22` 现存只有 `_attach/_db/_dump/_newshop/_tmp_db/AGENTS.md`：

| 脚本 | 旧路径引用数 | 典型路径 |
| --- | --- | --- |
| `backup_db.ps1` | 5 | `D:\g22\_backups\db`、`D:\g22\_tools\g22_secrets.ps1`、`D:\Tools\7-Zip\7z.exe` |
| `daily_maintenance.ps1` | 7 | `D:\g22\_newshop\server`、`D:\g22\_logs`、`D:\g22\_tools\health` |
| `db_index_maintenance.ps1` | 3 | `D:\g22\_tools\health` |
| `mem_sample.ps1` | 4 | `D:\g22\_tools\health` |
| `server_health.ps1` | 3 | 同上 |
| `space_maint.ps1` | **0** | 已是新路径 `D:\G22_CENTER` |

→ "文件找不到"错误**已解除**，但执行到写日志/取凭据/压缩环节仍会失败。两条合规路径（需授权）：

- **方案 A（不改脚本）**：建 `D:\g22\_tools`、`D:\g22\_backups`、`D:\g22\_logs` 三个 junction 指向现役目录，零逻辑改动。
- **方案 B（改脚本）**：按 §52 路径表做 4 个脚本共 22 处路径归一，属 A2 逐项授权。

---

## 二、阶段二：新手接待员名称改「莱恩」（已完成，待重启生效）

### 2.1 名称控制链取证（E1）

```
NPC.xml  <npc name="_xinshou" feature="gfDramaIria">   ← 无 localname、无 title/desc 显示字段
   →  NpcInfo.xml  ID=7303  LocalName = "_LT[xml.npcinfo.10047]"
        →  npcinfo.china.txt  第 10047 行「骑士团执事」
```

- `_xinshou` 块完整核对：`base race=10001 title=0`、`pos region=1 x=13240 y=38398 dir=0`、`scale 1.2/0.8/0.8/0.8`、`face 3964/15/316/118/101`、`hair 3039/673900`、6 件装备；**无名称覆盖字段** → 7303 是唯一控制点。
- 客户端侧只有文本表：`02_Client\Client\data\local\xml\npcinfo.china.txt`（71,648 B），`470_SQ.pack` 内同名条目（71,648 B）与 data 版逐字节一致；**客户端没有 NPC 名称定义表**，名称由服务端下发。

### 2.2 方案选择：用官方字面量先例，绕开 pack 等长补丁

文本表 `10047 = 骑士团执事`（5 字 → 2 字长度不等），走文本表需 data + pack 两份同步，而 pack 不允许变长（`p1_AQ0xAA1f_U8`）。

同文件官方已有字面量先例：`<NpcInfo ID="6001" GeneralName="castle1001" LocalName="No.1 使徒" ... />`（6001–6010 等城堡名均为直接中文），证明引擎接受任意字符串、客户端直接显示。

→ **最小改动**：`ID=7303` 的 `LocalName` 由 `_LT[xml.npcinfo.10047]` 改为字面量 `"莱恩"`。**零改客户端、零改 pack、零改文本表。**

### 2.3 改动与校验

| 项 | 改前 | 改后 |
| --- | --- | --- |
| 大小 | 1,078,246 B | **1,078,206 B**（-40 B = 20 字符 × 2 字节） |
| SHA256 | `38feb04f1cfb710707386f8cb597684ded91367afedc8bf6f81c7332c5bf1eac` | `44ddca4255752f5efe91d677b9c7bf53e0479a87c0644f617ffd99976e743a7c` |
| 编码/结构 | UTF-16LE BOM、3,963 行、XML 合法 | BOM 保留、3,963 行、`[xml]` 解析 True |
| 双服 | ch1 = house | ch1 = house（逐字节一致） |

- 7303 行现为：`<NpcInfo ID="7303" GeneralName="xinshou" LocalName="莱恩" DisplayNameType="all" Town="Variable" />`
- `npcinfo.10047` 残留引用仅 1 处 → `ID=7319`（`questnpc`），该 NPC 仍显示「骑士团执事」，**未被误改**。
- `骑士团执事` 在客户端另两处（`quest.china.txt` 401037/401049/… 共 9 条对话、`ItemDB.china.txt`）属真正的骑士团任务发布者与道具描述，与本 NPC 无关，不处理。

---

## 三、阶段三：狐狸飘字限定（沿用 G22-302B，未再改）

| 文件（两服一致） | 大小 | SHA256 |
| --- | --- | --- |
| `comDamage.mint` | 65,366 | `714d08c797b94179d771f8f09b9ec01666e8949282a86d7953bb9cdd3d24ca14` |
| `2309151KnightTutorial.mint` | 22,092 | `d8cd69e05ee11d4f97dc19da3f0dcd7694a2ff628fe39709d173ae62e96b756d` |
| `2309152KnightTutorial2.mint` | 16,622 | `6afa6ceffc7269c2a615558cc0683ad03a17225cb111c4558a5f62ad4495b88c` |

UTF-8 BOM 修复已在 G22-306 完成，本轮未触碰。

---

## 四、阶段四：重启方案（**未执行，等批准**）

### 4.1 方案 A：只重启 CH1（推荐）

1. 确认在线人数/时间窗（重启会中断 CH1 玩家）。
2. 关 CH1：`GameServer64_ch1` 正常退出，**不动** Coordinator / LoginServer2 / Auction / house。
3. 启动：`91_频道诊断_带控制台日志.bat`（自带 AFFINITY 绑核，不改启动脚本），stdout 落 `_logs\ch1_console.log`。
4. 观察窗 **≥8–10 分钟**（历史正常启动约 6 分 17 秒）：三条件同时成立才判失败——`.code` 无新生成 + `.noti` 无推进 + 21020/11022 未 LISTENING。
5. 验收 5 项见 `TODO-20261224-005`。

### 4.2 方案 B：完整重启（`00_一键启动全部.bat`）

仅在 A 失败或需连带 house 时使用；影响全部在线玩家，风险与停机时间更大。

### 4.3 回滚

| 层 | 动作 |
| --- | --- |
| NpcInfo.xml | `_backups\20261224_G22-303\{ch1,house}\NpcInfo.xml` 覆盖 → 复核 `38feb04f…` |
| 三个 mint | `_backups\20261224_G22-302\{ch1,house}\` 覆盖 → 复核 `fb0833b4…` / `7f34af19…` / `5625aa94…` |
| 运维脚本 | 删除 `05_Tools\Scripts\_tools` 即回到恢复前（`Utilities` 从未被触碰） |

---

## 五、阶段五：收尾

- 备份：`_backups\20261224_G22-303\`（`ch1\NpcInfo.xml`、`house\NpcInfo.xml`、`05_Tools_before_manifest.csv` 2,281 行）
- 台账：`CHG-20261224-004`、`CHG-20261224-005`；`01` 新增 G22-303 节；`09` 003 改「已完成」、新建 `TODO-20261224-005`
- 空间：D 盘可用 **105.51 GB**（改前同值），净增约 66 KB（现役脚本）+ 178 KB（清单）+ 2.1 MB（两份备份）
- 双检：`check` / `selfcheck` 结果见本轮汇报

## 六、验收状态

| 项 | 状态 |
| --- | --- |
| 运维脚本目录恢复 | **PASS（E1）** 12 文件 + AST 0 错误 |
| 脚本内部旧路径可跑通 | **FAIL（E1，已知）**，方案 A/B 待批准 |
| 7303 改名静态正确 | **PASS（E1）** 双服一致、XML 合法、其他 NPC 未波及 |
| 头顶名牌显示「莱恩」 | **PENDING**（需重启） |
| 教程狐狸飘字 | **PENDING**（需重启） |
| 普通副本/野外不误触发 | **PENDING**（需重启） |
| CH1 编译 comDamage.mint | **PENDING**（需重启） |
