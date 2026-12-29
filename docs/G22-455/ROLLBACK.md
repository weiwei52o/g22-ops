# G22-455 逐项回滚方案（ROLLBACK）

> 配套 `FIX_PLAN.md`。**本轮所有修改项均 NOT IMPLEMENTED，故本文件是「执行时怎么退回去」的预先方案，不是已发生回滚的记录。**
> 禁用：`git push --force`、`git reset --hard`、`git commit --amend`、`git rebase`、移动或覆盖任何既有 tag。回滚一律用「恢复备份文件 + 新提交 + 新 tag」。

## R-00 通用回滚前置（每项都适用）

1. **现役基线（本轮回滚锚点）**

| 文件 | 大小 | SHA256 |
| --- | --- | --- |
| `GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint` | 13,896 | `8FC4DABAF3D5F507F7D43A09535681BC7D2821D32E9C79B5BED8BDCB878FFCF2` |
| `GameServer64_house\...\youyou.mint` | 13,896 | 同上 |
| `D:\g22\_newshop\server\GameServer64_ch1\...\youyou.mint` | 13,896 | 同上 |

2. **既有历史备份（可直接作为更早基线，勿删勿改）**

| 备份 | 大小 | SHA256 | 说明 |
| --- | --- | --- | --- |
| `03_Project_Memory\_backups\20261223_125918\youyou.mint` | 1,512 | `9E7581490911F8F962A2714B6A1C604F0997C1FD4685D98C1FBCDD404FE58208` | G22-295B 改造前原版（含 `@enter`） |
| `_backups\g244_postcrash_snapshot_20261221\{ch1,house}\youyou.mint` | 1,516 | `E57AE9C7B408BF98…` | 更早快照（同哈希两份） |
| `_backups\g244_wushi_hide_20261221_215648\youyou_*_r21.mint` | 1,506 | `8BAD3EE25BCB55C9…` | 外观隐藏阶段 |
| `_backups\g244_room213_20261221\youyou_.mint` | 1,512 | `9E758149…` | 与 20261223_125918 同哈希 |

3. **回滚动作固定三步**：①把备份文件覆盖回三处现役路径（UTF-16LE BOM 原样字节复制，不重写编码）；②三处哈希必须一致；③重启服务前先记录当前哈希，重启后实机确认对话/商店恢复。

## R-01 回滚 F-01（对话文案）

- **触发条件**：改后出现对话乱码、对话卡死、NPC 无法对话、或幽幽认为新文案不合适。
- **步骤**
  1. 从本次改前备份 `_backups\g22_455_<时间戳>\youyou.mint` 复制回三处现役路径。
  2. 断言三处 SHA256 = `8FC4DABAF3D5F507F7D43A09535681BC7D2821D32E9C79B5BED8BDCB878FFCF2`。
  3. 若时间戳备份不可用，用 house 副本反向覆盖 ch1（改前三者同哈希，互为备份）。
- **不可逆风险**：无（纯文本行替换，字节级可还原）。
- **不要做**：不要用 `_backups\20261223_125918\youyou.mint`（1,512 B）回滚——那会**连带恢复 `@enter` 传送入口**，属于把已完成的 G22-295B 删除动作回退。

## R-02 回滚 F-02（补第 60 条 `40000019`）

- **触发条件**：该件在游戏内显示 `?`/名称异常、无法购买、或引起商店加载报错。
- **步骤**
  1. 删除 F-02 追加的那一行 `npcshop.AddItemEx(tabname, \`id:40000019 count:1 price:100000);`。
  2. 或直接整文件恢复本次改前备份（推荐，避免手工行编辑污染编码）。
  3. 断言 `AddItemEx` 行数回到 75；`E04` 对账回到 `MATCH=59 / MISSING_IN_SHOP=1`。
- **若做过 pack 等长补丁**：pack 回滚必须用改前 pack 备份整体还原（禁包尾追加后的「切片回退」），并复核 pack 大小与条目数 8,409 未变。

## R-03 回滚 F-03（16 件去留）

- 选项 A（维持现状）= **无改动，无需回滚**。
- 若执行选项 B/C 后要退回：整文件恢复改前备份；断言 `AddItemEx` 行数回到 75、Tab 数回到 4、`[0]`/`[1]` 商品回到 11/5。

## R-04 回滚 F-04（NPC 名称）

- 若只做了服务端 `NpcInfo.xml` 的 `LocalName` 变更：把 `NpcInfo ID="7348"` 那一行恢复为 `LocalName="幽幽"`（原样字面量），三处 `NpcInfo.xml` 同步，断言 SHA256 回到 `15A6D393524CC98D44565456A545D6C3F6265EBB614670412AFD2BFC88AE3A0C`。
- 若做过客户端 `470_SQ.pack` 等长补丁：必须用改前 pack 备份整包还原，并复核 pack 字节数（433,536,262）与条目数（8,409）与 `npc`/`itemdb` 关键条目哈希。
- **注意**：`NpcInfo.xml` 是三处同哈希文件（ch1 / house / `_newshop`），任一处漏改会造成 ch1 与 house 显示不一致。

## R-05 回滚 F-05（7300–7302）

- 本项建议不动；若已动，恢复 `NpcInfo.xml` 与 `NPC.xml` 到改前备份（两文件都要），断言 `NPC.xml` ch1 `456B33A6B0D96EAF…` / house `81F5067B9C83076D…`。

## R-06 回滚 F-06（多版本治理改名）

- 把 `shangdian.mint.inactive_20260715` / `.inactive_20240302` 改回原名即可，内容未变（哈希 `1CFE6EE84A11B85A…` / `BE8664E44D2C8B95…`）。

## R-07 回滚 F-07（Tab 改名）

- **两处必须同时回退**（`AddTab("[3]…")` 与 `tabname = "[3]…"`），否则会出现商品挂空 Tab。
- 回退后断言：`AddTab` 4 次、`tabname` 赋值 4 次、四个 Tab 字面量各出现 2 次（`[0]`/`[1]`/`[2]`/`[3]`）。

## R-08 回滚 F-08（价格）

- 若调整了 5 件点卷档价格：逐行恢复原 price 字面量（400000000 / 2000000000×3 / 1000000000），或整文件恢复改前备份。

## 交付物回滚（Git 侧，本次已冻结）

- 本轮交付只新增 `docs\G22-455\`、并打 tag `g22-455-final`。**不移动任何既有 tag**（`g22-450-final`、`g22-452-final`、`g22-453-final`~`-r7`、`g22-454-final`、`g22-454-final-r1`、`g22-454-final-r2` 全部保持原指向）。
- 若交付文档需更正：**只追加新提交 + 新 tag（`g22-455-final-r1`、`-r2`…）**，不改历史提交、不改旧 tag。
- 若需撤回本轮交付：同样用「新提交删除文件 + 新 tag」，不做 `reset --hard`、不做 `push --force`。
