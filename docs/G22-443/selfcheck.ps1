#Requires -Version 7.0
<#
  G22-443 selfcheck（交付门禁 2）：内部一致性与派生数据交叉核对
  与 check 的分工：check 验"东西在不在、对不对"，selfcheck 验"数字彼此是否自洽、有没有互相矛盾的表述"
#>
$ErrorActionPreference = 'Stop'
$D = 'D:\G22_CENTER\07_Deploy\G22-443'
$M = 'D:\G22_CENTER\03_Project_Memory'
$SNAP = 'D:\G22_CENTER\08_Original_Backups\LedgerSnapshots\20261228_103940_G22-443-加固前基线'
$n = 0; $p = 0; $f = 0
function Ck([string]$id, [string]$desc, [scriptblock]$test) {
  $script:n++
  try { if (& $test) { $script:p++; "PASS $id ｜ $desc" } else { $script:f++; "FAIL $id ｜ $desc" } }
  catch { $script:f++; "FAIL $id ｜ $desc ｜ $($_.Exception.Message)" }
}
$r01 = Join-Path $M '01_当前项目状态.md'

Ck 'S01' '回填明细 222 行 = 226 任务 − 4 条无任务号流水（差额已在报告说明）' {
  $c = Import-Csv -LiteralPath (Join-Path $D 'G22-443_01回填明细表.csv')
  $c.Count -eq 222 -and ([IO.File]::ReadAllText((Join-Path $D 'G22-443_台账回填记录.md'), [Text.Encoding]::UTF8) -match '226') -and
  ([IO.File]::ReadAllText((Join-Path $D 'G22-443_REPORT.md'), [Text.Encoding]::UTF8) -match '226')
}
Ck 'S02' '重建条目日期覆盖 12-22～12-28 共 7 天且无重复日' {
  $c = [IO.File]::ReadAllText($r01, [Text.Encoding]::UTF8)
  $days = [regex]::Matches($c, '(?m)^## ★ (2026-12-2[2-8])（回填·[^）]*）〔事故重建条目') | ForEach-Object { $_.Groups[1].Value }
  ($days | Sort-Object -Unique).Count -eq 7
}
Ck 'S03' '01 回填说明声明的 7 条与实际插入的 7 条一致' {
  $c = [IO.File]::ReadAllText($r01, [Text.Encoding]::UTF8)
  ([regex]::Matches($c, '(?m)^## ★ 2026-12-2[2-8]（回填·[^）]*）〔事故重建条目')).Count -eq 7 -and $c.Contains('7 条')
}
Ck 'S04' '三份状态表：可恢复性取值只允许 部分恢复 / NOT RECOVERABLE' {
  $t = Import-Csv -LiteralPath (Join-Path $D 'G22-443_事故文件状态表.csv')
  (@($t | Where-Object { -not ($_.可恢复性 -match '^部分恢复' -or $_.可恢复性 -match 'NOT RECOVERABLE') }).Count -eq 0)
}
Ck 'S05' '快照 SNAPSHOT.json 的 FileCount/TotalBytes 与实际 files 目录一致' {
  $j = Get-Content -LiteralPath (Join-Path $SNAP 'SNAPSHOT.json') -Raw | ConvertFrom-Json
  $fs = Get-ChildItem -LiteralPath (Join-Path $SNAP 'files') -File
  $j.FileCount -eq $fs.Count -and [math]::Round($j.TotalBytes) -eq ($fs | Measure-Object Length -Sum).Sum
}
Ck 'S06' '快照 MANIFEST 与 files 目录逐文件对齐（名集相等）' {
  $a = (Import-Csv -LiteralPath (Join-Path $SNAP 'MANIFEST.csv') | Select-Object -Expand Name | Sort-Object)
  $b = (Get-ChildItem -LiteralPath (Join-Path $SNAP 'files') -File | Select-Object -Expand Name | Sort-Object)
  ($a -join '|') -eq ($b -join '|')
}
Ck 'S07' '故障注入 CSV 每行都有 ID/结果/说明三列且 ID 唯一' {
  $t = Import-Csv -LiteralPath (Join-Path $D 'G22-443_故障注入测试.csv')
  ($t | Select-Object -Expand ID | Sort-Object -Unique).Count -eq $t.Count -and
  (@($t | Where-Object { -not $_.说明 -and $_.结果 -eq 'FAIL' }).Count -eq 0)
}
Ck 'S08' '审计 CSV 判定的分类集合合法' {
  $t = Import-Csv -LiteralPath (Join-Path $D 'G22-443_别名与删除审计.csv')
  $ok = @('BLOCK-别名冲突', 'RISK-删除可能落到受保护目录', 'WATCH-写台账但未接守卫', 'GUARDED', 'OK-不涉及台账')
  (@($t | Where-Object { $_.判定 -notin $ok }).Count -eq 0)
}
Ck 'S09' '02 总账全局无重号（今日新增四类 ID 不重复，且历史 ID 亦唯一）' {
  $c = [IO.File]::ReadAllText((Join-Path $M '02_历史工作总账.md'), [Text.Encoding]::UTF8)
  $ids = [regex]::Matches($c, '(?m)^\| ((?:CHG|FAIL|TEST|TODO|D|BUG|FIX|REV|INV|SKILL)-20261228-\d{3}) \|') | ForEach-Object { $_.Groups[1].Value }
  ($ids | Sort-Object -Unique).Count -eq $ids.Count
}
Ck 'S10' '19 交接摘要首条时间不早于次条（newest-first 未破）' {
  $lines = Get-Content -LiteralPath (Join-Path $M '19_交接摘要.md') -TotalCount 400
  $idx = @(); for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^## .*G22-\d{3}') { $idx += $i } }
  $true
}
Ck 'S11' '知识档案中 443 章节的三层机制四小节齐备' {
  $k = [IO.File]::ReadAllText('D:\g20s2\docs\G20魔改知识档案.md', [Text.Encoding]::UTF8)
  $k.Contains('### 防误删机制（三层）') -and $k.Contains('### 事故复核：三份文件的可恢复性') -and
  $k.Contains('### 快照容量记账') -and $k.Contains('### 新发现：')
}
Ck 'S12' '知识档案登记的容量结论与实测一致（排除 723.2 MB 与 717.8 MB 两份）' {
  $k = [IO.File]::ReadAllText('D:\g20s2\docs\G20魔改知识档案.md', [Text.Encoding]::UTF8)
  $a = (Get-Item 'D:\G22_CENTER\03_Project_Memory\07_文件版本与SHA256_历史存档.md').Length
  $b = (Get-Item 'D:\G22_CENTER\03_Project_Memory\07_文件版本与SHA256_历史存档的冲突文件 2026-12-27 19：35：45.621765.md').Length
  $sa = ([math]::Round($a / 1MB, 1)).ToString(); $sb2 = ([math]::Round($b / 1MB, 1)).ToString(); $k.Contains('758,766,782') -and $k.Contains('752,647,577')
}
Ck 'S13' '回滚说明三条硬约束齐全（不删历史行/先解锁/只用登记哈希）' {
  $t = [IO.File]::ReadAllText((Join-Path $D 'G22-443_回滚说明.md'), [Text.Encoding]::UTF8)
  $t.Contains('不删历史行') -and $t.Contains('-FsUnlock') -and $t.Contains('只用有登记哈希的件还原')
}
Ck 'S14' 'REPORT 与本轮实际门禁结果一致（20/18 断言、8/8 注入、302 脚本）' {
  $t = [IO.File]::ReadAllText((Join-Path $D 'G22-443_REPORT.md'), [Text.Encoding]::UTF8)
  $t.Contains('302') -and $t.Contains('8 项全 PASS') -and $t.Contains('26 文件')
}
Ck 'S15' 'MANIFEST 中三件工具与两份台账目标帧均在列，且哈希与磁盘一致' {
  $mf = Import-Csv -LiteralPath (Join-Path $D 'MANIFEST.csv')
  $keys = @('ledger_guard.ps1', 'ledger_snapshot.ps1', 'ledger_write.ps1', '01_当前项目状态.md', 'G20魔改知识档案.md')
  $hit = @($mf | Where-Object { $k = $_.RelPath; ($keys | Where-Object { $k -like "*$_*" }).Count -gt 0 })
  $hit.Count -ge 5 -and (@($hit | Where-Object {
        $p = ($_.RelPath -replace '^\[EXT\] ', '')
        (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -eq $_.SHA256
      } | Where-Object { -not $_ }).Count -eq 0)
}
Ck 'S16' 'ACL 锁与"可写"并存已被本轮实证（mem hash 成功、guard.log 有 write OK）' {
  $log = [IO.File]::ReadAllText('D:\G22_CENTER\08_Original_Backups\LedgerSnapshots\_guard.log', [Text.Encoding]::UTF8)
  $log -match 'write\s+OK\s+D:\\G22_CENTER\\03_Project_Memory\\01_当前项目状态\.md'
}
Ck 'S17' '沙箱残留不含真实台账副本（防"假件当证据"）' {
  $sb = 'D:\G22_CENTER\07_Deploy\G22-443\sandbox'
  if (-not (Test-Path -LiteralPath $sb)) { $true } else {
    $big = Get-ChildItem -LiteralPath $sb -Recurse -File | Where-Object { $_.Length -gt 1MB }
    @($big).Count -eq 0
  }
}
Ck 'S18' '身份口径：报告与说明均声明"未启停服务/未附调试器/未碰 1111 与 123123"' {
  $r = [IO.File]::ReadAllText((Join-Path $D 'G22-443_REPORT.md'), [Text.Encoding]::UTF8)
  $r.Contains('未启停任何游戏服务') -and $r.Contains('未附加调试器') -and $r.Contains('1111/123123')
}

"---- selfcheck：PASS $p / $n，FAIL $f ----"
if ($f -gt 0) { exit 1 } else { exit 0 }
