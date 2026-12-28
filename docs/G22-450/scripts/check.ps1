<# G22-450 check.ps1 : 交付件完整性 / 事实一致性 / 零写入 门禁（只读） #>
param([string]$Root='D:\G22_CENTER\07_Deploy\G22-450')
$ErrorActionPreference='Stop'
$script:pass=0; $script:fail=0
function Assert([string]$id,$ok,$msg){
  if($ok){ $script:pass++; Write-Output ("[PASS] {0}  {1}" -f $id,$msg) }
  else   { $script:fail++; Write-Output ("[FAIL] {0}  {1}" -f $id,$msg) }
}
$ProdRoot='D:\G22_CENTER\01_Server\Production'
$repo='D:\G22_CENTER\04_Repository\g22-ops\server_root'

# A 交付件存在且非空
foreach($f in @('REPORT.md','BAT_INVENTORY.csv','HISTORY_COMPARISON.md','ROOT_CAUSE.md','RESTORE_PLAN.md','ROLLBACK.md')){
  $p=Join-Path $Root $f
  $ok=$false; $sz=0
  if(Test-Path -LiteralPath $p){ $sz=(Get-Item -LiteralPath $p).Length; if($sz -gt 500){ $ok=$true } }
  Assert ('A-'+$f) $ok ("bytes=" + $sz + " (>500 视为成稿)")
}
foreach($f in @('E01_protection_baseline.txt','E02_cloud_root_index_47.csv','E03_cloudindex_vs_disk_missing.csv','E04_history_matrix.csv','E05_prod_root_bat_acl.csv','E06_repro_notes.txt')){
  $p=Join-Path $Root ('evidence\'+$f)
  $ok=Test-Path -LiteralPath $p
  Assert ('A-'+$f) $ok ("exists=" + $ok)
}

# B 清单规模与字段
$inv=Import-Csv -LiteralPath (Join-Path $Root 'BAT_INVENTORY.csv') -Encoding UTF8
Assert 'B-001' ($inv.Count -eq 268) ("BAT_INVENTORY 行数=" + $inv.Count + " (期望 268)")
$blank=@($inv | Where-Object { -not $_.RelPath -or -not $_.RoleClass -or -not $_.SHA256 -or -not $_.Bytes }).Count
Assert 'B-002' ($blank -eq 0) ("空字段行数=" + $blank)
$uniq=@($inv | Select-Object -ExpandProperty RelPath | Select-Object -Unique).Count
Assert 'B-003' ($uniq -eq 268) ("RelPath 唯一数=" + $uniq)

# C 生产根 20 支在位且与仓库同哈希
$prod=@(Get-ChildItem -LiteralPath $ProdRoot -File -Filter *.bat -ErrorAction SilentlyContinue)
Assert 'C-001' ($prod.Count -eq 20) ("生产根 BAT 数=" + $prod.Count + " (期望 20)")
$diff=@()
foreach($f in $prod){
  $rf=Join-Path $repo $f.Name
  if(-not (Test-Path -LiteralPath $rf)){ $diff += ($f.Name+':NOT_IN_REPO'); continue }
  $h1=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
  $h2=(Get-FileHash -LiteralPath $rf -Algorithm SHA256).Hash
  if($h1 -ne $h2){ $diff += ($f.Name+':HASH_DIFF') }
}
Assert 'C-002' ($diff.Count -eq 0) ("生产根 vs 仓库同哈希, diff=[" + ($diff -join ',') + "]")

# D 云索引比对口径 80/67/13
$e02=Import-Csv -LiteralPath (Join-Path $Root 'evidence\E02_cloud_root_index_47.csv') -Encoding UTF8
Assert 'D-001' ($e02.Count -eq 80) ("云索引 Production 根级条目=" + $e02.Count)
$pres=@($e02 | Where-Object { $_.Classification -eq 'PRESENT' }).Count
$miss=@($e02 | Where-Object { $_.Classification -eq 'MISSING' }).Count
Assert 'D-002' (($pres -eq 67) -and ($miss -eq 13)) ("PRESENT=" + $pres + " MISSING=" + $miss)
$still=0
foreach($r in @($e02 | Where-Object { $_.Classification -eq 'MISSING' })){
  $fp=Join-Path 'D:\G22_CENTER' ($r.CloudPath.TrimStart('/') -replace '/','\')
  if(Test-Path -LiteralPath $fp){ $still++ }
}
Assert 'D-003' ($still -eq 0) ("13 项缺失仍缺失（未回填），复活数=" + $still)

# E 全库缺失清单规模
$e03=Import-Csv -LiteralPath (Join-Path $Root 'evidence\E03_cloudindex_vs_disk_missing.csv') -Encoding UTF8
Assert 'E-001' ($e03.Count -eq 2175) ("E03 缺失条数=" + $e03.Count + " (期望 2175)")
$batMiss=@($e03 | Where-Object { $_.Ext -eq '.bat' }).Count
Assert 'E-002' ($batMiss -eq 20) ("缺失 .bat 数=" + $batMiss)

# F 保护哈希 5/5
$prot=@(
 @('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md','8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0'),
 @('D:\g20s2\docs\G20魔改知识档案.md','00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF'),
 @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1','38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D'),
 @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1','2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86'),
 @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1','F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717')
)
$pm=0
foreach($x in $prot){
  if(Test-Path -LiteralPath $x[0]){
    if((Get-FileHash -LiteralPath $x[0] -Algorithm SHA256).Hash -eq $x[1]){ $pm++ }
  }
}
Assert 'F-001' ($pm -eq 5) ("保护哈希 MATCH=" + $pm + "/5")

# G G22-449 暂存件
$stg='D:\G22_ARCHIVE_STAGING\G22-449\recovered'
$z=@(Get-ChildItem -LiteralPath $stg -File -Filter *.zip -ErrorAction SilentlyContinue)
Assert 'G-001' ($z.Count -eq 9) ("暂存 ZIP 数=" + $z.Count)
$zsum=0; if($z.Count -gt 0){ $zsum=($z | Measure-Object -Property Length -Sum).Sum }
Assert 'G-002' ($zsum -eq 314114855) ("暂存总字节=" + $zsum)

# H 母本三卷
$rar=@(
 @('D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01.rar',3221225472),
 @('D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part02.rar',3221225472),
 @('D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part03.rar',2468225796)
)
$rm=0
foreach($x in $rar){ if((Get-Item -LiteralPath $x[0]).Length -eq $x[1]){ $rm++ } }
Assert 'H-001' ($rm -eq 3) ("母本三卷字节 MATCH=" + $rm + "/3")

# I 零写入指示
$unreg=@($prod | Where-Object { -not (Test-Path -LiteralPath (Join-Path $repo $_.Name)) }).Count
Assert 'I-001' ($unreg -eq 0) ("生产根无仓库未登记 BAT，数=" + $unreg)
$todayMidnight=(Get-Date).Date
$changed=@(Get-ChildItem -LiteralPath $ProdRoot -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $todayMidnight }).Count
Assert 'I-002' ($changed -eq 0) ("今日被修改的生产根文件数=" + $changed)

# J 文档口径
$rep=[IO.File]::ReadAllText((Join-Path $Root 'REPORT.md'),[Text.Encoding]::UTF8)
$plan=[IO.File]::ReadAllText((Join-Path $Root 'RESTORE_PLAN.md'),[Text.Encoding]::UTF8)
Assert 'J-001' ($rep -match '268') 'REPORT 含总数 268'
Assert 'J-002' ($rep -match '2,175') 'REPORT 含缺失 2,175'
Assert 'J-003' ($rep -match 'BAT 恢复需求 = 0 项') 'REPORT 结论：BAT 恢复需求 0 项'
Assert 'J-004' (($rep+$plan) -match 'AuthenticatedUsers') '报告/方案含 ACL 关键证据'
Assert 'J-005' ($rep -match 'UNKNOWN') '发起者仍标 UNKNOWN'
Assert 'J-006' ($plan -match '9 个 ZIP') 'RESTORE_PLAN 含 9 ZIP 处置'
Assert 'J-007' ($plan -match 'P1 → P2 → P3 → P4 → P5') 'RESTORE_PLAN 含执行顺序与授权点'

Write-Output ''
Write-Output ("SUMMARY pass=" + $script:pass + " fail=" + $script:fail)
if($script:fail -gt 0){ exit 1 } else { exit 0 }