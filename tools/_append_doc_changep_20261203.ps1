$ErrorActionPreference='Stop'
$p = 'D:\g20s2\docs\G20魔改知识档案.md'
$enc = New-Object System.Text.UTF8Encoding($true)
$txt = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$add = @'

## 改密页白屏（客户端内置浏览器不支持 radial-gradient）

**症状**：客户端里点「修改密码」打开的窗口，整页白底，标题「修改密码」是浅金色、标签是浅灰色，几乎看不见；输入框却是黑的，看起来跟注册页完全两个风格。

**原因**：`Register\ChangeP.aspx` 和 `Register\Views\Shared\_Layout.cshtml` 的 `body` 只写了一句 `background: radial-gradient(...)`，没有纯色兜底。客户端内置的浏览器是老 IE，radial-gradient 属于无效值、整条声明被丢弃，背景就回到默认白色；而文字颜色仍是深色主题的浅色（#e9e2d3、#f3e6c8），于是白底浅字。卡片和按钮同理，只有 `linear-gradient`，老引擎下也退成白色。

**修法（2026-12-03）**：
1. `html, body` 与 `.g22-card`、`.g22-btn` 一律先给纯色 `background-color`（#0b0a08 / #12100b / #c9a463），渐变改成 `background-image` 叠在上面，老浏览器丢掉渐变也是深色。
2. `<body bgcolor="#0b0a08">` 兜底最老的 IE。
3. 不再用 flex 居中：`.g22-wrap` 只做 `text-align:center` 内边距，`.g22-card` 固定 440px + `margin:0 auto`，各版本 IE 都能居中。
4. `ChangeP.aspx` 显式 `Response.ContentEncoding=UTF8 / Charset=utf-8`，并加 `Cache-Control: no-cache`，改完客户端不用重启就能看到新页面；`_Layout.cshtml` 顶部也补了同样的 UTF-8 两行，注册页响应头从 gb2312 变成 utf-8。
5. 配色与注册页完全对齐：深底、金字标题、深色输入框、金色按钮，标签文案也统一（账号 / 原始密码 / 新的密码 / 确认新密码）。

**改这些页面的注意点**：
- 两个页面都是 UTF-8 带 BOM、LF 换行；用「字符串替换」脚本改 aspx 很容易把换行弄丢、把文件压成一行（本轮踩过一次，已从备份还原），稳妥做法是把整份新内容写到 `D:\g22\_tools\_new_changep.aspx.txt` / `_new_layout.cshtml.txt`，再用脚本 `ReadAllText` + `WriteAllText(UTF8Encoding($true))` 覆盖。
- `_Layout.cshtml` 是全站注册页共用的，改样式会同时影响 `Index.cshtml`（注册）和 MVC 版 `ChangeP.cshtml`，所以配色只放一份，页面里不要再单独写浅色背景。
'@
[System.IO.File]::WriteAllText($p, $txt + $add, $enc)
Write-Output ('doc: ' + (Get-Item $p).Length + 'B')
