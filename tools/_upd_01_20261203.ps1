$ErrorActionPreference='Stop'
$p = 'D:\G22_PROJECT_MEMORY\01_当前项目状态.md'
$enc = New-Object System.Text.UTF8Encoding($true)
$txt = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$add = @'

## 2026-12-03 18:45 注册发放口径（CONFIRMED）

- 新号注册 → 只发 **1 张角色卡**：`mabi_shop.shop_charactercard` 一条 `type=100_1002`（角色卡[人类]，status=0，cardid 自增）。点券 0、积分 0、宠物 0、会员无（CHG-20261203-042）。
- 卡 type 不限制建角种族（D-20261203-005），1 张卡即可建人类/精灵/巨人任意一种。
- 注册页 `Register\Register.aspx` 仍为唯一发放点；老 MVC 接口 `/Register/Home/Register` 仍会发 6 卡+5 宠+永久会员（TODO-20261203-009，未封堵）。
- 待办：新号实机建角验证（TODO-20261203-010）。
'@
[System.IO.File]::WriteAllText($p, $txt + $add, $enc)
Write-Output '01 已追加'
