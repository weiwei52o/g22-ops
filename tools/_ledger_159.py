# -*- coding: utf-8 -*-
import io

# ---------- 09 ----------
p9 = r'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'
t9 = io.open(p9, encoding='utf-8').read()
old = ('| TODO-20261206-006 | **P1** | 1.5.58 实机验收：转生界面「试穿服装 类别1/2/3」 | '
       '已把官方原件 `PreviewTitle/PreviewFrame/PreviewButton1-3` 恢复可见（288/355、284,359 115x80、CheckBox y=10/30/50），'
       '删掉 12-03 建的装饰副本；包大小不变，玩家只下 407/413 两块 ≈2MB | ')
new = ('| TODO-20261206-006 | **P1** | **1.5.59** 实机验收：转生界面「试穿服装 类别1/2/3」 | '
       '官方原坐标 x=288 在 290 宽窗口里会溢出（288+120=408），已改成窗口内安全坐标：Title 185/282 105×25、'
       'Frame 181/306 105×80、CheckBox y=10/30/50 h=20（色板内容底=255，标题距其 27px）；包大小不变，玩家只下 1 块 ≈1MB | ')
if old in t9:
    t9 = t9.replace(old, new, 1)
    io.open(p9, 'w', encoding='utf-8', newline='\n').write(t9)
    print('09 已更新 006 行为 1.5.59 口径')
else:
    print('09 未命中旧行（可能已改），跳过')

# ---------- 01 ----------
p1 = r'D:\G22_PROJECT_MEMORY\01_当前项目状态.md'
t1 = io.open(p1, encoding='utf-8').read()
mark = '### ★ 2026-12-06 16:40 最新（1.5.59 坐标修正，速查以此为准）'
block = mark + '''

**版本**：`470_SQ.pack` = **1.5.59**，433,534,938 B（大小不变），sha `ef7bec1d6b2df854e923b4b2aec65262ac9e9a759bf52e940c8e72dd24a1dfae`。
三通道 version=1.5.59、`.sig` 344 B 双验证 True；chunks 414 块仅 **块 0 + 块 407** 变化 → 玩家增量约 1MB。

**1.5.58 有个坑，1.5.59 已修**
官方原坐标 `PreviewTitle x=288 y=355 w=120` 在 `RebirthCharacterRenewal`（`width=290`）里 **288+120=408 超出窗口 118px**，控件会被裁到窗口外看不见 —— 这大概也是官方当初 `visible="false"` 的原因之一。**不能照抄官方坐标**。

**1.5.59 实际坐标（窗口坐标系）**
- `PreviewTitle` 185 / 282 / 105×25
- `PreviewFrame` 181 / 306 / 105×80，`PreviewButton1~3` x=0 y=10/30/50 w=105 h=20
- 依据：发色面板 `AppearWidth` 走 `!gfNewFace` 分支 = **190**，`SelectColorFrame x=190+8`、绝对 185~325；
  色板内容底 = `AppearanceChangeFrame y=50` + `ViewBox2 y=25` + `h=180` = **255**；标题 282 → 间距 27px；宽度收 105 让右边界正好 290 = 窗口边。
- **发色色板本身一个字节没动**：`SelectColorFrame` / `SelectColorBox` / `ColoTag` 坐标全部保持 12-03 定案值，只删了面板里 4 条装饰性 Preview 控件。不存在错位。

**待验证（实机）**：① 三个框是否出现在色板正下方；② 勾选后角色预览是否切换。若①有②无 → 判官方未完成功能，藏掉。
'''
if mark in t1:
    print('01 已有本条')
else:
    k = t1.find('### ★ 2026-12-06 16:20 最新')
    assert k > 0
    t1 = t1[:k] + block + '\n' + t1[k:]
    io.open(p1, 'w', encoding='utf-8', newline='\n').write(t1)
    print('01 已插入 1.5.59 状态块')

# ---------- g20s2 档案 ----------
p = r'D:\g20s2\docs\G20魔改知识档案.md'
t = io.open(p, encoding='utf-8-sig').read()
note = '''
### 1.5.59 补丁：官方坐标不能照抄（重要教训）

`RebirthCharacterRenewal` 窗口只有 **290 宽**，官方原件 `PreviewTitle x=288 width=120` → 右边界 408，**溢出 118px**，控件被裁到窗口外。照抄官方坐标等于永远看不见。

**正确做法**：先换算到父容器绝对坐标再定：
- `AppearanceChangeFrame` y=50；色板 `SelectColorFrame x = AppearWidth + 8`（`AppearWidth` 走 `!gfNewFace` 分支 = 190）
- 色板内容底 = 50 + 25 + 180 = **255**
- 试穿标题取 282（间距 27），Frame 306，宽度收到 105 让右边界 = 290

**结论**：洛奇 layout XML 里"官方原值"经常是给旧版更宽窗口写的，改版缩窗后这些坐标就是坏的；遇到 `visible="false"` 且坐标离谱的控件，先怀疑是这个原因。
'''
if '1.5.59 补丁：官方坐标不能照抄' in t:
    print('档案已有')
else:
    io.open(p, 'w', encoding='utf-8-sig', newline='\n').write(t.rstrip('\n') + '\n' + note)
    print('档案已追加 1.5.59 教训')
