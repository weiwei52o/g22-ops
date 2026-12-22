$p = 'D:\g20s2\docs\G20魔改知识档案.md'
$entry = @'

## 55) 缩色板要缩「外框」，不是只缩网格（1.2.89→1.2.90，2026-12-03）

- 踩坑：1.2.89 只把 `SelectColorBox height` 从 `[$parent $innerHeight]` 改成 225，结果玩家看到的是「色块少了但方框还是原来那么高，底下空一大块」——因为**玩家眼里的“方框”是 `SelectColorFrame` 自己**（`height="330"` 写死的那个 Frame，画面上那圈浅蓝底板就是它）。
- 正确做法：
  1. `SelectColorFrame height` 330 → **214**（= 标题 25 + 网格 185 + 余量 4）。
  2. `SelectColorBox height` = **185**（正好 6 行：6*25 + 5*7 行间距）。
  3. `PreviewTitle` / `PreviewButton1-3` 不能再放在框内（框一矮就被裁掉），改为放到 `</Frame>` **外面**，作为 `AppearanceChangeFrame` 的子节点，x 用同一表达式 `[RecommendGoodsFrame x] + [RecommendGoodsFrame width] + 18` 保证和色板同列，y = 220 / 244 / 268 / 292（间距 24，高 22）。
- 经验：这个 UI 库里 `noBorder="true"` 的 Frame **仍然会画底板/边框**，所以“框的大小”= Frame 的 width/height，改内层控件高度不改变视觉外框。
- 位置校验的换算：实测窗口里约 `abs_y ≈ 面板顶(≈172) + 布局y * 1.09`，底部按钮区（显示装备信息 y=`innerHeight-4*h-18`）离色板底还有 40px 左右余量，试穿块 y 不超过 320 就不会和按钮打架。
- 1.2.90 包：427012411B / `c5966710…`，旧包备份 `470_SQ.pack.orig_20261203_204037`（1.2.89 版 427012388B / `e195fc71…`），清单备份 `files.txt.bak_acf2_20261203_204037`。
'@
$enc = New-Object System.Text.UTF8Encoding($true)
$old = [System.IO.File]::ReadAllText($p, $enc)
[System.IO.File]::WriteAllText($p, $old + $entry, $enc)
'新长度=' + (Get-Item $p).Length