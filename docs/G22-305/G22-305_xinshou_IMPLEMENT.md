# G22-305 实施记录：新手首次接待合并为一次对话（xinshou.mint 双服）

- 日期：2026-12-24
- 任务书：《G22-新手引导-莱恩首次接待流程合并》
- 目标：把「首次对话只发骑士团传送书、第二次对话才接 200804」的两段式合并为一次完整自然对话
- 台账：CHG-20261224-006 ｜ 待办：TODO-20261224-004 ｜ 报告（方案）：G22-305_REPORT.md

## 一、改动文件（唯一对象）

| 项 | ch1 | house |
| --- | --- | --- |
| 路径 | `01_Server\Production\GameServer64_ch1\data\script\Zhengzong\xinshou.mint` | `01_Server\Production\GameServer64_house\data\script\Zhengzong\xinshou.mint` |
| 改前 | 149,764 B / `680839f9c8a11cdbbe894dba603cc974b79ffa9e9da1c6e4289f9d232ec3ec8f` | 同上（两份原本逐字节一致） |
| 改后 | 151,298 B / `1827ba03a72252479c1fbe5f054ec833430b6139e9aecbe6b48bbed0711eaf37` | 同上（两份改后逐字节一致） |
| 备份 | `03_Project_Memory\_backups\g305_xinshou_20261224_110225\ch1\xinshou.mint` | `...\house\xinshou.mint` |

行数 3,531 → 3,556；UTF-8 **BOM `EF BB BF` 保留**；CRLF 保留（3,530 处，文件尾 0A）。

## 二、机制取证（E1）

- 200804「[教程]骑士团的圣杯」`data\db\GameQuest\Tutorial\200804_Knight.xml`：`processtype=process_completly`、`noquit=true`、`feature=gfTutorialRenewal2015`；两个目标分别是关键字 `tutorial_knight_1`（跟接待员对话）与 `tutorial_knight_2`（用传送石）；奖励 exp 50000 / 50102001 / 50102003 / 50001002 / AP 50。
- 200805「[教程]圣杯的能力」`200805_Knight2.xml`：目标 `tutorial_knight_3`；门槛由 `xiuanjiaoxue.mint` 的 `GetCumLevel()+GetLevel()>999` 控制（本轮**按任务书要求未改**）。
- 旧两段式成因：首谈命中 `HaveQuestTemplate(200804) && 完成数==0` 分支 → 只发书 + `AddKeyword(tutorial_knight_1)` → `return`；二谈该分支失效，落到 `if(圣杯<1){ ... player.AddGameQuest(200804,0); }`，这句**没有守卫** → 客户端再弹一次任务说明。
- 200804 由谁放入任务列表：`data` 全树无脚本证据，判为引擎按 `gfTutorialRenewal2015` 特性放行，INFERRED（PENDING-1，需只读 SQL 或新建角色实测）。

## 三、改法（S0–S3 状态机，锚点 = 关键字）

1. **S3 已完成**（`IsQuestCompleted(200804)`）→ 完成态对话，指向敦巴伦卡沃尔；**最先判定**，从根上杜绝重接。
2. **S0 首次接待**（`!HaveKeyword(tutorial_knight_1)`）→ 一次说完：欢迎与骑士团介绍 → 传送石用途 → `AddGameQuest(200804,0)`（守卫 `!HaveQuestTemplate && !IsQuestCompleted`）→ 发 `50000002` 骑士团传送石（`数量 < 1` 才发）→ `AddKeyword(tutorial_knight_1)` → 训练内容/目标/注意事项。
3. **S1 已接待未训练** → 后续引导话术；书丢失才补发，任务在册不重接。
4. **S2 圣杯补发**（`30000002 < 1 && 有 tutorial_knight_2`）→ 原逻辑原样保留（`SCORE` + `InventorySynchItem`）。
5. **200805 补发**原样保留，等级门槛未动。
6. 删除的唯一旧代码：无守卫的 `AddGameQuest(200804,0)`。

顺序为「接任务 → 发书 → 写关键字」，任一步掉线后状态机自愈，不会出现「有书无任务」的半截状态。

## 四、静态验证结果

- BOM：首字节 `EF BB BF` ✅（首版写成 `0D 0A 2F` 是因为 `UTF8Encoding($false).GetBytes()` 不写 BOM，已补写三字节）
- 花括号 678 / 678 平衡 ✅；圆括号差值 −3（与改前基线一致，非新增）✅
- 反引号、单双引号逐行偶数配对 ✅
- `AddGameQuest(200804` 仅 2 处且均在守卫内 ✅；`(200805` 1 处 ✅
- `骑士团执事` 残留 0 ✅；旧四句与旧收尾文案残留 0 ✅
- 服务菜单段（L117–150）与 `_g22welfare` 开关原样保留 ✅
- 两服 SHA256 完全一致 ✅

## 五、实机验收：PENDING（8 项，未做）

任务书明令不重启 CH1、不启动 house，故以下全部 PENDING，不得视为 PASS：

1. 新角色首次对话一次完成接待 + 200804 接取 + 发书
2. 重复点击不重复发书、不重复接任务
3. 已接取未训练玩家的引导话术
4. 已完成玩家不复接
5. 传送石丢失正确补发
6. 中途下线重登状态不倒退
7. 训练场打 BrownFox 写 `tutorial_knight_2` 后回头对话不重接
8. 启动时 xinshou.mint 编译无错、新 `.code` 生成、21020/11022 LISTENING、`.noti` 无新 `SetTerminated`

## 六、回滚

用备份覆盖两份现役 `xinshou.mint`，复核 SHA256 = `680839f9c8a11cdbbe894dba603cc974b79ffa9e9da1c6e4289f9d232ec3ec8f`，重启 CH1 生效。house 未启动，无需处理进程。

## 七、纪律记录

未重启 CH1、未启动 house、未修改数据库/角色数据/其他脚本/客户端资源、未删除旧 `.code` 与日志、未建测试服。200805 等级门槛未改。
