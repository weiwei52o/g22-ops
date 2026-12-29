# G22-457 台账更新凭证（LEDGER_UPDATE）

本文件是工作包 A 的**台账落地凭证**：逐条列出本轮实际生成的编号、类型、落点文件与关键字段，便于复核人直接到台账中检索比对。

## 1. 三条编号

| 编号 | 类型 | 主落点 | 标题 |
| --- | --- | --- | --- |
| `CHG-20261229-001` | change | `03_修改变更记录.md` | G22-456 幽幽 NPC 商店 youyou.mint 四处定点修正（分类名两处 + 开场文案两处） |
| `FAIL-20261229-001` | failure | `05_失败尝试与纠正记录.md` | G22-456 门禁脚本自定义函数名撞 PowerShell 内置别名 rd，删掉自己产出的 CHECK.log 与 SHA256SUMS |
| `TEST-20261229-001` | test | `08_测试验收记录.md` | G22-457 40000019 名称映射只读核验：sq00443 文本为全技能F级印章，不是蜜蜡翅膀，上架前置不成立 |

三条同时写入：`02_历史工作总账.md`（各 1 行）、`每日工作日志\<当日>.md`（各 1 行）、`_registry\events.jsonl`（各 1 条）。

## 2. CHG-20261229-001 关键字段

- TaskId：`G22-456`
- Files：`…\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint`；`…\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint`
- Before：`8FC4DABAF3D5F507F7D43A09535681BC7D2821D32E9C79B5BED8BDCB878FFCF2`（13,896 B）
- After：`91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF`（13,880 B）
- Method：15 行以外定点替换 4 行（L16 `AddTab("[3]内文珍品")`、L111 `tabname = "[3]内文珍品"`、L128/L129 两句开场文案），CRLF 与 150 行结构不变；`D:\g22\_newshop\server` 为指向 `Production` 的 Junction（第三处同哈希是别名）
- BackupPath：`D:\G22_CENTER\03_Project_Memory\_backups\g22_456_20261229_110903`
- Rollback：用该目录下 `youyou_ch1.mint` / `youyou_house.mint` 原地覆盖 → 重算应回到 `8FC4DABA…FFCF2`
- Test：两文件哈希复核一致、AddItemEx 75 条 / AddTab 4 条与改前一致、456 门禁 check 71/71 与 selfcheck 29/29 退出码 0；实机购买 NOT TESTED
- Result：成功（静态与门禁层面）；游戏内购买与界面呈现未实测
- Note：本条为 457 补登记，456 当时任务卡未授权写台账

## 3. FAIL-20261229-001 关键字段

- RootCause：PowerShell 里别名（`rd` = `Remove-Item`）优先于同名函数，脚本内自定义的 `rd` 辅助函数实际执行了删除
- 处理：失败段 `RUN#2`/`RUN#2b`/`RUN#2c` 原文保留 → 改名 `ReadTxt` → 重建 `CHECK.log` 与 `SHA256SUMS` → 重跑门禁
- Test：check 71/71、selfcheck 29/29、退出码 0
- 预防：脚本内禁用 `rd`/`ri`/`rm`/`del` 等与内置别名同名的函数名

## 4. TEST-20261229-001 关键字段

- 结论：`40000019` 的 `Text_Name1 = _LT[xml.itemdb.sq00443]`，`sq00443` 文本为「全技能F级印章」，`sq00456` 为「交给[萌新接待员]NPC可以激活对应技能等级」→ **名称映射不等于蜜蜡翅膀，上架前置不成立**
- 辅助事实：八端 `itemdb.xml` 各 1 条且节点文本一致；现役 `youyou.mint` 0 命中；源 `shangdian.mint` L46 有 `id:40000019 count:1 price:100000` 并注释 `//蜜蜡翅膀`；图标 `item_book_001_i.pmg`（gfx1）与 `item_checkbook_03.dds`（gfx2）均在当前包内
- 勘误：G22-455 `ISSUES.md` I-05 与 `FIX_PLAN.md` 的「40000019（蜜蜡翅膀）」标注属误标；按追加不覆盖，不改 455 文档
- NOT TESTED：游戏内购买、点券扣除、界面名称与图标呈现、服务启停

## 5. 指纹重整（非台账条目，但同属登记动作）

| 文件 | 旧登记值 | 新登记值 | 手段 |
| --- | --- | --- | --- |
| `…ch1…\youyou.mint` | `8fc4daba…ffcf2` | `91377d44…62fef` | `mem.ps1 hash -Path` |
| `…house…\youyou.mint` | `8fc4daba…ffcf2` | `91377d44…62fef` | `mem.ps1 hash -Path` |

结果：`mem.ps1 baseline` 快速完整性由 **FAIL（2 项）** 变为 **PASS**（`E03_mem_baseline.txt` 末行），`mem.ps1 check` 退出码 `0`。

## 6. 复核检索建议

```
mem.ps1 search -Query 'CHG-20261229-001'
mem.ps1 search -Query 'FAIL-20261229-001'
mem.ps1 search -Query 'TEST-20261229-001'
```

或在 `_registry\events.jsonl` 直接 grep 三个编号，可一次看到类型、时间、任务号、标题、证据指针。
