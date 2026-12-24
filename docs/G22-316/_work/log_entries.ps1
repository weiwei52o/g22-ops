$ErrorActionPreference='Stop'
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$pwsh='C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\pwsh\pwsh.exe'

$p1=@{
  Type='decision'; TaskId='G22-316'
  Title='玩家经济与奖励审计：P0=0，确认真实 P1 三条，GM 面板门禁疑点判为误报'
  Reason='用户任务卡 G22-316 要求只读审计玩家经济/奖励/结算/NPC入口/角色数据五类漏洞，区分真实漏洞与误报'
  Files='D:\G22_CENTER\06_Documentation\G22-316\G22-316_报告.md'
  Before='不适用（只读）'
  Method='双服 17755 个 mint 全量抽取 133700 行道具/货币操作；函数级 R1a/R1b/R2/R3/R4/R5 规则扫描（命中 32/4/425/6/32/0）；单参数 RemoveItemCls 全库 2854 行；14 个重点文件人工读码；deepcheck 基线复核'
  BackupPath='不适用（只读，未改任何生产文件）'
  Rollback='不适用（只读）'
  Test='静态复核 + deepcheck（悬空 115/28、BOM 944、结构 79、P0=0，与 G22-315 收尾一致）'
  Result='P0=0；真实 P1 3 条（V-01 questnpc 268-271 先清券后发奖不判空、V-02 invitation 71-74、V-03 effecttool AddTotem 388-447）；潜在 P1 3 条（V-04 锻造 1143、V-05 圣杯、V-06 神器抽取）；P2 6 条含双服脚本漂移与 Raid 保底无门槛；GM 面板"权限写反"经官方注释与 item50002003 交叉比对判为误报且不可达'
  Status='成功'
  Evidence='06_Documentation\G22-316\G22-316_报告.md；G22-316_漏洞清单.csv；_work\rule_hits3.csv(32/4/425)、removeitem_singlearg.csv(2854)、deepcheck_20261224_135941.csv'
}
& $pwsh -NoProfile -File $mem log @p1
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}

$p2=@{
  Type='test'; TaskId='G22-316'
  Title='G22-316 静态审计覆盖率与规则命中（E1）'
  Reason='记录审计口径、覆盖率与可复现证据，避免把静态结论当实机结论'
  Files='D:\G22_CENTER\06_Documentation\G22-316\G22-316_漏洞清单.csv'
  Before='不适用（只读）'
  Method='CH1 8610 mint 全量解码规则扫描 + HOUSE 9145 路径集与同名长度比对 + 4 个同名文件逐行 diff + 5 个原创 Raid 结算函数逐行读'
  BackupPath='不适用'
  Rollback='不适用'
  Test='覆盖率：道具货币 100%(规则层)；任务活动沿用 G22-311/312 裁定；副本 5/5 原创 Raid；NPC 自定义入口全覆盖；角色数据 单参数扣除 100% 扫描'
  Result='E1 通过（静态）；未做 E2/E3/E4；未启停服务、未进游戏；HOUSE 独有 537 文件未跑规则扫描如实标注'
  Status='成功'
  Evidence='ops.csv 133700 行/10747 文件；rule_hits2.csv 204 条；rule_hits3.csv 32+4+425；扫描脚本 scan_ops/scan_rules3/scan_singlearg/diff_trees/diff2'
}
& $pwsh -NoProfile -File $mem log @p2
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}

$p3=@{
  Type='todo'; TaskId='G22-316'
  Title='按 V-01→V-03 模板修复先扣后发，另需实机确认 V-04 空对象行为'
  Reason='审计产出的修复清单需分批实施，且部分项依赖产品决策或实机结论'
  Files='D:\G22_CENTER\06_Documentation\G22-316\G22-316_漏洞清单.csv'
  Before='不适用（只读）'
  Method='按报告第四节排序：1) questnpc/invitation/effecttool/relicnpc 四文件先建后扣改造；2) HOUSE 四文件与 CH1 对齐；3) peelmetal/blackmarket 覆盖提示与判空；4) 实机确认 V-04；5) Raid 保底门槛需产品决策；6) 2854 处单参数扣除批量复核'
  BackupPath='不适用'
  Rollback='实施时按改动八件事逐文件备份+回滚'
  Test='实施后需 deepcheck + 维护窗口部署 + 实机验证（V4）'
  Result='待办已登记，未实施'
  Status='待执行'
  Evidence='G22-316_报告.md 第四节修复优先级与依赖'
}
& $pwsh -NoProfile -File $mem log @p3
exit $LASTEXITCODE