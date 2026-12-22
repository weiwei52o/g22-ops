$ErrorActionPreference='Continue'
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$pw=(Get-Command pwsh).Source

& $pw -NoProfile -File $mem log -Type change -TaskId 'T-048' `
  -Title '把打好补丁的 470_SQ.pack 推到更新服务器（1.2.88），玩家侧生效' `
  -Reason '散文件布局在客户端不生效，只有包内条目有效；此前包补丁只在本机母本，玩家拿不到，发色压字一直没修好' `
  -Files 'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt' `
  -Before '线上包 427015722B sha 4328f715…；清单行 package/470_SQ.pack|427015722|4328f715…；版本 1.2.87' `
  -Method '把母本 D:\MabinogiPotato\package\470_SQ.pack（427013008B，包内条目已替换为隐藏版布局）整包覆盖到 web\updates\package；清单该行改为 427013008B/c2afc83b…；版本 1.2.88 并重签' `
  -BackupPath 'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack.orig_20261203_201523；D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.bak_pushpack_20261203_201523 等' `
  -Rollback '把 updates\package\470_SQ.pack.orig_20261203_201523 覆盖回包；清单/版本用 files.txt.bak_pushpack_* 覆盖并重签 1.2.87' `
  -Test '母本与线上包 SHA256 相同 c2afc83b…；HTTP Range 取回 206、前 4 字节 PACK；version.txt=1.2.88、files.txt=179016B、sig=344B；包内 8412 条目全部解压且 usize 一致（另跑 _validate_pack_full.py）' `
  -Result '包已上线，静态校验全过；玩家端下载与画面效果待验证' -Status '成功' `
  -Evidence 'D:\g22\_tools\_push_pack_20261203.ps1 输出 + _validate_pack_full.py: 8412/8412 正常'

foreach($f in @(
 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt',
 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig',
 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt',
 'D:\G22_PROJECT_MEMORY\02_历史工作总账.md',
 'D:\G22_PROJECT_MEMORY\03_修改变更记录.md')){
  & $pw -NoProfile -File $mem hash -Path $f 2>&1 | Out-Null
}
& $pw -NoProfile -File $mem check 2>&1 | Select-Object -Last 2
