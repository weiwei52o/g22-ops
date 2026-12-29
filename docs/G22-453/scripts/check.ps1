# G22-453 CHECK — 断言级只读校验
# 用法: powershell -NoProfile -File check.ps1
# 只读：不写生产、不写证据；日志同时输出到 stdout 并由调用方追加到 CHECK.log
$ErrorActionPreference = 'Continue'
$Root   = 'D:\G22_CENTER\07_Deploy\G22-453'
$Ev     = Join-Path $Root 'evidence'
$Prod   = 'D:\G22_CENTER\01_Server\Production'
$Repo   = 'D:\G22_CENTER\04_Repository\g22-ops'
$GitExe = 'C:\Program Files\Git\cmd\git.exe'

$script:fail = 0
$script:pass = 0
function T($id,$desc,$ok,$detail){
    if($ok){ $script:pass++; "PASS`t$id`t$desc`t$detail" }
    else   { $script:fail++; "FAIL`t$id`t$desc`t$detail" }
}
function Fh($p){ if(Test-Path -LiteralPath $p){ (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash } else { 'MISSING' } }

"===== G22-453 CHECK ====="
"TIME=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
"USER=$env:USERNAME"
"HOST=$env:COMPUTERNAME"
""

# ---------- P0 结构 ----------
$top = Get-ChildItem -LiteralPath $Prod -Force
T 'A01' 'Production 存在且可枚举' ($top.Count -gt 0) "items=$($top.Count)"
T 'A02' '顶层项数 = 71' ($top.Count -eq 71) "now=$(($top|Measure-Object).Count)"
T 'A03' '顶层 37 目录 / 34 文件' (($top|Where-Object PSIsContainer).Count -eq 37 -and ($top|Where-Object {-not $_.PSIsContainer}).Count -eq 34) "dirs=$(($top|Where-Object PSIsContainer).Count) files=$(($top|Where-Object {-not $_.PSIsContainer}).Count)"
$rootBat = $top | Where-Object { -not $_.PSIsContainer -and $_.Extension -match '^\.(bat|cmd)$' }
$rootPs1 = $top | Where-Object { -not $_.PSIsContainer -and $_.Extension -eq '.ps1' }
T 'A04' '根级 BAT/CMD = 20' ($rootBat.Count -eq 20) "now=$($rootBat.Count)"
T 'A05' '根级 PS1 = 3' ($rootPs1.Count -eq 3) "now=$($rootPs1.Count)"

# ---------- P0 ACL ----------
$acl = Get-Acl -LiteralPath $Prod
$inherited = @($acl.Access | Where-Object IsInherited)
$explicit  = @($acl.Access | Where-Object { -not $_.IsInherited })
T 'A06' '根 DACL 未被断链 (Protected=False)' ($acl.AreAccessRulesProtected -eq $false) "protected=$($acl.AreAccessRulesProtected)"
T 'A07' '根 ACE 总数 = 8' ($acl.Access.Count -eq 8) "count=$($acl.Access.Count)"
T 'A08' '根显式 ACE = 0' ($explicit.Count -eq 0) "explicit=$($explicit.Count)"
T 'A09' '根继承了全部 8 条' ($inherited.Count -eq 8) "inherited=$($inherited.Count)"

# ---------- P0 证据一致性 ----------
$e03d = Get-Content -LiteralPath (Join-Path $Ev 'E03d_acl_baseline_diff.txt') -Raw
T 'A10' 'ACL 与 451 基线 IDENTICAL' ($e03d -match 'IDENTICAL_SET_AND_SIGNATURE') 'see E03d'
$e03c = Import-Csv -LiteralPath (Join-Path $Ev 'E03c_acl_explicit_dirs.csv')
T 'A11' '显式 ACE 目录 = 900 行' ($e03c.Count -eq 900) "rows=$($e03c.Count)"
$everyone = @($e03c | Where-Object { $_.Sig -match 'Everyone.*FullControl' })
T 'A12' 'Everyone:F 目录 = 868' ($everyone.Count -eq 868) "now=$($everyone.Count)"
$e03b = Get-Content -LiteralPath (Join-Path $Ev 'E03b_acl_full_tree.txt') -Raw
T 'A13' '全树扫描含 4424 目录与 2 条 BLOCKED' ($e03b -match '4424' -and $e03b -match 'BLOCKED') 'see E03b'
$gmDenied = $false
try { $null = Get-ChildItem -LiteralPath (Join-Path $Prod 'server_gmsecret') -Force -ErrorAction Stop } catch { $gmDenied = $true }
T 'A14' 'server_gmsecret 仍为 BLOCKED(非提升不可读)' $gmDenied 'access denied as expected'

# ---------- P0 保护对象 ----------
$prot = @(
  @{p='D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md'; h='8E1433EA23B65209'},
  @{p='D:\g20s2\docs\G20魔改知识档案.md';                   h='0017942113058555'},
  @{p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1';    h='38AA6F43C65744B2'},
  @{p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1'; h='2C1990F8F3CE3753'},
  @{p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1';    h='F0683B94596997B2'}
)
$i=0
foreach($x in $prot){ $i++; $h=Fh $x.p; $ok = ($h -ne 'MISSING' -and $h.StartsWith($x.h)); T ('A15.{0}' -f $i) ("保护哈希 MATCH：$(Split-Path $x.p -Leaf)") $ok "now=$($h.Substring(0,[Math]::Min(16,$h.Length)))" }

# ---------- P0/P1 证据文件 ----------
$need = @('E01_prod_top_level.txt','E02_prod_acl_root.txt','E03b_acl_full_tree.txt','E03c_acl_explicit_dirs.csv','E03d_acl_baseline_diff.txt','E04_protected_hashes.txt','E05_backup_artifacts.csv','E06_bat_status.txt','E07_archive_staging.txt','E08_db_backup_20261229.csv','E09_schtasks.txt','E10_cloud_scope.txt','E11_client_version.txt')
$miss = @($need | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Ev $_) -PathType Leaf) })
T 'A16' '13 件证据文件齐备' ($miss.Count -eq 0) "missing=$($miss -join ',')"
$zero = @($need | Where-Object { (Test-Path -LiteralPath (Join-Path $Ev $_)) -and (Get-Item -LiteralPath (Join-Path $Ev $_)).Length -eq 0 })
T 'A17' '证据文件均非空' ($zero.Count -eq 0) "zero=$($zero -join ',')"

# ---------- P1 备份事实 ----------
$e05 = Import-Csv -LiteralPath (Join-Path $Ev 'E05_backup_artifacts.csv')
T 'A18' '大备份物料 = 8 件' ($e05.Count -eq 8) "rows=$($e05.Count)"
$srvRar = @($e05 | Where-Object { $_.Name -match 'server新商城' })
T 'A19' '母本 RAR 记为 3 卷、合计 8910676740 B（目录含 2 说明件合计 8910680442 B）' ($srvRar.Count -eq 3 -and (($srvRar | ForEach-Object {[int64]$_.Bytes} | Measure-Object -Sum).Sum -eq 8910676740)) "sum=$(($srvRar|ForEach-Object {[int64]$_.Bytes} | Measure-Object -Sum).Sum)"
$cliParts = @($e05 | Where-Object { $_.Name -match 'G22客户端_20261203' })
T 'A20' '客户端备份记为 4 卷' ($cliParts.Count -eq 4) "rows=$($cliParts.Count)"
$bases = @('D:\G22_ORIGINAL_ARCHIVE\Server','D:\天翼云盘\G22_ARCHIVE\20261203','D:\G22_CENTER\01_Server\Server_Backups','D:\G22_CENTER\01_Server\Server_Backups\_snapshots','D:\G22_CENTER\03_Project_Memory')
$missing = @()
foreach($r in $e05){
  $found = $false
  foreach($b in $bases){
    $cand = Join-Path $b $r.Name
    if((Test-Path -LiteralPath $cand) -and (Get-Item -LiteralPath $cand).Length -eq [int64]$r.Bytes){ $found = $true; break }
  }
  if(-not $found){ $missing += $r.Name }
}
T 'A21' '8 件物料在磁盘上存在且字节一致' ($missing.Count -eq 0) "missing=$($missing -join ',')"
$dbbakDir = (Get-ChildItem -LiteralPath 'D:\G22_CENTER\03_Project_Memory\_backups\db' -Directory | Sort-Object Name -Descending | Select-Object -First 1)
$dbCount = if($dbbakDir){ @(Get-ChildItem -LiteralPath $dbbakDir.FullName -File).Count } else { 0 }
T 'A22' '最新 DB 备份集含 >=15 件' ($dbCount -ge 15) "dir=$($dbbakDir.Name) files=$($dbCount)"
$e08 = Import-Csv -LiteralPath (Join-Path $Ev 'E08_db_backup_20261229.csv')
T 'A23' '今日 DB 备份哈希记录 15 行' ($e08.Count -eq 15) "rows=$($e08.Count)"

# ---------- P1/P2 自动化与云盘 ----------
$t = Get-ScheduledTask -TaskName 'G22_数据库每日备份' -ErrorAction SilentlyContinue
T 'A24' 'DB 日备任务存在且 Ready' ($null -ne $t -and "$($t.State)" -eq 'Ready') "state=$($t.State)"
$ti = Get-ScheduledTaskInfo -TaskName 'G22_数据库每日备份' -ErrorAction SilentlyContinue
T 'A25' 'DB 日备最近一次结果 = 0' ($null -ne $ti -and $ti.LastTaskResult -eq 0) "last=$($ti.LastRunTime) result=$($ti.LastTaskResult)"
$ec = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'ecloud|CloudDisk|ctyun' })
T 'A26' '云盘客户端 0 进程（本轮未启动）' ($ec.Count -eq 0) "now=$($ec.Count)"
$syncDb = 'C:\Users\youyou\AppData\Roaming\ecloud\syncdiskDatabase\syncdiskRepoDB.db'
$syncH = Fh $syncDb
T 'A27' '同步库哈希与 E10 记录一致' ($syncH.StartsWith('5C60CA09F3184D53')) "now=$($syncH.Substring(0,[Math]::Min(16,$syncH.Length)))"

# ---------- P2 BAT ----------
$allBat = @()
$stack = New-Object System.Collections.Stack; $stack.Push($Prod)
while($stack.Count -gt 0){
  $d = $stack.Pop()
  try{
    foreach($s in [IO.Directory]::EnumerateDirectories($d)){ $stack.Push($s) }
    foreach($f in [IO.Directory]::EnumerateFiles($d)){ if($f -match '\.(bat|cmd)$'){ $allBat += $f } }
  }catch{}
}
T 'A28' 'Production 递归 BAT/CMD = 51' ($allBat.Count -eq 51) "now=$($allBat.Count)"
$h00 = Fh (Join-Path $Prod '00_一键启动全部.bat')
T 'A29' '00_一键启动全部.bat 哈希未变' ($h00.StartsWith('1470631CAA260A27')) "now=$($h00.Substring(0,16))"
$h09 = Fh (Join-Path $Prod '09_停止全部服务端.bat')
T 'A30' '09_停止全部服务端.bat 哈希未变' ($h09.StartsWith('D5E4C1760BF5EEB6')) "now=$($h09.Substring(0,16))"

# ---------- 交付文档 ----------
foreach($d in @('REPORT.md','RISK_MATRIX.md','EVIDENCE_MANIFEST.md','RECOVERY_PLAN.md','ROLLBACK.md')){
  $p = Join-Path $Root $d
  $len = if(Test-Path -LiteralPath $p){ (Get-Item -LiteralPath $p).Length } else { 0 }
  T ('A31.' + [array]::IndexOf(@('REPORT.md','RISK_MATRIX.md','EVIDENCE_MANIFEST.md','RECOVERY_PLAN.md','ROLLBACK.md'),$d)) "交付文档存在且非空：$d" ($len -gt 500) "bytes=$len"
}
$rep = Get-Content -LiteralPath (Join-Path $Root 'REPORT.md') -Raw
foreach($sec in @('## 0. 结论摘要','## 2. P0','## 3. P1','## 4. P2','## 7. 门禁结果','## 8. BLOCKED / NOT TESTED')){
  T ('A32.' + $sec.Substring(3,2).Trim()) "REPORT 含章节：$sec" ($rep.Contains($sec)) 'section present'
}
$risk = Get-Content -LiteralPath (Join-Path $Root 'RISK_MATRIX.md') -Raw
$riskRows = ([regex]::Matches($risk,'(?m)^\| R-\d\d ')).Count
T 'A33' 'RISK_MATRIX 含 15 条风险行' ($riskRows -eq 15) "rows=$riskRows"
$rec = Get-Content -LiteralPath (Join-Path $Root 'RECOVERY_PLAN.md') -Raw
T 'A34' 'RECOVERY_PLAN 明确"未部署"' ($rec -match '未部署|未创建任何计划任务') 'guard present'
T 'A35' 'RECOVERY_PLAN 含审批点表' ($rec -match 'P-1' -and $rec -match 'P-6') 'P-1..P-6'

# ---------- 禁止事项扫描 ----------
$bad = @()
Get-ChildItem -LiteralPath $Root -Filter *.md -File | ForEach-Object {
  $f=$_; Get-Content -LiteralPath $f.FullName | ForEach-Object {
    if($_ -match '(?i)(push\s+--force|tag\s+-f|reset\s+--hard|rebase)') {
      if($_ -notmatch '禁止|不得|不用|不使用|未使用|未发生|严禁'){ $bad += "$($f.Name): $_" }
    }
  }
}
T 'A36' '交付文档无"推荐 force/改写历史"语句' ($bad.Count -eq 0) "hits=$($bad.Count)"
T 'A37' 'ROLLBACK.md 明确禁止 force/tag -f' ((Get-Content -LiteralPath (Join-Path $Root 'ROLLBACK.md') -Raw) -match '禁止') 'guard present'

# ---------- SHA256SUMS ----------
$sumFile = Join-Path $Root 'SHA256SUMS.txt'
$sumOk = $false; $sumDetail = 'no sums file'
if(Test-Path -LiteralPath $sumFile){
  $lines = Get-Content -LiteralPath $sumFile
  $badLine = 0; $checked = 0
  foreach($l in $lines){
    if($l -notmatch '^([0-9a-fA-F]{64})  (.+)$'){ continue }
    $exp = $Matches[1].ToLower(); $rel = $Matches[2]
    $p = Join-Path $Root ($rel -replace '/','\')
    if(-not (Test-Path -LiteralPath $p)){ $badLine++; continue }
    $act = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower()
    $checked++
    if($act -ne $exp){ $badLine++ }
  }
  $sumOk = ($badLine -eq 0 -and $checked -ge 18)
  $sumDetail = "checked=$checked mismatch=$badLine"
}
T 'A38' 'SHA256SUMS 全量 MATCH（>=18 项）' $sumOk $sumDetail

""
"CHECK_SUMMARY pass=$($script:pass) fail=$($script:fail)"
if($script:fail -eq 0){ "RESULT=PASS"; "EXITCODE=0"; exit 0 } else { "RESULT=FAIL"; "EXITCODE=1"; exit 1 }
