# G22-318 台账（decision / test / todo / handoff）
$ErrorActionPreference = 'Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$doc = 'D:\G22_CENTER\06_Documentation\G22-318'

$p = @{
  Action = 'log'; Type = 'decision'; TaskId = 'G22-318'
  Title = 'G22-318 127 处「先扣后发」同类写法定级：P0=0 / P1=17 / P2=12 / P3=95（含 3 处已修）'
  Reason = '用户任务卡要求对 G22-317 普查出的 127 处 / 113 文件逐项判可达性与失败后果，按 P0-P3 分级并给证据；本轮只读不改'
  Files = @("$doc\G22-318_报告.md", "$doc\G22-318_审计清单.csv")
  Before = '无（只读审计，未修改任何生产文件）'
  After = '新增审计报告与 127 行逐点清单；生产文件零改动'
  Method = '两段取证：① 扫描器按函数边界抽出每处扣减/发放语句与宿主（_work\sites.csv），并导出 47 处非模板代码窗口（_work\windows.txt）；② 逐点判 6 项：创建是否可能失败、有无背包空间限制、扣发顺序、有无退款/回滚/重试、宿主是玩家背包还是 NPC 容器、是否存在可达失败路径。可达性用 NPCScriptLink_KOR.xml / NPC.xml / itemdb.xml / extern 引用三源交叉核验。'
  Result = 'P0=0；P1=17（duanzaoshi 8、jinjienpc 2、tailormgr 1、peelspecial 1、effecttool::UpdateTool 1、comReward 1、comTotem 1、Skill50063 1、prop_event 许愿树 1）；P2=12；P3=95；G22-317 三处已修为正确范式。关键新证据：blackmarket(4)/gmpanel/vippanel 在 NPCScriptLink_KOR.xml 与 NPC.xml 中零引用=未挂载，静态不可达，由 P1 降为 P3；骑士箱 50101001-50102024 在 itemdb 存在，comTotem.onOpenBox 可达；tailormgr L349 数量预检误用 _needitemid1（应为 _needitemid2），存在扣不足仍发奖的反向风险'
  Status = '审计完成（只读，静态证据）'
  Evidence = 'E1：G22-318_报告.md、G22-318_审计清单.csv、_work\sites.csv、_work\windows.txt；可达性证据为 NPCScriptLink_KOR.xml / NPC.xml / itemdb.xml 检索结果'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'test'; TaskId = 'G22-318'
  Title = 'G22-318 静态审计覆盖率与口径核验（E1）'
  Reason = '确认 127 处逐点都有定级、口径闭合（17+12+95+3=127），且未误把注释/死代码/未挂载脚本当真实漏洞'
  Files = @("$doc\G22-318_审计清单.csv", "$doc\_work\verdict.ps1")
  Method = '清单按序号 1-127 与 sites.csv 一一对齐；分组统计闭合校验；未挂载脚本单独成组并注明「若挂载即升 P1」；模板类 80 处按自释放格结构归 P3'
  Result = 'PASS（静态）：127 行齐全，定级分布 17/12/95/3 合计 127；无 P0；未做 E2/E3/E4，未启停服务、未改生产文件'
  Status = '静态 PASS；实机未验证（本轮不需要）'
  Evidence = 'E1：verdict.ps1 输出统计行；审计清单 CSV'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'todo'; TaskId = 'G22-318'
  Title = 'G22-318 待批准：17 处 P1 先扣后发修复（建议一批部署）'
  Reason = 'P1 均为玩家可触发且满包时资源净损失，G22-317 已验证「先建后判空、成功再扣」范式可落地'
  Files = @("$doc\G22-318_审计清单.csv")
  Method = '按三批推进：① duanzaoshi 8 处（同文件同批）+ jinjienpc 2 + tailormgr 1（含 L349 判定字段修正）+ peelspecial 1 + effecttool::UpdateTool 1 + comReward 1 + comTotem（含 onCreateTotem 返回值）+ Skill50063 1 + prop_event 许愿树 1；② 12 处 P2 先取证 AddItemWithEffect / RcvItem 满包语义；③ 6 处未挂载脚本不修代码，改为挂载白名单约束'
  Result = '未实施，等批准'
  Status = '待批准'
  Evidence = 'E1：G22-318_报告.md 第七节（优先级与依赖）'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'todo'; TaskId = 'G22-318'
  Title = 'G22-318 待取证：AddItemWithEffect 与 RcvItem 的满包语义'
  Reason = '全树 8 处 AddItemWithEffect、2 处 RcvItem 无返回值可判，直接决定 720003-720009 钥匙族、comReward 造钥匙、prop_event 樱花树三族的最终定级'
  Files = @('D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\dungeon2\comReward.mint')
  Method = '静态：反汇编 GameServer64 导出符号或用官方样本对照返回值；实机：满包触发 720003 通关看钥匙是否到账（需用户在有显卡机器执行）'
  Result = '未取证'
  Status = '待取证'
  Evidence = 'E1（待）：本轮仅确认无返回值，未确认满包行为'
}
& $mem @p

$p = @{
  Action = 'handoff'; TaskId = 'G22-318'
  Title = 'G22-318 127 处同类写法审计完成（P1=17），修复待批准'
  Reason = '把 G22-317 的 3 处修复扩展到同类写法面，先分级再动手'
  Result = '报告与 127 行清单已出；P0=0、P1=17、P2=12、P3=95（含 3 处已修）；可达性已核到挂载表级'
  Status = '审计完成；P1 修复未实施（待批准）'
  Evidence = 'E1：G22-318_报告.md、G22-318_审计清单.csv、_work\sites.csv、_work\windows.txt'
  Files = @("$doc\G22-318_报告.md", "$doc\G22-318_审计清单.csv")
  Note = '下一步：批准后按三批修复；G22-317 实机满背包验收仍 PENDING；G22-315 远古银币到账仍 PENDING'
}
& $mem @p
Write-Host 'G22-318 台账写入完成'
