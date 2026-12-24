$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$p = @{
  Action     = 'handoff'
  Title      = 'G22-316 玩家经济与奖励只读审计（P0=0，真实P1三条）'
  Reason     = '在不影响正式服的前提下排查道具货币/任务奖励/副本结算/NPC入口/角色数据五类漏洞，只取证不改生产'
  Result     = 'P0=0；真实P1三条同源（先扣后发+AddItemEx不判空）：Zhengzong\questnpc.mint OnReward 268-271 清空委托券40101001后连发三件、invitation.mint 71-74 删50002014后发50002015、effecttool.mint AddTotem 388-447 重建图腾40+次写属性；潜在P1三条（duanzaoshi 1143、goblet 22-31、relicnpc OnTracing 115-121）；P2六条 V-07..V-12；P3四条；GM面板权限为误报（IsAccountMetaAvailable 语义为“尚未持有”）'
  Status     = '已完成（只读审计，未改任何生产文件）'
  Evidence   = 'E1 静态全量：双服 data\script 17,755 mint / 133,700 操作行 / 10,747 文件；规则扫描204命中；单参数清空扣除2,854行；deepcheck 悬空115/唯一文件28/BOM944/结构79/P0=0 零新增；人工精读14文件'
  Files      = @(
    'D:\G22_CENTER\06_Documentation\G22-316\G22-316_报告.md',
    'D:\G22_CENTER\06_Documentation\G22-316\G22-316_漏洞清单.csv',
    'D:\G22_CENTER\06_Documentation\G22-316\_work\scan_ops.ps1'
  )
  BackupPath = '无需备份（本轮只读，零生产文件修改）'
  Rollback   = '无需回滚（无改动）'
  Note       = '未执行：任何 V-01..V-12 修复（登记 TODO-20261224-017 待批准）；HOUSE 独有537文件未跑规则扫描；R2 425条只抽样20；未连库核对玩家持有量；未做 E2/E3/E4；未启停服务。G22-315 实机 V4 远古银币到账仍 PENDING，与本轮无关。Git 1ea1aac 已推送，HEAD==origin/main，工作区干净；check/selfcheck 均 PASS'
}
& $mem @p
"handoff 退出码: $LASTEXITCODE"
