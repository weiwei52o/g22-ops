# G22-452 SELFCHECK（独立反查门禁）
# 与 check.ps1 互补：重算哈希、反算矩阵、复算勘误前缀哈希、比对入仓副本、核验三端与 tag
# 只读：不写生产、不启停服务；仅在 -WriteLog 时向本任务 CHECK.log 追加结果段
param(
  [switch]$WriteLog,
  [string]$Root    = 'D:\G22_CENTER\07_Deploy\G22-452',
  [string]$ProdRoot= 'D:\G22_CENTER\01_Server\Production',
  [string]$Prev451 = 'D:\G22_CENTER\07_Deploy\G22-451',
  [string]$Repo    = 'D:\G22_CENTER\04_Repository\g22-ops',
  [string]$Tag     = 'g22-452-final'
)
$Git = 'C:\Program Files\Git\cmd\git.exe'
$lines = New-Object System.Collections.Generic.List[string]
$pass = 0; $fail = 0
function Assert {
  param([bool]$Cond, [string]$Name, [string]$Detail = '')
  if($Cond){ $script:pass++; $lines.Add(("{0,-6}{1,-52}{2}" -f 'PASS', $Name, $Detail)) }
  else     { $script:fail++; $lines.Add(("{0,-6}{1,-52}{2}" -f 'FAIL', $Name, $Detail)) }
}
$lines.Add('')
$lines.Add('==============================================================')
$lines.Add(('G22-452 SELFCHECK  ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')))
$lines.Add('==============================================================')

# 1 SHA256SUMS 全量重算
$sumP = Join-Path $Root 'SHA256SUMS.txt'
$items = @(Get-Content -LiteralPath $sumP -Encoding UTF8 | Where-Object { $_ -and -not $_.StartsWith('#') })
$bad = New-Object System.Collections.Generic.List[string]
foreach($line in $items){
  $h = $line.Substring(0,64); $rel = $line.Substring(66).Trim()
  $fp = Join-Path $Root $rel
  if(-not (Test-Path -LiteralPath $fp)){ $bad.Add($rel + '(missing)'); continue }
  if((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -ne $h){ $bad.Add($rel) }
}
Assert (($bad.Count -eq 0) -and ($items.Count -ge 20)) 'SHA256SUMS 逐项 MATCH' ('checked=' + $items.Count + ' bad=' + ($bad -join ';'))

# 2 矩阵反算：P3 行数必须等于 E06 中除 publish 外的全部目录（含 Redis）
$m = @(Import-Csv -LiteralPath (Join-Path $Root 'ACL_PHASE_MATRIX.csv'))
$p3Rows = @($m | Where-Object { $_.Phase -eq 'P3' })
$e6 = Get-Content -LiteralPath (Join-Path $Root 'evidence\E06_p3_targets.txt') -Encoding UTF8
$start = $false; $targets = @()
foreach($l in $e6){
  if($l -match '^## 供矩阵生成使用的原始行'){ $start = $true; continue }
  if(-not $start -or $l -match '^\s*$' -or $l -match '^#'){ continue }
  $targets += ($l -split '\|')[0]
}
$expect = @($targets | Where-Object { $_ -ne 'publish' }).Count   # Redis 计入 P3
Assert ($p3Rows.Count -eq $expect) 'P3 行数与 E06 实测目录一致' ($p3Rows.Count.ToString() + ' vs ' + $expect)
$p1 = @($m | Where-Object { $_.Phase -eq 'P1' })
Assert ($p1.Count -eq 3) 'P1 对象=3（ch1\data + 2 个 _bak 归档）' ('n=' + $p1.Count)
$p5 = @($m | Where-Object { $_.Phase -eq 'P5' })
Assert ($p5.Count -eq 3) 'P5 对象=3（_db/_db\g22/_attach）' ('n=' + $p5.Count)
$p2 = @($m | Where-Object { $_.Phase -eq 'P2' })
Assert ($p2.Count -eq 2) 'P2 对象=2（根 + 入口件集合）' ('n=' + $p2.Count)

# 3 Everyone 规模复算（G22-451 E04 CSV）
$e4d = Join-Path $Prev451 'evidence\E04_explicit_ace_dirs.csv'
$e4f = Join-Path $Prev451 'evidence\E04_explicit_ace_files.csv'
$dirs = Import-Csv -LiteralPath $e4d
$files= Import-Csv -LiteralPath $e4f
$evD = @($dirs | Where-Object { $_.Explicit -like '*Everyone*' })
$evF = @($files | Where-Object { $_.Explicit -like '*Everyone*' })
Assert ($evD.Count -eq 868) 'Everyone 显式目录=868' ('=' + $evD.Count)
Assert ($evF.Count -eq 25450) 'Everyone 显式文件=25450' ('=' + $evF.Count)
$ch1 = @($evD | Where-Object { $_.TopDir -eq 'GameServer64_ch1' })
$dataOnly = @($ch1 | Where-Object { $_.RelPath -like '.\GameServer64_ch1\data*' })
Assert ($dataOnly.Count -eq $ch1.Count) 'Everyone 全部落在 ch1\data（与 P1-01 口径一致）' ($dataOnly.Count.ToString() + ' / ' + $ch1.Count)

# 4 现场 ACL 抽样与 E06 记录一致
foreach($rel in @('_logs','GameServer64_ch1\cache\script_cache','LoginServer64\BLOG','GameServer64_house\data\db')){
  $full = Join-Path $ProdRoot $rel
  if(-not (Test-Path -LiteralPath $full)){ Assert $false ('抽样目录存在: ' + $rel) 'missing'; continue }
  $x = Get-Acl -LiteralPath $full
  $au = @($x.Access | Where-Object { $_.IdentityReference -like '*Authenticated Users*' }).Count
  Assert (($x.AreAccessRulesProtected -eq $false) -and ($au -ge 1)) ('ACL 抽样未变: ' + $rel) ('Protected=False AU=' + $au)
}

# 5 保护哈希（第 6 项基线即 MISSING，单独说明）
$prot = @(
  @{P='D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md'; H='8E1433EA'},
  @{P='D:\g20s2\docs\G20魔改知识档案.md'; H='00179421'},
  @{P='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'; H='38AA6F43'},
  @{P='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1'; H='2C1990F8'},
  @{P='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1'; H='F0683B94'}
)
foreach($x in $prot){
  $h = (Get-FileHash -LiteralPath $x.P -Algorithm SHA256).Hash
  Assert ($h.StartsWith($x.H)) ('保护哈希二次 MATCH: ' + (Split-Path $x.P -Leaf)) ''
}

# 6 勘误前缀哈希复算（零改动证明的独立复现）
$recPath = Join-Path $Root 'work\g22451_erratum_hashes.csv'
$rec = Get-Content -LiteralPath $recPath -Encoding UTF8
foreach($row in $rec){
  $f = $row -split '\|'
  $name = $f[0]; $preLen = [int]$f[1]; $preHash = $f[2]
  $fp = Join-Path $Prev451 $name
  $bytes = [IO.File]::ReadAllBytes($fp)
  if($bytes.Length -lt $preLen){ Assert $false ('前缀复算: ' + $name) 'file shorter than prefix'; continue }
  $head = New-Object byte[] $preLen
  [Array]::Copy($bytes, 0, $head, 0, $preLen)
  $ms = New-Object System.IO.MemoryStream(,$head)
  $h = ([BitConverter]::ToString(([System.Security.Cryptography.SHA256]::Create()).ComputeHash($ms))).Replace('-','')
  $ms.Dispose()
  Assert ($h -eq $preHash) ('勘误前缀零改动: ' + $name) ($preLen.ToString() + ' B 前缀哈希一致')
}

# 7 受保护/禁止对象未触碰
Assert ((Get-Acl -LiteralPath $ProdRoot).AreAccessRulesProtected -eq $false) 'Production 仍为继承态（未断链）'
Assert (@(Get-ChildItem -LiteralPath $ProdRoot -Force).Count -eq 71) 'Production 顶层仍 71'
foreach($p in @(
  'D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01.rar',
  'D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part02.rar',
  'D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part03.rar')){
  if(Test-Path -LiteralPath $p){ Assert $true ('RAR 母本存在: ' + (Split-Path $p -Leaf)) ((Get-Item -LiteralPath $p).Length.ToString() + ' B') }
  else { $lines.Add(("{0,-6}{1,-52}{2}" -f 'INFO', ('RAR 母本未在本机或路径变化: ' + (Split-Path $p -Leaf)), '')) }
}
Assert (@(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'ecloud|CloudDisk|syncdisk' }).Count -eq 0) '云盘客户端仍未运行'

# 8 入仓副本一致性（排除 CHECK.log）
$docs452 = Join-Path $Repo 'docs\G22-452'
$docs451 = Join-Path $Repo 'docs\G22-451'
function Compare-Tree {
  param([string]$Local,[string]$Remote,[string]$Label)
  if(-not (Test-Path -LiteralPath $Remote)){ Assert $false ($Label + ' 入仓目录存在') 'missing'; return }
  $badCount = 0; $cmp = 0
  foreach($f in (Get-ChildItem -LiteralPath $Local -Recurse -File | Where-Object { $_.Name -ne 'CHECK.log' })){
    $rel = $f.FullName.Substring($Local.Length).TrimStart('\')
    $dst = Join-Path $Remote $rel
    $cmp++
    if(-not (Test-Path -LiteralPath $dst)){ $badCount++; continue }
    if((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash){ $badCount++ }
  }
  Assert ($badCount -eq 0) ($Label + ' 与本地一致') ('compared=' + $cmp + ' mismatch=' + $badCount)
}
Compare-Tree $Root $docs452 'docs/G22-452'
Compare-Tree $Prev451 $docs451 'docs/G22-451'

# 9 三端 + tag
$head   = (& $Git -C $Repo rev-parse HEAD 2>&1).Trim()
$om     = (& $Git -C $Repo rev-parse origin/main 2>&1).Trim()
$gmLocal= (& $Git -C $Repo rev-parse github/main 2>&1).Trim()
Assert ($head -eq $om) 'HEAD = origin/main' ($head.Substring(0,7) + ' vs ' + $om.Substring(0,7))
$lsO = (& $Git -C $Repo ls-remote origin refs/heads/main 2>&1) -join ' '
Assert ($lsO -match ('^' + [regex]::Escape($head))) 'ls-remote origin/main = HEAD（真远端）' $lsO.Substring(0,7)
$lsG = (& $Git -C $Repo -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 ls-remote github refs/heads/main 2>&1) -join ' '
Assert ($lsG -match ('^' + [regex]::Escape($head))) 'ls-remote github/main = HEAD（真远端）' $lsG.Substring(0,7)
Assert ($gmLocal -eq $head) 'github/main 本地引用 = HEAD' $gmLocal.Substring(0,7)
$tagSha = (& $Git -C $Repo rev-parse $Tag 2>&1).Trim()
Assert ($tagSha -eq $head) ('tag ' + $Tag + ' 指向 HEAD') $tagSha.Substring(0,7)
$lsOT = (& $Git -C $Repo ls-remote origin ('refs/tags/' + $Tag) 2>&1) -join ' '
Assert ($lsOT -match ('^' + [regex]::Escape($head))) 'origin 已推送该 tag' $lsOT.Substring(0,7)
$lsGT = (& $Git -C $Repo -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 ls-remote github ('refs/tags/' + $Tag) 2>&1) -join ' '
Assert ($lsGT -match ('^' + [regex]::Escape($head))) 'github 已推送该 tag' $lsGT.Substring(0,7)

# 10 工作区（仅允许既存未跟踪冲突文件；CHECK.log 不入库差异判定）
$dirty = @(& $Git -C $Repo status --porcelain 2>&1 | Where-Object { $_ -match '\bdocs/G22-45[12]/' })
Assert ($dirty.Count -eq 0) '工作区无 docs/G22-45x 未提交改动' ('dirty=' + ($dirty -join ';'))

$lines.Add('--------------------------------------------------------------')
$lines.Add(('SELFCHECK RESULT  PASS={0}  FAIL={1}  exit={2}' -f $pass,$fail,$(if($fail -eq 0){0}else{1})))
$lines.Add('--------------------------------------------------------------')

if($WriteLog){
  $logPath = Join-Path $Root 'CHECK.log'
  [IO.File]::AppendAllLines($logPath, [string[]]$lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
  ('已追加到 ' + $logPath)
}
$lines | ForEach-Object { $_ }
exit $(if($fail -eq 0){0}else{1})
