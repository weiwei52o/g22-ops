$ErrorActionPreference='Stop'
$p = 'D:\g20s2\docs\G20魔改知识档案.md'
$enc = New-Object System.Text.UTF8Encoding($true)
$txt = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$add = @'

**补记（2026-12-03 18:56）**：应服主「我自己重新注册」要求，已删掉编码误报期间实际建出的 5 个试号 `weiwei / weiwei1 / weiyou / weiyou12 / 118487`（含各自 1 张角色卡与空白会员行），账号总数回到 202。删除前五表导出在 `D:\G22_PROJECT_MEMORY\_backups\20261203_185547`（account.xml 5 行、shop_charactercard.xml 5 行、Shop_premiumpack.xml 5 行），要恢复就按 XML 回插。

**给服主核对注册是否正常的最快办法**：注册页响应现在是 `text/html; charset=utf-8`，页面 alert 会出现「注册成功，账号 xxx」，重复名会显示「用户名已存在，换一个吧」；启动器 1.2.83 起的提示与实际结果一致。
'@
[System.IO.File]::WriteAllText($p, $txt + $add, $enc)
$b=[System.IO.File]::ReadAllBytes($p); Write-Output ("doc: " + $b.Length)
