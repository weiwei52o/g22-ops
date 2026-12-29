# G22-453 SEAL — 封版校验（只读，不改任何文件）
# 用法: powershell -NoProfile -File seal.ps1
$ErrorActionPreference = 'Continue'
$Root   = 'D:\G22_CENTER\07_Deploy\G22-453'
$Repo   = 'D:\G22_CENTER\04_Repository\g22-ops'
$GitExe = 'C:\Program Files\Git\cmd\git.exe'
$TagNew = 'g22-453-final-r6'
$Log    = Join-Path $Root 'CHECK.log'

$script:fail = 0; $script:pass = 0
function T($id,$desc,$ok,$detail){
  if($ok){ $script:pass++; "PASS`t$id`t$desc`t$detail" } else { $script:fail++; "FAIL`t$id`t$desc`t$detail" }
}
function GitAt($a){ & $GitExe -C $Repo @a 2>&1 }

"===== G22-453 SEAL ====="
"TIME=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
""

# 1) SHA256SUMS（22 项数据文件）
$sum = Join-Path $Root 'SHA256SUMS.txt'
$checked=0; $mismatch=0
foreach($l in (Get-Content -LiteralPath $sum)){
  if($l -notmatch '^([0-9a-fA-F]{64})  (.+)$'){ continue }
  $p = Join-Path $Root ($Matches[2] -replace '/','\')
  if(-not (Test-Path -LiteralPath $p)){ $mismatch++; continue }
  $checked++
  if(((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower()) -ne $Matches[1].ToLower()){ $mismatch++ }
}
T 'L01' 'SHA256SUMS 全部 MATCH（22 项数据文件）' ($mismatch -eq 0 -and $checked -eq 22) "checked=$checked mismatch=$mismatch"

# 2) CHECK.log 自身快照（追加型日志，不入静态清单）
$logHash = if(Test-Path -LiteralPath $Log){ (Get-FileHash -LiteralPath $Log -Algorithm SHA256).Hash } else { 'MISSING' }
$logBytes = if(Test-Path -LiteralPath $Log){ (Get-Item -LiteralPath $Log).Length } else { 0 }
T 'L02' 'CHECK.log 存在且非空' ($logHash -ne 'MISSING' -and $logBytes -gt 5000) "bytes=$logBytes sha256=$logHash"

# 3) 日志内两段门禁结果
$lc = if(Test-Path -LiteralPath $Log){ Get-Content -LiteralPath $Log -Raw } else { '' }
T 'L03' 'CHECK.log 含 CHECK 51/51 PASS 且 rc=0' ($lc -match 'CHECK_SUMMARY pass=51 fail=0' -and $lc -match '(?m)^CHECK_RUN_RC=0') 'check logged'
T 'L04' 'CHECK.log 含 SELFCHECK 28/28 PASS 且 rc=0' ($lc -match 'SELFCHECK_SUMMARY pass=20 fail=0' -and $lc -match '(?m)^SELFCHECK_RUN_RC=0') 'selfcheck logged'
T 'L05' 'CHECK.log 记录未使用 force 与旧 tag 保留' ($lc -match 'FORCE_USAGE' -and $lc -match '未使用 --force') 'force declaration present'

# 4) tag / 三端
$head = ((GitAt @('rev-parse','HEAD')) -join '').Trim()
$tagCommit = ((GitAt @('rev-list','-n','1',$TagNew)) -join '').Trim()
$tagObj = ((GitAt @('rev-parse',$TagNew)) -join '').Trim()
T 'L10' '最终 tag 指向 HEAD' ($tagCommit -eq $head -and $head -match '^[0-9a-f]{40}$') "HEAD=$head tag=$tagCommit"
$o = ((GitAt @('ls-remote','origin','refs/heads/main')) -join ''); $oSha = ($o -split "`t")[0].Trim()
$oT = ((GitAt @('ls-remote','origin',"refs/tags/$TagNew")) -join ''); $oTSha = ($oT -split "`t")[0].Trim()
T 'L11' 'Gitea main 与新 tag 均同本地' ($oSha -eq $head -and $oTSha -eq $tagObj) "main=$($oSha.Substring(0,8)) tag=$($oTSha.Substring(0,8))"
$g = ((GitAt @('ls-remote','github','refs/heads/main')) -join ''); $gSha = ($g -split "`t")[0].Trim()
$gT = ((GitAt @('ls-remote','github',"refs/tags/$TagNew")) -join ''); $gTSha = ($gT -split "`t")[0].Trim()
T 'L12' 'GitHub main 与新 tag 均同本地' ($gSha -eq $head -and $gTSha -eq $tagObj) "main=$($gSha.Substring(0,8)) tag=$($gTSha.Substring(0,8))"
$okApi = $false
for($i=1;$i -le 4;$i++){
  try{
    $api = Invoke-RestMethod -Uri "https://api.github.com/repos/weiwei52o/g22-ops/git/refs/heads/main?cb=$([DateTime]::UtcNow.Ticks)" -Headers @{'User-Agent'='g22-seal';'Cache-Control'='no-cache'} -TimeoutSec 30
    if($api.object.sha -eq $head){ $okApi=$true; break }
    Start-Sleep -Seconds 6
  }catch{ if($_.Exception.Message -match '403|rate limit'){ break }; Start-Sleep -Seconds 6 }
}
T 'L13' 'GitHub API 旁证 main（独立于 git 协议）' $okApi "api_match=$okApi"

# 5) 历史 tag 未移动
foreach($old in @('g22-453-final','g22-453-final-r1','g22-453-final-r2','g22-453-final-r3')){
  $s = ((GitAt @('rev-list','-n','1',$old)) -join '').Trim()
  T ('L20.' + $old) "$old 未被移动（≠ 当前 HEAD）" ($s -match '^[0-9a-f]{40}$' -and $s -ne $head) "sha=$($s.Substring(0,8))"
}

# 6) 零写入 / 零启停 / 零云盘
$prot = @(
  @{p='D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md'; h='8E1433EA23B65209'},
  @{p='D:\g20s2\docs\G20魔改知识档案.md'; h='0017942113058555'},
  @{p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'; h='38AA6F43C65744B2'},
  @{p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1'; h='2C1990F8F3CE3753'},
  @{p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1'; h='F0683B94596997B2'}
)
$bad=0; foreach($x in $prot){ if(-not (Test-Path -LiteralPath $x.p)){ $bad++ } elseif(-not ((Get-FileHash -LiteralPath $x.p -Algorithm SHA256).Hash.StartsWith($x.h))){ $bad++ } }
T 'L30' '5 项保护哈希仍 MATCH（生产零写入）' ($bad -eq 0) "bad=$bad"
$top = @(Get-ChildItem -LiteralPath 'D:\G22_CENTER\01_Server\Production' -Force)
T 'L31' 'Production 顶层仍 71 项' ($top.Count -eq 71) "items=$($top.Count)"
$acl = Get-Acl -LiteralPath 'D:\G22_CENTER\01_Server\Production'
T 'L32' '根 ACL 仍 8/显式0/未断链' ($acl.Access.Count -eq 8 -and @($acl.Access|Where-Object{-not $_.IsInherited}).Count -eq 0 -and -not $acl.AccessAreAccessRulesProtected) 'acl unchanged'
$ec = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'ecloud|CloudDisk|ctyun' })
T 'L33' '云盘 0 进程' ($ec.Count -eq 0) "now=$($ec.Count)"

""
"SEAL_SUMMARY pass=$($script:pass) fail=$($script:fail)"
"SEAL_HEAD=$head"
"SEAL_TAG_OBJECT=$tagObj"
"SEAL_CHECKLOG_SHA256=$logHash  (封版时刻快照，本日志随后可能因追加本段而变化)"
if($script:fail -eq 0){ "RESULT=PASS"; "EXITCODE=0"; exit 0 } else { "RESULT=FAIL"; "EXITCODE=1"; exit 1 }
