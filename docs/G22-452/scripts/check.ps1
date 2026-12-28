# G22-452 CHECK（自检门禁）
# 只读校验：不修改生产、不启停服务、不执行 BAT、不触碰 ACL
# 用法：pwsh -NoProfile -File scripts\check.ps1 [-NoWrite]
param(
  [switch]$NoWrite,
  [string]$Root    = 'D:\G22_CENTER\07_Deploy\G22-452',
  [string]$ProdRoot= 'D:\G22_CENTER\01_Server\Production',
  [string]$Prev451 = 'D:\G22_CENTER\07_Deploy\G22-451',
  [string]$Repo    = 'D:\G22_CENTER\04_Repository\g22-ops'
)
$Git = 'C:\Program Files\Git\cmd\git.exe'
$lines = New-Object System.Collections.Generic.List[string]
$pass = 0; $fail = 0
function Assert {
  param([bool]$Cond, [string]$Name, [string]$Detail = '')
  if($Cond){ $script:pass++; $lines.Add(("{0,-6}{1,-52}{2}" -f 'PASS', $Name, $Detail)) }
  else     { $script:fail++; $lines.Add(("{0,-6}{1,-52}{2}" -f 'FAIL', $Name, $Detail)) }
}
$stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
$lines.Add('==============================================================')
$lines.Add("G22-452 CHECK  $stamp")
$lines.Add('范围：ACL 加固准备 + 云盘解绑准备 + G22-451 回执补正；只读门禁')
$lines.Add('==============================================================')

# 1 交付件
foreach($n in @('REPORT.md','GIT_RECEIPT_CORRECTION.md','ACL_FINAL_PLAN.md','ACL_PHASE_MATRIX.csv','CLOUD_UNBIND_PLAN.md','ROLLBACK.md','CHECK.log')){
  $p = Join-Path $Root $n
  Assert (Test-Path -LiteralPath $p) ('交付件存在: ' + $n) $(if(Test-Path -LiteralPath $p){'' } else {'missing'})
}
$sumP = Join-Path $Root 'SHA256SUMS.txt'
Assert (Test-Path -LiteralPath $sumP) '交付件存在: SHA256SUMS.txt'

# 2 证据
foreach($n in @('E01_git_state.txt','E02_g22451_docs_scan.txt','E03_cloud_state.txt','E04_acl_live.txt','E05_iis_sql.txt','E06_p3_targets.txt','E07_everyone_scope.txt','E08_repro_notes.txt','E09_entries.txt')){
  $p = Join-Path $Root ('evidence\' + $n)
  $ok = (Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p).Length -gt 200)
  Assert $ok ('证据存在且非空: ' + $n) $(if(Test-Path -LiteralPath $p){ (Get-Item -LiteralPath $p).Length.ToString() + ' B' } else { 'missing' })
}

# 3 矩阵
$m = @()
if(Test-Path -LiteralPath (Join-Path $Root 'ACL_PHASE_MATRIX.csv')){ $m = Import-Csv -LiteralPath (Join-Path $Root 'ACL_PHASE_MATRIX.csv') }
Assert ($m.Count -ge 30) 'ACL_PHASE_MATRIX 行数 >= 30' ('rows=' + $m.Count)
$cols = @('Phase','ID','Class','Target','Kind','CurrentACL','TargetACL','Command','Verify','PreStartGuard','Rollback','FailStop','Status')
$missing = @($cols | Where-Object { $m.Count -gt 0 -and -not ($m[0].PSObject.Properties.Name -contains $_) })
Assert ($missing.Count -eq 0) '矩阵列完整(13)' ('missing=' + ($missing -join ','))
foreach($ph in @('P1','P2','P3','P4','P5','P6','P0')){
  Assert (@($m | Where-Object { $_.Phase -eq $ph }).Count -ge 1) ('矩阵含阶段 ' + $ph) ('n=' + @($m | Where-Object { $_.Phase -eq $ph }).Count)
}
Assert (@($m | Where-Object { $_.ID -eq 'P1-01' -and $_.Command -like '*/remove:g*' }).Count -eq 1) 'P1 使用 /remove:g 去 Everyone'
Assert (@($m | Where-Object { $_.ID -eq 'P2-01' -and $_.Command -like '*/inheritance:r*' }).Count -eq 1) 'P2-01 使用 /inheritance:r 断链'
Assert (@($m | Where-Object { $_.Phase -eq 'P3' -and $_.Command -like '*youyou:(OI)(CI)M*' }).Count -ge 20) 'P3 显式授予 youyou 修改（非 AU）' ('n=' + @($m | Where-Object { $_.Phase -eq 'P3' -and $_.Command -like '*youyou:(OI)(CI)M*' }).Count)
Assert (@($m | Where-Object { $_.Command -match 'Authenticated Users' }).Count -eq 0) '矩阵命令不含 Authenticated Users 授权'
Assert (@($m | Where-Object { $_.ID -eq 'P5-01' -and $_.Command -like '*MSSQL$SQLEXPRESS*' }).Count -eq 1) 'P5 授予 SQL 服务账号'
Assert (@($m | Where-Object { $_.ID -eq 'P0-01' -and $_.Status -like 'FORBIDDEN*' }).Count -eq 1) 'P0 卷根标记 FORBIDDEN'
Assert (@($m | Where-Object { $_.ID -eq 'P6-01' -and $_.Status -like 'DEFERRED*' }).Count -eq 1) 'P6 标记 DEFERRED（裁决暂缓）'
$noRb = @($m | Where-Object { [string]::IsNullOrWhiteSpace($_.Rollback) })
$noFs = @($m | Where-Object { [string]::IsNullOrWhiteSpace($_.FailStop) })
Assert ($noRb.Count -eq 0) '每行都有回滚说明' ('空=' + $noRb.Count)
Assert ($noFs.Count -eq 0) '每行都有失败停止条件' ('空=' + $noFs.Count)
Assert (@($m | Where-Object { $_.Target -like 'D:\G22_CENTER\01_Server\Production*' }).Count -ge 25) '绝大多数对象限于 Production 之下' ('n=' + @($m | Where-Object { $_.Target -like 'D:\G22_CENTER\01_Server\Production*' }).Count)
Assert (@($m | Where-Object { $_.Target -eq 'D:\' }).Count -eq 1) 'D:\ 仅一条且为禁止项'

# 4 生产只读状态
$acl = Get-Acl -LiteralPath $ProdRoot
Assert ($acl.AreAccessRulesProtected -eq $false) 'Production 继承未被阻断(仍 False)'
$topCount = @(Get-ChildItem -LiteralPath $ProdRoot -Force).Count
Assert ($topCount -eq 71) 'Production 顶层条目数仍为 71' ('count=' + $topCount)
$e4 = Get-Content -LiteralPath (Join-Path $Root 'evidence\E04_acl_live.txt') -Encoding UTF8
$sddlLine = ($e4 | Where-Object { $_ -like 'SDDL*' } | Select-Object -First 1)
$sddlRec = if($sddlLine){ $sddlLine.Substring($sddlLine.IndexOf(':')+2).Trim() } else { '' }
Assert ($sddlRec -and $sddlRec -eq $acl.Sddl) 'Production SDDL 与采集时一致' ('identical=' + ($sddlRec -eq $acl.Sddl))
Assert (@(Get-Process -Name GameServer64,LoginServer64,Coordinator64,NpcClient -ErrorAction SilentlyContinue).Count -eq 0) '游戏进程未被本轮启动(0)'
$sql = (Get-Service 'MSSQL$SQLEXPRESS' -ErrorAction SilentlyContinue)
Assert ($sql -and $sql.Status -eq 'Running') 'SQL 服务仍 Running' ('state=' + $(if($sql){$sql.Status}else{'missing'}))

# 5 保护哈希
$prot = @(
  @{P='D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md'; H='8E1433EA'; L=751193},
  @{P='D:\g20s2\docs\G20魔改知识档案.md'; H='00179421'; L=2414466},
  @{P='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'; H='38AA6F43'; L=8786},
  @{P='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1'; H='2C1990F8'; L=9122},
  @{P='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1'; H='F0683B94'; L=2741}
)
foreach($x in $prot){
  if(-not (Test-Path -LiteralPath $x.P)){ Assert $false ('保护哈希 MATCH: ' + (Split-Path $x.P -Leaf)) 'missing'; continue }
  $h = (Get-FileHash -LiteralPath $x.P -Algorithm SHA256).Hash
  Assert ($h.StartsWith($x.H)) ('保护哈希 MATCH: ' + (Split-Path $x.P -Leaf)) ((Get-Item -LiteralPath $x.P).Length.ToString() + ' / ' + $h.Substring(0,16))
}

# 6 云盘未动
$ec = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'ecloud|CloudDisk|syncdisk' })
Assert ($ec.Count -eq 0) '云盘客户端进程为 0（未启动）' ('n=' + $ec.Count)
$dbCopy = Join-Path $Root 'work\ecloud\syncdiskRepoDB.db'
if(Test-Path -LiteralPath $dbCopy){
  $h = (Get-FileHash -LiteralPath $dbCopy -Algorithm SHA256).Hash
  Assert ($h.StartsWith('5C60CA09')) '同步库副本哈希与 E03 记录一致' $h.Substring(0,16)
} else { Assert $false '同步库副本存在' 'missing' }

# 7 G22-451 勘误
$r451 = Join-Path $Prev451 'REPORT.md'
$l451 = Join-Path $Prev451 'CHECK.log'
Assert ((Test-Path -LiteralPath $r451) -and ((Get-Content -LiteralPath $r451 -Encoding UTF8 -Raw) -match '勘误（G22-452）')) 'G22-451 REPORT 含勘误段'
Assert ((Test-Path -LiteralPath $l451) -and ((Get-Content -LiteralPath $l451 -Encoding UTF8 -Raw) -match 'RECEIPT CORRECTION \(G22-452\)')) 'G22-451 CHECK.log 含回执勘误段'
Assert ((Get-Content -LiteralPath $r451 -Encoding UTF8 -Raw) -match 'g22-452-final') 'G22-451 REPORT 指向 tag 锚点'
$erratum = Join-Path $Root 'work\g22451_erratum_hashes.csv'
Assert (Test-Path -LiteralPath $erratum) '勘误前后哈希记录存在'
if(Test-Path -LiteralPath $erratum){
  $rec = Get-Content -LiteralPath $erratum -Encoding UTF8
  $rep = ($rec | Where-Object { $_ -like 'REPORT.md*' })
  $log = ($rec | Where-Object { $_ -like 'CHECK.log*' })
  $repPre = if($rep){ ($rep -split '\|')[1] } else { '' }
  $repPreLen = if($rep){ [int]($rep -split '\|')[0..0][0] } else { 0 }
  Assert ($repPre -eq 'E509E9D115E139D96E5FCDF8ACD055C4BC5AF670BE2B4976C3CA2FC438076B1F') '勘误记录: REPORT 原哈希可核对' $repPre.Substring(0,16)
  $bytes = [IO.File]::ReadAllBytes($r451)
  Assert ($bytes.Length -gt $repPreLen) 'REPORT 已追加（长度增长）' ($bytes.Length.ToString() + ' > ' + $repPreLen)
  Assert ($log -ne $null) '勘误记录: CHECK.log 行存在'
}
# G22-451 SHA256SUMS 仍可复核
$s451 = Join-Path $Prev451 'SHA256SUMS.txt'
if(Test-Path -LiteralPath $s451){
  $items = @(Get-Content -LiteralPath $s451 -Encoding UTF8 | Where-Object { $_ -and -not $_.StartsWith('#') })
  Assert ($items.Count -eq 21) 'G22-451 SHA256SUMS 条数=21（重算后）' ('n=' + $items.Count)
  $bad = New-Object System.Collections.Generic.List[string]
  foreach($line in $items){
    $h = $line.Substring(0,64); $rel = $line.Substring(66).Trim()
    $fp = Join-Path $Prev451 $rel
    if(-not (Test-Path -LiteralPath $fp)){ $bad.Add($rel + '(missing)'); continue }
    if((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -ne $h){ $bad.Add($rel) }
  }
  Assert ($bad.Count -eq 0) 'G22-451 SHA256SUMS 逐项 MATCH' ('bad=' + ($bad -join ';'))
}

# 8 文档口径
$rep = Get-Content -LiteralPath (Join-Path $Root 'REPORT.md') -Encoding UTF8 -Raw
Assert ($rep -match 'G22-452') 'REPORT 含任务号 G22-452'
Assert ($rep -match '未执行') 'REPORT 明示云盘解绑未执行'
Assert ($rep -match '只准备') 'REPORT 明示本轮只做准备'
Assert ($rep -match 'g22-452-final') 'REPORT 使用 tag 锚点而非写死 sha'
$corr = Get-Content -LiteralPath (Join-Path $Root 'GIT_RECEIPT_CORRECTION.md') -Encoding UTF8 -Raw
Assert ($corr -match '历史检查结果' -and $corr -match '最终结果') '勘误文档区分历史/最终结果'
Assert ($corr -match '未伪造') '勘误文档含未伪造声明'
$cloud = Get-Content -LiteralPath (Join-Path $Root 'CLOUD_UNBIND_PLAN.md') -Encoding UTF8 -Raw
Assert ($cloud -match '保留本地文件' -and $cloud -match '不勾选') '解绑方案写明保留本地/拒绝删云端'
Assert ($cloud -match '3350448' -and $cloud -match 'syncStatus=0') '解绑方案含实测绑定状态'

# 9 Git 本地一致（tag 校验由 selfcheck 做）
$head = (& $Git -C $Repo rev-parse HEAD 2>&1).Trim()
$om   = (& $Git -C $Repo rev-parse origin/main 2>&1).Trim()
Assert ($head -eq $om) 'HEAD = origin/main（本地引用）' ($head.Substring(0,7) + ' vs ' + $om.Substring(0,7))

$lines.Add('--------------------------------------------------------------')
$lines.Add(('RESULT  PASS={0}  FAIL={1}  exit={2}' -f $pass,$fail,$(if($fail -eq 0){0}else{1})))
$lines.Add('--------------------------------------------------------------')

$logPath = Join-Path $Root 'CHECK.log'
if(-not $NoWrite){ Set-Content -LiteralPath $logPath -Value $lines -Encoding UTF8 }
$lines | ForEach-Object { $_ }
exit $(if($fail -eq 0){0}else{1})
