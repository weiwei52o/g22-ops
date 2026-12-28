# G22-448 selfcheck：与 G22-447 清单对照、证据内部一致性、交付件哈希
# 用法：pwsh -File selfcheck.ps1   （全 PASS 才 exit 0）
$ErrorActionPreference = 'Stop'
$dlv = 'D:\G22_CENTER\07_Deploy\G22-448'
$m447 = 'D:\G22_CENTER\07_Deploy\G22-447\MISSING_FILES.csv'
$fail = 0
function Check([bool]$ok, [string]$msg) {
  if ($ok) { "[PASS] $msg" } else { "[FAIL] $msg"; $script:fail++ }
}

'=== G22-448 selfcheck ==='
'RUN_AT ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')

# 1 与 447 清单逐项对齐（文件名 + 字节）
$c447 = Import-Csv -LiteralPath $m447 -Encoding UTF8 | Where-Object { $_.Type -eq 'ZIP' }
Check ($c447.Count -eq 9) ("447 清单 ZIP 条目 = " + $c447.Count)
$inv = Import-Csv -LiteralPath "$dlv\ZIP_INVENTORY.csv" -Encoding UTF8
$mismatch = @()
foreach ($r in $c447) {
  $x = $inv | Where-Object { $_.FileName -eq $r.FileName }
  if ($null -eq $x) { $mismatch += ("MISSING in inventory: " + $r.FileName); continue }
  if ([int64]$x.CloudSize_20261223 -ne [int64]$r.CloudSize_20261223_1601) {
    $mismatch += ("SIZE diff: " + $r.FileName + " csv=" + $r.CloudSize_20261223_1601 + " inv=" + $x.CloudSize_20261223)
  }
}
Check ($mismatch.Count -eq 0) ("与 447 清单文件名字节全对齐" + $(if ($mismatch.Count) { " -> " + ($mismatch -join ' | ') } else { '' }))

# 2 合计字节
$sum = ($inv | ForEach-Object { [int64]$_.CloudSize_20261223 } | Measure-Object -Sum).Sum
Check ($sum -eq 314114855) ("云端登记字节合计 = " + $sum + " (expect 314114855)")

# 3 证据文件内部一致性
$e1 = Get-Content -LiteralPath "$dlv\evidence\E01_cloud_index_rows.txt" -Encoding utf8
$e1rows = @($e1 | Where-Object { $_ -match '\| 4 \|' })
Check ($e1rows.Count -eq 9) ("E01 状态4 行数 = " + $e1rows.Count)
Check ((($e1 | Where-Object { $_ -match 'DB_SHA256' }) -join '') -match '90EE2FCA') 'E01 登记索引库哈希'

$e2 = Get-Content -LiteralPath "$dlv\evidence\E02_local_absence.txt" -Encoding utf8
$e2rows = @($e2 | Where-Object { $_ -match '\| 0 \| <none>' })
Check ($e2rows.Count -eq 9) ("E02 0 命中行数 = " + $e2rows.Count)

$e3 = Get-Content -LiteralPath "$dlv\evidence\E03_env_protection_baseline.txt" -Encoding utf8
Check (@($e3 | Where-Object { $_ -match '^MATCH' }).Count -eq 6) 'E03 保护哈希 6 行全 MATCH'
Check (@($e3 | Where-Object { $_ -match 'MISMATCH' }).Count -eq 0) 'E03 无 MISMATCH'
Check ((($e3 | Where-Object { $_ -match 'Production 根 mtime' }) -join '') -match '2026-12-26 17:10:43') 'E03 生产根 mtime 记录'

# 4 交付件哈希（运行当时快照）
'-- deliverable hashes --'
foreach ($f in @('REPORT.md','ZIP_INVENTORY.csv','SHA256_MANIFEST.csv','SOURCE_EVIDENCE.csv','MISSING_ORIGINALS.csv','ROLLBACK.md')) {
  $p = Join-Path $dlv $f
  "{0}  {1}  {2}" -f (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash.ToUpper(), (Get-Item -LiteralPath $p).Length, $f
}

# 5 无越界产物
Check (@(Get-ChildItem -LiteralPath $dlv -Recurse -File -Filter *.zip -ErrorAction SilentlyContinue).Count -eq 0) '交付目录无 .zip 实物'
Check (@(Get-ChildItem -LiteralPath 'D:\G22_ARCHIVE_STAGING\G22-448' -Recurse -File -ErrorAction SilentlyContinue).Count -eq 0) '暂存目录仍为空'

''
if ($fail -eq 0) { 'RESULT ALL PASS'; exit 0 } else { 'RESULT FAIL count = ' + $fail; exit 1 }

