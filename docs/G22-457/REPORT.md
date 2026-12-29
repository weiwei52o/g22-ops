# G22-457 交付报告：G22-456 知识档案登记 + 蜜蜡翅膀（40000019）上架前置核验

- 任务号：G22-457
- 执行时间：2026-12-29（本地时区 UTC+8）
- 执行环境：Windows 本机 DESKTOP-IAI62H7（用户 youyou，非管理员，pwsh 7.6.4）
- 授权范围：两个工作包，均只做「登记 / 只读核验」；不写生产、不启停服务、不跑 BAT、不进游戏
- 结论摘要：**工作包 A 已落地（三条台账 + 两条指纹重整）；工作包 B 结论为否定——`40000019` 的名称映射不是「蜜蜡翅膀」，而是「全技能F级印章」，因此本轮不上架、不改价格、不改商品定义。**

---

## 0. 一句话结论

`shangdian.mint` 第 46 行 `id:40000019 count:1 price:100000` 后面那句注释 `//蜜蜡翅膀` 是**写错的**：`40000019` 在 `itemdb.xml` 里的 `Text_Name1` 指向 `_LT[xml.itemdb.sq00443]`，而 `sq00443` 的文本是「全技能F级印章」，描述键 `sq00456` 是「交给[萌新接待员]NPC可以激活对应技能等级」。用 `sq00443` 当「蜜蜡翅膀正确」的证据，是把名称键**当成了名字**——键名相似不代表语义相同。

---

## 1. 工作包 A：G22-456 知识档案与台账登记

### 1.1 登记前的实际状态

接手时 `mem.ps1 baseline` 的「快速完整性」为 **FAIL（2 项）**：

| 文件 | 台账登记值 | 磁盘实际值 |
| --- | --- | --- |
| `GameServer64_ch1\...\enternpc\youyou.mint` | `8fc4dabaf3d5…ffcf2` | `91377d44…62fef` |
| `GameServer64_house\...\enternpc\youyou.mint` | `8fc4dabaf3d5…ffcf2` | `91377d44…62fef` |

这正是 G22-456 改了文件但没写台账造成的「改完必失信」噪音，与任务卡判断一致。全库检索 `03_Project_Memory` 下不存在任何 `G22-456` / `G22-455` 字样，**说明 456 确实未登记，本轮属补登记，不是重写历史**。

### 1.2 已写入的台账条目（三条，追加不覆盖）

| 编号 | 类型 | 落点 | 内容要点 |
| --- | --- | --- | --- |
| `CHG-20261229-001` | change | `03_修改变更记录.md` | G22-456 对 `youyou.mint` 的四处定点修正：前后 SHA256、大小 13,896 B → 13,880 B、四条改动原文、Junction 关系、备份目录、回滚步骤、商品结构零改动证据、Git 提交与 tag |
| `FAIL-20261229-001` | failure | `05_失败尝试与纠正记录.md` | 456 门禁脚本辅助函数名 `rd` 撞 PowerShell 内置别名（`rd = Remove-Item`），导致自己产出的 `CHECK.log` 与 `SHA256SUMS` 被删；改名 `ReadTxt` 后重建，失败段 RUN#2/2b/2c 原文保留 |
| `TEST-20261229-001` | test | `08_测试验收记录.md` | 40000019 名称映射只读核验结论：**不成立**，附 455 I-05 误标勘误（不改 455 文档） |

三条同时写入 `02_历史工作总账.md`、当日工作日志、`_registry\events.jsonl`（`mem.ps1 log` 的正常行为，未手工 Append）。

### 1.3 指纹重整结果

`mem.ps1 hash -Path` 对两条 `youyou.mint` 重新登记为 `91377d44…62fef`（备注标注旧值来源 `CHG-20261229-001`）。

- 登记前：`完整性检查：FAIL（2 项）`
- 登记后：`完整性检查：PASS`（见 `evidence\E03_mem_baseline.txt`）
- `mem.ps1 check` 退出码 `0`

> 说明（如实记录）：`mem.ps1 log -Files` 内建的 `Update-Stamp` 在本环境未生效——`-Files` 传入多路径时，台账把两个路径记成了一段带引号的字符串（`02` 总账可见 `'…ch1…','…house…'`），`Test-Path` 因此判为不存在而跳过指纹重整。改用 `mem.ps1 hash -Path` 逐个登记完成同一目的，未手工改 `hashes.json`。

### 1.4 456 内容登记完整性核对（任务卡「八件事」逐项）

| 项 | 是否已登记 | 载体 |
| --- | --- | --- |
| 改动记录（4 处原文） | 是 | CHG-20261229-001 |
| 改前 / 改后 SHA256 | 是 | CHG-20261229-001、`E04`、`E05` |
| Production 与 Junction 关系 | 是 | CHG-20261229-001、`E04`（LinkType=Junction → `D:\G22_CENTER\01_Server\Production`） |
| 75 条 AddItemEx + 4 条 AddTab 不变 | 是 | CHG-20261229-001、`E06` |
| 备份与回滚 | 是 | CHG-20261229-001、`E05`、本包 `ROLLBACK.md` |
| Git 提交与 tag | 是 | CHG-20261229-001（`37017bf`/`g22-456-final`、`eb97549`/`g22-456-final-r1`） |
| Rd 别名事故全过程 | 是 | FAIL-20261229-001 |
| 门禁结果（check 71/71、selfcheck 29/29） | 是 | CHG 与 FAIL 两条的 Test/Result 字段 |

---

## 2. 工作包 B：`40000019` 名称映射只读核验

### 2.1 核验结果总表

| # | 核验项 | 结果 | 状态 | 证据 |
| --- | --- | --- | --- | --- |
| 1 | `itemdb.xml` 中 `40000019` 完整定义 | `Text_Name0="Skill Rank F Activation Coin"`、`Text_Name1="_LT[xml.itemdb.sq00443]"`、`Text_Desc1="_LT[xml.itemdb.sq00456]"`、`Price_Buy=1000`、`Price_Sell=0`、`File_FieldMesh=item_book_001_i`、`File_InvImage=item_checkbook_03` | PASS | `E08` |
| 2 | 实际引用的名称键 | `sq00443` | PASS | `E08` |
| 3 | 470_SQ.pack 内定位该名称键 | 包内 `local\xml\ItemDB.china.txt` 解码后 L96105 命中 1 次，与松散表同键同值 | PASS | `E12`、`E13` |
| 4 | 对应中文文本 | `sq00443 = 全技能F级印章`；`sq00456 = 交给[萌新接待员]NPC可以激活对应技能等级。` | PASS | `E13` |
| 5 | 图标资源是否存在 | `gfx\char\item\mesh\item_book_001_i.pmg`（gfx1）与 `gfx\image2\inven\item\item_checkbook_03.dds`（gfx2）在当前包内均 FOUND | PASS | `E10`、`E11` |
| 6 | 商城 AddItemEx 记录 | 现役 `youyou.mint` 中 `40000019` **0 命中**；源 `shangdian.mint` L46 有 1 条并注释 `//蜜蜡翅膀` | PASS（记录存在，但只在源脚本里） | `E06`、`E07` |
| 7 | 数量与价格 | 源记录为 `count:1 price:100000`；现役无该商品，故「商城在售 1×100000」**不成立** | PASS（事实核对） | `E07` |
| 8 | ID 冲突 / 误引用 | 八份 `itemdb.xml` 各 1 条、节点文本逐字符一致，无重复 ID、无跨端定义分叉 | PASS | `E09` |
| 9 | **名称映射是否为「蜜蜡翅膀」** | **否**——`sq00443` 文本为「全技能F级印章」，与蜜蜡翅膀无关 | **否定结论** | `E13`、`E08` |

### 2.2 关键否证：为什么不能拿 `sq00443` 当「蜜蜡翅膀正确」的证据

1. **键不是名**：`Text_Name1` 里存的是 `_LT[xml.itemdb.sq00443]` 这样的**文本键引用**，玩家看到的名字由 `ItemDB.china.txt` 的 `sq00443` 行决定。这一行的原文是 `sq00443<TAB>全技能F级印章`（`E13` L96105）。键名长得像 `sq`+数字，与「蜜蜡翅膀」没有任何语义关系。
2. **描述自证用途**：`Text_Desc1` 指向 `sq00456`「交给[萌新接待员]NPC可以激活对应技能等级」——这是**技能等级激活币/印章**的说明，不是时装翅膀。
3. **同族铺开对得上**：`40000020`=Rank 1、`40000021`=Live Rank 1 … `40000031` 依次映射 `sq00444`–`sq00455`，描述一律 `sq00456`，图标同为 `item_checkbook_03`。整族都是技能激活币，`40000019` 是其中 F 级那枚。
4. **蜜蜡翅膀另有其键**：文本表里「蜜蜡翅膀」是**数字键**条目（`1164`、`3945 蜜蜡翅膀(网吧)`、`4348 天天送礼 蜜蜡翅膀`、`13290/14234 地下城蜜蜡翅膀`、`17566`、`18977`… 见 `E13` 的 24 条样本）。与 `sq00443` 完全不同的键空间。
5. **现役根本没收录**：`youyou.mint` 75 条 `AddItemEx` 里 0 条 `40000019`（`E06`）。所以「商城在售 1 件 100,000」这个说法从一开始就不成立，它只存在于**源脚本** `shangdian.mint` L46，且那行的注释写错了名字。

### 2.3 结论与边界

- **上架前置不成立**。本轮不上架 `40000019`、不改价格与商品定义、不改客户端 pack、不改 NPC 脚本。
- G22-455 的 `ISSUES.md` I-05 与 `FIX_PLAN.md` 把 `40000019` 标为「蜜蜡翅膀」属**误标**；按追加不覆盖原则，不改 455 文档，只在 `TEST-20261229-001` 与本包 `ITEM_40000019_AUDIT.md` 记明。
- 「蜜蜡翅膀真实 ItemID 是哪一件」**本轮未定位**：`itemdb.xml` 里没有以 `_LT[xml.itemdb.1164]` 形式引用该文本键的条目（检索 0 命中），`Text_Name0` 也无 `Waxen*`。要给出真实 ID 需另案授权（属新任务，457 未授权）。

---

## 3. 状态汇总（PASS / FAIL / BLOCKED / NOT TESTED 分列）

### 3.1 PASS（有实测或一手证据支撑）

- 交付物件齐全：13 件证据、3 支脚本、9 份文档 + `CHECK.log` + `SHA256SUMS.txt`
- `SHA256SUMS.txt` 25 条全部匹配（13 证据 + 3 脚本 + 9 文档）
- `40000019` 定义、名称键、包内文本、图标资源、八副本一致性、现役零收录——逐项取证通过
- Production 零写入：两条 `youyou.mint` 仍 `91377D44…62FEF`/13,880 B；`itemdb.xml` 前缀仍 `94B0E7FCA750`；`470_SQ.pack`/`gfx1_SQ.pack`/`gfx2_SQ.pack` 大小未变；`Production` 仍非 Git 仓库；`D:\g22\_newshop\server` 仍为 Junction
- 台账层：三条编号已入 `events.jsonl`；`mem.ps1 baseline` 完整性 PASS；`mem.ps1 check` 退出码 0
- 门禁：`check.ps1` 与 `selfcheck.ps1` 均退出码 0（逐项结果见 `CHECK.log`）

### 3.2 FAIL

- 本轮无未处置 FAIL。（历史 FAIL 保留：456 的 `RUN#2/2b/2c` 与 `FAIL-20261229-001` 属已纠正事故，原样保留未删。）

### 3.3 BLOCKED

- `mem.ps1 log -Files` 的 `Update-Stamp` 在多路径入参下不生效 —— 已用 `mem.ps1 hash -Path` 绕过，**本项作为工具缺陷记录在案**，不修改 skill 脚本（未获授权）。
- 蜜蜡翅膀真实 ItemID 定位 —— 457 未授权，BLOCKED。

### 3.4 NOT TESTED（严禁当 PASS）

- 游戏内**购买行为**（点券扣除、背包落地、限购/库存）—— 本轮禁止启服、禁止进游戏
- 商城界面**名称与图标实机呈现** —— 同上
- **服务启停、登录可用性** —— 纪律禁止
- **BAT 执行、备份部署、天翼云盘同步/解绑** —— 纪律禁止
- 账号 `1111` / `123123` 相关一切 —— 纪律禁止

---

## 4. 本轮未做（按任务卡停止条件）

未上架 `40000019`、未改价格、未改商品定义、未改客户端 pack、未改 NPC 脚本、未启停服务、未跑任何 BAT、未碰保护账号、未改 ACL/数据库/云盘、未进 G22-454、未建测试服或隔离实例。本轮完成后停止，等待复核。

---

## 5. 交付清单

| 类别 | 文件 |
| --- | --- |
| 文档（9） | `REPORT.md`、`KNOWLEDGE_UPDATE.md`、`LEDGER_UPDATE.md`、`ROLLBACK.md`、`ITEM_40000019_AUDIT.md`、`EVIDENCE_MANIFEST.csv`、`B_EVIDENCE_MANIFEST.csv`、`NAME_MAPPING.csv`、`SHA256SUMS.txt` |
| 门禁 | `CHECK.log`（RUN#1 采集 / RUN#2 check / RUN#3 selfcheck，含逐项结果与退出码） |
| 证据（13） | `evidence\E01`–`E13` |
| 脚本（3） | `scripts\collect_evidence.ps1`、`scripts\check.ps1`、`scripts\selfcheck.ps1` |
