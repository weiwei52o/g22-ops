# ItemDropType.xml 单表评估（只读，不同步）

生成时间：2026-12-29
证据：`evidence\ITEMDROPTYPE_INSTANCES.csv`、`evidence\ITEMDROPTYPE_DIFF_SUMMARY.txt`、`evidence\REMOVEITEMCLS_SEMANTICS.txt` 第 6 节

## 结论

**不必要同步，也不建议同步。** 依据三条：GS 侧已是现行消费者且内容更新（2026-12-02）；差异只有一处 ID 替换；把这处替换"同步"回 Coordinator/Auction 会把现行取物退回到被替换掉的旧 ID。

---

## 1. 六个实例（实测）

| 进程 | 路径 | 字节 | mtime | SHA256 |
| --- | --- | --- | --- | --- |
| Coordinator64 | `\Coordinator64\data\db\ItemDropType.xml` | 849,262 | 2025-08-30 00:56:00 | `C34D7950…D13FF3` |
| AuctionServer | `\AuctionServer\data\db\ItemDropType.xml` | 849,262 | 2025-08-30 00:56:00 | `C34D7950…D13FF3` |
| GameServer64_ch1 | `\GameServer64_ch1\data\db\ItemDropType.xml` | 849,460 | 2026-12-02 18:51:45 | `BB6B9E9B…07D997` |
| GameServer64_house | `\GameServer64_house\data\db\ItemDropType.xml` | 849,460 | 2026-12-02 18:51:45 | `BB6B9E9B…07D997` |
| NpcClient_ch1 | `\NpcClient_ch1\data\db\ItemDropType.xml` | 849,460 | 2026-12-02 18:51:45 | `BB6B9E9B…07D997` |
| LoginServer64 | `\LoginServer64\data\db\ItemDropType.xml` | 795,418 | 2024-06-03 00:27:49 | `5503F160…413E237` |

三档版本：GS+NpcClient（849,460，最新）、Coordinator+Auction（849,262，次新）、Login（795,418，最旧）。

## 2. 结构对照（三版）

| 项 | Coordinator | GameServer | Login |
| --- | --- | --- | --- |
| 行数 | 1,216 | 1,216 | 1,216 |
| 字段集合 | TypeID/Condition/Drop1-3/Drop1-3Rate/Feature/Rebalanced | 同左 | 同左 |
| 属性计数 | Condition=3 Drop1=1453 Drop1Rate=1454 Drop2=1288 Drop2Rate=1444 Drop3=911 Drop3Rate=1419 Feature=307 Rebalanced=1453 | 完全一致 | 完全一致 |

→ 行集与字段集合完全相同，不存在"旧版缺字段/缺表项"这类结构性断层。

## 3. 差异定位

- 仅 Coordinator 有的 TypeID：**0**；仅 GameServer 有的 TypeID：**0**。
- 同 TypeID 但属性取值不同：**771 条**，差异只落在 `Drop3`（771）与 `Drop3Rate`（686）。
- 771 条 `Drop3` 差异**全部且仅为一处替换**：`(id:50100950)` → `(id:60010031)`，其余掉落项（如 `(id:40013 col1:e8e8e8 …)`）逐字相同。样本：

```
TypeID=1
  Coordinator: (id:50100950);(id:40013 col1:e8e8e8 col2:e8e8e8 col3:e8e8e8);(id:40014 …)
  GameServer : (id:60010031);(id:40013 col1:e8e8e8 col2:e8e8e8 col3:e8e8e8);(id:40014 …)
```

- 长度差 198 B（849,460 − 849,262）不是由替换产生（两个 ID 同为 8 位数字，替换等长），而是 `Drop3Rate` 的 686 条概率数值差异（位数不同）导致。这一点必须写清，否则容易被误读成"GS 多了 198 字节内容"。

## 4. `CItemDropMgr` 加载路径与调用关系（静态）

| 事实 | 实测值 |
| --- | --- |
| `CItemDropMgr` 符号定义/导出 | `StandardD64.dll` 34 处（四进程各带一份同尺寸 21,319,168 B 的同名文件） |
| 表加载入口 `StartUp@CItemDropMgr` | `StandardD64.dll` 1 处；`GameSystemD64.dll` 1 处 |
| 取物入口 `GetRandomDropItem@CItemDropMgr` | `StandardD64.dll` 2 处；`GameSystemD64.dll` 2 处 |
| `GameSystemD64.dll` 存在性 | 仅 `GameServer64_ch1`（23,561,216 B）；`Coordinator64` / `AuctionServer` / `LoginServer64` 目录内**没有**该 DLL |
| `ItemDropMgr` 字符串命中 | `GameServer(x64).exe` 0；`GameSystemD64.dll` 9；`StandardD64.dll` 34；其余 exe 0 |
| `ItemDropType` 字符串命中（四个 exe + 全部 dll） | **0**（无任何硬编码表名，路径按约定拼接） |
| `Coordinator.exe` 对 `CItemDropMgr` | **0** |
| `Coordinator64\Log` 目录 | 不存在（取不到启动期加载日志） |

**口径**：可以确证"`Coordinator.exe` 自身对该类零引用、四进程可执行件对表名零硬编码"；不能确证"Coordinator 运行期一定不读该表"——因为 `StandardD64.dll` 里也带 `StartUp@CItemDropMgr`，而该 DLL 四进程共用。故本项维持 **UNKNOWN**，不写成"已证不加载"。

业务侧判断（不依赖二进制推断）：该表是怪物/箱子掉落表，消费方是 GameServer 的掉落系统；Coordinator 负责账号与跨服协调、Auction 负责拍卖、Login 负责登录，均无掉落业务。即便 Coordinator 真的加载了这张表，其数据也不会进入掉落计算。

## 5. 是否需单表同步

| 方案 | 结果 | 评估 |
| --- | --- | --- |
| 不动（现状） | GS=60010031，Coordinator/Auction=50100950 | **推荐**。GS 侧为 2026-12-02 更新后的现行件，是唯一实际消费者 |
| Coordinator→GS 覆盖 | 771 条 Drop3 回退到 50100950 | 不可接受：把现行取物改回旧 ID，等于主动回退 |
| GS→Coordinator 覆盖 | Coordinator 拿到 60010031 | 无业务收益（Coordinator 不做掉落），且改动 Coordinator 数据目录超出本任务边界 |
| Login 一并处理 | Login 仍是最旧 795,418 | Login 不参与掉落，无必要 |

补充：`50100950` 与 `60010031` 均在保护 ID 清单内（保护清单另见任务约定），两边都是"Box"，属历史替换关系；在 GS 侧保持 60010031 不动即符合现状。

## 6. 本轮动作

只读，未修改、未同步、未备份任何一份 `ItemDropType.xml`。若幽幽后续决定同步，需另开任务并给出目标进程、方向、基线哈希与回滚件。
