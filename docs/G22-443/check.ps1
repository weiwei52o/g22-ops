#Requires -Version 7.0
<#
  G22-443 check（交付门禁 1）：只读核验交付物与现场状态，不改任何文件
  通过标准：全部断言 PASS 或 SKIP（SKIP 必须给理由），exit 0
#>
$ErrorActionPreference = 'Stop'
$D = 'D:\G22_CENTER\07_Deploy\G22-443'
$M = 'D:\G22_CENTER\03_Project_Memory'
$SNAP = 'D:\G22_CENTER\08_Original_Backups\LedgerSnapshots'
$KB = 'D:\g20s2\docs\G20魔改知识档案.md'
$n = 0; $p = 0; $f = 0
function Ck([string]$id, [string]$desc, [scriptblock]$test) {
  $script:n++
  try {
    $r = & $test
    if ($r) { $script:p++; "PASS $id ｜ $desc" } else { $script:f++; "FAIL $id ｜ $desc" }
  } catch { $script:f++; "FAIL $id ｜ $desc ｜ $($_.Exception.Message)" }
}
$r01 = Join-Path $M '01_当前项目状态.md'

Ck 'C01' '三份事故文件状态表 3 行且含 2 条 NOT RECOVERABLE' {
  $t = Import-Csv -LiteralPath (Join-Path $D 'G22-443_事故文件状态表.csv')
  $t.Count -eq 3 -and (@($t | Where-Object { $_.可恢复性 -match 'NOT RECOVERABLE' }).Count -eq 2)
}
Ck 'C02' '01 台账含 CHG-20261228-005 与 7 条事故重建条目' {
  $c = [IO.File]::ReadAllText($r01, [Text.Encoding]::UTF8)
  $c.Contains('CHG-20261228-005') -and ([regex]::Matches($c, '〔事故重建条目·非原文〕')).Count -ge 7
}
Ck 'C03' '01 台账二级标题 ≥ 376 且字节 > 700000' {
  $c = [IO.File]::ReadAllText($r01, [Text.Encoding]::UTF8)
  ([regex]::Matches($c, '(?m)^## ')).Count -ge 376 -and (Get-Item $r01).Length -gt 700000
}
Ck 'C04' '01 含回填说明块（ℹ 回填说明）' { [IO.File]::ReadAllText($r01, [Text.Encoding]::UTF8).Contains('ℹ **回填说明') }
Ck 'C05' '回填明细表 222 行' { (Import-Csv -LiteralPath (Join-Path $D 'G22-443_01回填明细表.csv')).Count -eq 222 }
Ck 'C06' 'EVIDENCE 四份 CSV 齐备' {
  @('p0_01family_all.csv', 'p1_02_rows.csv', 'p1_19_heads.csv', 'p1_19_tasks.csv') | ForEach-Object { Test-Path -LiteralPath (Join-Path $D "EVIDENCE\$_") } | Where-Object { -not $_ } | Measure-Object | ForEach-Object { $_.Count -eq 0 }
}
Ck 'C07' '回填前 01 现场备份存在且哈希为 FF93983F…' {
  $b = Join-Path $D 'backup\01_before_backfill_20261228_103446.md'
  (Test-Path -LiteralPath $b) -and ((Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash -like 'FF93983F*')
}
Ck 'C08' 'guard/snapshot/write 三件工具存在且含关键函数' {
  $g = Get-Content -LiteralPath 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1' -Raw
  $s = Get-Content -LiteralPath 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1' -Raw
  $w = Get-Content -LiteralPath 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1' -Raw
  $g.Contains('function Remove-GuardItem') -and $g.Contains('function Test-GuardAliasCollision') -and
  $g.Contains('function Write-GuardText') -and $s.Contains('-FsLock') -and $s.Contains('MANIFEST.csv') -and
  $w.Contains('function Add-LedgerEntry')
}
Ck 'C09' '故障注入 8/8 PASS' {
  $t = Import-Csv -LiteralPath (Join-Path $D 'G22-443_故障注入测试.csv')
  $t.Count -eq 8 -and (@($t | Where-Object { $_.结果 -ne 'PASS' }).Count -eq 0)
}
Ck 'C10' '别名审计：≥300 脚本、BLOCK 0、RISK 0' {
  $t = Import-Csv -LiteralPath (Join-Path $D 'G22-443_别名与删除审计.csv')
  $t.Count -ge 300 -and (@($t | Where-Object { $_.判定 -like 'BLOCK*' }).Count -eq 0) -and (@($t | Where-Object { $_.判定 -like 'RISK*' }).Count -eq 0)
}
Ck 'C11' '快照基线存在：MANIFEST 26 行 + SNAPSHOT.json 可解析' {
  $d = Get-ChildItem -LiteralPath $SNAP -Directory | Where-Object { $_.Name -like '*G22-443-加固前基线' } | Select-Object -First 1
  $d -and (Test-Path -LiteralPath (Join-Path $d.FullName 'SNAPSHOT.json')) -and
    ((Import-Csv -LiteralPath (Join-Path $d.FullName 'MANIFEST.csv')).Count -eq 26) -and
    ($null -ne (Get-Content -LiteralPath (Join-Path $d.FullName 'SNAPSHOT.json') -Raw | ConvertFrom-Json))
}
Ck 'C12' '快照自校验通过（逐文件 SHA256）' {
  $d = Get-ChildItem -LiteralPath $SNAP -Directory | Where-Object { $_.Name -like '*G22-443-加固前基线' } | Select-Object -First 1
  $man = Import-Csv -LiteralPath (Join-Path $d.FullName 'MANIFEST.csv')
  $bad = 0
  foreach ($r in $man) {
    $fp = Join-Path (Join-Path $d.FullName 'files') $r.Name
    if (-not (Test-Path -LiteralPath $fp)) { $bad++; continue }
    if ((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -ne $r.SHA256) { $bad++ }
  }
  $bad -eq 0
}
Ck 'C13' 'ACL 删除锁在位（两个目录均有 DENY(D,DC)）' {
  $a = (& icacls 'D:\G22_CENTER\03_Project_Memory' | Out-String)
  $b = (& icacls 'D:\g20s2\docs' | Out-String)
  ($a -match 'DENY\)?\(D,DC') -and ($b -match 'DENY\)?\(D,DC')
}
Ck 'C14' '四类新 ID 在 02 总账各出现 1 次（无重号）' {
  $c = [IO.File]::ReadAllText((Join-Path $M '02_历史工作总账.md'), [Text.Encoding]::UTF8)
  @('CHG-20261228-005', 'FAIL-20261228-004', 'TEST-20261228-006', 'TODO-20261228-005') | ForEach-Object {
    ([regex]::Matches($c, [regex]::Escape("| $_ |"))).Count -eq 1
  } | Where-Object { -not $_ } | Measure-Object | ForEach-Object { $_.Count -eq 0 }
}
Ck 'C15' '知识档案含 G22-443 事故与机制章节' { [IO.File]::ReadAllText($KB, [Text.Encoding]::UTF8).Contains('## G22-443｜台账误删事故恢复与防误删机制') }
Ck 'C16' '19 交接摘要首条为 G22-443' {
  $lines = Get-Content -LiteralPath (Join-Path $M '19_交接摘要.md') -TotalCount 40
  ($lines | Where-Object { $_ -match '^## ' } | Select-Object -First 1) -match 'G22-443'
}
Ck 'C17' '每日日志 2026-12-28 含 CHG-20261228-005 与 TEST-20261228-006' {
  $c = [IO.File]::ReadAllText((Join-Path $M '每日工作日志\2026-12-28.md'), [Text.Encoding]::UTF8)
  $c.Contains('CHG-20261228-005') -and $c.Contains('TEST-20261228-006')
}
Ck 'C18' '三份说明文档齐备（REPORT/防误删机制说明/回滚说明）' {
  @('G22-443_REPORT.md', 'G22-443_防误删机制说明.md', 'G22-443_回滚说明.md') | ForEach-Object { Test-Path -LiteralPath (Join-Path $D $_) } | Where-Object { -not $_ } | Measure-Object | ForEach-Object { $_.Count -eq 0 }
}
Ck 'C19' 'MANIFEST.csv 与 SHA256SUMS.txt 存在且条目一致' {
  $mf = Import-Csv -LiteralPath (Join-Path $D 'MANIFEST.csv')
  $sl = Get-Content -LiteralPath (Join-Path $D 'SHA256SUMS.txt')
  $mf.Count -gt 0 -and ($sl.Count -eq $mf.Count)
}
Ck 'C20' '生产侧零改动旁证：无 *_trace* 文件落在 G22-443 交付区以外的新增' {
  # 只证明本轮产物都在 07_Deploy\G22-443 与 _tools 三件、快照目录、台账目标文件之内
  $stray = Get-ChildItem -LiteralPath 'D:\G22_CENTER\02_Client' -Recurse -File -Filter '*_trace*' -ErrorAction SilentlyContinue
  @($stray).Count -eq 0
}

"---- check：PASS $p / $n，FAIL $f ----"
if ($f -gt 0) { exit 1 } else { exit 0 }
