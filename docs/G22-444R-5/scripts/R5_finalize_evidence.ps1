#Requires -Version 7.0
<#
G22-444R-5 只读取证补全脚本
- 不写正式文件、不改 ACL、不删不移 .guardtmp、不碰 _registry
- 仅在本工作目录 evidence\ 落盘只读快照
用法: pwsh -NoProfile -File R5_finalize_evidence.ps1
#>
[CmdletBinding()]
param([string]$Here = 'D:\G22_CENTER\07_Deploy\G22-444R-5')
$ErrorActionPreference = 'Stop'
$Ev = Join-Path $Here 'evidence'
if (-not (Test-Path -LiteralPath $Ev)) { New-Item -ItemType Directory -Path $Ev | Out-Null }
$Utf8 = New-Object Text.UTF8Encoding($false)
$Mem = 'D:\G22_CENTER\03_Project_Memory'
$Reg = Join-Path $Mem '_registry'
$Tools = 'D:\G22_CENTER\05_Tools\Scripts\_tools'
$R4 = 'D:\G22_CENTER\07_Deploy\G22-444R-4'
$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
Write-Host "BEGIN $stamp"

# ---------- 1) 生产哈希 AFTER ----------
$pins = @(
  (Join-Path $Mem '01_当前项目状态.md'),
  'D:\g20s2\docs\G20魔改知识档案.md',
  (Join-Path $Reg 'events.jsonl'),
  (Join-Path $Tools 'ledger_guard.ps1'),
  (Join-Path $Tools 'ledger_snapshot.ps1'),
  (Join-Path $Tools 'ledger_write.ps1')
)
$rows = foreach ($p in $pins) {
  $i = Get-Item -LiteralPath $p -Force
  [pscustomobject]@{ Path = $p; Bytes = $i.Length; Sha256 = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash; Mtime = $i.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') }
}
$gt = @(Get-ChildItem -LiteralPath $Mem -Filter '*.guardtmp' -Recurse -Force) + @(Get-ChildItem -LiteralPath 'D:\g20s2\docs' -Filter '*.guardtmp' -Force)
$lines = @("G22-444R-5 PRODUCTION PINS (AFTER)  captured=$stamp", '')
$lines += ($rows | ForEach-Object { "PATH=$($_.Path)`tBYTES=$($_.Bytes)`tSHA256=$($_.Sha256)`tMTIME=$($_.Mtime)" })
$lines += "GUARDTMP COUNT=$($gt.Count) BYTES=$(($gt | Measure-Object Length -Sum).Sum)"
[IO.File]::WriteAllText((Join-Path $Ev 'E_F_pins_after.txt'), ($lines -join "`r`n") + "`r`n", $Utf8)

# ---------- 2) 守卫日志写入方法分布（真实证据：原子替换在生产根是否生效） ----------
$gl = 'D:\G22_CENTER\08_Original_Backups\LedgerSnapshots\_guard.log'
$w = @()
if (Test-Path -LiteralPath $gl) {
  $w = Get-Content -LiteralPath $gl -Encoding utf8 | Where-Object { $_ -match "`twrite`t" } | ForEach-Object {
    $f = $_ -split "`t"; $m = ''; $b = ''
    if ($f[4] -match 'method=([^\s]+)') { $m = $Matches[1] }
    if ($f[4] -match 'bytes=(\d+)') { $b = $Matches[1] }
    $scope = if ($f[3] -like "$Mem\*") { 'MEMROOT' } elseif ($f[3] -like 'D:\g20s2\docs\*') { 'KB' } elseif ($f[3] -like '*\sandbox\*') { 'SANDBOX' } else { 'OTHER' }
    [pscustomobject]@{ Ts = $f[0]; Target = $f[3]; Method = $m; Bytes = $b; Scope = $scope }
  }
}
$w | Export-Csv -LiteralPath (Join-Path $Ev 'E_G_guardlog_writes.csv') -NoTypeInformation -Encoding utf8
$sum = $w | Group-Object Scope | ForEach-Object {
  [pscustomobject]@{ Scope = $_.Name; Writes = $_.Count; Atomic = @($_.Group | Where-Object Method -eq 'atomic-replace').Count; Inplace = @($_.Group | Where-Object Method -eq 'inplace-truncate').Count }
}
$sum | Export-Csv -LiteralPath (Join-Path $Ev 'E_G_guardlog_writes_summary.csv') -NoTypeInformation -Encoding utf8

# ---------- 3) ACL 平表重建（修正 E_C_acl.csv 异形对象缺陷，只读） ----------
$aclTargets = @($Mem, (Join-Path $Mem '_registry'), 'D:\g20s2\docs', $Tools, 'D:\G22_CENTER', 'D:\G22_CENTER\07_Deploy')
$ace = foreach ($t in $aclTargets) {
  $a = Get-Acl -LiteralPath $t
  foreach ($r in $a.Access) {
    [pscustomobject]@{
      Path = $t; Target = $r.IdentityReference.Value; Rights = $r.FileSystemRights.ToString()
      AccessType = $r.AccessControlType.ToString(); Inherited = $r.IsInherited
      InheritanceFlags = $r.InheritanceFlags.ToString(); PropagationFlags = $r.PropagationFlags.ToString()
    }
  }
}
$ace | Export-Csv -LiteralPath (Join-Path $Ev 'E_C6_acl_flat.csv') -NoTypeInformation -Encoding utf8

# ---------- 4) B-05 事务两册结构表（从候选源码静态提取） ----------
$tl = Join-Path $R4 'txn_lib4.ps1'
$src = [IO.File]::ReadAllLines($tl, [Text.Encoding]::UTF8)
function LineOf([string]$needle, [int]$from = 0) {
  for ($i = $from; $i -lt $src.Count; $i++) { if ($src[$i].Contains($needle)) { return $i + 1 } }
  return 0
}
$recs = @(
  @{ File = 'txn_journal.jsonl'; State = 'RESERVED'; Writer = 'Invoke-TxnLog4'; Key = 'RESERVED'; Fields = 'txn,id,type,title,state,ts,pid,event_line,ledger_text' },
  @{ File = 'txn_journal.jsonl'; State = 'EVENT-WRITTEN'; Writer = 'Invoke-TxnLog4'; Key = 'EVENT-WRITTEN'; Fields = 'txn,id,state,ts' },
  @{ File = 'txn_journal.jsonl'; State = 'EVENT-FAILED'; Writer = 'Invoke-TxnLog4'; Key = 'EVENT-FAILED'; Fields = 'txn,id,state,detail' },
  @{ File = 'txn_journal.jsonl'; State = 'LEDGER-WRITTEN'; Writer = 'Invoke-TxnLog4'; Key = 'LEDGER-WRITTEN'; Fields = 'txn,id,state,ts' },
  @{ File = 'txn_journal.jsonl'; State = 'LEDGER-FAILED'; Writer = 'Invoke-TxnLog4'; Key = 'LEDGER-FAILED'; Fields = 'txn,id,state,detail' },
  @{ File = 'txn_journal.jsonl'; State = 'VERIFIED'; Writer = 'Invoke-TxnLog4'; Key = 'VERIFIED'; Fields = 'txn,id,state,ts' },
  @{ File = 'txn_journal.jsonl'; State = 'VERIFY-FAILED'; Writer = 'Invoke-TxnLog4'; Key = 'VERIFY-FAILED'; Fields = 'txn,id,state,detail' },
  @{ File = 'txn_journal.jsonl'; State = 'RESERVATION-DONE-FAILED'; Writer = 'Invoke-TxnLog4'; Key = 'RESERVATION-DONE-FAILED'; Fields = 'txn,id,state,detail' },
  @{ File = 'txn_journal.jsonl'; State = 'DONE'; Writer = 'Invoke-TxnLog4'; Key = 'DONE'; Fields = 'txn,id,state,ts,pid' },
  @{ File = 'txn_journal.jsonl'; State = 'JOURNAL-DONE-FAILED'; Writer = 'Invoke-TxnLog4'; Key = 'JOURNAL-DONE-FAILED'; Fields = 'txn,id,state,detail' },
  @{ File = 'txn_journal.jsonl'; State = 'REPAIRED'; Writer = 'Repair-TxnJournal4'; Key = 'REPAIRED'; Fields = 'txn,id,state,detail,ts' },
  @{ File = 'txn_journal.jsonl'; State = 'DONE(repaired)'; Writer = 'Repair-TxnJournal4'; Key = 'DONE'; Fields = 'txn,id,state,ts,repaired' },
  @{ File = 'id_reservations.jsonl'; State = 'RESERVED'; Writer = 'Invoke-TxnLog4'; Key = 'RESERVED'; Fields = 'id,type,txn,ts,pid,state' },
  @{ File = 'id_reservations.jsonl'; State = 'DONE'; Writer = 'Invoke-TxnLog4'; Key = 'DONE'; Fields = 'id,type,txn,ts,pid,state' },
  @{ File = 'id_reservations.jsonl'; State = 'RESERVED(repaired)'; Writer = 'Repair-TxnJournal4'; Key = 'RESERVED'; Fields = 'id,type,txn,ts,state,repaired' },
  @{ File = 'id_reservations.jsonl'; State = 'DONE(repaired)'; Writer = 'Repair-TxnJournal4'; Key = 'DONE'; Fields = 'id,type,txn,ts,state,repaired' }
)
$rows5 = foreach ($r in $recs) {
  $needle = "state = '" + $r.Key + "'"
  $all = @(); for ($i = 0; $i -lt $src.Count; $i++) { if ($src[$i].Contains($needle)) { $all += ($i + 1) } }
  [pscustomobject]@{ File = $r.File; State = $r.State; Writer = $r.Writer; Fields = $r.Fields; SrcLines = ($all -join ';') }
}
$rows5 | Export-Csv -LiteralPath (Join-Path $Ev 'B05_txn_record_schema.csv') -NoTypeInformation -Encoding utf8

# ---------- 5) B-03 迁移状态表 ----------
$mem1 = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$mig = @(
  @{ File = 'mem.ps1'; Reads = 22; LiveTargets = '01_当前项目状态.md;_registry\events.jsonl;台账 ^\d{2}_.*\.md$;hashes.json;seal'; Guarded = 'No'; Verdict = 'MUST-MIGRATE'; Risk = 'HIGH' },
  @{ File = 'ledger_snapshot.ps1'; Reads = 2; LiveTargets = '自身产物：快照 MANIFEST.csv'; Guarded = 'No'; Verdict = 'KEEP'; Risk = 'LOW' },
  @{ File = 'server_health.ps1'; Reads = 2; LiveTargets = '自身产物：服务日志'; Guarded = 'No'; Verdict = 'KEEP'; Risk = 'LOW' },
  @{ File = 'g22_preflight_check.ps1'; Reads = 2; LiveTargets = 'version.txt / version.dat（客户端版本）'; Guarded = 'No'; Verdict = 'KEEP'; Risk = 'LOW' },
  @{ File = 'g22_secrets_admin.ps1'; Reads = 2; LiveTargets = '凭据库（自身产物）'; Guarded = 'No'; Verdict = 'KEEP'; Risk = 'LOW' },
  @{ File = 'space_maint.ps1'; Reads = 1; LiveTargets = 'l1_*.json（磁盘盘点产物）'; Guarded = 'No'; Verdict = 'KEEP'; Risk = 'LOW' },
  @{ File = 'daily_maintenance.ps1'; Reads = 1; LiveTargets = 'health 报告（产物）'; Guarded = 'No'; Verdict = 'KEEP'; Risk = 'LOW' },
  @{ File = 'g22_db_backup.ps1'; Reads = 1; LiveTargets = '无读取在世文件（Truncate-File 写日志）'; Guarded = 'No'; Verdict = 'KEEP'; Risk = 'LOW' },
  @{ File = 'g22_secrets.ps1'; Reads = 1; LiveTargets = '凭据库（自身产物）'; Guarded = 'No'; Verdict = 'KEEP'; Risk = 'LOW' }
)
$mig | ForEach-Object { [pscustomobject]$_ } | Export-Csv -LiteralPath (Join-Path $Ev 'B03_migration_status.csv') -NoTypeInformation -Encoding utf8

# ---------- 6) Git 三点一致性（只读） ----------
$g = 'C:\Program Files\Git\cmd\git.exe'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$gl2 = @("G22-444R-5 GIT READ-ONLY CHECK  at=$stamp", '')
$localMain = (& $g -C $repo rev-parse main 2>&1) -join ' '; $gl2 += "LOCAL main   = $localMain"
$localHead = (& $g -C $repo rev-parse HEAD 2>&1) -join ' '; $gl2 += "LOCAL HEAD   = $localHead"
$gitea = (& $g -C $repo ls-remote --heads origin 2>&1) -join "`n"; $gl2 += "GITEA (origin ls-remote):`n$gitea"
$gl2 += 'GITHUB attempts:'
$ghOk = ''
foreach ($ip in @('140.82.112.3', '20.205.243.166', '140.82.113.3', '140.82.114.3')) {
  $r1 = (& $g -c "http.curloptResolve=github.com:443:$ip" -c 'http.version=HTTP/1.1' -C $repo ls-remote --heads github 2>&1) -join "`n"
  $ok = ($r1 -match 'refs/heads/main')
  $gl2 += ("  ip=" + $ip + " ok=" + $ok + " out=" + ($r1 -replace "`r?`n", ' | '))
  if ($ok -and -not $ghOk) { $ghOk = $ip; break }
}
$gl2 += ("GITHUB main (via " + $ghOk + "): " + $(if ($ghOk) { $r1 } else { 'UNAVAILABLE' }))
$st = (& $g -C $repo status --porcelain 2>&1) -join "`n"; $gl2 += "STATUS --porcelain:`n$st"
[IO.File]::WriteAllText((Join-Path $Ev 'E_H_git_points.txt'), ($gl2 -join "`r`n") + "`r`n", $Utf8)

# ---------- 7) 正式侧路径存在性复核 ----------
$paths = @(
  (Join-Path $Mem '_quarantine'),
  (Join-Path $Reg 'txn_journal.jsonl'),
  (Join-Path $Reg 'id_reservations.jsonl'),
  (Join-Path $Reg 'hashes.json'),
  'D:\G22_CENTER\08_Original_Backups\LedgerSnapshots\_prewrite',
  (Join-Path $Mem '01_当前项目状态.md.guardtmp')
)
$rows7 = foreach ($p in $paths) {
  $e = Test-Path -LiteralPath $p
  $it = if ($e) { Get-Item -LiteralPath $p -Force } else { $null }
  $len = if ($e -and -not $it.PSIsContainer) { $it.Length } else { '' }
  [pscustomobject]@{ Path = $p; Exists = $e; Bytes = $len }
}
$rows7 | Export-Csv -LiteralPath (Join-Path $Ev 'E_I_formal_paths.csv') -NoTypeInformation -Encoding utf8

# ---------- 8) 证据清单（SHA256） ----------
$manifest = foreach ($f in @(Get-ChildItem -LiteralPath $Ev -File | Sort-Object Name)) {
  [pscustomobject]@{ Name = $f.Name; Bytes = $f.Length; Sha256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash }
}
$manifest | Export-Csv -LiteralPath (Join-Path $Ev '_EVIDENCE_SHA256.csv') -NoTypeInformation -Encoding utf8
Write-Host ("EVIDENCE FILES={0}" -f $manifest.Count)
Write-Host 'END'
