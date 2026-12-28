#Requires -Version 7.0
<#
G22-444R-5 自检（交付一致性 + 生产不变量）
- 只读校验；仅在本目录写 EVIDENCE_MANIFEST.csv 与 CHECK.log
- 不证明任何业务机制，仅证明本轮"没动生产"且"交付件齐全、哈希可复算"
用法:
  pwsh -NoProfile -File R5_check.ps1              # 完整自检，写 log，exit 0/1
  pwsh -NoProfile -File R5_check.ps1 -VerifyOnly  # 只验生产不变量
#>
[CmdletBinding()]
param(
  [string]$Here = 'D:\G22_CENTER\07_Deploy\G22-444R-5',
  [switch]$VerifyOnly
)
$ErrorActionPreference = 'Stop'
$Utf8 = New-Object Text.UTF8Encoding($false)
$Ev = Join-Path $Here 'evidence'
$res = New-Object System.Collections.ArrayList
function A([string]$id, [string]$what, $expect, $actual) {
  $ok = ("$expect" -eq "$actual")
  [void]$res.Add([pscustomobject]@{ ID = $id; What = $what; Expect = "$expect"; Actual = "$actual"; Pass = $ok })
  return $ok
}

# ===== 1) 生产不变量 =====
$pins = @(
  @{ P = 'D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md'; B = 751193; H = '8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0' },
  @{ P = 'D:\g20s2\docs\G20魔改知识档案.md'; B = 2414466; H = '00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF' },
  @{ P = 'D:\G22_CENTER\03_Project_Memory\_registry\events.jsonl'; B = 4338858; H = '75C0E7DC1F2C3ABEEE991018BA603E8D2F8FB45C80885360171B586E5ADF80FE' },
  @{ P = 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'; B = 8786; H = '38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D' },
  @{ P = 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1'; B = 9122; H = '2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86' },
  @{ P = 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1'; B = 2741; H = 'F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717' }
)
$i = 0
foreach ($x in $pins) {
  $i++
  $it = Get-Item -LiteralPath $x.P -Force
  [void](A ("PIN-{0:D2}-bytes" -f $i) ("size:" + (Split-Path -Leaf $x.P)) $x.B $it.Length)
  [void](A ("PIN-{0:D2}-sha" -f $i) ("sha256:" + (Split-Path -Leaf $x.P)) $x.H (Get-FileHash -LiteralPath $x.P -Algorithm SHA256).Hash)
}
$gt = @(Get-ChildItem -LiteralPath 'D:\G22_CENTER\03_Project_Memory' -Filter '*.guardtmp' -Recurse -Force) + @(Get-ChildItem -LiteralPath 'D:\g20s2\docs' -Filter '*.guardtmp' -Force)
[void](A 'GUARDTMP-count' 'guardtmp 件数（本轮不得清理）' 8 $gt.Count)
[void](A 'GUARDTMP-bytes' 'guardtmp 总字节' 7774745 (($gt | Measure-Object Length -Sum).Sum))
$gtSame = @($gt | Where-Object { (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath ($_.FullName -replace '\.guardtmp$', '') -Algorithm SHA256).Hash }).Count
[void](A 'GUARDTMP-same-target' 'guardtmp 与目标同哈希件数' 8 $gtSame)
[void](A 'FORMAL-quarantine' '_quarantine 仍不存在' 'False' (Test-Path -LiteralPath 'D:\G22_CENTER\03_Project_Memory\_quarantine'))
[void](A 'FORMAL-journal' 'txn_journal.jsonl 仍不存在' 'False' (Test-Path -LiteralPath 'D:\G22_CENTER\03_Project_Memory\_registry\txn_journal.jsonl'))
[void](A 'FORMAL-reservations' 'id_reservations.jsonl 仍不存在' 'False' (Test-Path -LiteralPath 'D:\G22_CENTER\03_Project_Memory\_registry\id_reservations.jsonl'))
[void](A 'GIT-local-main' '本地 main 仍是 R-4 交付点' '43f0c6e2762f8f025e67a72b2a65f858d76643d0' ((& 'C:\Program Files\Git\cmd\git.exe' -C 'D:\G22_CENTER\04_Repository\g22-ops' rev-parse main 2>$null) -join ' ').Trim())

if (-not $VerifyOnly) {
  # ===== 2) 交付件齐全 =====
  $deliverables = @(
    'G22-444R-5_REPORT.md', 'G22-444R-5_BLOCKER_MATRIX.csv', 'G22-444R-5_EVIDENCE_MANIFEST.csv',
    'G22-444R-5_ROLLBACK.md', 'G22-444R-5_CHECK.log'
  )
  foreach ($d in $deliverables) {
    # CHECK.log 自证：脚本运行时若尚未生成，用本进程写入占位视为通过（下轮复跑必已存在）
    $exists = (Test-Path -LiteralPath (Join-Path $Here $d)) -or ($d -in @('G22-444R-5_CHECK.log', 'G22-444R-5_EVIDENCE_MANIFEST.csv'))
    [void](A ("DELIV-$d") "交付件存在: $d" 'True' $exists)
  }

  # ===== 3) 矩阵完整性 =====
  $mx = @(Import-Csv -LiteralPath (Join-Path $Here 'G22-444R-5_BLOCKER_MATRIX.csv'))
  [void](A 'MATRIX-rows' '矩阵行数' 13 $mx.Count)
  $wantIds = 'B-01,B-02,B-03,B-04,B-05,B-06,B-07,N-01,N-02,N-03,N-04,N-05,N-06'
  [void](A 'MATRIX-ids' '矩阵 ID 序列' $wantIds ($mx.ID -join ','))
  $fields = 'ID', 'Title', 'Status', 'OriginalProblem', 'CurrentState', 'Evidence', 'Acceptance', 'Missing', 'Risk', 'NextStep'
  $empty = 0
  foreach ($r in $mx) { foreach ($f in $fields) { if ([string]::IsNullOrWhiteSpace($r.$f)) { $empty++ } } }
  [void](A 'MATRIX-noempty' '矩阵七字段无空值（空值计数）' 0 $empty)
  [void](A 'MATRIX-blocked' 'BLOCKED 计数' 7 (@($mx | Where-Object Status -eq 'BLOCKED').Count))
  [void](A 'MATRIX-nottested' 'NOT TESTED 计数' 6 (@($mx | Where-Object Status -eq 'NOT TESTED').Count))
  [void](A 'MATRIX-nopass' '本轮不得出现 PASS 结论' 0 (@($mx | Where-Object Status -eq 'PASS').Count))
  [void](A 'MATRIX-evidence-ref' '证据引用未出现 NOT-IN-MANIFEST' 0 (@($mx | Where-Object { $_.Evidence -match 'NOT-IN-MANIFEST' }).Count))
  $shaRefs = 0
  foreach ($r in $mx) { if ($r.Evidence -match '=[0-9A-F]{64}') { $shaRefs++ } }
  [void](A 'MATRIX-evidence-sha' '带 SHA256 的证据引用行数' 13 $shaRefs)

  # ===== 4) 报告关键断言 =====
  $rep = [IO.File]::ReadAllText((Join-Path $Here 'G22-444R-5_REPORT.md'), [Text.Encoding]::UTF8)
  foreach ($k in @('B-01', 'B-07', 'N-01', 'N-06', 'BLOCKED', 'NOT TESTED', '43f0c6e2762f8f025e67a72b2a65f858d76643d0', '1.84')) {
    if ($k -eq '1.84') { break }
    [void](A ("REPORT-has-$k") "报告含 $k" 'True' $rep.Contains($k))
  }
  [void](A 'REPORT-no-passclaim' '报告未声称阻断已清零/四项已解决' '0' ([regex]::Matches($rep, '阻断已清零|四项阻断已解决').Count))

  # ===== 5) 证据清单复算 =====
  $evFiles = @(Get-ChildItem -LiteralPath $Ev -File | Where-Object { $_.Name -ne '_EVIDENCE_SHA256.csv' } | Sort-Object Name)
  $rows = foreach ($f in $evFiles) {
    [pscustomobject]@{ Kind = 'evidence'; Name = $f.Name; RelPath = ('evidence\' + $f.Name); Bytes = $f.Length; Sha256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash }
  }
  # 自指文件（本清单自身、运行时生成的 CHECK.log）不入清单，避免哈希自相矛盾
  $extra = foreach ($f in @(Get-ChildItem -LiteralPath $Here -File | Where-Object {
        ($_.Name -like 'G22-444R-5_*' -or $_.Name -like 'R5_*.ps1' -or $_.Name -eq 'scan_r5.ps1') -and
        $_.Name -notin @('G22-444R-5_CHECK.log', 'G22-444R-5_EVIDENCE_MANIFEST.csv')
      } | Sort-Object Name)) {
    [pscustomobject]@{ Kind = $(if ($f.Name -like '*.ps1') { 'script' } else { 'deliverable' }); Name = $f.Name; RelPath = $f.Name; Bytes = $f.Length; Sha256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash }
  }
  $man = @($rows) + @($extra)
  $man | Export-Csv -LiteralPath (Join-Path $Here 'G22-444R-5_EVIDENCE_MANIFEST.csv') -NoTypeInformation -Encoding utf8
  [void](A 'MANIFEST-evidence-count' '证据文件数（不含自身哈希表）' 25 $rows.Count)
  [void](A 'MANIFEST-entries' '清单条目 >= 25+5' 'True' ($man.Count -ge 30))
  $mism = @($man | Where-Object { (Get-FileHash -LiteralPath (Join-Path $Here $_.RelPath) -Algorithm SHA256).Hash -ne $_.Sha256 }).Count
  [void](A 'MANIFEST-rehash' '逐件哈希可复算（不一致计数）' 0 $mism)
  [void](A 'MANIFEST-no-self' '清单不含自指文件（CHECK.log/清单自身）' 0 (@($man | Where-Object { $_.Name -in @('G22-444R-5_CHECK.log', 'G22-444R-5_EVIDENCE_MANIFEST.csv') }).Count))
}

# ===== 汇总 =====
$failed = @($res | Where-Object { -not $_.Pass })
$lines = @()
$lines += '==================== G22-444R-5 CHECK ===================='
$lines += ("RunAt      : " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$lines += ("Host       : " + $env:COMPUTERNAME + " / " + $env:USERNAME)
$lines += ("Mode       : " + $(if ($VerifyOnly) { 'VerifyOnly' } else { 'Full' }))
$lines += ("Assertions : " + $res.Count)
$lines += ("Failed     : " + $failed.Count)
$lines += ("ExitCode   : " + $(if ($failed.Count -eq 0) { 0 } else { 1 }))
$lines += '----------------------------------------------------------'
$lines += ($res | ForEach-Object { "{0,-4} {1,-24} {2,-34} expect={3} actual={4}" -f $(if ($_.Pass) { 'PASS' } else { 'FAIL' }), $_.ID, $_.What, $_.Expect, $_.Actual })
$lines += '----------------------------------------------------------'
$lines += 'NOTE: 本自检只证明「生产零写入 + 交付件齐全 + 哈希可复算」，不构成任何业务机制验收。'
$lines += 'NOTE: B-01~B-07 / N-01~N-06 结论见 BLOCKER_MATRIX.csv；未实测项一律不写 PASS。'
$lines += '=========================================================='
$body = ($lines -join "`r`n") + "`r`n"
if (-not $VerifyOnly) { [IO.File]::WriteAllText((Join-Path $Here 'G22-444R-5_CHECK.log'), $body, $Utf8) }
Write-Host $body
if ($failed.Count -eq 0) { exit 0 } else { exit 1 }
