# G22-449 check.ps1 —— 交付完整性门禁（只读）
$ErrorActionPreference = 'Stop'
$D = 'D:\G22_CENTER\07_Deploy\G22-449'
$REC = 'D:\G22_ARCHIVE_STAGING\G22-449\recovered'
$EV = Join-Path $D 'evidence'
$fail = 0
function Ok($m){ "PASS  $m" }
function No($m){ "FAIL  $m"; $script:fail++ }

"=== G22-449 check.ps1 ==="
"time=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')

# 1. 交付件存在
$need = @('G22-449_REPORT.md','G22-449_ZIP_TRACE.csv','G22-449_SHA256_MANIFEST.csv','G22-449_SOURCE_EVIDENCE.csv','G22-449_RECOVERY_LOG.csv','G22-449_CHECK.log','G22-449_ROLLBACK.md')
foreach($n in $need){ if(Test-Path -LiteralPath (Join-Path $D $n)){ Ok "交付件存在: $n" } else { No "交付件缺失: $n" } }

# 2. ZIP_TRACE 结构
$trace = @(Import-Csv -LiteralPath (Join-Path $D 'G22-449_ZIP_TRACE.csv') -Encoding UTF8)
if($trace.Count -eq 9){ Ok "ZIP_TRACE 行数=9" } else { No ("ZIP_TRACE 行数=" + $trace.Count + " (expect 9)") }
$bad = @($trace | Where-Object { $_.Status -ne 'CONFIRMED' })
if($bad.Count -eq 0){ Ok "ZIP_TRACE 全部 CONFIRMED" } else { No ("ZIP_TRACE 非 CONFIRMED 行=" + $bad.Count) }
$nm = @($trace | Where-Object { $_.SizeMatch -ne 'YES' -or $_.CRCMatch -ne 'YES' -or $_.MTimeMatch -ne 'YES' })
if($nm.Count -eq 0){ Ok "ZIP_TRACE 三重比对 9/9 = YES" } else { No ("三重比对不满足行=" + $nm.Count) }

# 3. 清单与字节合计
$man = @(Import-Csv -LiteralPath (Join-Path $D 'G22-449_SHA256_MANIFEST.csv') -Encoding UTF8)
if($man.Count -eq 9){ Ok "SHA256_MANIFEST 行数=9" } else { No ("SHA256_MANIFEST 行数=" + $man.Count) }
$sum = ($man | Measure-Object -Property Bytes -Sum).Sum
if([int64]$sum -eq 314114855){ Ok "登记字节合计=314114855" } else { No ("登记字节合计=" + $sum + " (expect 314114855)") }
$dup = @($man | Group-Object SHA256 | Where-Object { $_.Count -gt 1 })
if($dup.Count -eq 0){ Ok "9 件 SHA256 互不相同" } else { No ("SHA256 重复组=" + $dup.Count) }

# 4. 恢复件在位且字节一致
foreach($r in $man){
  $p = Join-Path $REC $r.FileName
  if(-not (Test-Path -LiteralPath $p)){ No "恢复件缺失: $($r.FileName)"; continue }
  $len = (Get-Item -LiteralPath $p).Length
  if($len -eq [int64]$r.Bytes){ Ok "字节一致: $($r.FileName) ($len)" } else { No ("字节不一致: " + $r.FileName + " " + $len + " vs " + $r.Bytes) }
}
$extra = @(Get-ChildItem -LiteralPath $REC -File -Force | Where-Object { $man.FileName -notcontains $_.Name })
if($extra.Count -eq 0){ Ok "recovered 目录无多余文件（恰 9 件）" } else { No ("recovered 多余文件=" + $extra.Count) }

# 5. 生产零变动：9 项仍不存在
foreach($r in $man){ if(Test-Path -LiteralPath ("D:\G22_CENTER\01_Server\Production\" + $r.FileName)){ No ("生产目录出现同名件: " + $r.FileName) } }
if(-not ($man | Where-Object { Test-Path -LiteralPath ("D:\G22_CENTER\01_Server\Production\" + $_.FileName) })){ Ok "生产根 9 项仍全部不存在" }

# 6. 保护哈希 = E08 基线
$base = @(Get-Content -LiteralPath (Join-Path $EV 'E08_protection_baseline.txt') -Encoding UTF8)
$pm = 0
foreach($line in $base){
  $parts = $line -split ','
  if($parts.Count -lt 3){ continue }
  $path = $parts[2]
  if($path -eq ''){ continue }
  $cur = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
  if($cur -eq $parts[1]){ $pm++ } else { No ("保护哈希变动: " + $path) }
}
if($pm -eq 6){ Ok "6 个保护文件哈希全部 MATCH" } else { No ("保护哈希 MATCH 数=" + $pm + " (expect 6)") }

# 7. 报告与回滚文档要点
$rep = Get-Content -LiteralPath (Join-Path $D 'G22-449_REPORT.md') -Raw -Encoding UTF8
foreach($kw in @('CONFIRMED','314,114,855','server新商城.part01.rar','生产环境零变动','未验证')){
  if($rep -like "*$kw*"){ Ok "REPORT 含关键表述: $kw" } else { No "REPORT 缺关键表述: $kw" }
}
$rb = Get-Content -LiteralPath (Join-Path $D 'G22-449_ROLLBACK.md') -Raw -Encoding UTF8
if($rb -like '*母本*'){ Ok "ROLLBACK 含母本保护条款" } else { No "ROLLBACK 缺母本保护条款" }

# 8. 证据文件件数与关键件
$evc = (Get-ChildItem -LiteralPath $EV -File -Force).Count
if($evc -ge 8){ Ok "evidence 文件数=$evc (>=8)" } else { No ("evidence 文件数=" + $evc) }
foreach($en in @('E01_rar_full_listing.txt.gz','E04_rar_member_test.txt','E05_recovered_hash_zip.json','E06_rar_member_crc_9.txt','E07_rar_parts_sha256.csv','E08_protection_baseline.txt','E10_near_miss_candidates_excluded.csv')){
  if(Test-Path -LiteralPath (Join-Path $EV $en)){ Ok "证据件存在: $en" } else { No "证据件缺失: $en" }
}

"RESULT: fail=$fail"
if($fail -eq 0){ "CHECK: PASS"; exit 0 } else { "CHECK: FAIL"; exit 1 }
