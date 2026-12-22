$ErrorActionPreference='Continue'
$doc='D:\g20s2\docs\G20魔改知识档案.md'
$txt = @'

---

## 第 62 条：建角色板的完整结论已单独建档，防回滚有三道锁

- 全部结论已集中到 `D:\g22\_tools\发色面板改法备忘.md`：5 个根因（两份布局叠画、色板高度引擎自算且不裁剪、色块画在文字上层、异色瞳透明热区抢点击、滚动条画在右边缘要占宽）、1.2.98 生效参数、单参数调整表、标准发布流程、各版本包备份清单和回滚方式。
- 防回滚三道锁：① `D:\g22\_tools\补丁看板.txt` 钉住 4 条期望 sha；② `校验补丁看板.ps1` 对「清单/线上 updates/母本」做三方差，被改回旧值立刻 FAIL；③ `D:\G22_PROJECT_MEMORY` 台账 + 本档案第 57~62 条。
- 客户端只会按 `Launcher\files.txt` 里的体积+sha256 校验并下载，不会自己恢复旧包；历史上那两次“回滚”都是我们自己重建清单/换包时把补丁行覆盖掉的。
- 结论：这套改法不会再无故失效；要变只会因为我们主动改。下一次若有人新建清单或换包，先跑 `校验补丁看板.ps1`，非 0 就不要发布。
'@
Add-Content -LiteralPath $doc -Value $txt -Encoding UTF8
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem hash -Path $doc
& $mem hash -Path 'D:\g22\_tools\发色面板改法备忘.md'
& $mem log -Type decision -TaskId 'T-096' -Title '建角色板改法永久建档+防回滚三道锁' `
 -Reason '玩家问“以后还会不会又回滚”，需要把结论和防护固化，而不是每次靠聊天记录' `
 -Files 'D:\g22\_tools\发色面板改法备忘.md;D:\g20s2\docs\G20魔改知识档案.md' `
 -Method '新建备忘（根因/参数/调参表/发布流程/备份与回滚清单），档案补第 62 条，台账记录决策；防回滚=补丁看板钉 sha + 三方差校验脚本 + 台账/档案' `
 -Test 'pwsh -File D:\g22\_tools\校验补丁看板.ps1 通过 4/0；mem.ps1 check PASS' `
 -Result '已固化' -Status '成功' -Evidence '备忘 8.7KB；档案含第 57~62 条'
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\02_历史工作总账.md'
& $mem hash -Path 'D:\G22_PROJECT_MEMORY\06_技术决策记录.md'
& $mem check 2>&1 | Select-Object -Last 1
