$ErrorActionPreference='Stop'
$enc = New-Object System.Text.UTF8Encoding($true)
$p = 'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'
$txt = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$old = '| TODO-20261203-008 | P0 | 新号零赠送后能否建角色 | 用测试号实机登录一次：若进游戏无法建角色（无角色卡），确定手工发卡方式（商城后台/表内插卡） | 待验证 |'
$new = '| TODO-20261203-008 | P0 | 新号零赠送后能否建角色 | **已改口径**：注册改为只发 1 张 100_1002 角色卡（CHG-20261203-042，实测卡行存在），不再需要手工发卡；实机建角验证转 TODO-20261203-010 | 已处置 |'
if($txt.Contains($old)){
  $txt = $txt.Replace($old,$new)
  [System.IO.File]::WriteAllText($p, $txt, $enc)
  Write-Output 'TODO-008 已更新'
} else { Write-Output '未命中 TODO-008 行' }
