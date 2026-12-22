$ErrorActionPreference='Stop'
$bd='D:\g22\_tools\补丁看板.txt'
$lines=Get-Content -LiteralPath $bd
$out=@()
foreach($l in $lines){
  if($l -match '^package/470_SQ\.pack\|'){ $out += 'package/470_SQ.pack|b7199527d639f45afb24fe3f2c05400e82f0de79ec87bf88441a9baa054381ca|色板 4 列 26px（108 宽，右侧仍让出滚动条），色块加大、色板加高到 6 排；试穿下移到 y=232 起，1.2.98' } else { $out += $l }
}
Set-Content -LiteralPath $bd -Value $out -Encoding UTF8

$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type change -TaskId 'T-096' -Title '1.2.98：色块放大到 4 列 26px、色板加高，试穿整体下移' `
 -Reason '玩家反馈色块偏小、要“往下放大”，试穿块要再往下挪一点' `
 -Files 'D:\g22\_tools\_appearancechangeframe_new.xml;D:\MabinogiPotato\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_tools\补丁看板.txt' `
 -Method 'SelectColorBox 改 4 列 / frameWidth 26 / frameHeightGap 3 / height 180（24 色 ⇒ 6 排≈174，宽 108 仍给滚动条留 20）；PreviewTitle/Button1-3 y 由 200/222/244/266 改到 232/254/276/298；包重建 427012498B、8412 条校验通过；版本 1.2.98 重签' `
 -BackupPath 'D:\MabinogiPotato\package\470_SQ.pack.orig_20261203_215902' `
 -Rollback '包用 470_SQ.pack.orig_20261203_215902 覆盖两边，清单用 files.txt.bak_pack198_20261203_215902 还原后重签' `
 -Test 'py _validate_pack_any.py 8412/8412；HTTP version=1.2.98、包行 427012498|b7199527…' `
 -Result '已上线，待实机确认色块变大且试穿不压字' -Status '待验证' -Evidence 'pack sha b7199527d639f45a；manifest sha 8e6a962c8ae9dc1b'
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
