$ErrorActionPreference='Stop'
$p='D:\g20s2\docs\G20魔改知识档案.md'
$enc=New-Object System.Text.UTF8Encoding($true)
$txt=[System.IO.File]::ReadAllText($p,[System.Text.Encoding]::UTF8)
$add=@'

## 防回归：更新清单是唯一事实来源，重建前必须过「补丁看板」

**为什么必须防**：玩家端永远不会自己变样，它只在同步时按 `Launcher\files.txt` 逐条比哈希；清单里写什么，客户端就变成什么。所以「补丁凭空消失」只有一种可能——清单被重建成了旧值。12-03 的发色压字就是这么回来的（更早 12-02 的重建同时把 100 多个宠物图标等一批补丁也退回了旧版）。

**已经落地的两道闸**：
1. `D:\g22\_tools\补丁看板.txt`：一行一条「相对路径|期望 sha256|说明」，只登记玩家已经确认生效的补丁。
2. `D:\g22\_tools\校验补丁看板.ps1`：对每条同时核对三处——清单条目、线上 `updates` 实际文件、发布母本 `D:\MabinogiPotato`；任何一处哈希不等于期望值就打印 FAIL 并以退出码 1 结束。另外会统计「清单与母本不一致的条目数」（排除启动器 exe、package、urls.xml、Race/PCCard 等已知设计不同项）作为预警。

**使用口径**：
- 重建清单、批量发布、换发布母本之前，先跑 `pwsh -File D:\g22\_tools\校验补丁看板.ps1`，必须「失败 0」。
- 新打一个玩家已验证的补丁，就把它的路径和发布后的 sha256 追加进补丁看板，否则下次重建没人替你守。
- 重建清单可以从现有 files.txt 的 map 增量改，但绝不能整体用包内原版或某个解包副本重算哈希；要用 `发布增量` 那套（5 位码点排序 + 裸行自检 + 版本递增 + RSA 重签）。

**当前遗留（事实）**：清单与母本仍有约 140 条内容不一致（宠物图标、Race、PCCardDescription 等），需要逐条按台账判断哪边才是玩家该看到的版本，再分批补推；不要一次性全量覆盖。
'@
[System.IO.File]::WriteAllText($p,$txt+$add,$enc)
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem hash -Path @('D:\g22\_tools\补丁看板.txt','D:\g22\_tools\校验补丁看板.ps1','D:\G22_PROJECT_MEMORY\02_历史工作总账.md','D:\G22_PROJECT_MEMORY\06_技术决策记录.md') | Out-Null
& $mem check 2>&1 | Select-String -Pattern 'PASS|FAIL' | ForEach-Object { Write-Output ('  ' + $_) }
Write-Output ('doc: ' + (Get-Item $p).Length + 'B')
