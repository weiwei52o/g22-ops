# G22-321 台账落盘（decision / test / todo + handoff）
$ErrorActionPreference = 'Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$doc = 'D:\G22_CENTER\06_Documentation\G22-321'

$p = @{
  Action = 'log'; Type = 'decision'; TaskId = 'G22-321'
  Title = 'G22-321 三项实机验收入口可达性判定：V-02 硬阻塞，V-01/V-03 入口在 region 22 需现场第 0 步确认'
  Reason = '按用户要求必须从正式环境当前部署版本核实 NPC/地图/入口真实存在，不能按脚本名猜 NPC；核实结果决定验收指南能否写成"照着做就正确"'
  Files = @("$doc\G22-321_玩家实机验收指南.md", "$doc\G22-321_简明清单_可打印.md")
  Method = '只读反查五层：NPCScriptLink_KOR.xml 挂载 → NpcInfo.xml 显示名 → NPC.xml 实体与坐标 → itemdb/Quest/production 道具来源 → CH1.log 运行期 NPC 生成结果；再比对知识档案 L13333/L14357/L14507 与 G22-294 §6.1 结论'
  Result = 'V-01 骑士团执事(_questnpc, NpcInfo 7319, region22 38400,39600) 与经济商店莉莲(_jinjienpc, 7318, region22 37800,39600) 同属"功能NPC一条街"；V-02 邀请者活动(_invitation, 7346) 在 NPC.xml 无实体、唯一调用方 blackmarket.mint:487 未挂载、50002014 全库零发放 → 硬阻塞；V-03 手册 30000011 唯一来源是该街的莉莲，无制作配方'
  Status = '已判定；region 22 可见性静态证据冲突，交由现场第 0 步确认'
  Evidence = 'E1：NpcInfo.xml L3932/L3933/L3946/NpcInfo.china.txt 10046 莉莲·10047 骑士团执事；NPC.xml _questnpc/_jinjienpc 实体；CH1.log L235-243 仅 9 个 NPC 报 failed to enter region 22（不含本街 5 个）；G22-294 §6.1；知识档案 L13333'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'test'; TaskId = 'G22-321'
  Title = 'G22-321 未做任何实机验收：三项均维持 PENDING，本轮只交付玩家操作指南'
  Reason = '本轮边界只调查、整理、制作指南，不得启停服务、不得改库、不得用 GM 命令造道具冒充玩家验收'
  Files = @("$doc\G22-321_玩家实机验收指南.md")
  Method = '静态取证 + 脚本行为逐行对齐（可点击文案、按钮名、数量折算、满包提示原文）'
  Result = '未实机；指南内所有"应看到"文案均来自生产脚本现文，不是推测'
  Status = '实机 PENDING'
  Evidence = 'E1：questnpc.mint OnReward L226-295 / effecttool.mint AddTotem L375-466, UpdateTool L468-495 / invitation.mint L25-92'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'todo'; TaskId = 'G22-321'
  Title = 'G22-321 待执行：第 0 步确认"功能NPC一条街"是否对玩家可见，再决定实机验收是否可行'
  Reason = '若该街不可见，则 V-01/V-03 与 V-02 一样无法由普通玩家触发，六文件补丁的实机验收需另设计（含"临时把 NPC 移回 region 14"这类变更，须用户单独批准）'
  Files = @("$doc\G22-321_玩家实机验收指南.md")
  Method = '进游戏走到那排 NPC 位置拍照：看得到 → 按指南做完两项；看不到 → 记 BLOCKED 并回报，不自行改配置'
  Result = '等待用户或玩家现场确认'
  Status = '待执行'
  Evidence = 'E1：G22-321_玩家实机验收指南.md §2'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'todo'; TaskId = 'G22-321'
  Title = 'G22-321 记录：V-02 邀请功能整体未开放（NPC 无实体 + 50002014/50002012 无发放点）'
  Reason = '该功能既不属"漏洞"也不属"可验收修复"，属未启用功能；若将来恢复需先补实体与发放链'
  Files = @("$doc\G22-321_玩家实机验收指南.md")
  Method = '恢复时需三步：NPC.xml 补 _invitation 实体（或改由道具触发）、补 50002014 发放点、补 50002012 发放点（原在未挂载的 blackmarket）'
  Result = '仅登记，未修改'
  Status = '待评估'
  Evidence = 'E1：NPC.xml 无 _invitation；blackmarket.mint:487/513；50002014 脚本零发放'
}
& $mem @p

$p = @{
  Action = 'handoff'; TaskId = 'G22-321'
  Title = 'G22-321 玩家实机验收指南已交付；三项验收因入口可达性受阻，实机仍 PENDING'
  Reason = '让不懂代码的玩家能照着走完三项满背包验收，同时如实标注哪一项根本走不到'
  Result = '主指南 + 可打印简明清单各一份；V-02 判硬阻塞，V-01/V-03 需现场第 0 步确认 NPC 可见性'
  Status = '指南已交付；实机 PENDING'
  Evidence = 'E1：G22-321_玩家实机验收指南.md、G22-321_简明清单_可打印.md'
  Files = @("$doc\G22-321_玩家实机验收指南.md", "$doc\G22-321_简明清单_可打印.md")
  Note = '下一步：现场确认那排 NPC 是否可见；可见则按指南完成两项满包验收并把结果回填 G22-317 的 TEST 台账；不可见则需用户决定是否批准临时放行 NPC'
}
& $mem @p
Write-Host 'G22-321 台账落盘完成'
