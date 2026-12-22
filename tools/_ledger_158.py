# -*- coding: utf-8 -*-
import io, datetime

# ---------- 09 待办 ----------
p9 = r'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'
t9 = io.open(p9, encoding='utf-8').read()
anchor = '| TODO-20261206-005 | P3 |'
new_row = ('| TODO-20261206-006 | **P1** | 1.5.58 实机验收：转生界面「试穿服装 类别1/2/3」 | '
           '已把官方原件 `PreviewTitle/PreviewFrame/PreviewButton1-3` 恢复可见（288/355、284,359 115x80、CheckBox y=10/30/50），'
           '删掉 12-03 建的装饰副本；包大小不变，玩家只下 407/413 两块 ≈2MB | '
           '开服后进转生界面：①三个框是否照旧在原位显示；②勾选后角色预览是否切换。'
           '若①显示但②无反应 → 判定官方未完成功能，改回隐藏；若①消失 → feature 未开，需把副本改回纯文本 |\n')
assert anchor in t9, '未找到 TODO-20261206-005 行'
if 'TODO-20261206-006' not in t9:
    i = t9.find(anchor)
    j = t9.find('\n', i) + 1
    t9 = t9[:j] + new_row + t9[j:]
    io.open(p9, 'w', encoding='utf-8', newline='\n').write(t9)
    print('09 已插入 TODO-20261206-006')
else:
    print('09 已有 006，跳过')

# ---------- 01 状态 ----------
p1 = r'D:\G22_PROJECT_MEMORY\01_当前项目状态.md'
t1 = io.open(p1, encoding='utf-8').read()
mark = '### ★ 2026-12-06 16:20 最新（1.5.58 试穿控件修复，速查以此为准）'
block = mark + '''

**版本**：客户端 `470_SQ.pack` = **1.5.58**，433,534,938 B（大小不变），sha `aa33afe82b44a9b42e6ea58dd8df27d276f9443ea456e8e7fe5c1d8640644c36`。
三通道 `version.txt` = 1.5.58，`files.txt` 179,302 B / 470 行 sha 同步 `aa33afe8`，`.sig` 各 344 B（双验证 True）。
chunks 414 块重生成，**只有 407 / 413 两块变化** → 玩家增量约 2MB，不是全量 400MB。

**本次改了什么（BUG-20261206-003 / CHG-20261206-015）**
- 根因：转生窗口 `RebirthCharacterRenewal`（`newcharacter2renewal.xml`）里，官方 `PreviewTitle` / `PreviewFrame` / `PreviewButton1~3` 一直是 `visible="false"` + `__feature="gfTutorialRenewal2014"`；12-03 为排版在 `appearancechangeframe.xml` 里新建了 4 条**同名装饰控件**（`_LT[xml.layout.1440~1443]`）。玩家看到并勾选的是装饰副本，客户端没有对应逻辑 → 永远无反应。
- 修法：删掉 frame 里 4 条装饰控件（13,920→12,580 B）；把官方原件坐标恢复（Text 288/355 120×25、Frame 284/359 115×80、CheckBox y=10/30/50 115×20）并去掉 `visible="false"`，保留 `__feature`，japan 分支不动（21,432→21,396 B）。
- 依据：同一 feature 还挂在 `recTalentIco`（`visible="true"`，才能图标）与 3 个 ToolTip 上 → **该 feature 在客户端是开启的**，控件会被创建，点击有希望落到官方逻辑（INFERRED）。
- 位置：原件 288/355 与原先装饰副本在屏幕上的位置几乎重合，界面观感不变。

**待验证（实机，未做）**
- 三个复选框是否照旧显示、勾选后角色预览是否切换。若显示但无反应 → 该功能是官方未完成品（文案「类别1/2/3」本身是占位翻译），只能隐藏/删除。

**回滚**：`470_SQ.pack.bak_previewfix_20261206`（= 1.5.57，sha `DF3864DC…`）。
'''
if mark in t1:
    print('01 已有本条，跳过')
else:
    k = t1.find('### ★ 2026-12-06 15:55 最新')
    assert k > 0, '未找到 15:55 锚点'
    t1 = t1[:k] + block + '\n' + t1[k:]
    io.open(p1, 'w', encoding='utf-8', newline='\n').write(t1)
    print('01 已插入最新状态块')
