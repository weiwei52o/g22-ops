$ErrorActionPreference='Stop'
$doc='D:\g20s2\docs\G20魔改知识档案.md'
$txt = @'

---

## 第 58 条：色板高度改不动，是因为引擎「按内容算高 + 不裁剪」

- 1.2.89/1.2.90/1.2.91 三次改 `SelectColorFrame height`（330→214）和 `SelectColorBox height`（225→185），玩家实机一排都没少。用截图逐像素对位后确认：色板从 y=25 一直画到 377，也就是 11 排 × 32 的行距，跟 XML 里写的 185/214 完全无关。
- 结论：`ViewBox2`（SelectColorBox）在客户端里是**按「每行列数 × 格宽 × 行距 × 内置色数」自己算高度**的，`height` 属性只影响滚动条长度，不做视图裁剪；`Frame` 的 `height` 也不裁剪子控件。所以「把框改矮」这条路在原版客户端机制下根本不存在。
- 唯一可控的杠杆是**格的尺寸/列数**：色块总数是 44 个，原来 4 列 × 32(25+7) 行距 = 11 排 ≈ 352 高；改成 6 列 × 23(20+3) = 8 排 ≈ 184 高，视觉上就直接矮了四成。
- 1.2.93 就用这个办法：`frameNumPerLine=6`、`frameWidth=20`、`frameHeightGap=3`，试穿四行跟着落到 y=218/240/262/284。
- 教训：这类 `XXViewBox` 网格，想“缩框”不要动 `height`，动 `frameWidth`/`frameNumPerLine`/`frameHeightGap`；`height` 只对滚动条有意义。
'@
Add-Content -LiteralPath $doc -Value $txt -Encoding UTF8
"档案大小: $((Get-Item -LiteralPath $doc).Length)"
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem hash -Path $doc
& $mem check 2>&1 | Select-Object -Last 1
