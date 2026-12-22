$ErrorActionPreference='Stop'
# 看板更新
$bd='D:\g22\_tools\补丁看板.txt'
$lines=Get-Content -LiteralPath $bd
$out=@()
foreach($l in $lines){
  if($l -match '^package/470_SQ\.pack\|'){ $out += 'package/470_SQ.pack|64caf5963d5a0d9e7c52dc6864299fbada0bf24e943296675539ca15751054cb|色板恢复满宽(innerWidth-10=130)、5 列 24px（24 色 ⇒ 5 排），滚动条不再压住色块；试穿 y=200 起，1.2.96' } else { $out += $l }
}
Set-Content -LiteralPath $bd -Value $out -Encoding UTF8

$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type change -TaskId 'T-096' -Title '1.2.96：色板宽度恢复满宽并改 5 列 24px，滚动条不再压色块' `
 -Reason '1.2.95 里 SelectColorBox width 被我压到 90，滚轮条挤进色块区，右侧一列被挡住，玩家要求加宽' `
 -Files 'D:\g22\_tools\_appearancechangeframe_new.xml;D:\MabinogiPotato\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_tools\补丁看板.txt' `
 -Method 'SelectColorBox width 90→[$parent $innerWidth]-10(130)；frameNumPerLine 4→5、frameWidth 20→24（24 色 ⇒ 5 排，总高约 160）；试穿仍 y=200/222/244/266；包重建 427012492B、8412 条校验通过；版本 1.2.96 重签' `
 -BackupPath 'D:\MabinogiPotato\package\470_SQ.pack.orig_20261203_214419' `
 -Rollback '包用 470_SQ.pack.orig_20261203_214419 覆盖两边，清单用 files.txt.bak_pack196_20261203_214419 还原后重签' `
 -Test 'py _validate_pack_any.py 8412/8412；HTTP version=1.2.96、包行 427012492|64caf596…' `
 -Result '已上线，待实机确认滚动条不再遮挡色块' -Status '待验证' -Evidence 'pack sha 64caf5963d5a0d9e；manifest sha 86ceb96b680d60d5'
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
