# G22-443R 门禁 check：交付物齐备 + 证据可复核 + 生产零改动
#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-443R'
$pass = 0; $fail = 0; $lines = @()
function A($no, $name, [scriptblock]$test) {
  try { $ok = [bool](& $test) } catch { $ok = $false }
  if ($ok) { $script:pass++; $script:lines += "PASS $no ｜ $name" } else { $script:fail++; $script:lines += "FAIL $no ｜ $name" }
}
function T($p) { Test-Path -LiteralPath $p }
function HashOf($path) { (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }

$REPORT = Join-Path $Root 'G22-443R_REPORT.md'
$P1 = Join-Path $Root 'G22-443R_P1_文件大小差异说明.md'
$P2 = Join-Path $Root 'G22-443R_P2_ACL与原子写入复核.md'
$P3 = Join-Path $Root 'G22-443R_P3_ID唯一性复核.md'

A 'C01' '主报告存在且 ≥ 6 KB' { (Get-Item -LiteralPath $REPORT).Length -gt 6000 }
A 'C02' '三份专项复核文档齐备（P1/P2/P3）' { (T $P1) -and (T $P2) -and (T $P3) }
A 'C03' 'P1 覆盖 685595/690403/751193 三个数字' {
  $t = [IO.File]::ReadAllText($P1, [Text.Encoding]::UTF8)
  $t.Contains('685,595') -and $t.Contains('690,403') -and $t.Contains('751,193')
}
A 'C04' 'P1 五个版本 SHA256 全部在册' {
  $t = [IO.File]::ReadAllText($P1, [Text.Encoding]::UTF8)
  @('0A82CC03', 'FF93983F', '2378F243', 'CBBC9D5C', '8E1433EA') | ForEach-Object { $t.Contains($_) } | Where-Object { -not $_ } | Measure-Object | ForEach-Object { $_.Count -eq 0 }
}
A 'C05' '底本 685595 实际哈希与文档一致' {
  (HashOf 'D:\G22_CENTER\03_Project_Memory\_backups\003_20261222_162546\01_当前项目状态.md') -eq '0A82CC0346EB136AEBE545F3757E5B536E9A20F63ADCCF0D89C27693D75A62A9'
}
A 'C06' '回填前 690403 实际哈希与文档一致' {
  (HashOf 'D:\G22_CENTER\07_Deploy\G22-443\backup\01_before_backfill_20261228_103446.md') -eq 'FF93983F878F82FD48A8B3DC8E9D195DB139EE842D845EDE03641DE879A731DF'
}
A 'C07' '现行 01 = 751193 / 8E1433EA（与收尾快照同哈希）' {
  $c = 'D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md'
  ((Get-Item -LiteralPath $c).Length -eq 751193) -and ((HashOf $c) -eq '8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0')
}
A 'C08' '结构保全：底本 368 个 H2 在现行件中缺失 = 0' {
  $b = [IO.File]::ReadAllText('D:\G22_CENTER\03_Project_Memory\_backups\003_20261222_162546\01_当前项目状态.md', [Text.Encoding]::UTF8)
  $c = [IO.File]::ReadAllText('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md', [Text.Encoding]::UTF8)
  $hb = [regex]::Matches($b, '(?m)^## .*$') | ForEach-Object { $_.Value.Trim() }
  $hc = [regex]::Matches($c, '(?m)^## .*$') | ForEach-Object { $_.Value.Trim() }
  $hb.Count -eq 368 -and @($hb | Where-Object { $hc -notcontains $_ }).Count -eq 0
}
A 'C09' 'P2 文档回答六问且含新增两项注入' {
  $t = [IO.File]::ReadAllText($P2, [Text.Encoding]::UTF8)
  $t.Contains('### 6. 能否用备份完整恢复') -and $t.Contains('T9') -and $t.Contains('T10')
}
A 'C10' 'P2 故障注入 CSV 16 条全 PASS' {
  $c = @(Import-Csv (Join-Path $Root 'evidence\p2_faultinj.csv'))
  $c.Count -eq 16 -and @($c | Where-Object 结果 -eq 'FAIL').Count -eq 0
}
A 'C11' 'P3 并发实测 3 条全 PASS（含缺陷复现）' {
  $c = @(Import-Csv (Join-Path $Root 'evidence\p3_concurrency.csv'))
  $c.Count -eq 3 -and @($c | Where-Object 结果 -eq 'FAIL').Count -eq 0 -and @($c | Where-Object { $_.证据 -match '重复=' }).Count -ge 1
}
A 'C12' 'P3 ID 扫描：events 与 02 重号均为 0' {
  $c = @(Import-Csv (Join-Path $Root 'evidence\p3_idsource.csv'))
  @($c | Where-Object { $_.检查 -match '重号' -and [int]$_.数量 -ne 0 }).Count -eq 0 -and @($c | Where-Object { $_.检查 -match '重号' }).Count -eq 2
}
A 'C13' '两个保护目录 ACL 仍为 (DENY)(D,DC)，未被解除' {
  ((icacls 'D:\G22_CENTER\03_Project_Memory') -join ' ') -match 'DENY' -and ((icacls 'D:\g20s2\docs') -join ' ') -match 'DENY'
}
A 'C14' '知识档案未被改动（2,414,466 B / 00179421…）' {
  $p = 'D:\g20s2\docs\G20魔改知识档案.md'
  ((Get-Item -LiteralPath $p).Length -eq 2414466) -and ((HashOf $p) -eq '00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF')
}
A 'C15' '正式守卫三件脚本未被改动（哈希钉）' {
  (HashOf 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1') -eq '38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D' -and
  (HashOf 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1') -eq '2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86' -and
  (HashOf 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1') -eq 'F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717'
}
A 'C16' '正式台账零写入：events.jsonl 仍 3134 条、哈希不变' {
  $p = 'D:\G22_CENTER\03_Project_Memory\_registry\events.jsonl'
  @(Get-Content -LiteralPath $p -Encoding utf8 | Where-Object { $_.Trim() }).Count -eq 3134 -and (HashOf $p) -eq '75C0E7DC1F2C3ABEEE991018BA603E8D2F8FB45C80885360171B586E5ADF80FE'
}
A 'C17' '交付目录不含 sandbox / 调试残留' {
  -not (Test-Path -LiteralPath (Join-Path $Root 'sandbox')) -and -not (Test-Path -LiteralPath (Join-Path $Root 'tmp_dbg.ps1')) -and -not (Test-Path -LiteralPath (Join-Path $Root 'probe_enc.ps1'))
}
A 'C18' 'MANIFEST.csv 与 SHA256SUMS.txt 条目数一致' {
  (Import-Csv (Join-Path $Root 'MANIFEST.csv')).Count -eq (Get-Content -LiteralPath (Join-Path $Root 'SHA256SUMS.txt') -Encoding utf8 | Where-Object { $_.Trim() }).Count
}
A 'C19' 'MANIFEST 内每个文件哈希与磁盘一致' {
  $bad = 0
  foreach ($r in (Import-Csv (Join-Path $Root 'MANIFEST.csv'))) {
    if (-not (Test-Path -LiteralPath $r.Path)) { $bad++; continue }
    if ((HashOf $r.Path) -ne $r.SHA256) { $bad++ }
  }
  $bad -eq 0
}
A 'C20' '报告声明未启停服务/未碰 1111 与 123123' {
  $t = [IO.File]::ReadAllText($REPORT, [Text.Encoding]::UTF8)
  $t.Contains('未启停') -and $t.Contains('1111') -and $t.Contains('123123')
}

$lines | ForEach-Object { Write-Host $_ }
"---- 443R check：PASS $pass / $($pass + $fail)，FAIL $fail ----"
if ($fail -gt 0) { exit 1 } else { exit 0 }
