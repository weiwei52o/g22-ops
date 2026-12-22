$ErrorActionPreference='Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'

& $mem log -Type bug -TaskId 'T-20261203-NO08' `
 -Title '改密页（客户端内置浏览器）白底浅字，看不见内容也不像注册页' `
 -RootCause 'ChangeP.aspx 与 Register/_Layout.cshtml 的 body 只写了 background:radial-gradient(...)，没有纯色兜底。客户端内置浏览器不支持 radial-gradient，背景被当成无效值丢弃 -> 页面白底；而文字、标题仍是 #e9e2d3 / #f3e6c8 这种浅色，于是白底浅字几乎看不见。卡片同样只有 linear-gradient，老引擎下也退成白色。' `
 -Files 'D:\g22\_newshop\server\wwwroot\web\Register\ChangeP.aspx; D:\g22\_newshop\server\wwwroot\web\Register\Views\Shared\_Layout.cshtml' `
 -Method '重写这两个页面的样式：html/body 与卡片、按钮一律先给纯色 background-color，再叠渐变；去掉正文依赖的 flex 居中，改成 .g22-card 固定 440px + margin:0 auto + 外层 text-align:center；body 加 bgcolor 属性兜底最老的 IE；标题/文字配色与注册页统一（深底 #0b0a08、卡片 #12100b、金色标题 #f3e6c8、金色按钮 #c9a463）；ChangeP.aspx 显式输出 UTF-8 并加 no-cache；_Layout 顶部也强制 UTF-8。' `
 -BackupPath 'D:\G22_PROJECT_MEMORY\_backups\20261203_190050' `
 -Rollback '把 _backups\20261203_190050 里的 ChangeP.aspx 与 _Layout.cshtml 覆盖回去即可（也已用新旧全文源文件 D:\g22\_tools\_new_changep.aspx.txt / _new_layout.cshtml.txt 便于重生成）。' `
 -Test '线上 GET /Register/ChangeP.aspx 200 且 Content-Type 变为 text/html; charset=utf-8，页面含 bgcolor/#0b0a08 兜底；POST 不存在账号返回「账号不存在，或原始密码不对」；GET /Register 200 且 charset 也变 utf-8，注册页结构正常。' `
 -Result '已修复，等待用户在客户端里肉眼确认' -Status '成功' `
 -Evidence 'GET ChangeP 200 charset=utf-8 len=4942；POST 提示正常；GET Register 200 charset=utf-8 len=8567' `
 -Note '中途用字符串替换脚本改 aspx 时把换行弄丢了（文件被压成一行），已立即从备份还原后改用「整份文本重写」方式部署，最终文件结构与换行正常。' `
 2>&1 | Out-String -Width 200
