# G22-326 C｜HOUSE NPC 客端冗余处理报告

- 时间：2026-12-24 21:2x
- 目标：处理 `08b_NPC客端_HOUSE` 多启的 ClientD（上一轮记录为 PID 384）
- 结论：**目标进程已不存在，本轮无需执行停止操作；风险已自然消除。** 判定依据见下。

## 一、执行前核对（任务要求的四项确认）

| 确认项 | 实测 |
|---|---|
| PID 384 是否就是该 NPC 客端 | **该 PID 已不存在**。`Get-CimInstance Win32_Process -Filter "ProcessId=384"` 无返回；`Get-Process ClientD` 无任何实例 |
| 是否属 HOUSE 服务核心进程 | 不是。`ClientD.exe` 是 NPC 客端（无画面 AI 客户端），HOUSE 核心是 `GameServer(x64).exe`（11031/11033） |
| 是否存在依赖该进程的业务 | 无。启动脚本默认不启它（见第三节），台账 `[CHG-20261130-045]` 明确它对房屋频道无贡献 |
| 当前是否有用户在用相关功能 | 不适用：整套服务均已停止（见第二节），无在线玩家 |

## 二、当前运行状态（21:2x 实测）

- G22 进程：仅 `sqlservr.exe`（PID 7016，1433）。GameServer64 / ClientD×4 / LoginServer / Coordinator / Auction / MessengerServer / Authenticator / DB_XMLServer / redis **全部不在**。
- 端口 13001 / 21000 / 8002 / 15001 / 11700 / 11110 / 7189 / 21020 / 11022 / 11031 / 11033 全部无监听。
- `_logs` 最后写入时间 2026-12-24 **19:31:32** → 服务约在 19:31 整体停止。
- 内存：总 24,575 MB / **可用 18,181 MB**（对比 21:0x 快照可用仅 2,332 MB，说明 4 个 ClientD + 2 个 GameServer 释放后回收约 15.8 GB）。

## 三、这个进程是怎么来的（根因）

`Production\_start_all.ps1`：

- 第 94 / 96 / 98 行：标准启动会拉起 `NpcClient_ch1`、`NpcClient_ch2`、`NpcClient_ch3` 三个 ClientD；
- 第 103 行：`$ENABLE_HOUSE_NPC = $false`；第 104 行：`if ($ENABLE_HOUSE_NPC -and (Test-Port 11031)) { … }` → **默认不启第四个（house 客端）**；
- 第 100–106 行原注释（`[CHG-20261130-045]`）：实测 3379 次 `EnterRegion` 全失败 0 成功，房屋组 `group1 LoadField="false"` 不加载野外，房客端"对房屋频道无任何贡献（仅占 1.7G + 1 核）"。

→ 因此上一轮那个 PID 384 是**手工双击 `08b_NPC客端_HOUSE.bat`** 起的第四个 ClientD，不是标准启动链产物。

文件侧互证：`GameServer64_house\data\db\ChannelInfo.xml` 第 5 行 `<ChannelGroup ID="1" Default="false" LoadField="false" …>`（ID=0 才是 `LoadField="true"`）。

## 四、停止后应检查的三项（本轮"停止"未发生，仅记录状态）

| 检查项 | 结果 |
|---|---|
| 内存释放 | 已释放（可用 18,181 MB） |
| HOUSE 服务状态 | 未受影响（HOUSE 服务本身也已停，非本轮操作导致） |
| 其他 NPC 客端状态 | 均不在运行（随整套服务停止） |

## 五、后续注意（不执行，仅建议）

1. **别再手工双击 08b**。要开服就用 `00_一键启动全部.bat`，它只起 3 个 NPC 客端，不会多占 1.6 GB。
2. 若将来真要在房屋刷怪/开副本，需要**同时**把 `ChannelInfo.xml` 的 `group1 LoadField` 改 `true` 并把 `$ENABLE_HOUSE_NPC` 改 `$true`，否则开了也白开。
3. `08b` 里的 `/AFFINITY 4` 在 ClientD 上实测未生效（四个 ClientD 的 `ProcessorAffinity` 都是 63 = 全核），属已知偏差，本轮不修。

## 六、执行边界

本轮**未停止、未启动、未重启任何进程或服务**，未改启动脚本，未改 `ENABLE_HOUSE_NPC`，未删除任何文件。
