#Requires -Version 7.0
<#
  G22-444R-4 · P1 台账全量解析 / 字节对账 / 盘点纳入 / 回归
  产出：evidence\p1_consistency_v4_run<N>.csv
  用法：pwsh -NoProfile -File test_p1_v4.ps1 [-Round N]
#>
param([int]$Round = 1)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'txn_lib4.ps1')
$script:Sand = Join-Path $here 'sandbox'
$script:Results = @()
function T([string]$case, [string]$check, $exp, $act) {
  $ok = ("$exp" -eq "$act")
  $script:Results += [pscustomobject]@{ Case = $case; Check = $check; Expected = "$exp"; Actual = "$act"; Pass = $ok }
  if (-not $ok) { Write-Host ("  FAIL [{0}] {1} expected={2} actual={3}" -f $case, $check, $exp, $act) -ForegroundColor Red }
}
function New-R4([string]$Name) {
  $d = Join-Path $script:Sand ('p1v4\' + $Name + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
  New-Item -ItemType Directory -Path $d -Force | Out-Null
  [void](Get-MemPaths3 $d)
  return $d
}
function PutL([string]$Path, [string[]]$Lines) { [IO.File]::WriteAllText($Path, (($Lines -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false))) }
function PutJ([string]$Root, $Objs) { PutL (Get-MemPaths3 $Root).Journal @($Objs | ForEach-Object { ($_ | ConvertTo-Json -Compress -Depth 6) }) }
function PutRs([string]$Root, $Objs) { PutL (Get-MemPaths3 $Root).Reservations @($Objs | ForEach-Object { ($_ | ConvertTo-Json -Compress -Depth 6) }) }
function PutEv([string]$Root, $Objs) { PutL (Get-MemPaths3 $Root).Events @($Objs | ForEach-Object { ($_ | ConvertTo-Json -Compress -Depth 6) }) }
function PutLgRaw([string]$Root, [string]$Text, [switch]$Bom) {
  [IO.File]::WriteAllText((Get-MemPaths3 $Root).Ledger, $Text, (New-Object Text.UTF8Encoding($Bom.IsPresent)))
}
function Rec([string]$id, [string]$txn, [string]$body = '正文') {
  return "### $id 标题`r`n- 时间：2026-12-28`r`n- 事务：$txn`r`n- 内容：$body`r`n"
}
function KindOf($Parse) { return ((@($Parse.Unparsable | ForEach-Object { $_.Kind }) -join '|')) }
function SumRecBytes($Parse) { return [int](($Parse.Recs | Measure-Object Bytes -Sum).Sum) }
$ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'
$pwshExe = (Get-Process -Id $PID).Path
$child = Join-Path $here 'child_txn4.ps1'

Write-Host "== P1 v4 Round $Round ==" -ForegroundColor Cyan

# ---------- D 组：台账全量解析（每条源内容都有归属） ----------
# D01 单条合法记录：1 记录 + 解析/字节对账
$r = New-R4 'd01-clean'
PutLgRaw $r (Rec 'CHG-20261228-001' 'aaaaaaaaaaaa')
$p = Get-LedgerParse4 $r
T 'D01' 'parsed' '1' $p.Coverage.Parsed
T 'D01' 'unparsable' '0' $p.Coverage.Unparsable
T 'D01' 'blocks' '1' $p.Coverage.Blocks
T 'D01' 'reconciled' 'True' $p.Coverage.Reconciled
T 'D01' 'rec.txn' 'aaaaaaaaaaaa' (@($p.Recs)[0].Txn)

# D02 前言（# 标题 + 正文）→ HEADER，不算记录但计入覆盖
$r = New-R4 'd02-header'
PutLgRaw $r ("# 台账标题`r`n说明文字。`r`n`r`n" + (Rec 'CHG-20261228-002' 'bbbbbbbbbbbb'))
$p = Get-LedgerParse4 $r
T 'D02' 'header' '1' $p.Coverage.HeaderBlocks
T 'D02' 'parsed' '1' $p.Coverage.Parsed
T 'D02' 'blocks-balanced' 'True' ($p.Coverage.Blocks -eq ($p.Coverage.RecordBlocks + $p.Coverage.HeaderBlocks))
T 'D02' 'reconciled' 'True' $p.Coverage.Reconciled

# D03 非法编号标题 → BAD-ID-TITLE，不得静默丢弃
$r = New-R4 'd03-badid'
PutLgRaw $r ("### CHG-2026-001 非法编号`r`n- 事务：cccccccccccc`r`n")
$p = Get-LedgerParse4 $r
T 'D03' 'unparsable' '1' $p.Coverage.Unparsable
T 'D03' 'kind' 'BAD-ID-TITLE' (KindOf $p)
T 'D03' 'reconciled' 'True' $p.Coverage.Reconciled
T 'D03' 'line' '1' (@($p.Unparsable)[0].Line)

# D04 标题缺失（裸内容带事务字段）→ NO-TITLE
$r = New-R4 'd04-notitle'
PutLgRaw $r ("- 事务：dddddddddddd`r`n- 时间：2026-12-28`r`n")
$p = Get-LedgerParse4 $r
T 'D04' 'kind' 'NO-TITLE' (KindOf $p)
T 'D04' 'reconciled' 'True' $p.Coverage.Reconciled

# D05 两条记录粘连同一行 → MERGED
$r = New-R4 'd05-merged'
PutLgRaw $r ("### CHG-20261228-003 甲### CHG-20261228-004 乙`r`n- 事务：eeeeeeeeeeee`r`n")
$p = Get-LedgerParse4 $r
T 'D05' 'kind' 'MERGED' (KindOf $p)
T 'D05' 'parsed' '0' $p.Coverage.Parsed

# D06 末段截断（无终止符、只有标题行）→ TRUNCATED-TAIL，且不采信其编号
$r = New-R4 'd06-trunc'
PutLgRaw $r ("# 头`r`n" + "### CHG-20261228-005 截断")
$p = Get-LedgerParse4 $r
T 'D06' 'reason' 'TRUNCATED-TAIL' (@($p.Unparsable)[0].Reason)
T 'D06' 'parsed' '0' $p.Coverage.Parsed
T 'D06' 'id-not-trusted' '' (@($p.Unparsable)[0].Id)
T 'D06' 'reconciled' 'True' $p.Coverage.Reconciled

# D07 编码异常（含 U+FFFD）→ ENCODING-ANOMALY
$r = New-R4 'd07-enc'
PutLgRaw $r ("### CHG-20261228-006 编码`r`n- 事务：ffffffffffff`r`n- 内容：" + [string][char]0xFFFD + "`r`n")
$p = Get-LedgerParse4 $r
T 'D07' 'kind' 'ENCODING-ANOMALY' (KindOf $p)

# D08 行尾差异：LF-only / CR-only / 空行夹杂，全部对账
$r = New-R4 'd08-eol'
PutLgRaw $r (((Rec 'CHG-20261228-007' '111111111111') -replace "`r`n", "`n"))
$pLf = Get-LedgerParse4 $r
T 'D08' 'lf.parsed' '1' $pLf.Coverage.Parsed
T 'D08' 'lf.reconciled' 'True' $pLf.Coverage.Reconciled
PutLgRaw $r (((Rec 'CHG-20261228-008' '222222222222') -replace "`r`n", "`r"))
$pCr = Get-LedgerParse4 $r
T 'D08' 'cr.parsed' '1' $pCr.Coverage.Parsed
T 'D08' 'cr.reconciled' 'True' $pCr.Coverage.Reconciled
PutLgRaw $r ("`r`n`r`n" + (Rec 'CHG-20261228-009' '333333333333') + "`r`n`r`n")
$pMix = Get-LedgerParse4 $r
T 'D08' 'mix.parsed' '1' $pMix.Coverage.Parsed
T 'D08' 'mix.blankbytes' '4' $pMix.Coverage.BlankBytes   # 仅前导独立空行计入，记录内空行已在块字节中
T 'D08' 'mix.reconciled' 'True' $pMix.Coverage.Reconciled

# D09 BOM 单独计入
$r = New-R4 'd09-bom'
PutLgRaw $r ((Rec 'CHG-20261228-010' '444444444444')) -Bom
$p = Get-LedgerParse4 $r
T 'D09' 'bom.bytes' '3' $p.Coverage.BomBytes
T 'D09' 'bom.reconciled' 'True' $p.Coverage.Reconciled
T 'D09' 'bom.parsed' '1' $p.Coverage.Parsed

# D10 混合根：合法/非法/无标题/粘连/编码异常 全部有归属，且字节与记录集合自洽
$r = New-R4 'd10-mixed'
PutLgRaw $r ("# 台账`r`n" + (Rec 'CHG-20261228-011' '555555555555') + "### CHG-2026-002 坏编号`r`n- 事务：666666666666`r`n" + "### CHG-20261228-012 甲### CHG-20261228-013 乙`r`n" + "- 事务：777777777777`r`n" + "`r`n" + ("### CHG-20261228-014 编码`r`n- 事务：888888888888`r`n- 内容：" + [string][char]0xFFFD + "`r`n"))
$p = Get-LedgerParse4 $r
T 'D10' 'parsed' '1' $p.Coverage.Parsed
T 'D10' 'unparsable' '3' $p.Coverage.Unparsable
T 'D10' 'all-blocks-accounted' 'True' ($p.Coverage.Blocks -eq ($p.Coverage.RecordBlocks + $p.Coverage.HeaderBlocks))
T 'D10' 'reconciled' 'True' $p.Coverage.Reconciled
T 'D10' 'kinds' 'BAD-ID-TITLE|ENCODING-ANOMALY|MERGED' ((@($p.Unparsable | ForEach-Object { $_.Kind }) | Sort-Object) -join '|')
T 'D10' 'bytes-self-consistent' 'True' (($p.Coverage.BlockBytes + $p.Coverage.BlankBytes + $p.Coverage.BomBytes) -eq (Get-Item -LiteralPath (Get-MemPaths3 $r).Ledger).Length)

# D11 盘点纳入：台账不可解析 → 结论 BLOCKED，且问题名带 Kind
$r = New-R4 'd11-verdict'
$txn1 = '999999999999'
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-020'; title = 'x'; pid = $PID; txn = $txn1 })
PutJ $r @([ordered]@{ txn = $txn1; id = 'CHG-20261228-020'; state = 'RESERVED'; ts = $ts }, [ordered]@{ txn = $txn1; id = 'CHG-20261228-020'; state = 'EVENT-WRITTEN'; ts = $ts }, [ordered]@{ txn = $txn1; id = 'CHG-20261228-020'; state = 'LEDGER-WRITTEN'; ts = $ts }, [ordered]@{ txn = $txn1; id = 'CHG-20261228-020'; state = 'DONE'; ts = $ts })
PutRs $r @([ordered]@{ id = 'CHG-20261228-020'; type = 'CHG'; txn = $txn1; ts = $ts; state = 'RESERVED' }, [ordered]@{ id = 'CHG-20261228-020'; type = 'CHG'; txn = $txn1; ts = $ts; state = 'DONE' })
PutLgRaw $r ((Rec 'CHG-20261228-020' $txn1) + "### CHG-2026-003 坏`r`n- 事务：aaaa99999999`r`n")
$full = Test-TxnFullConsistency4 -Root $r
T 'D11' 'blocked.count' 'True' ($full.Blocked.Count -ge 1)
T 'D11' 'has-unparsable-problem' 'True' ((@($full.Rows | Where-Object { $_.Problems -match 'LEDGER-UNPARSABLE\(BAD-ID-TITLE\)' })).Count -ge 1)
T 'D11' 'coverage-returned' 'True' ($null -ne $full.LedgerCoverage)
T 'D11' 'coverage-reconciled' 'True' $full.LedgerCoverage.Reconciled
T 'D11' 'unparsable-listed' '1' $full.LedgerUnparsable.Count

# D12 同一事务台账合法 → 不因台账被判 BLOCKED（回归）
$r = New-R4 'd12-good'
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-021'; title = 'y'; pid = $PID; txn = $txn1 })
PutJ $r @([ordered]@{ txn = $txn1; id = 'CHG-20261228-021'; state = 'RESERVED'; ts = $ts }, [ordered]@{ txn = $txn1; id = 'CHG-20261228-021'; state = 'EVENT-WRITTEN'; ts = $ts }, [ordered]@{ txn = $txn1; id = 'CHG-20261228-021'; state = 'LEDGER-WRITTEN'; ts = $ts }, [ordered]@{ txn = $txn1; id = 'CHG-20261228-021'; state = 'DONE'; ts = $ts })
PutRs $r @([ordered]@{ id = 'CHG-20261228-021'; type = 'CHG'; txn = $txn1; ts = $ts; state = 'RESERVED' }, [ordered]@{ id = 'CHG-20261228-021'; type = 'CHG'; txn = $txn1; ts = $ts; state = 'DONE' })
PutLgRaw $r (Rec 'CHG-20261228-021' $txn1)
$full = Test-TxnFullConsistency4 -Root $r
T 'D12' 'not-blocked' '0' $full.Blocked.Count
T 'D12' 'ok.rows' 'True' ($full.Ok -ge 1)
T 'D12' 'all-accounted' 'True' $full.AllRecordsAccounted

# D13 台账文件不存在 → 不崩、Coverage.Exists=false
$r = New-R4 'd13-absent'
$p = Get-LedgerParse4 $r
T 'D13' 'exists' 'False' $p.Coverage.Exists
T 'D13' 'reconciled' 'True' $p.Coverage.Reconciled
T 'D13' 'parsed' '0' $p.Coverage.Parsed

# D14 覆盖自洽：解析记录字节之和 + 空行 + BOM = 文件字节
$r = New-R4 'd14-bytecheck'
$txt = "# 头`r`n`r`n" + (Rec 'CHG-20261228-030' '123456789abc') + (Rec 'CHG-20261228-031' 'abcdef123456')
PutLgRaw $r $txt
$p = Get-LedgerParse4 $r
$fileLen = (Get-Item -LiteralPath (Get-MemPaths3 $r).Ledger).Length
T 'D14' 'sum-blocks' 'True' (($p.Coverage.BlockBytes + $p.Coverage.BlankBytes + $p.Coverage.BomBytes) -eq $fileLen)
T 'D14' 'parsed-count' '2' $p.Coverage.Parsed

# ---------- R 组：既有事务行为回归（改名后不得回退） ----------
# R01 正常提交 → DONE，四源齐全且盘点 OK
$r = New-R4 'r01-commit'
$res = Invoke-TxnLog4 -Root $r -Title 'regression-clean' -Prefix 'CHG'
T 'R01' 'code' 'DONE' $res.Code
T 'R01' 'txn-len' '12' $res.Txn.Length
$full = Test-TxnFullConsistency4 -Root $r
T 'R01' 'blocked' '0' $full.Blocked.Count
T 'R01' 'reconciled' 'True' $full.Reconciled
T 'R01' 'coverage' 'True' $full.CoverageReconciled

# R02 台账写入失败注入 → LEDGER-FAILED，不得报成功
$r = New-R4 'r02-ledgerfail'
$res = Invoke-TxnLog4 -Root $r -Title 'ledger-fail' -Prefix 'CHG' -FaultPoint 'ledger-fail'
T 'R02' 'code' 'LEDGER-FAILED' $res.Code

# R03 事件写入失败注入 → EVENT-FAILED
$r = New-R4 'r03-eventfail'
$res = Invoke-TxnLog4 -Root $r -Title 'event-fail' -Prefix 'CHG' -FaultPoint 'event-fail'
T 'R03' 'code' 'EVENT-FAILED' $res.Code

# R04 预留 RESERVED 存在但 DONE 缺失 → 修复补 DONE
$r = New-R4 'r04-reserve-only'
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-040'; title = 'r04'; pid = $PID; txn = 'aaaabbbbcccc' })
PutJ $r @([ordered]@{ txn = 'aaaabbbbcccc'; id = 'CHG-20261228-040'; state = 'RESERVED'; ts = $ts })
PutRs $r @([ordered]@{ id = 'CHG-20261228-040'; type = 'CHG'; txn = 'aaaabbbbcccc'; ts = $ts; state = 'RESERVED' })
PutLgRaw $r (Rec 'CHG-20261228-040' 'aaaabbbbcccc')
$rep = Repair-TxnJournal4 -Root $r
T 'R04' 'repaired' 'True' ($rep.Count -ge 1)
$rsD = @(Get-ReservationRecs3 $r | Where-Object { $_.Id -eq 'CHG-20261228-040' -and $_.State -eq 'DONE' }).Count
T 'R04' 'reservation.done' '1' $rsD
$again = Repair-TxnJournal4 -Root $r
T 'R04' 'idempotent' '0' $again.Count

# R05 重复修复三次不重复写 journal
$r = New-R4 'r05-idem'
PutEv $r @([ordered]@{ ts = $ts; type = 'CHG'; id = 'CHG-20261228-041'; title = 'r05'; pid = $PID; txn = 'ddddeeeeffff' })
PutJ $r @([ordered]@{ txn = 'ddddeeeeffff'; id = 'CHG-20261228-041'; state = 'RESERVED'; ts = $ts })
PutRs $r @([ordered]@{ id = 'CHG-20261228-041'; type = 'CHG'; txn = 'ddddeeeeffff'; ts = $ts; state = 'RESERVED' })
PutLgRaw $r (Rec 'CHG-20261228-041' 'ddddeeeeffff')
$n0 = @(Get-JournalRecs3 $r).Count
$null = Repair-TxnJournal4 -Root $r
$n1 = @(Get-JournalRecs3 $r).Count
$null = Repair-TxnJournal4 -Root $r
$null = Repair-TxnJournal4 -Root $r
T 'R05' 'first.grew' 'True' ($n1 -gt $n0)
T 'R05' 'third.no-grow' $n1 (@(Get-JournalRecs3 $r).Count)

# R06 abandoned 接管（子进程持锁强杀）→ DONE-AFTER-TAKEOVER 语义保持
$r = New-R4 'r06-abandoned'
$keeper = New-Object Threading.Mutex($false, (Get-TxnMutexName3 $r))   # 只持句柄，维持内核对象存活，才能观察到 abandoned
$p = Start-Process -FilePath $pwshExe -ArgumentList @('-NoProfile', '-File', $child, '-Root', $r, '-Mode', 'hold', '-Marker', (Join-Path $r 'held.txt')) -PassThru
$held = Join-Path $r 'held.txt'
$deadline = (Get-Date).AddSeconds(30)
while (-not (Test-Path -LiteralPath $held) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 120 }
Start-Sleep -Milliseconds 150
if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit(5000) | Out-Null }
$res = Invoke-TxnLog4 -Root $r -Title 'takeover' -Prefix 'CHG'
$keeper.Dispose()
T 'R06' 'taken-over' 'True' $res.TakenOver
T 'R06' 'code' 'DONE-AFTER-TAKEOVER' $res.Code

$fail = @($script:Results | Where-Object { -not $_.Pass }).Count
$csv = Join-Path $here ('evidence\p1_consistency_v4_run' + $Round + '.csv')
$script:Results | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding utf8
Write-Host ("P1V4R{0} ASSERTIONS={1} FAIL={2} CSV={3}" -f $Round, $script:Results.Count, $fail, $csv) -ForegroundColor Cyan
if ($fail -eq 0) { Write-Host 'P1V4: PASS' -ForegroundColor Green; exit 0 } else { Write-Host 'P1V4: FAIL' -ForegroundColor Red; exit 1 }
