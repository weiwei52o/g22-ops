$ErrorActionPreference='Continue'
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$pw=(Get-Command pwsh).Source
& $pw -NoProfile -File $mem log -Type change -TaskId 'T-047' `
  -Title '回滚：把 package/470_SQ.pack 行放回更新清单（1.2.87）' `
  -Reason '1.2.86 移除该 pack 行后，用户端点开始游戏无反应（是否由此引起未证实，先消除变量恢复原行为）' `
  -Files 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig;D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt' `
  -Before 'files.txt 178920B/1639行（无 470_SQ.pack 行） 版本1.2.86' `
  -Method '用 files.txt.bak_packline_20261203_195755 覆盖回 179016B/1640行（含 package/470_SQ.pack|427015722|4328f715…），version.txt 改 1.2.87，签名更新清单重签（双验 True）' `
  -BackupPath 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.bak_nopack_20261203_201202 等' `
  -Rollback '把 files.txt.bak_nopack_* / files.txt.sig.bak_nopack_* / version.txt.bak_nopack_* 覆盖回去并重签 1.2.86' `
  -Test 'HTTP 取回 version.txt=1.2.87、files.txt=179016B 含 470_SQ 行、sig=344B；签名 self-verify/launcher-pubkey 双 True' `
  -Result '清单已回滚到含 pack 行的状态，静态校验通过；用户端待验证' -Status '成功' `
  -Evidence 'D:\g22\_tools\_restore_packline_20261203.ps1 输出'
foreach($f in @(
 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt',
 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig',
 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt',
 'D:\G22_PROJECT_MEMORY\02_历史工作总账.md',
 'D:\G22_PROJECT_MEMORY\03_修改变更记录.md')){
  & $pw -NoProfile -File $mem hash -Path $f 2>&1 | Out-Null
}
& $pw -NoProfile -File $mem check 2>&1 | Select-Object -Last 2
