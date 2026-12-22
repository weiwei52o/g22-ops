$ErrorActionPreference = 'Stop'
$md = @'

## 政策更正：注册默认不送任何东西（2026-12-03 晚）

> 本节**覆盖**上一节「注册成功即送 20000 点券」的口径。用户口径：「我自己手动送，不然他们无限注册账号送礼物。注册账号默认啥都不送。」

### 一、查明的赠送链路（CONFIRMED）
- 点券：上一轮加的 `dbo.TR_G22_NewAccount_Points` 触发器 → **已 DROP**，`account` 表现有触发器数 0。
- 角色卡 / 宠物：编译版注册 DLL `Register\bin\mabiregister.dll` 里有 `CreateCharacterCard` / `CreatePetCard`，读 `Register\Web.config` 的 `CharacterCard`（1021,1021,1002,1002,1011,1011）与 `PetCard`（260001,260002,260003,730201,730202），每注册一个新号就写：
  - `mabi_shop.dbo.shop_charactercard` **6 行**（type `100_1021` / `100_1002`，status=0）
  - `mabi_shop.dbo.shop_petcard` **5 行**（type `104_4002_2600xx`）
- 会员：DLL 还调 `mabi_shop.dbo.UpdateVip`，该过程里写死 `declare @data datetime = '2099-12-31 23:59:59'` 并写 `Shop_premiumpack.premiumvip` → 新号等于**永久高级会员**。
- 定位方法：建测试号后在 `mabinogi` / `mabi_shop` / `webshop` 三库对所有字符列按测试号 LIKE 扫描，命中 `mabi_shop.shop_charactercard` / `shop_petcard` / `Shop_premiumpack`。
- 顺带清理：历次测试号遗留 90 条角色卡、75 条宠物卡、14 条会员记录，全部删除；`account` 回到 202 个账号。

### 二、现在的做法（CONFIRMED）
- 新增 `Register\Register.aspx`（inline C#，连接串 `Web.config` 的 `Account`）：只在一个事务里 `INSERT account`（id / 密码大写 MD5 / name=id / serialnumber=111111-1111111 / email / flag=-1 / blocking_date=GETDATE() / authority=0 / points=0 / credits=0 / fulitime=20210101 / yqzname），再补一条**空** `Shop_premiumpack` 行（避免商城读不到记录），**不写任何卡、宠、会员、点券**。
- 校验：账号 2-12 位字母数字下划线；密码 6-20 位含字母+数字、不得等于账号、两次一致；邮箱必填且格式校验；邀请人选填。
- `Views\Home\Index.cshtml` 表单 `action` 由 `~/Home/Register` 改到 `/Register/Register.aspx`（`/Register` 仍是 MVC 渲染的同一套 UI）。
- 实测：`POST /Register/Register.aspx` 建号成功、重名提示「用户名已存在」；新号 `points=0 credits=0`，`shop_charactercard=0`、`shop_petcard=0`、`Shop_premiumpack` 无任何会员日期。
- **注意**：直接 POST 老的 `/Register/Home/Register` 仍会触发 DLL 那套赠送，目前只是页面不再指向它；对外入口已只有新页。

### 三、启动器 1.2.80 / 1.2.81（CONFIRMED）
- 1.2.80：注册弹窗副标题由「注册成功即送 20000 点券，游戏商城里直接用」改为「注册完直接登录游戏」。
- 1.2.81：`REGISTER_API` / `REGISTER_API_LOCAL` / 提交候选地址数组三处从 `/Register/Home/Register` 改为 `/Register/Register.aspx`（否则启动器注册仍会走送礼那套）。
- 发布：`updates\` 与 `updates\root\` 两份 exe 4,190,003B / sha256 `713e46a02e72906e2ad186182ee56f6280af2d01e61b270287fd1d5194f6201f`；`files.txt` 两条同步并重签；`version.txt`=1.2.81；线上下载校验一致。

### 四、后果与待确认
- 新号现在**没有角色卡**，进游戏后能不能建角色，取决于服务端是否另有「首登送卡」逻辑 —— 注册库侧已成 0 行，需实机登录一次确认（UNKNOWN）。
- 若要发卡，服主可在商城后台/`mabi_shop.shop_charactercard` 手工发（该表就是角色卡发放表）。

'@
$f = 'D:\g20s2\docs\G20魔改知识档案.md'
$b = [System.IO.File]::ReadAllBytes($f)
[System.IO.File]::WriteAllBytes($f, $b + [System.Text.Encoding]::UTF8.GetBytes($md))

$todo = @'

## 2026-12-03 晚 注册零赠送后的待办（覆盖上一条「补点券」相关）

| 编号 | 优先级 | 事项 | 下一步动作 | 状态 |
| --- | --- | --- | --- | --- |
| TODO-20261203-008 | P0 | 新号零赠送后能否建角色 | 用测试号实机登录一次：若进游戏无法建角色（无角色卡），确定手工发卡方式（商城后台/表内插卡） | 待验证 |
| TODO-20261203-009 | P2 | 老 MVC 接口仍会赠送 | 直接 POST `/Register/Home/Register` 会给 6 卡+5 宠+永久会员；如需彻底封堵，可在 `mabi_shop.shop_charactercard`/`shop_petcard` 加同条件拒绝触发器，或以后替换 DLL | 待定 |
| TODO-20261203-005 | P1 | 客户端登录界面「修改密码」仍落到注册页 | 改 470_SQ.pack 内 `db\urls.xml` 的 `PasswordChangePage` 指向 `/Register/ChangeP.aspx` | 待做 |
'@
$f9 = 'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'
$b9 = [System.IO.File]::ReadAllBytes($f9)
[System.IO.File]::WriteAllBytes($f9, $b9 + [System.Text.Encoding]::UTF8.GetBytes($todo))
Write-Output ('  文档=' + (Get-Item $f).Length + '  待办=' + (Get-Item $f9).Length)
