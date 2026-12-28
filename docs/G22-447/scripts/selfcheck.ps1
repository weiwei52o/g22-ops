# G22-447 selfcheck.ps1 —— 报告口径与证据自洽性交叉校验（只读）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-447')
$ErrorActionPreference = 'Stop'
$fail = 0
function OK($m){ Write-Output ("[PASS] " + $m) }
function NG($m){ Write-Output ("[FAIL] " + $m); $script:fail++ }

$ev = Join-Path $Root 'evidence'
Write-Output ("== G22-447 SELFCHECK == " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))

$rep = Get-Content -LiteralPath (Join-Path $Root 'REPORT.md') -Encoding utf8 -Raw

# 1) 报告关键数字与 CSV 一致
$e02 = Import-Csv -LiteralPath (Join-Path $ev 'E02_live_vs_cloud_47.csv') -Encoding utf8
$present = ($e02|Where-Object ExistsNow -eq 'True').Count
$missing = ($e02|Where-Object ExistsNow -eq 'False').Count
if($e02.Count -eq 47){ OK "E02 baseline rows=47" } else { NG "E02 rows=$($e02.Count)" }
if($present -eq 34 -and $missing -eq 13){ OK "E02 recompute: present=34 missing=13" } else { NG "E02 present=$present missing=$missing" }
if($rep -match '47 项' -and $rep -match '13 项' -and $rep -match '34'){ OK "REPORT cites 47/34/13 consistently" } else { NG "REPORT numbers inconsistent with evidence" }

# 2) 云端递归 BAT 差集唯一
$e03 = Import-Csv -LiteralPath (Join-Path $ev 'E03_cloud_all_bats_recursive.csv') -Encoding utf8
if($e03.Count -eq 50){ OK "E03 cloud bat paths=50" } else { NG "E03 cloud bat paths=$($e03.Count)" }
$missArr = @($e03 | Where-Object { $_.ExistsNow -eq 'False' } | ForEach-Object { $_.RelPath })
if($missArr.Count -eq 1 -and ([string]$missArr[0]).Trim() -eq '10_频道进度监视.bat'){ OK "E03 unique missing bat = 10_频道进度监视.bat" } else { NG ("E03 missing bats(" + $missArr.Count + "): " + ($missArr -join ', ')) }

# 3) Git 删除扫描为 0
$e05 = Get-Content -LiteralPath (Join-Path $ev 'E05_git_deletion_scan.txt') -Encoding utf8 -Raw
if($e05 -match '结果行数:\s*0'){ OK "E05 git bat deletion commits=0" } else { NG "E05 deletion scan not zero" }

# 4) 恢复来源：根 20 支与仓库同哈希
$e06 = Import-Csv -LiteralPath (Join-Path $ev 'E06_root20_vs_repo.csv') -Encoding utf8
if($e06.Count -eq 20){ OK "E06 rows=20" } else { NG "E06 rows=$($e06.Count)" }
if(($e06|Where-Object SameHash -ne 'True').Count -eq 0){ OK "E06 all 20 root bats same-hash as repo" } else { NG "E06 hash mismatch present" }

# 5) 保护基线文件存在且列了 6 项
$e08 = Get-Content -LiteralPath (Join-Path $ev 'E08_protection_baseline.txt') -Encoding utf8
$ph = @($e08 | Where-Object { $_ -match '^[A-Z]:\\' })
if($ph.Count -eq 6){ OK "E08 protected file rows=6" } else { NG "E08 protected rows=$($ph.Count)" }

# 6) 回收站/USN 结论可证
$e09 = Get-Content -LiteralPath (Join-Path $ev 'E09_recycle_usn_attempt.txt') -Encoding utf8 -Raw
if($e09 -match 'Access is denied'){ OK "E09 USN access denied recorded" } else { NG "E09 USN result missing" }
if($e09 -match 'File Not Found'){ OK "E09 recycle bin S-1-5-18 empty recorded" } else { NG "E09 recycle bin state missing" }

# 7) 报告必须显式保留 NOT TESTED / UNKNOWN 口径
foreach($kw in 'UNKNOWN','未实测','非管理员','CANNOT|不能称'){ }
$need = @{
 '发起者 UNKNOWN' = 'UNKNOWN';
 '管理员/权限受限' = '非管理员';
 'B级字节一致性未确认' = '不能称 100% 原件';
 '实机未验证' = '未做运行验证'
}
foreach($k in $need.Keys){ if($rep -match [regex]::Escape($need[$k])){ OK "REPORT keeps boundary: $k" } else { NG "REPORT missing boundary: $k" } }

# 8) 报告自指与停止声明
if($rep -match '等待幽幽复核'){ OK "REPORT declares waiting for review" } else { NG "REPORT missing review-wait statement" }
if($rep -match '未安排 G22-448'){ OK "REPORT declares no G22-448 scheduled" } else { NG "REPORT missing no-G22-448 statement" }
if((Test-Path -LiteralPath (Join-Path $Root 'CHECK.log')) -and ((Get-Item -LiteralPath (Join-Path $Root 'CHECK.log')).Length -gt 0)){ OK "CHECK.log present" } else { NG "CHECK.log missing" }

# 9) 交付件哈希表（供复核比对，不参与判定）
Write-Output "---- deliverable SHA256 ----"
foreach($f in (Get-ChildItem -LiteralPath $Root -File | Sort-Object Name)){
  Write-Output ("{0}`t{1}`t{2}" -f $f.Name, $f.Length, (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash)
}

Write-Output "== SELFCHECK RESULT: $(if($fail -eq 0){'PASS'}else{'FAIL'}) (fail=$fail) =="
exit ([int]($fail -ne 0))
