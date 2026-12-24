# G22-317 部署台账（change / test / todo / handoff）
$ErrorActionPreference = 'Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$dep = 'D:\G22_CENTER\07_Deploy\G22-317'
$prod = 'D:\G22_CENTER\01_Server\Production'
$files = @(
  "$prod\GameServer64_ch1\data\script\Zhengzong\questnpc.mint",
  "$prod\GameServer64_ch1\data\script\Zhengzong\itemnpc\invitation.mint",
  "$prod\GameServer64_ch1\data\script\Zhengzong\itemnpc\effecttool.mint",
  "$prod\GameServer64_house\data\script\Zhengzong\questnpc.mint",
  "$prod\GameServer64_house\data\script\Zhengzong\itemnpc\invitation.mint",
  "$prod\GameServer64_house\data\script\Zhengzong\itemnpc\effecttool.mint"
)
$before = 'questnpc 4E6264258B557B80BA2ED2954F6C5EB8128834D47734892B0A98176C46E12151；invitation BB68A52861D5A264DDC3C4A7C6187690EBBB79557A05F72F09EDD33C68D90C7F；effecttool 2FFAF4FFBDEF6255DD6E18B5FCDAED58BD7D84310A6F3C6D4E6FF7F0D6CE24F7（CH1=HOUSE）'
$after = 'questnpc 733C3607449AAAF3B38FCCDFE0F19758B53707C256DB89CECF4DC89C7D6AF0D0；invitation BD6B63797B1B11F6EF3977F791B50E1B6CE8B9C37A11B9190FEBBBE46203C1B2；effecttool 0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084（CH1=HOUSE 逐字节一致）'

$p = @{
  Action = 'log'; Type = 'change'; TaskId = 'G22-317'
  Title = 'G22-317 六文件正式部署完成（CH1/HOUSE 各三文件），静态 verify PASS'
  Reason = '用户 2026-12-24 明确批准停服部署 G22-317；目的是消除背包满时先扣后发导致的委托券/邀请凭证/图腾属性净损失'
  Files = $files; Before = $before; After = $after
  Method = '09_停止全部服务端.bat 正常停服（AbioticFactorServer 未受影响）→ precheck.ps1 六步 PASS → apply.ps1 六步门禁通过并写盘 → verify.ps1 静态 PASS → 00_一键启动全部.bat 启动 → 观察 15 分钟'
  BackupPath = 'D:\G22_CENTER\03_Project_Memory\_backups\20261224_G22-317'
  Rollback = '停服后执行 07_Deploy\G22-317\rollback.ps1，按 MANIFEST 还原六文件并校验回改前哈希，再按 00_一键启动全部.bat 启动'
  Test = 'verify.ps1：六文件哈希=改后值；CH1 vs HOUSE 三组逐字节一致；按 patchspec 反向还原=改前字节；deepcheck 与基线全等（findings=1023、悬空 115、唯一 28、结构 79、BOM 944、P0=0）'
  Result = '部署成功（静态 PASS）：apply 日志 07_Deploy\G22-317\apply_20261224_144645.log；启动后 9 进程齐备、CH1 21020/11022 与 HOUSE 11031/11033 全部监听；CH1 64 秒、HOUSE 65 秒到达 Server Activation Completed；两服 Caching script files done.、launcher:on；CH1 仅 9 条历史噪音 NPC failed to enter region，HOUSE 0 错误'
  Status = '已部署并启动成功；实机满背包验收 PENDING'
  Evidence = 'E1 静态：apply/verify 日志与 _deepcheck_after/；E0 运行面：仅进程/端口/启动日志级观察，未做游戏内操作'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'test'; TaskId = 'G22-317'
  Title = 'G22-317 部署后核验：哈希、双服一致、启动观察（E1 + 运行面）'
  Reason = '区分「停服成功 / 部署成功 / 启动成功 / 实机修复成功」四层，禁止混为一谈'
  Files = @("$dep\verify.ps1", "$dep\apply_20261224_144645.log", "$prod\_logs\CH1.log", "$prod\_logs\HOUSE.log")
  Method = 'verify.ps1 逐项比对哈希与字节；启动后读 CH1.log/HOUSE.log 与 cache\script_cache\mint@cache.xml 生成时间（14:50/14:52）确认脚本整体编译通过；进程与端口快照对照停服前基线'
  Result = '停服成功、部署成功、启动成功；实机修复未验证 → 整体 PENDING'
  Status = '静态 PASS + 启动观察 PASS；实机未做'
  Evidence = 'E1：verify 输出、apply 日志、_deepcheck_after；运行面：进程列表与端口监听快照'
}
& $mem @p

$p = @{
  Action = 'log'; Type = 'todo'; TaskId = 'G22-317'
  Title = 'G22-317 实机验收待执行：满背包触发委托奖励/邀请凭证/图腾置换'
  Reason = '服务端无 GPU，无法在服务器本机进游戏；静态 PASS 不能等同实机 PASS'
  Files = @('D:\G22_CENTER\06_Documentation\G22-317\G22-317_报告.md')
  Method = '在有显卡的机器进入游戏，把背包塞满后分别触发：委托券 40101001 领奖（应提示空间不足且不扣券）、50002014 邀请（应不消耗凭证）、图腾 AddTotem 置换（应保留原图腾与属性）；另复核 50002015 到账与属性写入正常'
  Result = '未执行'
  Status = '待实机'
  Evidence = 'E1：G22-317 报告第五节；待 E0 实机数据回填后才能标记 PASS'
}
& $mem @p

$p = @{
  Action = 'handoff'; TaskId = 'G22-317'
  Title = 'G22-317 已正式部署并启动成功，实机满背包验收待用户执行'
  Reason = '完成用户批准的停服部署闭环，并如实标记实机仍未验证'
  Result = '六文件已落生产（哈希=改后值、双服逐字节一致），服务按 00_一键启动全部.bat 恢复，启动观察 15 分钟无新增异常'
  Status = '部署/启动 PASS；实机 PENDING'
  Evidence = 'E1：apply_20261224_144645.log、verify 输出、_deepcheck_after；运行面：进程与端口快照'
  Files = @("$dep\README.md", "$dep\MANIFEST.csv", 'D:\G22_CENTER\06_Documentation\G22-317\G22-317_报告.md')
  BackupPath = 'D:\G22_CENTER\03_Project_Memory\_backups\20261224_G22-317'
  Rollback = '07_Deploy\G22-317\rollback.ps1（需先停服）'
  Note = '下一步：用户实机满背包验收后回填 TEST；G22-315 远古银币到账仍 PENDING；G22-318 已对 127 处同类写法完成定级（P1=17）'
}
& $mem @p
Write-Host 'G22-317 部署台账写入完成'
