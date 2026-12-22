$ErrorActionPreference='Stop'
$p = 'D:\g20s2\docs\G20魔改知识档案.md'
$enc = New-Object System.Text.UTF8Encoding($true)
$txt = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$add = @'

---

## 注册"提示注册不了"的真正原因：编码不匹配（1.2.83，2026-12-03 18:53）

**现象**：服主自己注册 `weiwei`，启动器弹「注册被拒绝：账号 2-12 位字母数字下划线…」，看起来像校验太严；但库里 `weiwei` 等 5 个号其实都建成功了。

**根因**：站点根 `web\web.config` 有 `<globalization requestEncoding="gb2312" responseEncoding="gb2312" fileEncoding="gb2312" />`，`Register` 子应用的 `Web.config` 没有覆盖，所以 `Register.aspx` 输出的 HTML 字节是 **gb2312**，响应头也写 `charset=gb2312`。启动器用 `WebClient.Encoding = UTF8` 解码，中文变成乱码，`IndexOf("注册成功")` 失败，直接落到「注册被拒绝」分支——**账号已经插入成功，只是客户端看不出来**。

**修法（两处都做）**：
1. `Register\Register.aspx` 的 `Page_Load` 开头：`Response.ContentEncoding = Encoding.UTF8; Response.Charset = "utf-8";`，改后响应头 `text/html; charset=utf-8`。
2. 启动器 `MainForm.cs` 注册响应兜底：UTF-8 解不出「注册成功 / 用户名已存在」时，再用 `Encoding.GetEncoding(936)` 解一次。这样即使以后又退回 gb2312 也不会误报。

**验证**：改前 `zztest1902` 响应头 `charset=gb2312`，UTF-8 解码 `含注册成功=False`、GBK 解码 `True`；改后 `charset=utf-8`，UTF-8 直接能读到「注册成功，账号 …」；重复同名返回「用户名已存在，换一个吧」；`weiwei` 返回「用户名已存在」（说明之前那次已建号）。

**发布**：启动器 1.2.83，编译 4,164,096 → 填充 4,190,005；`version.txt`=1.2.83；`files.txt` 两条 sha `bc111c63…9792eb`，重签双校验 True；下载实测一致。

**经验**：这个站点所有自建 aspx 都继承 gb2312，凡是给启动器/程序读的接口，必须显式把响应编码设成 UTF-8，或者读端做双编码兜底。老 MVC 注册接口 `/Register/Home/Register` 同理，它返回的也是 gb2312。

**副作用记录**：用户试号产生了 5 个真实账号（weiwei / weiwei1 / weiyou / weiyou12 / 118487），各 1 张角色卡、点券积分 0，未删除（是用户自己输的号，删不删听他的）。

**回滚**：`D:\G22_PROJECT_MEMORY\_backups\20261203_185255`（Register.aspx 与 MainForm.cs 原件）。
'@
[System.IO.File]::WriteAllText($p, $txt + $add, $enc)
$b=[System.IO.File]::ReadAllBytes($p); Write-Output ("doc: " + $b.Length + " BOM:" + ($b[0] -eq 0xEF))
