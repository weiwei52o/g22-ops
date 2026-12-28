# G22-447 check.ps1 —— 交付完整性与"生产零变动"硬校验（只读）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-447')
$ErrorActionPreference = 'Stop'
$fail = 0
function OK($m){ Write-Output ("[PASS] " + $m) }
function NG($m){ Write-Output ("[FAIL] " + $m); $script:fail++ }

$prod = 'D:\G22_CENTER\01_Server\Production'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'

Write-Output ("== G22-447 CHECK == " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))

# 1) 七份交付件
$req = 'REPORT.md','BAT_INVENTORY.csv','MISSING_FILES.csv','EVIDENCE_MANIFEST.csv','ROOT_CAUSE_MATRIX.csv','ROLLBACK.md'
foreach($f in $req){
  $p = Join-Path $Root $f
  if((Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p).Length -gt 0)){ OK "deliverable $f ($((Get-Item -LiteralPath $p).Length) B)" } else { NG "deliverable missing/empty: $f" }
}

# 2) 清单行数与分类
$inv = Import-Csv -LiteralPath (Join-Path $Root 'BAT_INVENTORY.csv') -Encoding utf8
if($inv.Count -eq 49){ OK "BAT_INVENTORY rows=49" } else { NG "BAT_INVENTORY rows=$($inv.Count) (expect 49)" }
$r=($inv|Where-Object Category -eq 'ROOT').Count; $s=($inv|Where-Object Category -eq 'SUBDIR').Count; $t=($inv|Where-Object Category -eq 'TRASH_MIGRATED').Count
if($r -eq 20 -and $s -eq 27 -and $t -eq 2){ OK "inventory split ROOT=20 SUBDIR=27 TRASH=2" } else { NG "inventory split ROOT=$r SUBDIR=$s TRASH=$t" }
$notSame = ($inv|Where-Object Category -eq 'ROOT'|Where-Object { $_.RepoSameNameSameHash -ne 'True' })
if(@($notSame).Count -eq 0){ OK "root 20 bats all same-hash as repo server_root" } else { NG ("root bats not matching repo: " + ($notSame.RelPath -join ', ')) }
$diffCloud = ($inv|Where-Object { $_.SameSizeAsCloud -ne 'True' })
if(@($diffCloud).Count -eq 0){ OK "all 49 live bats size-equal to cloud index" } else { NG ("size mismatch vs cloud: " + ($diffCloud.RelPath -join ', ')) }

$mf = Import-Csv -LiteralPath (Join-Path $Root 'MISSING_FILES.csv') -Encoding utf8
if($mf.Count -eq 13){ OK "MISSING_FILES rows=13" } else { NG "MISSING_FILES rows=$($mf.Count)" }
$mc = ($mf|Where-Object Classification -eq 'CONFIRMED_DELETED').Count; $mm = ($mf|Where-Object Classification -eq 'MIGRATED').Count
if($mc -eq 12 -and $mm -eq 1){ OK "missing split CONFIRMED_DELETED=12 MIGRATED=1" } else { NG "missing split DELETED=$mc MIGRATED=$mm" }
$batMiss = ($mf|Where-Object Type -eq 'BAT').Count
if($batMiss -eq 1){ OK "missing BAT count=1 (10_频道进度监视.bat)" } else { NG "missing BAT count=$batMiss" }
if(($mf|Where-Object { [string]::IsNullOrWhiteSpace($_.PrimaryEvidence) }).Count -eq 0){ OK "every missing item has evidence text" } else { NG "missing item without evidence" }
if(($mf|Where-Object { [string]::IsNullOrWhiteSpace($_.AcceptanceCondition) }).Count -eq 0){ OK "every missing item has acceptance condition" } else { NG "missing item without acceptance condition" }

$rc = Import-Csv -LiteralPath (Join-Path $Root 'ROOT_CAUSE_MATRIX.csv') -Encoding utf8
if($rc.Count -eq 8){ OK "ROOT_CAUSE_MATRIX rows=8" } else { NG "ROOT_CAUSE_MATRIX rows=$($rc.Count)" }
foreach($cls in 'CONFIRMED_DELETED','MOVED','OVERWRITTEN','MIGRATED','UNKNOWN'){
  if(($rc|Where-Object Class -eq $cls).Count -ge 1){ OK "root-cause covers class $cls" } else { NG "root-cause missing class $cls" }
}

# 3) 证据清单自校验（路径/字节/哈希）
$man = Import-Csv -LiteralPath (Join-Path $Root 'EVIDENCE_MANIFEST.csv') -Encoding utf8
if($man.Count -eq 11){ OK "EVIDENCE_MANIFEST rows=11" } else { NG "EVIDENCE_MANIFEST rows=$($man.Count)" }
$bad=0
foreach($m in $man){
  if(-not (Test-Path -LiteralPath $m.Path)){ NG "evidence missing: $($m.Path)"; $bad++; continue }
  $i = Get-Item -LiteralPath $m.Path
  if([string]$i.Length -ne [string]$m.Bytes){ NG "evidence bytes drift: $($m.Path)"; $bad++; continue }
  if((Get-FileHash -LiteralPath $m.Path -Algorithm SHA256).Hash -ne $m.SHA256){ NG "evidence sha drift: $($m.Path)"; $bad++ }
}
if($bad -eq 0){ OK "all 11 evidence files match manifest (bytes+SHA256)" }

# 4) 生产零变动：以清单登记的哈希/mtime 复核现况
$live = Get-ChildItem -LiteralPath $prod -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.bat','.cmd' }
if($live.Count -eq 49){ OK "live production bat count=49 (unchanged)" } else { NG "live production bat count=$($live.Count)" }
$map = @{}; foreach($x in $inv){ $map[$x.RelPath] = $x }
$drift=0
foreach($f in $live){
  $rel = $f.FullName.Substring($prod.Length+1)
  if(-not $map.ContainsKey($rel)){ NG "unexpected new bat: $rel"; $drift++; continue }
  if((Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash -ne $map[$rel].SHA256){ NG "bat content changed: $rel"; $drift++ }
  if($f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') -ne $map[$rel].LastWriteTime){ NG "bat mtime changed: $rel"; $drift++ }
}
if($drift -eq 0){ OK "production 49 bats: hash + mtime identical to inventory snapshot" }
$prodM = (Get-Item -LiteralPath $prod).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
if($prodM -eq '2026-12-26 17:10:43'){ OK "Production root mtime unchanged ($prodM)" } else { NG "Production root mtime=$prodM (expect 2026-12-26 17:10:43)" }

# 5) 生产保护不变量
$prot = @{
 'D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md' = '8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0'
 'D:\g20s2\docs\G20魔改知识档案.md' = '00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF'
 'D:\G22_CENTER\03_Project_Memory\_registry\events.jsonl' = '75C0E7DC1F2C3ABEEE991018BA603E8D2F8FB45C80885360171B586E5ADF80FE'
 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1' = '38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D'
 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1' = '2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86'
 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1' = 'F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717'
}
$pfail=0
foreach($k in $prot.Keys){
  if(-not (Test-Path -LiteralPath $k)){ NG "protected missing: $k"; $pfail++; continue }
  $h=(Get-FileHash -LiteralPath $k -Algorithm SHA256).Hash
  if($h -ne $prot[$k]){ NG "protected hash changed: $k"; $pfail++ }
}
if($pfail -eq 0){ OK "6 protected files: hash identical to R-6 baseline" }

# 6) 进程态
$proc = (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer2|MabiMessengerServer|MabinogiCashShop|Auction' } | Measure-Object).Count
if($proc -eq 0){ OK "G22 processes=0 (server untouched)" } else { NG "G22 processes=$proc" }

# 7) Git 基线可读
$git = 'C:\Program Files\Git\cmd\git.exe'
if(Test-Path -LiteralPath $git){
  $head = (& $git -C $repo rev-parse HEAD 2>&1)
  OK "repo HEAD readable: $head"
} else { NG "git not found at $git" }

Write-Output "== CHECK RESULT: $(if($fail -eq 0){'PASS'}else{'FAIL'}) (fail=$fail) =="
exit ([int]($fail -ne 0))
