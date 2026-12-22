# -*- coding: utf-8 -*-
import io

CHG = """
### CHG-20261206-012 ｜ 全量复查：频道间数据不同步、掉宝表旧版、NPC 残留，全部对齐
- 时间：2026-12-06 15:44
- 触发：用户问"为啥又发现这么多问题"，要求再排查一轮。
- 排查方法升级（关键）：以前按"文件大小"判差异，而**服务端多数表是 UTF-8，客户端 pack 里是 UTF-16，同一内容大小恰好差约 2 倍**，导致大量假差异。新脚本 `_tools/_audit2.py` 走"解码 → 去 BOM → 统一换行 → 逐行去尾空白 → 比较"，重审全部 2030 个同名条目：**一致 1904 个，真正不同只有 126 个**。
- 逐项结论：
  1. `db/itemdb.xml` 客户端 91,842,294 B / 服务端 44,077,372 B —— **纯编码差异**，解码后客户端 45,878,452 字符、服务端 44,035,276 字符，ID 集合比对：客户端 39,708 个、服务端 38,102 个。
  2. 服务端独有 40 个道具（100000~100026 自定义武器、50100039~50100051 礼盒）客户端没有。全库 11,952 个文件搜引用，**只有 100000 被 BeadEventDesc.xml 引用一次**，其余零引用，是 GM 刷物残留，玩家碰不到。
  3. 126 个真差异里，绝大多数是客户端更完整（官方原版）或排版/属性顺序不同：postview.xml 客户端是 2021 美化版（服务端为旧版）、enterworldviewdata.xml 客户端少 38 条加载图（美化缺失）、smartcontentmain.xml 只是缩进不同。
  4. house 频道与 ch1：归一化后 148 个文件不同，但其中 142 个只差 2 字节（属性顺序）；真正的实质差异只有 npc.xml（house 多 3 个 `_shangdian`）与 eventpopupbuttonlistview.xml（house 是未关闭活动的原版）。
- 修复 1（house 频道）：`GameServer64_house\\data\\db\\npc.xml` 用 ch1 版覆盖（已验证：house 删掉 3 个 `_shangdian` 后与 ch1 逐字一致），`layout2/event/eventpopupbuttonlistview.xml` 同步。备份 `.bak_20261206_housesync`。
- 修复 2（NpcClient 残留，**真 BUG**）：`NpcClient_ch1` 与 `NpcClient_house` 的 `NPC.xml` 仍含 3 个已下线站街商店 NPC（4,193,472 B）。删除后 4,189,544 B / `92FDF13E5D0F76AF`，与主服完全一致。备份 `.bak_housesync_20261206`。
- 修复 3（掉宝表旧版，**真 BUG**）：`NpcClient_ch1/house\\ItemDropType.xml` 仍是改造前版本——Drop3 掉 `(id:50100950)` 10 点券、概率 1500~4000；主服 `itemdroptype.xml` 早已是 `(id:60010031)` 50 点券、概率 7000。用主服版覆盖两份，849,262 → 849,460 B / `BB6B9E9BDBA5ADDD`。备份 `.bak_dropsync_20261206`。
- 修复 4：`GameServer64_house\\itemdroptype.xml` 同主服覆盖（原差 58 B 纯属性顺序），四份终态一致。
- **终态**：4 个目录的 npc.xml 全为 `92FDF13E5D0F76AF`（4,189,544 B），掉落表全为 `BB6B9E9BDBA5ADDD`（849,460 B）。
- 环境核实：运行中的 GameServer 路径 `D:\\g22\\server_yd\\server\\GameServer64_ch1\\GameServer(x64).exe`，其中 `server_yd\\server` 是 Junction → `_newshop\\server`，改的目录就是运行目录，无错位。当前只有 ch1 在跑（PID 14072，13:37 启动），house / NpcClient 未启动。
- 结论：无阻塞项。剩余已知瑕疵为加载图列表偏少（客户端 20 条 vs 服务端 58 条）与 39 个零引用残留道具，均不影响玩法。
"""

DOC = """
## 219. 为什么"问题总是一个接一个"——G22 双端不同步的三条根因（2026-12-06）

- **根因一：客户端 pack 是官方旧底子，服务端天天改，中间没有同步机制。** 服务端改任何表，客户端 pack 都不会跟着变；只有主动"提取 → 改 → 原地补丁 → 发版"才会同步。所以每做一次服务端改动，就多一处潜在不一致。这不是"又出问题了"，是"问题一直在，只是没被看见"。
- **根因二：服务端有 4 份数据目录，改动常常只落下 1 份。** `GameServer64_ch1`、`GameServer64_house`、`NpcClient_ch1`、`NpcClient_house` 各自一套 `data\\db`。本轮实测：11-29 删掉 3 个站街商店 NPC 只删了主频道，房屋服和两个 NPC 客户端都还留着；11-29 "掉宝统一 50 点券"只落到房屋服，NPC 客户端还是 10 点券的旧版。**以后每次改 db，四份都要过一遍，改完用 hash 对一遍。**
- **根因三：比对方法不对会制造大量假问题。** 服务端表多为 UTF-8，客户端 pack 内为 UTF-16，同一内容文件大小差约 2 倍（itemdb 91.8MB vs 44.1MB 就是典型）。按大小判差异会得出"131 个表不一致"的错误结论；按解码后逐行比较，实际只有 126 个不同，且多数是客户端更完整或排版不同。
- **正确的比对姿势**（脚本 `_tools/_audit2.py`）：
  1. 解码要自适应：BOM 判 UTF-16 / UTF-8，无 BOM 先试 UTF-8 再退 UTF-16LE（G22 的 itemdb 声明写 utf-16，实际是 UTF-8 BOM）。
  2. 归一化：去 BOM、`\\r\\n`→`\\n`、逐行 rstrip。
  3. 判方向：**客户端字符数少于服务端**才是危险（客户端缺内容）；客户端更多通常是官方完整版，无害。
  4. 兜底判据：条目级集合比较（道具 ID、NPC name），比文件级 hash 更能说明问题。
- **频道间比对脚本**：`_tools/_norm_cmp.py`（ch1 vs house）、`_tools/_npcclient_cmp.py`（NpcClient vs GameServer）、`_tools/_itemcmp.py`（道具 ID 集合）、`_tools/_itemref.py`（差异道具是否被引用）。
- **当前基线**（对齐后）：4 份 npc.xml `92FDF13E5D0F76AF`、4 份掉落表 `BB6B9E9BDBA5ADDD`。
- **遗留（可接受）**：客户端加载图列表 20 条（服务端 58 条）；39 个零引用残留道具；postview 等界面客户端比服务端新。都不影响玩法。
"""

for path, text in ((r"D:\G22_PROJECT_MEMORY\03_修改变更记录.md", CHG),
                   (r"D:\g20s2\docs\G20魔改知识档案.md", DOC)):
    with io.open(path, "a", encoding="utf-8", newline="\n") as f:
        f.write(text)
    with io.open(path, "r", encoding="utf-8") as f:
        print(path, "->", len(f.read()))
