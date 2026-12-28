# G22-449 selfcheck.ps1 —— 独立复算门禁（不信任 gen_tables 产物，全部从磁盘重算）
$ErrorActionPreference = 'Stop'
$D = 'D:\G22_CENTER\07_Deploy\G22-449'
$REC = 'D:\G22_ARCHIVE_STAGING\G22-449\recovered'
$EV = Join-Path $D 'evidence'
$SEVEN = 'D:\Tools\7-Zip\7z.exe'
$fail = 0
function Ok($m){ "PASS  $m" }
function No($m){ "FAIL  $m"; $script:fail++ }

"=== G22-449 selfcheck.ps1 ==="
"time=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
"identity=" + [System.Security.Principal.WindowsIdentity]::GetCurrent().Name + " IsAdmin=" + ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

$man = @(Import-Csv -LiteralPath (Join-Path $D 'G22-449_SHA256_MANIFEST.csv') -Encoding UTF8)
if($man.Count -ne 9){ No ("清单行数=" + $man.Count) }

$total = 0
foreach($r in $man){
  $p = Join-Path $REC $r.FileName
  if(-not (Test-Path -LiteralPath $p)){ No "缺件: $($r.FileName)"; continue }
  $len = (Get-Item -LiteralPath $p).Length
  $total += $len
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  if($h -eq $r.SHA256){ Ok "SHA256 复算一致: $($r.FileName)" } else { No ("SHA256 不一致: " + $r.FileName + " disk=" + $h + " csv=" + $r.SHA256) }
  # 独立结构校验：7z 对 zip 内部 CRC 全量测试
  $t = & $SEVEN t $p 2>&1 | Select-String -Pattern 'Everything is Ok|CRC Failed|ERROR' | ForEach-Object { $_.Line.Trim() }
  if(($t -join ' ') -like '*Everything is Ok*'){ Ok "ZIP 结构独立校验 OK: $($r.FileName)" } else { No ("ZIP 结构校验异常: " + $r.FileName + " => " + ($t -join ' ')) }
  if([int64]$r.Bytes -eq $len){ Ok "字节复算一致: $($r.FileName)" } else { No ("字节不一致: " + $r.FileName) }
}
if([int64]$total -eq 314114855){ Ok "恢复件磁盘合计=314114855" } else { No ("恢复件磁盘合计=" + $total + " (expect 314114855)") }

# 生产 9 项仍不存在
$prodHit = 0
foreach($r in $man){ if(Test-Path -LiteralPath ("D:\G22_CENTER\01_Server\Production\" + $r.FileName)){ $prodHit++ } }
if($prodHit -eq 0){ Ok "生产目录 0 个同名件（零回填）" } else { No ("生产出现同名件数=" + $prodHit) }

# 母本 3 卷哈希复算（与 E07 比对）
$e07 = @(Import-Csv -LiteralPath (Join-Path $EV 'E07_rar_parts_sha256.csv') -Header 'Name','Bytes','SHA256' -Encoding UTF8)
foreach($x in $e07){
  $pp = Join-Path 'D:\G22_ORIGINAL_ARCHIVE\Server' $x.Name
  if(-not (Test-Path -LiteralPath $pp)){ No "母本卷缺失: $($x.Name)"; continue }
  $h = (Get-FileHash -LiteralPath $pp -Algorithm SHA256).Hash
  if($h -eq $x.SHA256){ Ok "母本卷未改: $($x.Name)" } else { No ("母本卷哈希变动: " + $x.Name) }
}

# 保护哈希独立复算
$base = @(Get-Content -LiteralPath (Join-Path $EV 'E08_protection_baseline.txt') -Encoding UTF8)
$pm = 0
foreach($line in $base){
  $parts = $line -split ','
  if($parts.Count -lt 3){ continue }
  $cur = (Get-FileHash -LiteralPath $parts[2] -Algorithm SHA256).Hash
  if($cur -eq $parts[1]){ $pm++ } else { No ("保护哈希变动: " + $parts[2]) }
}
if($pm -eq 6){ Ok "保护哈希复算 6/6 MATCH" } else { No ("保护哈希 MATCH=" + $pm) }

# 证据数量与 ZIP_TRACE 一致性（名集合）
$trace = @(Import-Csv -LiteralPath (Join-Path $D 'G22-449_ZIP_TRACE.csv') -Encoding UTF8)
$setA = @($trace | ForEach-Object { $_.FileName } | Sort-Object)
$setB = @($man | ForEach-Object { $_.FileName } | Sort-Object)
if(($setA -join '|') -eq ($setB -join '|')){ Ok "ZIP_TRACE 与 MANIFEST 文件集合一致" } else { No "两者文件名集合不一致" }

"RESULT: fail=$fail"
if($fail -eq 0){ "SELFCHECK: PASS"; exit 0 } else { "SELFCHECK: FAIL"; exit 1 }
