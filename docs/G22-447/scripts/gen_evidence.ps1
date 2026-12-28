# G22-447 证据生成（只读；仅写 07_Deploy\G22-447\evidence 下的取证快照）
$ErrorActionPreference = 'Continue'
$root = 'D:\G22_CENTER\07_Deploy\G22-447'
$ev   = Join-Path $root 'evidence'
$prod = 'D:\G22_CENTER\01_Server\Production'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$git  = 'C:\Program Files\Git\cmd\git.exe'
$stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')

# E04 Git 历史：bat 相关
& $git -C $repo log --all --format='COMMIT %H|%ci|%s' --name-status -- '*.bat' 2>&1 | Out-File -LiteralPath (Join-Path $ev 'E04_git_bat_history.txt') -Encoding utf8
# E05 Git 删除提交扫描（.bat）
$del = & $git -C $repo log --all --diff-filter=D --name-status --format='COMMIT %H|%ci|%s' -- '*.bat' 2>&1
@("G22-447 E05｜git log --all --diff-filter=D -- '*.bat'", "执行时间: $stamp", "仓库: $repo", "HEAD: " + (& $git -C $repo rev-parse HEAD), "结果行数: " + @($del).Count, "---- 输出 ----") + @($del) | Out-File -LiteralPath (Join-Path $ev 'E05_git_deletion_scan.txt') -Encoding utf8
# E06 20 根 BAT 与仓库 server_root 同名件哈希对账
$rows = @()
Get-ChildItem -LiteralPath $prod -File -Force | Where-Object { $_.Extension -in '.bat','.cmd' } | Sort-Object Name | ForEach-Object {
  $rp = Join-Path (Join-Path $repo 'server_root') $_.Name
  $ex = Test-Path -LiteralPath $rp
  $ph = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash
  $rh = if ($ex) { (Get-FileHash -LiteralPath $rp -Algorithm SHA256).Hash } else { '' }
  $rows += [pscustomobject]@{ Name=$_.Name; ProdBytes=$_.Length; ProdSHA256=$ph; ProdMTime=$_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'); RepoExists=$ex; RepoSHA256=$rh; SameHash=($ex -and $rh -eq $ph) }
}
$rows | Export-Csv -LiteralPath (Join-Path $ev 'E06_root20_vs_repo.csv') -NoTypeInformation -Encoding utf8
# E07 _trash_bat 与 10_ 候选副本
$t = @()
foreach($d in @((Join-Path $prod '_master\updates\_trash_bat_20261130_102721'), (Join-Path $prod 'wwwroot\web\updates\_trash_bat_20261130_102721'))) {
  if (Test-Path -LiteralPath $d) {
    Get-ChildItem -LiteralPath $d -File | ForEach-Object {
      $t += [pscustomobject]@{ Kind='TRASH_BAT'; Path=$_.FullName; Bytes=$_.Length; MTime=$_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'); SHA256=(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
    }
  }
}
foreach($r in @('D:\G22_CENTER','D:\G22_ORIGINAL_ARCHIVE','D:\g22','D:\天翼云盘')) {
  if (Test-Path -LiteralPath $r) {
    Get-ChildItem -LiteralPath $r -Recurse -File -Force -Filter '10_频道进度监视*' -ErrorAction SilentlyContinue | ForEach-Object {
      $t += [pscustomobject]@{ Kind='TEN_CANDIDATE'; Path=$_.FullName; Bytes=$_.Length; MTime=$_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'); SHA256=(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
    }
  }
}
$t | Export-Csv -LiteralPath (Join-Path $ev 'E07_trash_and_10_candidates.csv') -NoTypeInformation -Encoding utf8
# E08 生产保护不变量（6 文件 + guardtmp）
$prot = @(
 'D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md',
 'D:\g20s2\docs\G20魔改知识档案.md',
 'D:\G22_CENTER\03_Project_Memory\_registry\events.jsonl',
 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1',
 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1',
 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1'
)
$lines = @("G22-447 E08｜生产保护不变量（只读实测）", "时间: $stamp", "")
foreach($f in $prot) {
  if (Test-Path -LiteralPath $f) { $i=Get-Item -LiteralPath $f; $lines += ("{0}`t{1}`t{2}`t{3}" -f $f,$i.Length,$i.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'),(Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash) }
  else { $lines += "MISSING`t$f" }
}
$g1 = Get-ChildItem -LiteralPath 'D:\G22_CENTER' -Recurse -File -Force -Filter '*.guardtmp' -ErrorAction SilentlyContinue
$g2 = Get-ChildItem -LiteralPath 'D:\G22_CENTER\03_Project_Memory' -Recurse -File -Force -Filter '*.guardtmp' -ErrorAction SilentlyContinue
$lines += ""
$lines += ("GUARDTMP_D_CENTER_RECURSIVE COUNT={0} BYTES={1}" -f $g1.Count, ($g1|Measure-Object Length -Sum).Sum)
$lines += ("GUARDTMP_03_PROJECT_MEMORY COUNT={0} BYTES={1}" -f $g2.Count, ($g2|Measure-Object Length -Sum).Sum)
$lines += ("PRODUCTION_ROOT_MTIME=" + (Get-Item -LiteralPath $prod).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$lines += ("PRODUCTION_SUBDIR_COUNT=" + (Get-ChildItem -LiteralPath $prod -Directory -Force -ErrorAction SilentlyContinue | Measure-Object).Count)
$lines += ("G22_PROCESS_COUNT=" + ((Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer2|MabiMessengerServer|MabinogiCashShop|Auction' } | Measure-Object).Count))
$lines += ("CURRENT_USER=" + [Security.Principal.WindowsIdentity]::GetCurrent().Name + " IsAdmin=" + ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
$lines | Out-File -LiteralPath (Join-Path $ev 'E08_protection_baseline.txt') -Encoding utf8
# E09 回收站 / USN 只读尝试
$e9 = @("G22-447 E09｜回收站与 USN 只读尝试", "时间: $stamp")
$e9 += "---- D:\`$RECYCLE.BIN ----"
$e9 += (& cmd /c 'dir /a "D:\$RECYCLE.BIN" 2>&1' | Out-String)
$e9 += "---- D:\`$RECYCLE.BIN\S-1-5-18 ----"
$e9 += (& cmd /c 'dir /a "D:\$RECYCLE.BIN\S-1-5-18" 2>&1' | Out-String)
$e9 += "---- fsutil usn readjournal D: ----"
$e9 += (& cmd /c 'fsutil usn readjournal D: 2>&1' | Out-String)
$e9 | Out-File -LiteralPath (Join-Path $ev 'E09_recycle_usn_attempt.txt') -Encoding utf8
# E10 云盘索引库副本哈希
$dbroot = 'D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\syncdiskDatabase'
$db = @()
if (Test-Path -LiteralPath $dbroot) {
  Get-ChildItem -LiteralPath $dbroot -Recurse -File -Filter '*.db' | Sort-Object FullName | ForEach-Object {
    $db += [pscustomobject]@{ Path=$_.FullName; Bytes=$_.Length; MTime=$_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'); SHA256=(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
  }
}
$db | Export-Csv -LiteralPath (Join-Path $ev 'E10_cloud_db_hashes.csv') -NoTypeInformation -Encoding utf8
# E11 既有权威文档哈希（只读引用）
$docs = @(
 (Join-Path $repo 'docs\G22-296\G22-296_正式服务端BAT缺失溯源报告.md'),
 (Join-Path $repo 'docs\G22-297\G22-297_Production根目录恢复报告.md'),
 (Join-Path $repo 'docs\G22-297\G22-297_Production根目录恢复SHA256.csv'),
 (Join-Path $repo 'docs\G22-298\G22-298_本地自主恢复报告.md'),
 (Join-Path $repo 'docs\G22-298\启动链文件来源与SHA256对照表.csv'),
 (Join-Path $repo 'docs\G22-330\G22-330_执行报告.md'),
 (Join-Path $repo 'docs\G22-330\生产脚本与仓库对应表.csv'),
 (Join-Path $repo 'docs\G22-326\G22-326_D_BAT文件治理报告.md'),
 (Join-Path $repo 'server_root\_deprecated\README.md'),
 'D:\G22_CENTER\07_Deploy\G22-416\MISSING_FILES.csv',
 'D:\G22_CENTER\07_Deploy\G22-416\REPORT_416.md'
)
$dr = @()
foreach($f in $docs) { if (Test-Path -LiteralPath $f) { $i=Get-Item -LiteralPath $f; $dr += [pscustomobject]@{ Path=$f; Bytes=$i.Length; SHA256=(Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash } } else { $dr += [pscustomobject]@{ Path=$f; Bytes=''; SHA256='MISSING' } } }
$dr | Export-Csv -LiteralPath (Join-Path $ev 'E11_authority_docs_hashes.csv') -NoTypeInformation -Encoding utf8

"DONE evidence files:"
Get-ChildItem -LiteralPath $ev -File | ForEach-Object { "{0}`t{1}" -f $_.Name, $_.Length }
