$ErrorActionPreference = 'Stop'
$f = 'D:\g20s2\docs\G20魔改知识档案.md'
$md = @'

## 注册页重做 + 新号 2 万点券 + 改密页修复 + 启动器 1.2.79（2026-12-03）

**起因**：用户要求「不送了，新手每人发两万初始点券；注册账号 UI 别用 G20 那套，上面送东西的提示也不要了；注册账号需要绑定手机和修改密码不」。

### 一、点券/积分的字段归属（CONFIRMED）
- `webshop\shop\ProductDetail.aspx.cs` L79–80：`points` 标签写「点券」，`credits` 标签写「积分」；`Recharge.aspx.cs` 也以 `u.points` 当点券余额。
- 结论：**点券 = `mabinogi.dbo.account.points`，积分 = `account.credits`**（改前 <受保护账号>：points=41543 / credits=503232）。

### 二、新号自动发 20000 点券（CONFIRMED）
- 注册服务端是编译好的 MVC（`Register\bin\mabiregister.dll`，全盘无源码工程），控制器逻辑改不了 → 用数据库触发器落地。
- 触发器：`dbo.TR_G22_NewAccount_Points`（`AFTER INSERT`，`points IS NULL OR points = 0` 的新行置 20000）；建表时该表原先无任何触发器。
- 建/重建脚本：`D:\g22\_tools\账号首注送20000点券_20261203.ps1`（先 DROP 再 CREATE，可重复跑）；**回滚** = `DROP TRIGGER dbo.TR_G22_NewAccount_Points`。
- 实测：注册 zztest1311 → `points=20000`、`credits=0`；<受保护账号> 未受影响（仍 41543）。
- 老账号不补（触发器只作用于新增行）；「送 3 张角色卡 + 1 只踏雪」在注册阶段**已确认不再写入**：新号 `account_character_ref` / `account_pet_ref` 均为 0 行，而 <受保护账号> 分别 2 / 6 行 → 卡宠不是注册时发的。若登录服还有首登赠送逻辑，需实机登录一次核对（UNKNOWN）。

### 三、注册页 UI 重做（CONFIRMED，改视图即生效，无需重启站点）
- `Register\Views\Home\Index.cshtml` 整页重写：标题「注册账号」，副标题「注册成功即送 **20000** 点券，可直接在游戏内商城使用」；字段 = 账号 / 密码 / 确认密码 / 邮箱（必填，找回账号用）/ 邀请人（选填）；**删掉**图形验证码、邮箱校验码与 ehong 脚本；保留原字段名 `Id / PassWord / Confirm / email / yqz` 与 `action="~/Home/Register"`；前端校验：账号 `^[A-Za-z0-9_]{2,12}$`、密码 6–20 位含字母+数字、不能等于账号、两次一致、邮箱格式。
- `Register\Views\shared\_Layout.cshtml` 整页重写：全局深色金调（`g22-card / g22-title / g22-input / g22-btn / g22-alert / g22-footer`），去掉 `©SW` 页脚与旧 bootstrap 导航，页脚改「G22 幽幽服 · 洛奇私服」；并把 ChangeP 用的 `.form-control / .input-group-addon / .btn-primary / .modal-content` 覆盖为同一套配色。
- `Views\Home\ChangeP.cshtml`：只把顶部 `navbar-inverse` 换成 `g22-card` 头部，表单/JS 原样保留。
- **Razor 坑**：视图里 JS 出现 `@`（邮箱正则）、CSS 出现 `@media` 会被当成代码块，整页 500，必须写 `@@`。
- 服务端校验实测：`email` 必填（空则「邮箱不能为空」）；`yqz` 邀请码服务端不校验。

### 四、修改密码：原 MVC 链路不可用，另起 ASPX（CONFIRMED）
- 实测 POST `/Register/Home/changepassword`（`Id/OrgPassWord/PassWord/Confirm`，字段名取自页面表单）一律返回「未知错误」，**正确与错误的原始密码结果相同**，库内 `password` 不变 → 控制器内部异常，`mabiregister.dll` 无源码，改不动。
- 新方案：`Register\ChangeP.aspx`（inline C#，连接串取 `Web.config` 的 `Account`）：校验账号、原始密码 MD5、新密码 6–20 位含字母数字、两次一致、不得等于账号 → `UPDATE account SET password=@new WHERE id=@id AND password=@old`，单页自渲染提示条。
- 注册页「修改密码」链接改指 `/Register/ChangeP.aspx`；`ChangeP.cshtml` 保留但不再作为入口。
- **两个坑**：① 判断回发不能用 `IsPostBack`（没有 `__VIEWSTATE` 的普通表单 POST 会判成 false），要判 `Request.HttpMethod == "POST"`；② aspx 文件必须存 **UTF-8 带 BOM**，否则中文常量被按 GBK 读，编译报 `CS1010: 常量中有换行符`。
- 实测：GET 200；zztest1340 用 abc123456 改成 xyz654321 → 成功，库内哈希变 `DEFE12AA…`；原始密码错误 → 「原始密码不对」；再用新密码改一次仍成功。
- **遗留**：客户端登录界面若走 `urls.xml` 的 `PasswordChangePage`（同指 `/Register`），点「修改密码」目前落到注册页，需改 pack 内 `db\urls.xml` 才能直达新页（未做，标 TODO）。

### 五、手机绑定（DECISION）
- **不做**：没有短信通道（要花钱+资质）、会挡海外/小号玩家、易被刷注册；改密已有独立入口。

### 六、启动器 1.2.79（CONFIRMED）
- `MainForm.cs` 四处文案：抬头 `MABINOGI  G20` → `G22  幽幽服`；窗口名与标题「生成新账号」→「注册账号」；副标题「新号登录后共 3 张角色卡 + 1 只踏雪」→「注册成功即送 20000 点券，游戏商城里直接用」。
- `AssemblyFileVersion` 升 `1.2.79.0`；编译 4,163,072B → 尾部 `[G22Launcher-pad]` 填充到 **4,190,001B**（必须大于 1.2.78 的 4,190,000）。
- 发布：`updates\G22Launcher.exe` 与 `updates\root\G22Launcher.exe` 同值，sha256 `7b7d366a769d271749ab68d8e4efecf102e105455d26746dd4dec24d87313a0e`；`files.txt`（L1063 / L1626）同步并重签（344B，自验+启动器公钥双 True）；`version.txt`=1.2.79。
- 线上复核：`/Launcher/version.txt`=1.2.79；`/Launcher/files.txt` 200（179,145B）；`/updates/G22Launcher.exe` HEAD 4,190,001，下载 sha 与本地一致。
- 备份：`D:\_backups\20261203_launcher_128`（1.2.78 全套）；本次改前清单另存 `.bak_regui_<时间戳>`。

'@
$bytes = [System.IO.File]::ReadAllBytes($f)
$append = [System.Text.Encoding]::UTF8.GetBytes($md)
[System.IO.File]::WriteAllBytes($f, $bytes + $append)
Write-Output ('  已追加，新大小=' + (Get-Item $f).Length)
