$ErrorActionPreference='Stop'
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type decision -TaskId 'T-20261203-NO10' `
 -Title '更新清单是唯一事实来源；重建清单前必须跑「补丁看板」校验，禁止拿包内原版重算' `
 -Reason '12-01 修好的发色调色板在 12-02 重建清单时被换回包内原版，启动器按清单把客户端覆盖回旧版，玩家侧等于补丁凭空消失。要防同类回归。' `
 -Files 'D:\g22\_tools\补丁看板.txt; D:\g22\_tools\校验补丁看板.ps1; D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt' `
 -Method '① 新增补丁看板（相对路径|期望sha|说明），登记玩家已验证生效的补丁；② 新增 校验补丁看板.ps1，同时核对「清单条目 / 线上 updates 文件 / 发布母本」三方哈希，任一不符即 FAIL 退出码 1；③ 附带给出一条预警：清单与母本不一致的条目总数（排除启动器 exe、package、urls 等已知项）。以后任何重建清单、批量发布前先跑它。' `
 -Test '运行校验补丁看板.ps1：两条 selectcolor 均为 OK（清单/线上/母本三方都是 9050d8f4），通过 2 失败 0，退出码 0；预警显示清单与母本仍有 140 条不一致待逐条判定。' `
 -Result '已建立防回归检查，规则生效' -Status '成功' `
 -Evidence '补丁看板：通过 2 / 失败 0；退出码 0；预警 140 条' `
 2>&1 | Out-String -Width 220
