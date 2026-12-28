#Requires -Version 7.0
<#
G22-444R-5 阻断矩阵生成（只读输入，仅写本目录 CSV）
用法: pwsh -NoProfile -File R5_gen_matrix.ps1
#>
param([string]$Here = 'D:\G22_CENTER\07_Deploy\G22-444R-5')
$ErrorActionPreference = 'Stop'
$map = @{}
Import-Csv -LiteralPath (Join-Path $Here 'evidence\_EVIDENCE_SHA256.csv') | ForEach-Object { $map[$_.Name] = $_.Sha256 }
function EvH([string]$names) {
  $out = foreach ($n in ($names -split ',')) { if ($map.ContainsKey($n)) { "$n=$($map[$n])" } else { "$n=NOT-IN-MANIFEST" } }
  return ($out -join ' ; ')
}
$rows = @(
  [pscustomobject]@{
    ID = 'B-01'; Title = '专用低权写入/清理/读取身份'; Status = 'BLOCKED'
    OriginalProblem = '保护依赖同一身份自我约束，缺少写入/清理/读取身份分离与最小权限'
    CurrentState = '本机仅 youyou 启用且非管理员（is_admin=False）；Administrator/Guest/DefaultAccount/WDAGUtilityAccount 全禁用；无法创建第二个身份，也无法赋权验证'
    Evidence = EvH 'E_A_identity.txt,E_B_localusers.csv,E_C6_acl_flat.csv'
    Acceptance = '获批管理员窗口后建 g22-ledger-writer(M/W 无 D)、g22-ledger-cleaner(仅 _quarantine/_prewrite 的 D)、g22-ledger-reader(RX)，凭据不入仓库/知识档案，三身份各跑一次"能/不能"矩阵并留日志'
    Missing = '身份存在性；最小权限实测；凭据保护方式；三身份交叉验证日志'
    Risk = 'P1'
    NextStep = '与 B-02/B-06 同窗口一次完成；在此之前不得声称误删风险已解决'
  },
  [pscustomobject]@{
    ID = 'B-02'; Title = 'ACL DENY / ReadOnly 真实防护能力'; Status = 'BLOCKED'
    OriginalProblem = '把 DENY / ReadOnly 当成安全边界是否成立'
    CurrentState = 'DENY 存在且分布已核实（1358/1366 目录带 DENY，8 个不带；_tools 无 DENY）；行为边界已由日志与残留互证：能挡 youyou 的删除/改名（Move-Item 0/14 成功、8 个 guardtmp 删不掉），不能挡内容覆盖（inplace-truncate 14/14 成功），对 Administrators/SYSTEM/其他 Authenticated Users 无效；受控实测（改 ACL/清属性后删除）未做'
    Evidence = EvH 'E_C3_icacls.txt,E_C4_file_icacls.txt,E_C5_deny_coverage.csv,E_C6_acl_flat.csv,E_G_guardlog_writes.csv,E_G_guardlog_writes_summary.csv,E_D_guardtmp.csv'
    Acceptance = '在临时 ACL 试验田（非正式目录）用三身份做六类操作：普通删除/强制删除/清属性后删除/目录权限允许删除/内容覆盖/改名，每类留操作日志；结论只能写"能防X、不能防Y"，不得写安全边界'
    Missing = '六类操作实测；非 youyou 身份实测；ReadOnly 单独作用实测'
    Risk = 'P0'
    NextStep = '前提同 B-01；在试验田做完再回填矩阵'
  },
  [pscustomobject]@{
    ID = 'B-03'; Title = '读者入口迁移（9 个 BYPASS）'; Status = 'BLOCKED'
    OriginalProblem = '存在绕过 Read-GuardText 的读取入口，且 mem.ps1 优先'
    CurrentState = '扫描 17 文件/33 命中/10 命中文件；9 个 BYPASS 中仅 mem.ps1(74,233B/1317行) 真读在世台账与 events.jsonl（23 个读行、0 走 Read-GuardText），其余 8 个读自身产物；mem.ps1 同时是无锁无原子写者（L58/59/79/246/277/396/528，Guard|guardtmp|Mutex 命中 0）；迁移状态=NOT MIGRATED'
    Evidence = EvH 'B03_migration_status.csv,B03_reader_context.txt,B03_callers.csv,B03_files_fingerprint.csv,readers_inventory_v4.csv,readers_files_v4.csv,scan_summary_v4.txt'
    Acceptance = 'mem.ps1 读走 Read-GuardText、写走事务/守卫（或显式声明例外并给出替代保护），并在副本上跑读写回归，不动正式台账'
    Missing = '迁移补丁；迁移后回归；23 个读行逐行归属确认'
    Risk = 'P0'
    NextStep = '迁移窗口授权后按 mem.ps1 优先；此前任何事务层加固对日常写入无效'
  },
  [pscustomobject]@{
    ID = 'B-04'; Title = '正式 _quarantine 隔离与恢复真实运行'; Status = 'BLOCKED'
    OriginalProblem = '候选隔离/恢复从未在正式侧运行，无现役事务文件'
    CurrentState = '_quarantine 不存在；无 _qrun.jsonl/manifest.csv/quarantine_audit.csv；候选实现默认 QuarantineRoot 位于受保护台账根内，而隔离动作是 Move-Item（需 DELETE），youyou 被 DENY(D,DC) → 结构性冲突，现役权限下逐件移动会被拒；正式侧无调用者'
    Evidence = EvH 'E_I_formal_paths.csv,E_G_guardlog_writes.csv,E_C5_deny_coverage.csv'
    Acceptance = '先在正式 ACL 的克隆目录验证 8 个故障点与恢复幂等（含 resume-move/MOVED-SRC-RESURFACED/DST 冲突），再单独窗口启用'
    Missing = '正式权限模型下的移动可行性；隔离根目录与三身份 ACL；8 故障点在正式权限下的结果'
    Risk = 'P1'
    NextStep = '先解 F4（ACL/身份），不得先建目录再试'
  },
  [pscustomobject]@{
    ID = 'B-05'; Title = '_registry 两册（txn_journal / id_reservations）落地'; Status = 'BLOCKED'
    OriginalProblem = '两本事务册尚未成为正式文件，写入者/读者/幂等/恢复未在正式侧验证'
    CurrentState = '两册在正式侧均不存在；结构已取证：journal 11 种状态、reservations 2 种状态+repaired 变体；写者仅 txn_lib4.ps1，读者 Test-TxnFullConsistency4/Repair-TxnJournal4；修复只补缺失、不覆盖；R05 已验证三次修复不增长；但 resdone-fail/jdone-fail/重复预留/ID-COLLISION/REGRESSION/DONE-WITHOUT-RESERVED 全无注入'
    Evidence = EvH 'B05_txn_record_schema.csv,E_I_formal_paths.csv,legacy_calls_v4.csv'
    Acceptance = '正式落盘并在临时/克隆环境补 6 类失败注入，每类留 journal 原始行与最终一致性结论（BLOCKED/DEFECT/OK）'
    Missing = '正式落盘授权与备份；6 类失败注入；kill-after-reserve/kill-before-done 在正式侧表现'
    Risk = 'P1'
    NextStep = '先补注入再落盘；落盘前导出回滚脚本'
  },
  [pscustomobject]@{
    ID = 'B-06'; Title = '8 个正式 .guardtmp 清理窗口'; Status = 'BLOCKED'
    OriginalProblem = '8 个 .guardtmp 残留需安全清理，但 -FsUnlock 与删除权限未验证'
    CurrentState = '8 件/7,774,745B，与在世目标 SameBytes/SameHash=True，ReadOnlyAttr=False，mtime 10:40:41(6)/10:43:24/10:43:53；残留根因推断为原子替换失败后 tmp 删除被 DENY 拒；youyou 现权限无法删除'
    Evidence = EvH 'E_D_guardtmp.csv,E_G_guardlog_writes.csv,E01_pins_before.txt,E_F_pins_after.txt'
    Acceptance = '清理窗口 + 具备 DELETE 的身份；逐件 SHA 复核相等、目标 mtime 晚于 tmp、单件失败即停、清理前后生产哈希对比（8→0 且 6 个保护哈希不变）'
    Missing = '-FsUnlock/删除权限实测；清理窗口授权；清理后哈希对比'
    Risk = 'P1'
    NextStep = '等窗口；B-01 未解除前不要尝试删除'
  },
  [pscustomobject]@{
    ID = 'B-07'; Title = '截断 journal 自动修复策略'; Status = 'BLOCKED'
    OriginalProblem = 'journal 截断后是否自动修复、如何不猜测地恢复'
    CurrentState = '现役口径=不猜测：JOURNAL-UNPARSABLE(L267) 入 hard 集(L296) → Verdict=BLOCKED；Repair 对 BLOCKED 只报告不写(L351-354) → REPAIR-BLOCKED/Ok=False；无任何截断注入用例 → 该路径 NOT TESTED'
    Evidence = EvH 'B05_txn_record_schema.csv'
    Acceptance = '注入 journal 末行/中间行/RESERVATION 末行三类截断，各自断言 BLOCKED + REPAIR-BLOCKED + 事件/台账零新增；若改策略另附评审记录'
    Missing = '三类截断注入；策略拍板'
    Risk = 'P1'
    NextStep = '先补注入（不改策略），再评审是否允许自动修复'
  },
  [pscustomobject]@{
    ID = 'N-01'; Title = '真实内核层 Mutex 释放失败'; Status = 'NOT TESTED'
    OriginalProblem = 'ReleaseMutex 真实失败时是否必达失败码且不误报成功'
    CurrentState = '代码路径存在（L520 释放，L523-527 追加 +RELEASE-FAILED 且 Ok=False；Repair L397/400/405 同口径），但只有 $script:SimReleaseFail 注入'
    Evidence = EvH 'B05_txn_record_schema.csv'
    Acceptance = '构造句柄失效/所有权非本线程场景，断言结果码以 +RELEASE-FAILED 结尾且 Ok=False'
    Missing = '真实内核失败构造手段'
    Risk = 'P2'
    NextStep = '评估用"跨线程释放/句柄提前 Dispose"注入的可行性'
  },
  [pscustomobject]@{
    ID = 'N-02'; Title = '台账前言是否必须逐条归属'; Status = 'NOT TESTED'
    OriginalProblem = '前言块是否必须逐条归属而非整块 HEADER'
    CurrentState = '现口径=HEADER 整块计入覆盖、不阻断（Get-LedgerParse4 L175，AllRecordsAccounted 允许 HeaderBlocks）；R-4 已按此口径交付，复核未改口径'
    Evidence = EvH 'B05_txn_record_schema.csv'
    Acceptance = '复核给出明确口径：维持 HEADER 或改为逐条归属（后者需重定义分类与覆盖算法并重跑 D 组）'
    Missing = '口径拍板'
    Risk = 'P2'
    NextStep = '等复核口径，不擅自调整'
  },
  [pscustomobject]@{
    ID = 'N-03'; Title = '短号事务（<8 位十六进制）'; Status = 'NOT TESTED'
    OriginalProblem = '历史短号是否放宽门槛'
    CurrentState = '缺 txn 字段判 TXN-MISSING(...) 且归 ADVISORY（L285/L297），不阻断；门槛未放宽'
    Evidence = EvH 'B05_txn_record_schema.csv'
    Acceptance = '复核给出"放宽/不放宽"结论；若放宽需补短号样本注入与覆盖算法影响评估'
    Missing = '口径拍板；短号样本'
    Risk = 'P2'
    NextStep = '等复核口径'
  },
  [pscustomobject]@{
    ID = 'N-04'; Title = '跨进程并发隔离'; Status = 'NOT TESTED'
    OriginalProblem = '两个隔离进程同时操作同一 _quarantine 是否安全'
    CurrentState = '候选 Move/Repair 无跨进程锁（事务层才有 Mutex），并发下 manifest/audit 可能交错追加'
    Evidence = EvH 'B05_txn_record_schema.csv'
    Acceptance = '双进程同时 Move+Repair，断言无重复 manifest 行、无覆盖、无丢件、结论码一致'
    Missing = '双进程竞争注入'
    Risk = 'P2'
    NextStep = '临时目录构造双进程用例'
  },
  [pscustomobject]@{
    ID = 'N-05'; Title = '掉电/文件系统级持久化'; Status = 'NOT TESTED'
    OriginalProblem = '掉电后 append-only 末行半写是否可恢复'
    CurrentState = '仅进程 Kill() 层注入；Add-TextAppend3 无 FlushToDisk，掉电可能留半行；半行会被判 UNPARSABLE → BLOCKED（安全但需人工）'
    Evidence = EvH 'B05_txn_record_schema.csv'
    Acceptance = '人工构造半行/零字节尾并在恢复流程下断言 BLOCKED 且不误修；FS 层断电模拟若有条件再补'
    Missing = '断电模拟条件；半行注入'
    Risk = 'P2'
    NextStep = '先做半行注入（成本低）'
  },
  [pscustomobject]@{
    ID = 'N-06'; Title = '超长台账性能'; Status = 'NOT TESTED'
    OriginalProblem = '百万行台账下解析与一致性检查是否可用'
    CurrentState = '仅在 ~1.6MB 台账验证正确性，无规模基准；现役最大台账 02_历史工作总账 1,289,735B、03_修改变更记录 1,609,668B'
    Evidence = EvH 'E_D_guardtmp.csv'
    Acceptance = '构造 1e5/1e6 行样本，记录解析耗时、内存峰值与是否超时，给出可用上限'
    Missing = '规模样本与基准'
    Risk = 'P2'
    NextStep = '用候选解析函数在临时目录生成样本压测'
  }
)
$csv = Join-Path $Here 'G22-444R-5_BLOCKER_MATRIX.csv'
$rows | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding utf8
Write-Host ("MATRIX ROWS={0} -> {1}" -f $rows.Count, $csv)
$g = $rows | Group-Object Status | ForEach-Object { "$($_.Name)=$($_.Count)" }
Write-Host ("STATUS: " + ($g -join ' '))
