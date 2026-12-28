# G22-452R-2 check.ps1 —— 三处口径修正 + 归档断言（只读）
param([switch]$NoLog)
$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent $PSScriptRoot
$P452 = 'D:\G22_CENTER\07_Deploy\G22-452'
$Repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$Git  = 'C:\Program Files\Git\cmd\git.exe'
$ProdRoot = 'D:\G22_CENTER\01_Server\Production'
$log  = Join-Path $Root 'CHECK.log'

$R = New-Object System.Collections.Generic.List[object]
function Add-Result([string]$n,[bool]$ok,[string]$d){ $R.Add([pscustomobject]@{ Name=$n; Ok=$ok; Detail=$d }) }
function Get-Text([string]$p){ if(Test-Path -LiteralPath $p){ return [IO.File]::ReadAllText($p,[Text.Encoding]::UTF8) } else { return '' } }
function Has([string]$t,[string]$n){ return $t.Contains($n) }
function Sha([string]$p){ return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }

$rep = Get-Text (Join-Path $Root 'REPORT.md')
$cor = Get-Text (Join-Path $Root 'DOCUMENT_CORRECTIONS.md')
$rbk = Get-Text (Join-Path $Root 'ROLLBACK.md')
$r452  = Get-Text (Join-Path $P452 'REPORT.md')
$grc   = Get-Text (Join-Path $P452 'GIT_RECEIPT_CORRECTION.md')
$cb    = Get-Text (Join-Path $P452 'CLOUD_UNBIND_PLAN.md')
$sm452 = Get-Text (Join-Path $P452 'SHA256SUMS.txt')
$ck452 = Get-Text (Join-Path $P452 'CHECK.log')

# 1 交付件
foreach($f in @('REPORT.md','DOCUMENT_CORRECTIONS.md','ROLLBACK.md','SHA256SUMS.txt',
  'evidence\E01_git_chain.txt','evidence\E02_remote_lsremote.txt','evidence\E03_github_api.txt','evidence\E04_corrections.txt',
  'scripts\check.ps1','scripts\selfcheck.ps1','scripts\verify_posttag.ps1','scripts\regen_sha256.ps1',
  'work\before\REPORT.md','work\before\GIT_RECEIPT_CORRECTION.md','work\before\CLOUD_UNBIND_PLAN.md')){
  $p = Join-Path $Root $f
  $ok = (Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p).Length -gt 200)
  Add-Result "交付件存在且>200B: $f" $ok $(if($ok){"$((Get-Item -LiteralPath $p).Length) B"}else{"MISSING/过小"})
}

# 2 修正一：REPORT §9 force 分段
Add-Result "452 REPORT §9 已分段表述 force（历史 vs 补正）" (Has $r452 'force 使用情况必须分段表述') ''
Add-Result "452 REPORT 明写 G22-452 历史确曾 tag -f + push --force" ((Has $r452 '曾对 `g22-452-final` 使用 `git tag -f` + `git push --force`')) ''
Add-Result "452 REPORT 明写历史记录不删除、不淡化" (Has $r452 '本条不删除、不淡化') ''
Add-Result "452 REPORT 明写补正过程未使用 force、未移动既有 tag" ((Has $r452 '**未使用 `force`**') -and (Has $r452 '未移动或覆盖任何既有 tag')) ''
Add-Result "452 REPORT 澄清 git add -f 与 force push 无关" (Has $r452 '与 force push 无关') ''
Add-Result "452 REPORT 仍保留旧 tag 前移的历史登记（未被抹掉）" (Has $r452 '该 tag 曾在 C1→C2 之间被 `tag -f` + `push --force` 前移') ''

# 3 修正二：GIT_RECEIPT_CORRECTION §6
Add-Result "452 GRC 已删除「tag 可由 git tag -f 前移并双推」" (-not (Has $grc 'tag 可由 `git tag -f` 前移并双推')) ''
Add-Result "452 GRC 规「已有 tag 不移动、不覆盖」" (Has $grc '已有 tag 不移动、不覆盖') ''
Add-Result "452 GRC 规「只创建新的版本 tag」" (Has $grc '只创建新的版本 tag') ''
Add-Result "452 GRC 规「回退用 git revert」" (Has $grc '普通 `git revert <sha>`') ''
Add-Result "452 GRC 禁 reset --hard / tag -f / push --force" ((Has $grc '禁止 `git reset --hard`、`git tag -f`、`git push --force`')) ''

# 4 修正三：CLOUD §7
Add-Result "452 CLOUD §7 已改为「不承诺无需回滚」" (Has $cb '不承诺"无需回滚"') ''
Add-Result "452 CLOUD §7 标注未经实测 NOT TESTED" ((Has $cb '未经实测') -and (Has $cb '`NOT TESTED`')) ''
Add-Result "452 CLOUD §7 有「触发即停 + 保留现场 + 上报」" ((Has $cb '**触发即停**') -and (Has $cb '保留现场') -and (Has $cb '上报')) ''
Add-Result "452 CLOUD §7 有「不得自行重新绑定/开同步」" ((Has $cb '不得**自行重新绑定同步') -or (Has $cb '**不得**自行重新绑定同步')) ''
Add-Result "452 CLOUD 已删除旧绝对化「解绑本身**无需回滚**（本地文件不受影响）」" (-not (Has $cb '解绑本身**无需回滚**')) ''

# 5 全文无互斥：452 目录内不得出现可执行指引
$bad = New-Object System.Collections.Generic.List[string]
foreach($f in (Get-ChildItem -LiteralPath $P452 -Recurse -File | Where-Object { $_.Extension -in '.md','.txt' })){
  $t = [IO.File]::ReadAllText($f.FullName,[Text.Encoding]::UTF8)
  if($t.Contains('tag 可由 `git tag -f` 前移')){ $bad.Add($f.Name + ':可执行tag -f指引') }
  if($t.Contains('解绑本身**无需回滚**')){ $bad.Add($f.Name + ':绝对化无需回滚') }
  if($t.Contains('未使用 `force`、未改写既有提交历史')){ $bad.Add($f.Name + ':笼统未使用force') }
}
Add-Result "452 全文无互斥/可执行 force 指引" ($bad.Count -eq 0) ($bad -join '; ')

# 6 清单与检查记录
Add-Result "452 CHECK.log 含 G22-452R-2 纠正段" (Has $ck452 'G22-452R-2') ''
Add-Result "452 SHA256SUMS 收录 REPORT 新哈希 3D92EF5C" (Has $sm452 '3D92EF5CB2314C073A544286404B13D7839A7D4F88CEFA6BFBDEA961DF23E759') ''
Add-Result "452 SHA256SUMS 收录 GRC 新哈希 B7BB7C90" (Has $sm452 'B7BB7C901099487FFA8FE34E01D8008A35148C39BF91FC58428DAA6A465B9421') ''
Add-Result "452 SHA256SUMS 收录 CLOUD 新哈希 A5ABDB09" (Has $sm452 'A5ABDB09AE8E2D5093C4D10282844A4C89CBDCDC9A8600DE41CCC9F1E37A170D') ''

# 7 452R-2 自身文档
Add-Result "452R-2 REPORT 含四提交链（C1/C2/R1/R2）" ((Has $rep '43e083c53011b2b054ff0e5675eb33b02979fc23') -and (Has $rep 'ed2b067183ccf69538bfb55b0adf412f5bafc2f7') -and (Has $rep '99264b73b9d666a16d9a60faf004662c9fee00b5')) ''
Add-Result "452R-2 REPORT 声明 POST-TAG VERIFY PASS" (Has $rep 'POST-TAG VERIFY PASS') ''
Add-Result "452R-2 REPORT 声明新 tag g22-452-final-r2" (Has $rep 'g22-452-final-r2') ''
Add-Result "452R-2 DOC_CORRECTIONS 记录三对前后哈希" ((Has $cor '93A65936') -and (Has $cor '3D92EF5C') -and (Has $cor 'A7808208') -and (Has $cor 'B7BB7C90') -and (Has $cor 'A2B081F1') -and (Has $cor 'A5ABDB09')) ''
Add-Result "452R-2 ROLLBACK 只允许 revert + 新版本 tag" ((Has $rbk 'git revert') -and (Has $rbk '新建版本 tag')) ''
Add-Result "452R-2 ROLLBACK 禁止 reset --hard / tag -f / force" ((Has $rbk '禁止** `git reset --hard`') -or (Has $rbk '`git reset --hard`（会丢提交')) ''

# 8 清单逐项
$sumPath = Join-Path $Root 'SHA256SUMS.txt'
$badS = New-Object System.Collections.Generic.List[string]; $cnt = 0
foreach($line in (Get-Content -LiteralPath $sumPath -Encoding UTF8)){
  if(-not $line -or $line.StartsWith('#')){ continue }
  $cnt++; $h = $line.Substring(0,64); $rel = $line.Substring(66); $p = Join-Path $Root $rel
  if(-not (Test-Path -LiteralPath $p)){ $badS.Add("缺失:$rel"); continue }
  if((Sha $p) -ne $h){ $badS.Add("哈希不符:$rel") }
}
Add-Result "SHA256SUMS 逐项 MATCH（$cnt 条）" (($badS.Count -eq 0) -and ($cnt -ge 10)) ($badS -join '; ')

# 9 Git 现状
$head = (& $Git -C $Repo rev-parse HEAD).Trim()
$om = (& $Git -C $Repo ls-remote origin refs/heads/main).Split("`t")[0]
$gm = (& $Git -C $Repo -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 ls-remote github refs/heads/main).Split("`t")[0]
Add-Result "HEAD = origin/main" ($head -eq $om) "HEAD=$head origin=$om"
Add-Result "HEAD = github/main" ($head -eq $gm) "HEAD=$head github=$gm"
$t0 = (& $Git -C $Repo rev-parse 'g22-452-final^{commit}').Trim()
$t1 = (& $Git -C $Repo rev-parse 'g22-452-final-r1^{commit}').Trim()
Add-Result "旧 tag g22-452-final 未移动 = ed2b067" ($t0 -eq 'ed2b067183ccf69538bfb55b0adf412f5bafc2f7') "tag=$t0"
Add-Result "旧 tag g22-452-final-r1 未移动 = 99264b7" ($t1 -eq '99264b73b9d666a16d9a60faf004662c9fee00b5') "tag=$t1"

# 10 生产只读态
Add-Result "Production 顶层仍 71" (@(Get-ChildItem -LiteralPath $ProdRoot -Force).Count -eq 71) ''
$acl = Get-Acl -LiteralPath $ProdRoot
$inh = @($acl.Access | Where-Object { -not $_.IsInherited }).Count
Add-Result "Production 根仍继承态（显式 ACE=0、总 8）" (($acl.AreAccessRulesProtected -eq $false) -and ($inh -eq 0) -and ($acl.Access.Count -eq 8)) "protected=$($acl.AreAccessRulesProtected) explicit=$inh total=$($acl.Access.Count)"
foreach($a in @(@('GameServer64_ch1','Log'),@('GameServer64_ch1','cache'),@('GameServer64_house','Log'),@('LoginServer64','Log'))){
  $x = @((Get-Acl -LiteralPath (Join-Path (Join-Path $ProdRoot $a[0]) $a[1])).Access | Where-Object { -not $_.IsInherited }).Count
  Add-Result ("ACL 抽样未变: $($a[0])\$($a[1])") ($x -eq 0) "explicit=$x"
}
foreach($pair in @(@('server新商城.part01.rar',3221225472),@('server新商城.part02.rar',3221225472),@('server新商城.part03.rar',2468225796))){
  $p = "D:\G22_ORIGINAL_ARCHIVE\Server\" + $pair[0]
  Add-Result ("RAR 母本不变: " + $pair[0]) ((Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p).Length -eq $pair[1])) "$($pair[1]) B"
}
$guard = @(
  @('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md',751193,'8E1433EA'),
  @('D:\g20s2\docs\G20魔改知识档案.md',2414466,'00179421'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1',8786,'38AA6F43'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1',9122,'2C1990F8'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1',2741,'F0683B94')
)
foreach($g in $guard){
  $ok = (Test-Path -LiteralPath $g[0]) -and ((Get-Item -LiteralPath $g[0]).Length -eq $g[1]) -and ((Sha $g[0]).StartsWith($g[2]))
  Add-Result ("保护文件 MATCH: " + (Split-Path $g[0] -Leaf)) $ok ''
}
Add-Result "G22-449 recovered 目录未触碰" (Test-Path -LiteralPath 'D:\G22_ARCHIVE_STAGING\G22-449\recovered') ''

# 11 云盘零操作
Add-Result "云盘客户端 0 进程" (@(Get-Process | Where-Object { $_.ProcessName -like 'ecloud*' }).Count -eq 0) ''
Add-Result "云盘同步库哈希未变" ((Sha 'C:\Users\youyou\AppData\Roaming\ecloud\syncdiskDatabase\syncdiskRepoDB.db') -eq '5C60CA09F3184D530133E17F3C152DB84E0B0EE53E0198522DD8DA4BE85C00DD') ''

# 输出
$pass = @($R | Where-Object { $_.Ok }).Count
$fail = @($R | Where-Object { -not $_.Ok }).Count
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('')
[void]$sb.AppendLine('==============================================================')
[void]$sb.AppendLine("G22-452R-2 CHECK  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  HEAD=$head  cwd=$Root")
[void]$sb.AppendLine('==============================================================')
foreach($r in $R){
  $m = if($r.Ok){'PASS'}else{'FAIL'}
  [void]$sb.AppendLine(("{0,-5} {1,-66} {2}" -f $m,$r.Name,$r.Detail))
}
[void]$sb.AppendLine('--------------------------------------------------------------')
[void]$sb.AppendLine("RESULT  PASS=$pass  FAIL=$fail  exit=$(if($fail -eq 0){0}else{1})")
[void]$sb.AppendLine('--------------------------------------------------------------')
$text = $sb.ToString()
Write-Host $text
if(-not $NoLog){ [IO.File]::AppendAllText($log,$text,(New-Object System.Text.UTF8Encoding($false))) }
if($fail -eq 0){ exit 0 } else { exit 1 }
