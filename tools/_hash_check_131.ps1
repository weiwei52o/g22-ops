$s='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$paths=@(
 'D:\MabinogiPotato\package\470_SQ.pack',
 'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml',
 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt',
 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig',
 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt',
 'D:\g22\_tools\补丁看板.txt'
)
foreach($p in $paths){ & pwsh -NoProfile -File $s hash -Path $p 2>&1 | Select-Object -Last 1 }
& pwsh -NoProfile -File $s check 2>&1 | Select-Object -Last 16
