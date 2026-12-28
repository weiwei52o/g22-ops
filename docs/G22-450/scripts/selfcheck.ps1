<# G22-450 selfcheck.ps1 : 独立复算（重新扫描/重新哈希/重新查库，不复用 check 的结论） #>
param([string]$Root='D:\G22_CENTER\07_Deploy\G22-450')
$ErrorActionPreference='Stop'
$script:pass=0; $script:fail=0
function Assert([string]$id,$ok,$msg){
  if($ok){ $script:pass++; Write-Output ("[PASS] {0}  {1}" -f $id,$msg) }
  else   { $script:fail++; Write-Output ("[FAIL] {0}  {1}" -f $id,$msg) }
}
$ProdRoot='D:\G22_CENTER\01_Server\Production'
$repo='D:\G22_CENTER\04_Repository\g22-ops\server_root'
$inv=Import-Csv -LiteralPath (Join-Path $Root 'BAT_INVENTORY.csv') -Encoding UTF8
$map=@{}
foreach($r in $inv){ $map[$r.RelPath]=$r }

# 1 独立重扫全库 .bat 并与清单双向对齐
$scan=@(Get-ChildItem -LiteralPath 'D:\G22_CENTER' -Recurse -File -Filter *.bat -ErrorAction SilentlyContinue)
$rel=@()
foreach($f in $scan){ $rel += $f.FullName.Substring('D:\G22_CENTER\'.Length) }
Assert 'S-001' ($rel.Count -eq $inv.Count) ("重扫 BAT=" + $rel.Count + " / 清单=" + $inv.Count)
$onlyInv=@($inv.RelPath | Where-Object { $rel -notcontains $_ }).Count
$onlyScan=@($rel | Where-Object { -not $map.ContainsKey($_) }).Count
Assert 'S-002' (($onlyInv -eq 0) -and ($onlyScan -eq 0)) ("仅在清单=" + $onlyInv + " 仅在磁盘=" + $onlyScan)

# 2 重新哈希：生产根 20 支 + 40 支随机
$sample=@($inv | Where-Object { $_.RelPath -like '01_Server\Production\*.bat' })
$sample+=@($inv | Get-Random -Count 40)
$bad=0; $badList=@()
foreach($r in $sample){
  $fp=Join-Path 'D:\G22_CENTER' $r.RelPath
  if(-not (Test-Path -LiteralPath $fp)){ $bad++; $badList += ($r.RelPath+':MISSING'); continue }
  if((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -ne $r.SHA256){ $bad++; $badList += ($r.RelPath+':HASH_DIFF') }
}
Assert 'S-003' ($bad -eq 0) ("抽样重哈希不符=" + $bad + " / 样本=" + $sample.Count + " " + ($badList -join ','))

# 3 生产/仓库 名集合一致
$a=@(Get-ChildItem -LiteralPath $ProdRoot -File -Filter *.bat | ForEach-Object { $_.Name } | Sort-Object)
$b=@(Get-ChildItem -LiteralPath $repo -File -Filter *.bat | ForEach-Object { $_.Name } | Sort-Object)
Assert 'S-004' (($a -join '|') -eq ($b -join '|')) ("生产/仓库 名集合一致（" + $a.Count + " / " + $b.Count + "）")

# 4 云索引只读复算
$py='C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\python\python.exe'
$code=@"
import sqlite3,os
db=r'D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\syncdiskDatabase\36a8fe20a8c8699a5184188b5371eba0\3350448\1652224BA4AE981B0B87D7964A3C62B3\syncComplete.db'
con=sqlite3.connect('file:%s?mode=ro&immutable=1'%db.replace(chr(92),'/'),uri=True)
tot=con.execute('select count(*) from syncCompleteTable').fetchone()[0]
rows=con.execute("select path from syncCompleteTable where path like '/01_Server/Production/%'").fetchall()
root=[p for (p,) in rows if p.count('/')==3]
miss=[p for p in root if not os.path.exists(os.path.join(r'D:\G22_CENTER',p.lstrip('/').replace('/',chr(92))))]
print(tot,len(root),len(miss))
"@
$tmp=Join-Path $env:TEMP 'g450_self.py'
[IO.File]::WriteAllText($tmp,$code,(New-Object System.Text.UTF8Encoding($false)))
$line=(& $py $tmp | Select-Object -Last 1)
$o=@($line -split '\s+')
Assert 'S-005' ($o[0] -eq '248633') ("云索引总条数=" + $o[0])
Assert 'S-006' (($o[1] -eq '80') -and ($o[2] -eq '13')) ("根级条目=" + $o[1] + " 缺失=" + $o[2])

# 5 保护哈希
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
Assert 'S-007' ($pm -eq 5) ("保护哈希 MATCH=" + $pm + "/5")

# 6 未擅自恢复退役件
$t=Join-Path $ProdRoot '10_频道进度监视.bat'
Assert 'S-008' (-not (Test-Path -LiteralPath $t)) '10_频道进度监视.bat 仍不在生产根'

# 7 交付件哈希落盘
$lines=@()
foreach($f in @(Get-ChildItem -LiteralPath $Root -File | Sort-Object Name)){
  if($f.Name -eq 'SHA256SUMS.txt'){ continue }
  if($f.Name -eq 'CHECK.log'){ continue }   # 含回执自引用，完整性以 git blob 为准
  $lines += ((Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash + '  ' + $f.Name)
}
[IO.File]::WriteAllLines((Join-Path $Root 'SHA256SUMS.txt'),$lines,(New-Object System.Text.UTF8Encoding($false)))
$sumSz=(Get-Item -LiteralPath (Join-Path $Root 'SHA256SUMS.txt')).Length
Assert 'S-009' ($sumSz -gt 200) ("SHA256SUMS.txt 条目=" + $lines.Count + " bytes=" + $sumSz)

# 8 交付件数量（7 件主文件）
$need=@('REPORT.md','BAT_INVENTORY.csv','HISTORY_COMPARISON.md','ROOT_CAUSE.md','RESTORE_PLAN.md','ROLLBACK.md','CHECK.log')
$has=0
foreach($n in $need){ if(Test-Path -LiteralPath (Join-Path $Root $n)){ $has++ } }
Assert 'S-010' ($has -eq 7) ("七件交付在位=" + $has + "/7")

Write-Output ''
Write-Output ("SUMMARY pass=" + $script:pass + " fail=" + $script:fail)
if($script:fail -gt 0){ exit 1 } else { exit 0 }