# G22-317 台账落盘（change / test / decision / todo + handoff）
$ErrorActionPreference = 'Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$dep = 'D:\G22_CENTER\07_Deploy\G22-317'
$staged = @(
  "$dep\staged\CH1\Zhengzong\questnpc.mint",
  "$dep\staged\CH1\Zhengzong\itemnpc\invitation.mint",
  "$dep\staged\CH1\Zhengzong\itemnpc\effecttool.mint",
  "$dep\staged\HOUSE\Zhengzong\questnpc.mint",
  "$dep\staged\HOUSE\Zhengzong\itemnpc\invitation.mint",
  "$dep\staged\HOUSE\Zhengzong\itemnpc\effecttool.mint"
)
$before = 'questnpc 4E6264258B557B80BA2ED2954F6C5EB8128834D47734892B0A98176C46E12151；invitation BB68A52861D5A264DDC3C4A7C6187690EBBB79557A05F72F09EDD33C68D90C7F；effecttool 2FFAF4FFBDEF6255DD6E18B5FCDAED58BD7D84310A6F3C6D4E6FF7F0D6CE24F7'
$after = 'questnpc 733C3607449AAAF3B38FCCDFE0F19758B53707C256DB89CECF4DC89C7D6AF0D0；invitation BD6B63797B1B11F6EF3977F791B50E1B6CE8B9C37A11B9190FEBBBE46203C1B2；effecttool 0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084'

$p = @{
  Action = 'log'; Type = 'change'; TaskId = 'G22-317'
  Title = 'G22-317 生成背包满先扣后发三处修复补丁包（仅准备，未部署）'
  Reason = 'G22-316 判定 V-01 questnpc.OnReward 268-271 / V-02 invitation.OnTalk 64-74 / V-03 effecttool.AddTotem 388-447 属真实 P1：背包满时先扣后发导致玩家物品与属性净损失。本轮只产可回滚补丁，不改生产。'
  Files = $staged; Before = $before; After = $after
  Method = 'V-01 改为先发金币道具/当日标记/印章、三件都成功后再清委托券，任一步 AddItemEx 返回空即撤回已发部分；V-02 改为先建 50002015 判空、再 UpdateData 写邀请人、失败销毁新道具、最后删 50002014；V-03 改为先登记旧图腾实例、建新图腾判空、成功后才 DestroyItem 旧实例，AddTotem 由 void 改 int 并在 5 个调用点做最小返回值判断。判空语义依据官方 Sinead.mint:2221-2279（IsNull 判空 + 已扣款退款）。'
  BackupPath = 'D:\G22_CENTER\03_Project_Memory\_backups\20261224_G22-317'
  Rollback = '维护窗口内执行 07_Deploy\G22-317\rollback.ps1：按 MANIFEST 备份路径还原六个文件并校验哈希回到改前值；还原后按 00_一键启动全部.bat 启动'
  Test = 'precheck.ps1：生产/备份/staged 三方哈希、CH1 vs HOUSE 逐字节一致、编码换行 BOM 保持、按 patchspec 反向还原回改前字节、模拟目录 deepcheck 与基线一致'
  Result = '静态预检 PASS；模拟 deepcheck findings=1023 悬空115 唯一28 结构79 BOM944 与基线完全一致'
  Status = '待部署（仅准备，未停服未部署）'
  Evidence = 'E1 静态：07_Deploy\G22-317\precheck.log、preview_changes.csv、patchspec.json、_deepcheck_base/_deepcheck_sim'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'test'; TaskId = 'G22-317'
  Title = 'G22-317 补丁静态预检与模拟 deepcheck 对照'
  Reason = '部署前确认补丁改动面严格等于既定 10 个编辑点，且不引入新的结构/编码/悬空问题'
  Files = @("$dep\precheck.ps1", "$dep\lib_patch.ps1", "$dep\patchspec.json", "$dep\MANIFEST.csv")
  Method = 'precheck.ps1 六步：进程端口快照→生产改前哈希→备份哈希→staged 哈希与双服一致→编码/换行/BOM/括号+反向还原→robocopy 生产 script 树到 _sim 并覆盖 staged 后跑 g22_deepcheck 与基线对比'
  Result = 'PASS（静态）：反向还原逐字节成功；模拟 与 基线 findings/悬空/唯一/结构/BOM 全等（115/28/79/944，P0=0）'
  Status = '静态 PASS；实机未验证'
  Evidence = 'E1：precheck 输出与 _deepcheck_base、_deepcheck_sim 下 CSV'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'decision'; TaskId = 'G22-317'
  Title = 'G22-317 三处修复的形态取舍（先建后删 / void 改 int / 创建提前到 UpdateData 之前）'
  Reason = '全树无背包空间预判 API（InventoryFull/GetEmptySlot/GetFreeSlot/EmptyInven 全 0 命中，CanAdd 仅 4 行 2 文件），无法先判空间再发放，只能在创建失败后补偿'
  Method = '采用官方 Sinead.mint 的「IsNull 判空 + 失败回滚」；V-03 选先建新再逐实例 DestroyItem 旧图腾（保留原实例语义，代价是需腾一格），不选就地改写；V-02 把建 50002015 提前到 UpdateData 之前，避免第二次 UpdateData 因昵称已写入返回 0 导致永久卡 Error；AddTotem 由 void 改 int 以免失败后外层仍打印 Finish'
  Result = '已在补丁中落地，静态预检通过'
  Status = '已采纳'
  Evidence = 'E1：Korea\NPC\Tara_Rath\Sinead.mint:2221-2279；G22-317_报告.md 第三节与第五节'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'todo'; TaskId = 'G22-317'
  Title = 'G22-317 待批准：维护窗口部署三处修复并实机验收'
  Reason = '补丁已准备完毕，部署需停服，按用户授权边界不自行停服'
  Files = @("$dep\apply.ps1", "$dep\verify.ps1", "$dep\rollback.ps1")
  Method = '停服→precheck→apply→verify→00_一键启动全部.bat 启动→观察 8-10 分钟→满背包实机触发委托奖励/邀请凭证/图腾激活'
  Result = '等待用户批准维护窗口'
  Status = '待批准'
  Evidence = 'E1：G22-317_报告.md 第七节'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'todo'; TaskId = 'G22-317'
  Title = 'G22-317 待评估：同类「先扣后发不判空」写法 127 处 / 113 文件'
  Reason = '本轮定向普查发现同源写法面 127 处（T1），只做了 3 处抽样取证，未逐条判可达性与收益链'
  Files = @('D:\G22_CENTER\06_Documentation\G22-317\_work\takefirst.csv')
  Method = '后续按 duanzaoshi 8 / blackmarket 4 / jinjienpc 2 / prop_event 2 的顺序逐函数判定，注意区分宿主是玩家背包还是副本 NPC pocket（如 2100001Castle.CreateClonlyCloth）'
  Result = '仅登记，未修改'
  Status = '待评估'
  Evidence = 'E1：takefirst.csv（T1=127，T2=4，共扫描 8610 mint / 15118 函数）'
}
& $mem @p

$p = @{
  Action = 'handoff'; TaskId = 'G22-317'
  Title = 'G22-317 三处物品损失修复补丁已备好，等待维护窗口批准'
  Reason = '消除背包满时「先扣后发」导致的玩家物品与图腾属性净损失（V-01/V-02/V-03）'
  Result = '补丁包 07_Deploy\G22-317 完成，静态预检 PASS，模拟 deepcheck 与基线一致；未部署、未实机验证'
  Status = '待批准部署；整体 PENDING'
  Evidence = 'E1：G22-317_报告.md、precheck.log、patchspec.json、takefirst.csv'
  Files = @("$dep\README.md", "$dep\MANIFEST.csv", 'D:\G22_CENTER\06_Documentation\G22-317\G22-317_报告.md')
  BackupPath = 'D:\G22_CENTER\03_Project_Memory\_backups\20261224_G22-317'
  Rollback = '07_Deploy\G22-317\rollback.ps1'
  Note = '下一步：用户批准后停服部署六文件并实机验证；另 127 处同类写法待逐条评估；G22-315 远古银币实机到账仍 PENDING（TODO-20261224-016）'
}
& $mem @p
Write-Host '台账落盘完成'
