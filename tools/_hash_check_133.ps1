$mem = "C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1"
$paths = @(
 "D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml",
 "D:\g22\_newshop\server\wwwroot\web\updates\data\db\pet\PetRaceDesc.xml",
 "D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt",
 "D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig",
 "D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt",
 "D:\g22\_tools\补丁看板.txt",
 "D:\g20s2\docs\G20魔改知识档案.md"
)
foreach ($p in $paths) { & $mem hash -Path $p | Out-Null; Write-Output ("hashed " + (Split-Path $p -Leaf)) }
Write-Output "---- check ----"
& $mem check
