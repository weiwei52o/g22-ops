# -*- coding: utf-8 -*-
import io, os
p = r'D:\g20s2\docs\G20魔改知识档案.md'
txt = """

---

## TOOL-20261215-040 全链路数据体检 + 掉宝死 id 清理 + 登录服冷启动崩溃定位

**一、数据链路体检（服务端全关状态下离线做，结论：玩家可见的坏数据为零）**
- NPC 商店：8,597 个 .mint、10,952 条 `AddItem(tabname, id[, price])`，逐条比对 itemdb，仅 2 处命中"库里没有"，均为正则误判（`player.AddItem(2083,1,...)` 的第二参、`me.AddItem(65003,20)` 的数量）→ 真正卖不出来的物品 0 个。
- 商城 webshop：957 个商品全部有效；type=3 宠物取种族号、type=2 角色卡取卡片号，本就不在 itemdb。被判"缺脚本"的 4 个（96068 机械背包盒 / 91253 宠物训练工具 / 86040 转生秘药 / 50002008 世界树刻印催化剂）都是引擎内建或纯材料，不看 item<id>.mint。
- `data\\db` 下所有 XML 的 `ItemID="…"` 引用：只有 `Dissolution.xml` 一个占位 `888888`，其余全部命中 itemdb。
- 物品集比对：服务端 itemdb 38,102 条 = 客户端 `pack20250523.pack1` 的 `db\\itemdb.xml` 38,102 条，**双向差集为 0**（这是"不会再出现问号物品"的硬证据）。470 pack 是 39,708 条另一份，缺服务端那 40 条自制物，但客户端先读 pack1，不影响。

**二、掉落表 RandomItemSet.xml（21MB，UTF-16）**
- 2,108 个 `<Set>`，其中 90 组引用了本版 itemdb 里不存在的 id（共 203 种，如 76424-76435、93476-93480、96256、96622、28979…），全部是"新版官方物 + 旧 itemdb"的产物，470 pack 里也没有。
- 逐条查引用方：90 组里只有 1 组被脚本使用——`Event\\g20_DGC.mint:6378` 的 `SetItemSet(_iz, _charsMemberId, 3001)`，而 3001 只是**NPC 读书动画时手里那本书的模型池**，不是奖励。缺的 2 件是 28979 / 28981（各 Rate=50）。
- 处置：从 3001 组删掉这 2 行，ch1 / house / LoginServer64 三份同步。改后三份逐字节一致：21,364,462 B，sha256 前 16 位 `E697C748570E16E2`。备份 `RandomItemSet.xml.bak_20261215_dropfix`。
- 工具：`D:\\g22\\_tools\\_fix_set3001.py`（默认 dry-run，`--commit` 才写）。

**三、脚本死引用扫描（58 处，只补 1 处）**
- 全量扫 `extern (`…`)` / `AddPuzzle(`…`)`：58 处指向不存在的 .mint。分类后真正缺文件的只有 5 个：`dungeon2\\puzzle_20190901_Anniversary.mint`、`data/script/Puzzle/comDamage.mint`、`dungeon2\\puzzle_spawn796007.mint`、`dungeon2\\890003_Memory_Of_Erinn.mint`、`puzzle/test/SwitchDoorTest.mint`；其余是 `puzzle_UCD_`+变量拼接、`780xxx_G20_*.mint` 字符串（客户端演出脚本）、`/data/...` 前导斜杠等误报。
- 处置：只补 `data\\script\\Puzzle\\comDamage.mint`（从 `dungeon2\\comDamage.mint` 原样复制，65,264 B，sha256 前 16 位 `D1C7EFBC55081F8A`），因为 `dungeon2\\2309151Test.mint:150` 把路径写成了 `data/script/Puzzle/`。十周年那 4 个无源文件可补，`20190901_10th_aniversary` 在副本表里也没登记，进不去，不动。

**四、LoginServer2 崩溃定位（重要，之前误判过）**
- 证据链（Windows 事件日志 + LoginServer64 目录）：12/14 21:26:35 Coordinator 与 Login 断开（停服开始）→ **21:31:59 `login system booting failed - can't connect to data base`**（LoginSystem.cpp:762 的 ASSERT）→ 21:32:21 `Application Error: LoginServer2.exe` 写 dmp → 21:36:26 重试成功 `database successfully connected` → 21:39 各服连接正常。
- 也就是说：**它崩在冷启动阶段，被 `_start_login.ps1` 的重试救回，实际中断约 4 分钟，不是运行期随机崩**。12/8 11:29、12/10 15:11 两次同因。
- `_start_login.ps1` 已有的保护：等 XMLDB 工作集稳定 20s → 已有实例先给 60s → 监听窗口 300s。**缺口**：等 XMLDB 的循环是 `for ($t=0; $t -lt 300; $t+=5)`，超时后不报错，仍然继续启动登录服 → 于是撞上 XMLDB 未就绪再 assert。
- 因为规矩是"勿改启动脚本"，本轮**没有动** `_start_login.ps1`；如要彻底消掉，只加一句"XMLDB 未出现/未稳定就 exit 1"即可，改前需用户点头。
- 另：`LoginSystem.cpp:762` 连的是 `DATABASE_ADDRESS=127.0.0.1 / DATABASE_PORT=13001`，即 XMLDB，不是 MSSQL 本体。MSSQL$SQLEXPRESS 目前是 Automatic + DelayedAutostart=1，`is_auto_close_on=0`、`is_auto_shrink_on=0`，不是它的问题。

**五、幽幽宝宝"外观"日志（不动）**
- 每次登录刷 3 条 `IInventory::AddItem - invalid item added to equip slot (Pocket Id : 8, Item Type : 3)` + `There is no face or hair(幽幽宝宝)`。
- 实查：角色 4,503,599,627,935,496 的 pocket 8 是 `18513 Spike Cap`（头装备，正常）；DB 里 `character_shape` 只有 34 行、shapeid 4~85（装备收藏/外形），没有任何 face/hair 字段或表；`CharItemSmall/Large/Huge` 里也没有 /hair/ /face/ 类物品。
- 视觉无异常，属"服务端每次加载外观失败一次再继续"的噪音，改它需要写角色数据并开服验证，收益低，本轮未动。

**六、其它结论**
- 12/13 那份 1MB 的 `Log20261213.error` = 7,194 条 `stdapi_splitstringex::Operate: orgStr is empty`（脚本对空串做 SplitString），当天集中爆发、之后未复现，属噪音。
- 本次改动清单：RandomItemSet.xml × 3（清 2 行）、新增 `script\\Puzzle\\comDamage.mint`。全部在服务端全关状态下完成，未动 itemdb、未动脚本逻辑、未动启动脚本。
"""
with io.open(p, 'a', encoding='utf-8', newline='') as f:
    f.write(txt)
print('ok', os.path.getsize(p))