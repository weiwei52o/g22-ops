$ErrorActionPreference='Continue'
$doc='D:\g20s2\docs\G20魔改知识档案.md'
$txt = @'

---

## 第 59 条：色板右上角有个透明「异色瞳」按钮在抢点击

- 1.2.93 的 6 列小色板生效后，玩家反馈最上一排右侧的色块选不中。原因不是色块本身，而是同一份布局里的 `OddEyeColorButton`（异色瞳 HyperButton）位置是 `x=75 y=7 width=110 height=45`——它没有可见外观，却是个实心热区，正好横跨色板上方 7~52 高度那一带，把点在上面的鼠标事件都吃掉。
- 那股区域里带绿框的色块是「当前颜色」标记（网格自己画的选择框），不是可点的新色块；但被热区压住时连这一格都点不动，看起来就像“后面有什么东西”。
- 1.2.94 处理：`OddEyeColorButton` 移到 `x=1000 y=1000 width=1 height=1`（等于在窗口里消失）；色板改 4 列 20px（约 84 宽 × 6 排，比 6 列更窄更竖）；试穿四行跟着上移到 y=172/194/216/238，紧贴色板底部。
- 代价：建角/美容室窗口里暂时没有异色瞳入口。若以后玩家需要，把它挪到色板下方的空白处（例如 y=250 一带）即可，别再放回色板左上角。
'@
Add-Content -LiteralPath $doc -Value $txt -Encoding UTF8
"档案: $((Get-Item -LiteralPath $doc).Length)"
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem hash -Path $doc
& $mem check 2>&1 | Select-Object -Last 1
