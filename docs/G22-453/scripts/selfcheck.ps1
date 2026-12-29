# G22-453 SELFCHECK — 交付完整性 / 三端一致性 / 零写入二次校验
# 用法: powershell -NoProfile -File selfcheck.ps1
# 只读：不改 Git、不写生产；GitHub API 仅 GET
$ErrorActionPreference = 'Continue'
$Root   = 'D:\G22_CENTER\07_Deploy\G22-453'
$Ev     = Join-Path $Root 'evidence'
$Prod   = 'D:\G22_CENTER\01_Server\Production'
$Repo   = 'D:\G22_CENTER\04_Repository\g22-ops'
$GitExe = 'C:\Program Files\Git\cmd\git.exe'
$TagNew = 'g22-453-final-r7'

$script:fail = 0
$script:pass = 0
function T($id,$desc,$ok,$detail){
    if($ok){ $script:pass++; "PASS`t$id`t$desc`t$detail" } else { $script:fail++; "FAIL`t$id`t$desc`t$detail" }
}
function GitAt($repo,$argsArr){ & $GitExe -C $repo @argsArr 2>&1 }

"===== G22-453 SELFCHECK ====="
"TIME=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
"USER=$env:USERNAME"
""

# ---------- S1 Git 本地 ----------
$head = (GitAt $Repo @('rev-parse','HEAD')) -join ''
T 'S01' '本地 HEAD 可解析' ($head -match '^[0-9a-f]{40}$') "HEAD=$head"
$filesInCommit = (GitAt $Repo @('ls-tree','-r','--name-only','HEAD','--','docs/G22-453')) -join "`n"
T 'S02' 'HEAD 提交内含 docs/G22-453 五份文档' (($filesInCommit -match 'REPORT\.md') -and ($filesInCommit -match 'RISK_MATRIX\.md') -and ($filesInCommit -match 'EVIDENCE_MANIFEST\.md') -and ($filesInCommit -match 'RECOVERY_PLAN\.md') -and ($filesInCommit -match 'ROLLBACK\.md')) 'docs present in tree'
$evInCommit = ([regex]::Matches($filesInCommit,'docs/G22-453/evidence/E\d+.*')).Count
T 'S03' 'HEAD 提交内含 13 件证据文件' ($evInCommit -eq 13) "count=$evInCommit"
$tagSha = ((GitAt $Repo @('rev-list','-n','1',$TagNew)) -join '').Trim()
T 'S04' '新 tag 存在且指向 HEAD' ($tagSha -eq $head -and $tagSha -match '^[0-9a-f]{40}$') "tag=$tagSha"
# 旧 tag 聚合断言（固定 1 条，避免 tag 数量变化导致断言总数漂移）
$oldTags = @('g22-453-final-r6','g22-453-final-r5','g22-453-final-r4','g22-453-final-r3','g22-453-final-r2','g22-453-final-r1','g22-453-final','g22-450-final','g22-452-final','g22-452-final-r1','g22-452-final-r2','g22-452-final-r3','g22-452-final-r3-1')
$oldBad = @(); $oldDetail = @()
foreach($old in $oldTags){
  $s = ((GitAt $Repo @('rev-list','-n','1',$old)) -join '').Trim()
  if(-not ($s -match '^[0-9a-f]{40}$') -or $s -eq $head){ $oldBad += $old }
  $oldDetail += "$old=$($s.Substring(0, [Math]::Min(8,$s.Length)))"
}
T 'S05' "既有 $($oldTags.Count) 个旧 tag 全部存在且均未指向 HEAD（未移动/未覆盖）" ($oldBad.Count -eq 0) ($oldDetail -join ' ')

# ---------- S2 三端一致 ----------
$originMain = ((GitAt $Repo @('ls-remote','origin','refs/heads/main')) -join '')
$originSha = ($originMain -split "`t")[0].Trim()
T 'S10' 'Gitea main == 本地 HEAD' ($originSha -eq $head) "gitea=$($originSha.Substring(0,[Math]::Min(8,$originSha.Length)))"
$tagObj = ((GitAt $Repo @('rev-parse',$TagNew)) -join '').Trim()
$originTag = ((GitAt $Repo @('ls-remote','origin',"refs/tags/$TagNew")) -join '')
$originTagSha = ($originTag -split "`t")[0].Trim()
T 'S11' 'Gitea 存在新 tag 且与本地 tag 对象同 SHA（附注 tag 指向 HEAD）' ($originTagSha -eq $tagObj -and $tagSha -eq $head) "giteaTagObj=$($originTagSha.Substring(0,[Math]::Min(8,$originTagSha.Length))) localTagObj=$($tagObj.Substring(0,8)) → commit=$($tagSha.Substring(0,8))"
$ghMain = ((GitAt $Repo @('ls-remote','github','refs/heads/main')) -join '')
$ghSha = ($ghMain -split "`t")[0].Trim()
T 'S12' 'GitHub main == 本地 HEAD' ($ghSha -eq $head) "github=$($ghSha.Substring(0,[Math]::Min(8,$ghSha.Length)))"
$ghTag = ((GitAt $Repo @('ls-remote','github',"refs/tags/$TagNew")) -join '')
$ghTagSha = ($ghTag -split "`t")[0].Trim()
T 'S13' 'GitHub 存在新 tag 且与本地 tag 对象同 SHA' ($ghTagSha -eq $tagObj) "githubTag=$($ghTagSha.Substring(0,[Math]::Min(8,$ghTagSha.Length))) localTagObj=$($tagObj.Substring(0,8))"
$apiOk = $false; $apiSha = ''; $apiErr = ''
for($i=1; $i -le 4; $i++){
  try{
    $cb = [DateTime]::UtcNow.Ticks
    $api = Invoke-RestMethod -Uri "https://api.github.com/repos/weiwei52o/g22-ops/git/refs/heads/main?cb=$cb" -Headers @{ 'User-Agent'='g22-selfcheck'; 'Cache-Control'='no-cache' } -TimeoutSec 30
    $apiSha = $api.object.sha
    if($apiSha -eq $head){ $apiOk = $true; break }
    Start-Sleep -Seconds 6
  }catch{
    $apiErr = $_.Exception.Message
    if($apiErr -match '403|rate limit'){ break }
    Start-Sleep -Seconds 6
  }
}
T 'S14' 'GitHub API 旁证 branches/main（含缓存穿透重试）' $apiOk "api=$apiSha err=$apiErr"; 

# ---------- S3 交付完整性 ----------
$sumFile = Join-Path $Root 'SHA256SUMS.txt'
$checked = 0; $mismatch = 0
foreach($l in (Get-Content -LiteralPath $sumFile)){
  if($l -notmatch '^([0-9a-fA-F]{64})  (.+)$'){ continue }
  $exp = $Matches[1].ToLower(); $p = Join-Path $Root ($Matches[2] -replace '/','\')
  if(-not (Test-Path -LiteralPath $p)){ $mismatch++; continue }
  $checked++
  if(((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower()) -ne $exp){ $mismatch++ }
}
T 'S20' 'SHA256SUMS 与磁盘内容一致' ($mismatch -eq 0 -and $checked -ge 18) "checked=$checked mismatch=$mismatch"
$diff = @((GitAt $Repo @('status','--porcelain','--','docs/G22-453')) | Where-Object { $_ -notmatch 'CHECK\.log' })
T 'S21' 'docs/G22-453 工作区干净（无未提交改动）' ([string]::IsNullOrWhiteSpace(($diff -join ''))) "status=$(($diff -join ';'))"
$log = if(Test-Path -LiteralPath (Join-Path $Root 'CHECK.log')){ Get-Content -LiteralPath (Join-Path $Root 'CHECK.log') -Raw } else { '' }
T 'S22' 'CHECK.log 含 CHECK RESULT=PASS' ($log -match '(?m)^RESULT=PASS') 'check passed'
T 'S23' 'CHECK.log 记录 check 运行退出码 0' ($log -match '(?m)^CHECK_RUN_RC=0') 'check rc=0 logged'

# ---------- S4 零写入复核 ----------
$prot = @(
  @{p='D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md'; h='8E1433EA23B65209'},
  @{p='D:\g20s2\docs\G20魔改知识档案.md';                   h='0017942113058555'},
  @{p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1';    h='38AA6F43C65744B2'},
  @{p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1'; h='2C1990F8F3CE3753'},
  @{p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1';    h='F0683B94596997B2'}
)
$badH = 0
foreach($x in $prot){
  if(Test-Path -LiteralPath $x.p){
    if(-not ((Get-FileHash -LiteralPath $x.p -Algorithm SHA256).Hash.StartsWith($x.h))){ $badH++ }
  } else { $badH++ }
}
T 'S30' '5 项保护哈希仍 MATCH（生产零写入）' ($badH -eq 0) "bad=$badH"
$top = @(Get-ChildItem -LiteralPath $Prod -Force)
T 'S31' 'Production 顶层仍为 71 项' ($top.Count -eq 71) "items=$($top.Count)"
$acl = Get-Acl -LiteralPath $Prod
T 'S32' '根 ACL 仍为 8 ACE / 显式 0 / Protected=False' ($acl.Access.Count -eq 8 -and @($acl.Access|Where-Object{-not $_.IsInherited}).Count -eq 0 -and -not $acl.AccessAreAccessRulesProtected) 'acl unchanged'
$ec = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'ecloud|CloudDisk|ctyun' })
T 'S33' '云盘 0 进程（未启动/未登录）' ($ec.Count -eq 0) "now=$($ec.Count)"
$g22tasks = @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -like 'G22*' })
$expectTasks = @('G22CleanBinOnce','G22_DB_DailyBackup','G22_SPACE_MAINT','G22_V2_完整性检查','G22_V2_每周复盘','G22_V2_每日整理','G22_内存采样','G22_数据库每日备份','G22_数据库索引维护','G22_每日维护')
$nowTasks = @($g22tasks.TaskName | Sort-Object)
$diffTasks = @(Compare-Object -ReferenceObject ($expectTasks | Sort-Object) -DifferenceObject $nowTasks)
T 'S34' '未新增/未改动 G22 计划任务集合（10 条基线，逐名一致）' ($diffTasks.Count -eq 0) "count=$($nowTasks.Count) diff=$($diffTasks.Count)"

# ---------- S5 本轮脚本无破坏性动作 ----------
$badOp = @()
$checkScripts = @()
$checkScripts += (Join-Path $Root 'scripts\check.ps1')
$checkScripts += (Join-Path $Root 'scripts\selfcheck.ps1')
$checkScripts += (Join-Path $Root 'scripts\regen_sha256.ps1')
$checkScripts += (Join-Path $Root 'scripts\seal.ps1')
$frag = @('Remove' + '-Item','Move' + '-Item','Start' + '-Process','Stop' + '-Process','Set' + '-Acl','icacls' + '\s+/grant','task' + 'kill','git' + '\s+push','git' + '\s+tag')
$pat = ($frag -join '|')
foreach($s in $checkScripts){
  if(-not (Test-Path -LiteralPath $s)){ $badOp += "missing:$s"; continue }
  $c = Get-Content -LiteralPath $s -Raw
  $hits = @([regex]::Matches($c,$pat,'IgnoreCase') | ForEach-Object { $_.Value })
  if($hits.Count -gt 0){ $badOp += ("unsafe:{0}:{1}" -f (Split-Path $s -Leaf), ($hits -join '/')) }
}
T 'S35' '三个脚本不含写/破坏命令（自匹配已排除）' ($badOp.Count -eq 0) "hits=$($badOp -join ',')"

""
"SELFCHECK_SUMMARY pass=$($script:pass) fail=$($script:fail)"
if($script:fail -eq 0){ "RESULT=PASS"; "EXITCODE=0"; exit 0 } else { "RESULT=FAIL"; "EXITCODE=1"; exit 1 }
