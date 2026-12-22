# -*- coding: utf-8 -*-
import io

p = r'D:\g20s2\docs\G20魔改知识档案.md'
t = io.open(p, encoding='utf-8-sig').read()

sec = '''
---

## 2026-12-06 1.5.58：转生界面「试穿服装」假控件（BUG-20261206-003 / CHG-20261206-015）

**现象**：转生/建角界面左侧面板「试穿服装 → 类别1 / 类别2 / 类别3」三个复选框点了不换装。

**根因（CONFIRMED，解包取证）**
- 转生窗口 `db\\layout2\\newcharacter\\renewal\\newcharacter2renewal.xml`（根节点 `<RebirthCharacterRenewal>`）里，官方控件 `PreviewTitle` / `PreviewFrame` / `PreviewButton1~3` **一直是** `visible="false"` + `__feature="gfTutorialRenewal2014"`，坐标 Text `x=288 y=355` 120×25、Frame `x=284 y=359` 115×80、CheckBox `y=10/30/50` 115×20。
- 12-03 为缩小发色色板排版，在 `appearancechangeframe.xml`（嵌在转生窗口内的发色面板）**新建了 4 条同名装饰控件**（`_LT[xml.layout.1440~1443]`，y=232/254/276/298，width=120 height=22）。玩家看到并点击的是这份副本 —— 纯视觉，客户端没有对应绑定。
- 两处同名控件并存，是"看着能用、点了没反应"的直接原因。

**一个重要判断依据**
`gfTutorialRenewal2014` 这个 feature 还挂在同文件的 `recTalentIco`（`visible="true"`，才能选择图标）和 3 个 `ToolTip` 上 → 该 feature 在本客户端**是开启的**（否则才能图标也不显示）。所以去掉 `visible="false"` 后控件会被创建，点击**有希望**落到官方逻辑（INFERRED，待实机验证）。

**修法（1.5.58，包大小不变）**
1. `appearancechangeframe.xml`：删掉 `PreviewTitle` + `PreviewButton1/2/3` 四条装饰控件与注释，13,920 → 12,580 B。
2. `newcharacter2renewal.xml`：原件坐标恢复（见上）并去掉 `visible="false"`，保留 `__feature`，japan 分支保持隐藏，21,432 → 21,396 B。
3. `place_pack_free.py` 写空档，包大小 433,534,938 不变；chunks 414 块里只有 407 / 413 变化 → **玩家只下约 2MB**。
4. 发版 1.5.58：`aa33afe82b44a9b42e6ea58dd8df27d276f9443ea456e8e7fe5c1d8640644c36`，三通道 sig 重签 344 B。

**判别口诀（下次遇到"点了没反应"先做这个）**
1. `_LT` 文案是 `类别1/2/3` 这种占位符 → 十有八九是官方未完成功能，不是我们弄坏的。
2. 同名控件在多个 XML 里并存 → 一定有一份是"画上去的"，按绘制顺序后者在上，点击落到后者。
3. 客户端 exe 里搜不到控件名**不能**当证据（`SelectColorBox` 这种一定在用的也搜不到，UI 名字是编译进二进制的），只能靠行为验证。

**回滚**：`470_SQ.pack.bak_previewfix_20261206`（= 1.5.57，`DF3864DC…`）。

**待验证**：开服进转生界面，① 三个框是否照旧原位显示；② 勾选后角色预览是否切换。若显示但无反应 → 判为官方未完成品，改回隐藏。
'''

if '1.5.58：转生界面「试穿服装」假控件' in t:
    print('已存在，跳过')
else:
    io.open(p, 'w', encoding='utf-8-sig', newline='\n').write(t.rstrip('\n') + '\n' + sec)
    print('已追加知识档案，新长度', len(t) + len(sec))
