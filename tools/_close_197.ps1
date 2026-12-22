$ErrorActionPreference='Stop'
$bd='D:\g22\_tools\补丁看板.txt'
$lines=Get-Content -LiteralPath $bd
$out=@()
foreach($l in $lines){
  if($l -match '^package/470_SQ\.pack\|'){ $out += 'package/470_SQ.pack|bc398266efa46a7d9d751d111f864ddb64f72de62e1f2a1fe57e89a91b2fb5b8|色板满宽 130、5 列 21px（占 110），右侧留 20px 给滚动条，不再压住上下箭头，1.2.97' } else { $out += $l }
}
Set-Content -LiteralPath $bd -Value $out -Encoding UTF8

$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type change -TaskId 'T-096' -Title '1.2.97：格子由 24 收到 21px，让出滚动条位置' `
 -Reason '1.2.96 的 5 列 24px 占 125，超过「130 减去滚动条约 16」的可用宽度，最右一列压住了滚动条的上下箭头' `
 -Files 'D:\g22\_tools\_appearancechangeframe_new.xml;D:\MabinogiPotato\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_tools\补丁看板.txt' `
 -Method 'SelectColorBox frameWidth 24→21（5 列共 110），width 仍为 [$parent $innerWidth]-10=130；包重建 427012494B、8412 条校验通过；版本 1.2.97 重签' `
 -BackupPath 'D:\MabinogiPotato\package\470_SQ.pack.orig_20261203_215208' `
 -Rollback '包用 470_SQ.pack.orig_20261203_215208 覆盖两边，清单用 files.txt.bak_pack197_20261203_215208 还原后重签' `
 -Test 'py _validate_pack_any.py 8412/8412；HTTP version=1.2.97、包行 427012494|bc398266…' `
 -Result '已上线，待实机确认滚动条不再被最后一列色块压住' -Status '待验证' -Evidence 'pack sha bc398266efa46a7d；manifest sha 2c8bc6f8900a5601'
& $mem hash -Path 'D:\MabinogiPotato\package\470_SQ.pack'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
& $mem hash -Path $bd
& $mem hash -Path 'D:\g22\_tools\_appearancechangeframe_new.xml'
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\02_历史工作总账.md'
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\03_修改变更记录.md'
& $mem check 2>&1 | Select-Object -Last 1
