# -*- coding: utf-8 -*-
p = r"D:\g20s2\docs\G20魔改知识档案.md"
entry = """

---

## 181. 1.5.46 关闭左下角"雪花按钮"—— 真因是限量版活动入口（GUI_shiningCoin_popup），并更正第 180 条（2026-12-05）

**本条目更正第 180 条**：180 条断言"雪花 = EventMiniPopUpPage 活动小弹窗，删除即解决"，实测证伪 —— 1.5.45 发版后玩家更新，雪花按钮照旧显示。180 条的诊断链条本身是错的（把"窗口最小化气泡"外框当成了目标）。

**现象**：画面左下角聊天框上方有一颗蓝色圆角方块 + 底部小三角尾巴的按钮，图标为白色六角雪花；可拖动（三次截图位置不同）；点开弹出一个空白大窗（左上放大镜与"…"工具条），关不掉、每次进游戏都在。签到入口 12-04 已关闭，它照旧。

**真因（实测证据链）**：
1. 图标本体：`gfx\\gui\\gui_shiningcoin_popup.dds`（64×64），图案就是"蓝色圆角 + 白色六角雪花"，与截图肉眼一致。**名字里没有 snow**，所以按 snow / winter / christmas / xmas / ice / festival 等主题词搜资源一路搜不到，这是前几轮全部扑空的直接原因。
2. 唯一 UI 引用：扫 `470_SQ.pack` 全部 xml，引用 `GUI_shiningCoin_popup` 的只有 `db\\layout2\\event\\eventpopupbuttonlistview.xml`（另一处 `db\\basiceventlist.xml` 只是事件名 `2016shiningcoin` 撞词，与图标无关）。
3. 该文件里两个按钮用它，条件都是服务端下发的活动布尔值：
   - `<if __locale="japan|china|taiwan" condition="[@limited_edition_event;bool]">` → `LimitedEditionEventButton`（中国区走这条）
   - `<if condition="[@limited_edition_multicoin_event;bool]">` → `MultiCoinLimitedEditionEventButton`
   另有 `<if __locale="korea|usa" ...>` 同条件（图标是 GUI_wing_popup，韩美区才用）。
4. 窗口为什么空白：点开的是 `db\\Layout2\\event\\limitededitioneventview.xml`（限量版商店界面），其商品表 `db\\LimitedEdition.xml` 里 china 只有 7 条（ClassId 19570/19571/17744/17745/50956/17746/17747），且有 `MultiCoinLimitedEdition.xml` 的 china 硬币条目 Begin/End 全部停在 2019 年 —— 数据过期，界面渲染为空。
5. 尺寸与位置吻合：该列表是 `width=130 height=30` 的悬浮窗，ViewBox 行高 60、单按钮 76×60，只有一项显示时就是一个 130×60 的可拖动小窗。

**处置（服务端 + 客户端双改，注释而非删除，便于回滚）**：
- 服务端：`D:\\g22\\_newshop\\server\\GameServer64_ch1\\data\\db\\Layout2\\event\\eventpopupbuttonlistview.xml`，把三个 `@limited_edition*;bool` 的 `<if>` 块整段包进注释，标记 `<!-- [G22 2026-12-05 关闭限量版活动入口] ... -->`，文件 7056 → 14330 字符（UTF-16），XML 校验通过，备份 `.bak_1205_limited`。
- 客户端：同样处理 `470_SQ.pack` 内 `db\\layout2\\event\\eventpopupbuttonlistview.xml`（原版 5678 字符 / 11358 字节 UTF-16LE 带 BOM，无任何 G22 标记），源文件 `D:\\g22\\_tools\\_smartcontent\\_cur4\\new_eplv_1546.xml`（11574 B），补丁脚本 `D:\\g22\\_tools\\_patch_limited1546.py`（沿用包尾追加 + 改索引头 24 字节的做法）。
- 未动 `LimitedEdition.xml` 商品数据（那需要重启 GameServer 才生效，玩家要求尽量不重启）；若日后要彻底下线限量版商店，再单独处理。

**发布一致性（1.5.46）**：
- `470_SQ.pack` = 433,534,938 B，sha256 `ae4ceb56696ec89a62f14165aeabbebe8a5875764c95d9fe96e42a29117e8945`（本地与 `_master\\updates\\package` 副本一致），补丁后条目回读 sha 与源文件 match。
- `470_SQ.pack.chunks` 重算 414 块 / 20.5KB（未加 -Force，其余 67 个大文件按时间戳自动跳过）；包备份 `470_SQ.pack.bak_limited_20261205_*`。
- `Launcher\\files.txt`（179,302 B）470 行改为新大小与新 sha（保留行尾 `C` 标记），备份 `files.txt.bak_1205_1546`；`files.txt.sig` 344 B，自验 + 启动器公钥双验 True，旧 sig 备份 `files.txt.sig.bak_1205_1546` 与 `.bak.20261205_202502`。
- `version.txt` 与 `D:\\MabinogiPotato\\version.dat` 均 1.5.46；`site_selfcheck.ps1` 13 项全 PASS。

**回滚**：把 `470_SQ.pack.bak_limited_*` 覆盖回去 → 重算 chunks → files.txt 换回备份里的 470 行 → 重签名 → version 回 1.5.45 → 自检；服务端文件用 `.bak_1205_limited` 覆盖即可。

**经验（写进流程）**：
- 定位游戏内图标**不要按图案主题词搜资源名**——资源叫什么完全由美术/程序随手定（雪花图叫 shiningCoin）。正确顺序是：先从截图取形 → 在 `gfx\\gui` 里按尺寸（如 64×64、256×96、128×64 这类小图集）批量导出比对 → 找到唯一资源名 → **反查引用它的 xml** → 顺着 `<if condition="[@xxx_event;bool]">` 找到活动开关。
- 判断"服务端改 UI 是否有用"要看客户端是否有同名副本：`470_SQ.pack` 内 `db\\layout2\\...` 才是客户端真正绘制用的那份，服务端同名文件只是镜像。**两边都改最稳**（本轮即双改）。
- 前几轮误判的共性：拿"窗口外观特征"（气泡、内嵌浏览器、最小化按钮）去反推系统，而没有先锁定图标资源本身。
"""

with open(p, "r", encoding="utf-8") as f:
    old = f.read()
with open(p, "a", encoding="utf-8") as f:
    f.write(entry)
with open(p, "r", encoding="utf-8") as f:
    new = f.read()

print("before chars", len(old), "after chars", len(new), "added", len(new) - len(old))
import os
print("file bytes", os.path.getsize(p))
