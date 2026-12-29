# G22-465｜R2 候选复核与 effecttool 修复候选制作

- 任务性质：只制作、只审查候选件。**未部署、未回滚、未启停或重启正式服、未运行 BAT/CMD、未进游戏、未建测试服**。
- 唯一生产源：`D:\G22_CENTER\01_Server\Production`（ch1 / house 各 3 个目标文件，本轮部署前基线哈希见下表）。
- 交付根：`D:\G22_CENTER\07_Deploy\G22-465\`
- 上游：`G22-463`（v1 候选）、`G22-464`（R2 候选 + 复核依据）。**本轮未覆盖、未修改 463/464 任何原候选件**（只读打开并重算哈希，见 `CANDIDATE_MANIFEST.csv`）。

## 一、生产基线（本轮实测）

| 系统 | 文件 | 字节 | SHA256 |
|---|---|---|---|
| ch1 | `data\script\dungeon2\comReward.mint` | 40,581 | `9DF69DEFCAC9051CC4E682EC63330679B91C82CB1639E37B7A62A935CEBD03AE` |
| ch1 | `data\script\Event\prop_event.mint` | 338,270 | `AEB15E7EDE528C21761146CA224F4F02CAD1862F05F94973DF23BE7CB611C526` |
| ch1 | `data\script\Zhengzong\itemnpc\effecttool.mint` | 43,816 | `0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084` |
| house | 同上三个 | 同上 | 与 ch1 逐字节同（三份哈希一致） |

## 二、结论摘要

| 段 | 对象 | 裁定 |
|---|---|---|
| A | `comReward.mint::RewardMessage`（R2） | **不可部署**。补偿方向写反（补 `_short` 而非 `_removed`），构成「凭空多发矿石」缺陷；另有一处与原件语义分叉。需 R3 修订，本轮只给代码级修订建议，不生成 R3 文件（未授权）。 |
| A | `prop_event.mint` 四档（R2） | **结构可复核通过**：四档扣签核对/失败补回方向正确（补 `_removed` 或原数 N），数量语义等价可证；**展示语义不可证等价**，新增展示类 BLOCKED 两条；补偿失败类 BLOCKED 仍成立。 |
| A | `AddItemEx(..., true)` 参数语义 | **BLOCKED**。两个 bool 的静态语义不可从二进制取得；只能证明「官方 22 处同型用法存在」，不能证明「与原 `DoStript`/`RcvItemWithRewardView` 展示等价」。 |
| B | `effecttool.mint::UpdateTool` | **候选件已制作**（candidate/rollback/diff/证据齐备）。静态三重区域一致性全部 True，编码 UTF-8+BOM、CRLF、无裸 LF 与原件一致。**满包实机验证列为待授权事项**。 |
| C | `ItemDropType.xml` | **维持关闭**：不同步、不覆盖、不再扩查；`CItemDropMgr` 是否被 Coordinator 加载维持 UNKNOWN（沿用 G22-464 结论，未改写）。 |

## 三、A 段要点（详见 `R2_TRANSACTION_REVIEW.md`）

`comReward` R2 缺陷原文（`candidate_r2\ch1\comReward.mint:1128-1140`）：

```
1128: int _removed = _player.RemoveItemCls(40000041, _needcount);
1129: if (_removed < _needcount)
1131:     //实扣不足：先回收本次新建的 1 把钥匙（释放 2x2 空位），再按差额补回矿石
1132:     int _keyremoved = _player.RemoveItemCls(_keyid, 1);
1133:     if (_keyremoved > 0)
1135:         int _short = _needcount - _removed;
1136:         if (_short > 0){item _oreback = _player.AddItemEx("id:40000041 count:"+ToString(_short), false);}
```

已扣走的是 `_removed` 个矿石，应补回 `_removed`；现补的是「没能扣到的差额」`_needcount - _removed`。若 `_removed = 0`，则补回整整 `_needcount` 个矿石 —— 材料一枚没扣，反而净增 N 枚。这是本次复核最重要的否决项。

`prop_event` R2 四档则方向正确（`_removed < 30|15|30|50` 时补回 `_removed`；发放失败时按原数 `30|15|30|50` 补回），四档结构完全一致，第 4 档尾部 `ShowCaption(["event.prop_event.300"])` 保留。

## 四、B 段要点（详见 `EFFECTTOOL_CANDIDATE.md`）

| 项 | 生产原件 | 候选件 |
|---|---|---|
| 字节 | 43,816 | **45,267** |
| SHA256（ch1 = house） | `0B19F77C…75084` | **`21EA82705704DCC83B2E7200E0BEA968DA51B644D57FC877CA5FC62001FA787C`** |
| 编码 / 换行 | UTF-8 + BOM / CRLF | UTF-8 + BOM / CRLF（裸 LF 0） |
| 变更区域 | — | 仅 2 处：调用点（生产 34 行）与 `UpdateTool` 函数（生产 468-495） |
| 区域外字节 | — | 前缀 / 中间段 / 尾部三段逐字节相等，均为 True |
| 函数花括号净配平 | — | 0 |

## 五、交付物

`REPORT.md`、`R2_TRANSACTION_REVIEW.md`、`EFFECTTOOL_CANDIDATE.md`、`BLOCKED_ITEMS.md`、`CANDIDATE_MANIFEST.csv`、`EVIDENCE_MANIFEST.csv`、`SHA256SUMS.txt`；`candidate\{ch1,house}\effecttool.mint`、`rollback\{ch1,house}\effecttool.mint`、`diffs\effecttool.mint.diff`、`evidence\*`、`tools\*`、`logs\*`。

## 六、Git 回执

| 项 | 值 |
|---|---|
| 仓库 | `D:\G22_CENTER\04_Repository\g22-ops`（远程 `origin` = 内网 Gitea，`github` = GitHub 镜像） |
| 文档提交 | `552ecf2eb0cbc0b6d716cb5752b4b6920813c45c`（父提交 `d75032125477e870b8e4a60f27bc2749e6c54f4b`） |
| 后续小提交 | 回执段与清单同步、logs-only 追加（`ca50cf4`、`85827ae` …），均为普通新增提交 |
| 最终 HEAD | 以 `logs\THREE_END.txt` 与 `logs\SELFCHECK.log` 记录的值为准（本文档不再重复，避免自我引用） |
| 三端 main | local = gitea = github（以 `logs\THREE_END.txt` 记录的哈希三者相同为准） |
| tag 总数 | 30（与基线相同，未新建、未移动） |
| 提交方式 | 普通新增提交；未使用 force / reset / rebase / amend |

仓库副本只收文档、diff、evidence、tools、logs；`.mint` 二进制按 G22-463 惯例不入仓库，字节保真以 `SHA256SUMS.txt` 与 `CANDIDATE_MANIFEST.csv` 为准。

## 七、边界遵守
未部署、未回滚、未启停或重启服务器、未运行 BAT/CMD、未进游戏、未建测试服/隔离服；未修改生产文件、数据库、配置、商城、NPC、`FieldQuestServer.xml`；未触碰保护账号 `1111`/`123123`；Git 未使用 force/reset/rebase/amend；未删除 G419-05 尾分号；未同步 ItemDropType 或 ItemDB/Auction 三表；正式服停止事件结论保持 UNKNOWN，未扩查。
