# G22-463 G419-05_ENGINE_EVIDENCE
## `FieldQuestServer.xml` zone1/zone2 `Sequence` 尾分号 —— 引擎行为取证

**任务性质**：只读取证。任务卡已裁定**不批准删除尾分号**，本文件只补证据，不做任何修改、不出候选包。
**取证对象**：`GameServer64_ch1\data\db\FieldQuestServer.xml` L31 / L32（Zone ID=1、Zone ID=2）。

---

## 1. 现场原文（ch1 与 house 字节完全一致）

```
L31: <QuestZone ID="1" __locale="china" Position="(5037,103600,104500);" Radius="12000"
     Day="mon;tue;wed;thu;fri;sat;sun;" Time="20:00~20:10;23:00~23:10;"
     CompleteExpireTime="5" ExpireTime="170" ShareQuestId="410100"
     EnableRankView="true" AnnounceAllCharacter="true"
     ScriptFileName="Raid_Fianna.mint" Sequence="Raid_Fianna_seq1.mint;" />

L32: <QuestZone ID="2" __locale="china" Position="(301,77000,90000);" Radius="8000"
     Day="mon;tue;wed;thu;fri;sat;sun;" Time="20:00~20:10;23:00~23:10;"
     CompleteExpireTime="5" ExpireTime="170" ShareQuestId="410101"
     EnableRankView="true" AnnounceAllCharacter="true"
     ScriptFileName="Raid_Gemini.mint" Sequence="Raid_Gemini_seq1.mint;" />
```

- 文件大小 17,312 B，SHA256 `B37DBC9E758B16FEE75DDC773421475C9C72AA0F0CF86493E00AB2F851DF704B`，mtime 2024-08-11 00:41:50。
- 该文件里 `Sequence` 带尾分号的行 **2 / 56 行**；同一文件里其它 zone（L34、L35、L36、L38、L39、L41、L42、L43…L52）的 `Sequence` **不带**尾分号，两种写法在同一文件内并存。

## 2. 五份副本 + 两份历史件对照

| 路径 | 大小 | SHA256 | mtime |
|---|---|---|---|
| `AuctionServer\data\db\FieldQuestServer.xml` | 17,312 | `B37DBC9E…DF704B` | 2024-08-11 00:41:50 |
| `Coordinator64\data\db\FieldQuestServer.xml` | 17,312 | `B37DBC9E…DF704B` | 2024-08-11 00:41:50 |
| `GameServer64_ch1\data\db\FieldQuestServer.xml` | 17,312 | `B37DBC9E…DF704B` | 2024-08-11 00:41:50 |
| `GameServer64_house\data\db\FieldQuestServer.xml` | 17,312 | `B37DBC9E…DF704B` | 2024-08-11 00:41:50 |
| `LoginServer64\data\db\FieldQuestServer.xml` | 17,298 | `C32A436F…0E176C` | 2024-08-10 02:55:14 |
| `LoginServer64\data_2025原版\db\FieldQuestServer.xml` | 14,286 | `053865E7…4311B9` | 2024-08-05 22:18:45 |
| **`MabiPacker\G20服务端原始data\db\fieldquestserver.xml`** | **89,372** | **`A796E253…8B8345`** | **2016-05-09 13:22:33** |

五份现役副本**全部**含 L31/L32 两处尾分号（Login 为 55 行版，同样 2 处）；2025 原版 30 行版同样 2 处。

## 3. 决定性反证：尾分号是**官方原始写法**

`MabiPacker\G20服务端原始data\db\fieldquestserver.xml`（2016-05-09，89,372 B，G20 官方母本原件）中：

- `Sequence` 带尾分号的行 **100 / 140 行**；
- 例如 `L7: … ScriptFileName="GiantLion_raid.mint" Sequence="GiantLion_raid_seq_1.mint;" />`。

**结论**：`Sequence="xxx.mint;"` 不是私服误加，而是**韩方官方数据表沿用多年的写法**。引擎长期接受这种值；若引擎会因此解析失败，官方 140 行里 100 行 zone 都不该工作。

## 4. 旁证三条

1. **同形态在官方表里极普遍**：生产全树 59,603 个 XML 中 **444 个**文件存在 `;"` 形态；`itemdb.xml` 单文件 29,992 处、`Race.xml` 8,917 处（例：`SmartSearchFlag="china;"`、`Text_Name0="…"` 类属性值带尾分号）。
2. **同一文件内两种写法并存且无异常**：ch1 的 `FieldQuestServer.xml` 本身 21 行属性值以 `;` 结尾（`Position="(…);"`、`Day="mon;…;sun;"`、`Time="…;"`、L31/L32 的 `Sequence`），同文件另有大量不带分号的 `Sequence`；若分号会截断值，先出问题的应是 `Position`（坐标）而非副本脚本。
3. **日志零命中**：全部服务端日志（ch1 / house / Coordinator / Auction / Login / NpcClient）检索 `FieldQuest` 字样 **0 命中**，没有任何"副本表解析失败/加载失败"的记录。

## 5. 归档区核对

`D:\G22_ORIGINAL_ARCHIVE`（Server / Client）内**无** `FieldQuestServer.xml`，即：除了 `MabiPacker\G20服务端原始data` 这份 2016 原始件，本机没有第二份可作"官方原版"对照的副本表。

## 6. 结论（与任务卡裁定一致，只补证据）

| 判定项 | 结论 |
|---|---|
| 两处尾分号是否私服误加 | **否**。官方 G20 母本 100/140 行同写法 |
| 是否有解析失败证据 | **无**。日志 0 命中；同文件 `Position`/`Day`/`Time` 均带分号且长期运行 |
| 是否应删除 | **不批准删除**（与任务卡一致）。删除等于把现役表改成与官方母本不一致，且无任何故障指向它 |
| G419-05 处置 | **关闭为"非缺陷/官方写法"**，仅登记证据，不做改动；后续若真要动，须先取得"Fianna/Gemini 定时副本确实不刷新"的实机证据，再按缺陷立项 |

## 7. 未做的事（边界声明）

- 未修改 `FieldQuestServer.xml`（七份副本均未触碰，哈希与 mtime 保持取证时状态）。
- 未启停服务、未进游戏，未做"删分号后对比"的实验。
- 未使用反汇编去证明引擎的 `Sequence` 字符串解析逻辑；本结论全部建立在**官方母本 + 全树统计 + 日志零命中**三条静态证据上。
