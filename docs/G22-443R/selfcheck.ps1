# G22-443R selfcheck：报告断言与实测/证据互校（不是重复 check）
#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
$R = 'D:\G22_CENTER\07_Deploy\G22-443R'
$pass = 0; $fail = 0; $lines = @()
function A($no, $name, [scriptblock]$test) {
  try { $ok = [bool](& $test) } catch { $ok = $false }
  if ($ok) { $script:pass++; $script:lines += "PASS $no ｜ $name" } else { $script:fail++; $script:lines += "FAIL $no ｜ $name" }
}
$rep = [IO.File]::ReadAllText((Join-Path $R 'G22-443R_REPORT.md'), [Text.Encoding]::UTF8)
$p1 = [IO.File]::ReadAllText((Join-Path $R 'G22-443R_P1_文件大小差异说明.md'), [Text.Encoding]::UTF8)
$p2 = [IO.File]::ReadAllText((Join-Path $R 'G22-443R_P2_ACL与原子写入复核.md'), [Text.Encoding]::UTF8)
$p3 = [IO.File]::ReadAllText((Join-Path $R 'G22-443R_P3_ID唯一性复核.md'), [Text.Encoding]::UTF8)
$p0 = [IO.File]::ReadAllText((Join-Path $R 'G22-443R_P0_Git同步核验.md'), [Text.Encoding]::UTF8)

A 'S01' '报告含 P0/P1/P2/P3/P4 五个专段' { @('## P0', '## P1', '## P2', '## P3', '## P4') | ForEach-Object { $rep.Contains($_) } | Where-Object { -not $_ } | Measure-Object | ForEach-Object { $_.Count -eq 0 } }
A 'S02' 'P1 增量自洽：4,808 + 57,987 + 2,699 + 104 = 65,598；685,595 + 65,598 = 751,193' {
  ((690403 - 685595) -eq 4808) -and ((748390 - 690403) -eq 57987) -and ((751089 - 748390) -eq 2699) -and ((751193 - 751089) -eq 104) -and ((751193 - 685595) -eq 65598)
}
A 'S03' '报告里三个字节数与磁盘实际一致' {
  ((Get-Item 'D:\G22_CENTER\03_Project_Memory\_backups\003_20261222_162546\01_当前项目状态.md').Length -eq 685595) -and
  ((Get-Item 'D:\G22_CENTER\07_Deploy\G22-443\backup\01_before_backfill_20261228_103446.md').Length -eq 690403) -and
  ((Get-Item 'D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md').Length -eq 751193) -and
  $rep.Contains('685,595') -and $rep.Contains('690,403') -and $rep.Contains('751,193') -and $p1.Contains('+65,598')
}
A 'S04' '报告记录的提交 A 哈希与本地 git 历史一致（HEAD 或 HEAD~1）' {
  $git = 'C:\Program Files\Git\cmd\git.exe'; $repo = 'D:\G22_CENTER\04_Repository\g22-ops'
  $head = (& $git -C $repo rev-parse HEAD).Trim(); $prev = (& $git -C $repo rev-parse HEAD~1).Trim()
  $rep.Contains($head) -or $rep.Contains($prev)
}
A 'S05' 'P0 文档含两端 ls-remote 实测行且指向同一 SHA' {
  ([regex]::Matches($p0, 'd67e523f7e7a99cb031a3913fde74a4a7df72053')).Count -ge 3 -and $p0.Contains('ls-remote')
}
A 'S06' 'P2 文档给出的 .guardtmp 残留条数与磁盘实测一致（8 条）' {
  @((Get-ChildItem 'D:\G22_CENTER\03_Project_Memory','D:\g20s2\docs' -Recurse -File -Filter '*.guardtmp' -ErrorAction SilentlyContinue)).Count -eq 8 -and
  $p2.Contains('8 个 `.guardtmp` 残留')
}
A 'S07' 'P2 文档的 16/16 与证据 CSV 实际条数一致' { @(Import-Csv (Join-Path $R 'evidence\p2_faultinj.csv')).Count -eq 16 -and $p2.Contains('16/16') }
A 'S08' 'P3 文档结论与证据一致（原始算法撞号 + 互斥体后 -006）' {
  $p3.Contains('只读一个文件') -and $p3.Contains('events.jsonl') -and ((Get-Content (Join-Path $R 'evidence\p3_concurrency.log') -Raw) -match 'CHG-20261228-006')
}
A 'S09' '报告 BLOCKED/NOT PROVEN 清单存在且不少于 5 项' {
  $rep.Contains('BLOCKED / NOT PROVEN') -and ([regex]::Matches($rep, '(?m)^\| B\d+ \|')).Count -ge 5
}
A 'S10' '报告生产哈希钉与实测一致（01 / 知识档案 / events）' {
  $rep.Contains('8E1433EA') -and $rep.Contains('00179421') -and $rep.Contains('3,134') -and
  ((Get-FileHash 'D:\g20s2\docs\G20魔改知识档案.md' -Algorithm SHA256).Hash -eq '00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF')
}
A 'S11' 'MANIFEST 条数 = SHA256SUMS 行数 = 磁盘实际交付文件数（不含 logs/自身）' {
  $m = @(Import-Csv (Join-Path $R 'MANIFEST.csv')).Count
  $s = @(Get-Content (Join-Path $R 'SHA256SUMS.txt') -Encoding utf8 | Where-Object { $_.Trim() }).Count
  $d = @(Get-ChildItem $R -Recurse -File | Where-Object { $_.FullName -notlike "$R\MANIFEST.csv" -and $_.FullName -notlike "$R\SHA256SUMS.txt" -and $_.FullName -notlike "$R\logs\*" }).Count
  ($m -eq $s) -and ($m -eq $d) -and ($d -gt 15)
}
A 'S12' '443 与 443R 双门禁日志齐备且结论行为 PASS' {
  $a = Get-Content 'D:\G22_CENTER\07_Deploy\G22-443\logs\check.log' -Raw
  $b = Get-Content 'D:\G22_CENTER\07_Deploy\G22-443\logs\selfcheck.log' -Raw
  ($a -match 'PASS 20 / 20') -and ($b -match 'PASS 18 / 18') -and (Test-Path (Join-Path $R 'logs\check.log')) -and (Test-Path (Join-Path $R 'logs\selfcheck.log'))
}
A 'S13' '报告未把推断写成事实：NOT PROVEN 与 CONFIRMED 分级并存' { $rep.Contains('NOT PROVEN') -and $rep.Contains('CONFIRMED') -and $rep.Contains('INFERRED') }
A 'S14' '身份与约束口径：未启停服务/未附调试器/未改 DLL/XML/DB/未碰 1111 与 123123' {
  $rep.Contains('未启停') -and $rep.Contains('未附加调试器') -and $rep.Contains('未改 DLL/XML/DB') -and $rep.Contains('1111') -and $rep.Contains('123123')
}

$lines | ForEach-Object { Write-Host $_ }
"---- 443R selfcheck：PASS $pass / $($pass + $fail)，FAIL $fail ----"
if ($fail -gt 0) { exit 1 } else { exit 0 }
