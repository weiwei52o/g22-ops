# G22-452R-2 selfcheck.ps1 —— 独立复算（不采信 check 结论）
param([string]$TagName='g22-452-final-r3',[string]$GhIp='140.82.112.3',[switch]$NoLog,[switch]$PreTag)
$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent $PSScriptRoot
$P452 = 'D:\G22_CENTER\07_Deploy\G22-452'
$Repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$Git  = 'C:\Program Files\Git\cmd\git.exe'
$ProdRoot = 'D:\G22_CENTER\01_Server\Production'
$log  = Join-Path $Root 'CHECK.log'

$R = New-Object System.Collections.Generic.List[object]
function Add-Result([string]$n,[bool]$ok,[string]$d){ $R.Add([pscustomobject]@{ Name=$n; Ok=$ok; Detail=$d }) }
function Sha([string]$p){ return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Get-Text([string]$p){ if(Test-Path -LiteralPath $p){ return [IO.File]::ReadAllText($p,[Text.Encoding]::UTF8) } else { return '' } }

# 1 清单全量重算
$entries = @(Get-Content -LiteralPath (Join-Path $Root 'SHA256SUMS.txt') -Encoding UTF8 | Where-Object { $_ -and -not $_.StartsWith('#') })
$bad = New-Object System.Collections.Generic.List[string]
foreach($line in $entries){
  $h=$line.Substring(0,64); $rel=$line.Substring(66); $p=Join-Path $Root $rel
  if(-not (Test-Path -LiteralPath $p)){ $bad.Add("缺失:$rel"); continue }
  if((Sha $p) -ne $h){ $bad.Add("哈希不符:$rel") }
}
Add-Result "SHA256SUMS 全量重算 MATCH（$($entries.Count) 条）" ($bad.Count -eq 0) ($bad -join '; ')

# 2 docs 镜像逐项
$docs = Join-Path $Repo 'docs\G22-452R-2'
$mism = New-Object System.Collections.Generic.List[string]; $cmp=0
foreach($line in $entries){
  $rel=$line.Substring(66); $p=Join-Path $Root $rel; $q=Join-Path $docs $rel; $cmp++
  if(-not (Test-Path -LiteralPath $q)){ $mism.Add("缺镜像:$rel"); continue }
  if((Sha $q) -ne (Sha $p)){ $mism.Add("不一致:$rel") }
}
Add-Result "docs/G22-452R-2 与本地逐项一致（$cmp 项）" ($mism.Count -eq 0) ($mism -join '; ')

# 3 三份文档改前/改后哈希独立复算
$cor = Get-Text (Join-Path $Root 'DOCUMENT_CORRECTIONS.md')
$pairs = @(
  @('REPORT.md','3D92EF5CB2314C073A544286404B13D7839A7D4F88CEFA6BFBDEA961DF23E759','93A65936F9EED8D9E8816F2B6BC07D74D4551840532EA3B05243D79BD07F2C29'),
  @('GIT_RECEIPT_CORRECTION.md','B7BB7C901099487FFA8FE34E01D8008A35148C39BF91FC58428DAA6A465B9421','A78082087A015D05A4063C7A7CDE35D536B845DB2C3677B8084688354F545F13'),
  @('CLOUD_UNBIND_PLAN.md','A5ABDB09AE8E2D5093C4D10282844A4C89CBDCDC9A8600DE41CCC9F1E37A170D','A2B081F12142C789EBF6E35A38E5D41F14356FF67ABC258CAB55DDA8D295B70C')
)
foreach($t in $pairs){
  $after = Sha (Join-Path $P452 $t[0]); $before = Sha (Join-Path (Join-Path $Root 'work\before') $t[0])
  $ok = ($after -eq $t[1]) -and ($before -eq $t[2]) -and $cor.Contains($t[1]) -and $cor.Contains($t[2])
  Add-Result ("改前/改后哈希独立复算: " + $t[0]) $ok "after=$($after.Substring(0,8))… before=$($before.Substring(0,8))…"
}
# 3b 改前哈希应等于上一轮登记的改后值（交叉验证未被中间污染）
Add-Result "交叉验证：REPORT 改前 = 452R 登记改后 93A65936" ((Sha (Join-Path (Join-Path $Root 'work\before') 'REPORT.md')) -eq '93A65936F9EED8D9E8816F2B6BC07D74D4551840532EA3B05243D79BD07F2C29') ''
Add-Result "交叉验证：CLOUD 改前 = 452R 登记改后 A2B081F1" ((Sha (Join-Path (Join-Path $Root 'work\before') 'CLOUD_UNBIND_PLAN.md')) -eq 'A2B081F12142C789EBF6E35A38E5D41F14356FF67ABC258CAB55DDA8D295B70C') ''

# 4 452 清单收录新哈希
$sm452 = Get-Text (Join-Path $P452 'SHA256SUMS.txt')
$ok452 = $true; foreach($t in $pairs){ if(-not $sm452.Contains($t[1])){ $ok452=$false } }
Add-Result "452 SHA256SUMS 已收录三份新哈希" $ok452 ''

# 5 提交链事实
$diff = ((& $Git -C $Repo diff --name-only 43e083c ed2b067) -join ',')
Add-Result "C1→C2 差异仅 docs/G22-452/CHECK.log" ($diff.Trim() -eq 'docs/G22-452/CHECK.log') "diff=$diff"
$r1diff = ((& $Git -C $Repo diff --name-only ed2b067 99264b7) -join ',')
Add-Result "C2→R1 差异仅 G22-452 文档与 G22-452R 交付" (($r1diff -match 'docs/G22-452') -and ($r1diff -match 'docs/G22-452R') -and (-not ($r1diff -match 'Production'))) "files=$(@($r1diff -split ',').Count)"

# 6 tag 现状
$t0 = (& $Git -C $Repo rev-parse 'g22-452-final^{commit}').Trim()
$t1 = (& $Git -C $Repo rev-parse 'g22-452-final-r1^{commit}').Trim()
$head = (& $Git -C $Repo rev-parse HEAD).Trim()
Add-Result "旧 tag g22-452-final 未被覆盖 = ed2b067" ($t0 -eq 'ed2b067183ccf69538bfb55b0adf412f5bafc2f7') "tag=$t0"
Add-Result "旧 tag g22-452-final-r1 未被覆盖 = 99264b7" ($t1 -eq '99264b73b9d666a16d9a60faf004662c9fee00b5') "tag=$t1"
$t2 = ''; try { $t2 = (& $Git -C $Repo rev-parse -q --verify "$TagName^{commit}").Trim() } catch { $t2 = '' }
if($PreTag){
  Add-Result "PRE-TAG：$TagName 尚未创建" ([string]::IsNullOrEmpty($t2)) "r2='$t2'"
} else {
  Add-Result "新 tag $TagName = HEAD" (($t2 -ne '') -and ($t2 -eq $head)) "r2=$t2 HEAD=$head"
}

# 7 远端
$om = (& $Git -C $Repo ls-remote origin refs/heads/main).Split("`t")[0]
$gm = (& $Git -C $Repo -c http.version=HTTP/1.1 -c ("http.curloptResolve=github.com:443:" + $GhIp) ls-remote github refs/heads/main).Split("`t")[0]
if($PreTag){
  Add-Result "PRE-TAG：HEAD = origin/main" ($head -eq $om) "HEAD=$head origin=$om"
  Add-Result "PRE-TAG：HEAD = github/main" ($head -eq $gm) "HEAD=$head github=$gm"
} else {
  $ot = (& $Git -C $Repo ls-remote origin "refs/tags/$TagName").Split("`t")[0]
  $gt = (& $Git -C $Repo -c http.version=HTTP/1.1 -c ("http.curloptResolve=github.com:443:" + $GhIp) ls-remote github "refs/tags/$TagName").Split("`t")[0]
  Add-Result "三端 main 一致" (($head -eq $om) -and ($head -eq $gm)) "HEAD=$head origin=$om github=$gm"
  Add-Result "双端 tag r2 = HEAD" (($ot -eq $head) -and ($gt -eq $head)) "origin=$ot github=$gt"
}

# 8 生产只读态
Add-Result "Production 顶层仍 71" (@(Get-ChildItem -LiteralPath $ProdRoot -Force).Count -eq 71) ''
$acl = Get-Acl -LiteralPath $ProdRoot
Add-Result "Production 根未断链（显式 ACE=0、总 8、Protected=False）" ((@($acl.Access | Where-Object { -not $_.IsInherited }).Count -eq 0) -and ($acl.Access.Count -eq 8) -and ($acl.AreAccessRulesProtected -eq $false)) "count=$($acl.Access.Count)"
foreach($g in @(
  @('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md',751193,'8E1433EA'),
  @('D:\g20s2\docs\G20魔改知识档案.md',2414466,'00179421'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1',8786,'38AA6F43'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1',9122,'2C1990F8'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1',2741,'F0683B94'))){
  Add-Result ("保护文件独立复算 MATCH: " + (Split-Path $g[0] -Leaf)) ((Test-Path -LiteralPath $g[0]) -and ((Get-Item -LiteralPath $g[0]).Length -eq $g[1]) -and ((Sha $g[0]).StartsWith($g[2]))) ''
}
foreach($pair in @(@('server新商城.part01.rar',3221225472),@('server新商城.part02.rar',3221225472),@('server新商城.part03.rar',2468225796))){
  $p = "D:\G22_ORIGINAL_ARCHIVE\Server\" + $pair[0]
  Add-Result ("RAR 母本存在且大小不变: " + $pair[0]) ((Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p).Length -eq $pair[1])) ''
}

# 9 云盘
Add-Result "云盘客户端 0 进程" (@(Get-Process | Where-Object { $_.ProcessName -like 'ecloud*' }).Count -eq 0) ''
Add-Result "云盘同步库哈希未变" ((Sha 'C:\Users\youyou\AppData\Roaming\ecloud\syncdiskDatabase\syncdiskRepoDB.db') -eq '5C60CA09F3184D530133E17F3C152DB84E0B0EE53E0198522DD8DA4BE85C00DD') ''

# 10 全文口径（独立读）
$bad2 = New-Object System.Collections.Generic.List[string]
foreach($f in (Get-ChildItem -LiteralPath $P452 -Recurse -File | Where-Object { $_.Extension -in '.md','.txt' })){
  $t = [IO.File]::ReadAllText($f.FullName,[Text.Encoding]::UTF8)
  if($t.Contains('tag 可由 `git tag -f` 前移')){ $bad2.Add($f.Name+':可执行tag -f') }
  if($t.Contains('解绑本身**无需回滚**')){ $bad2.Add($f.Name+':绝对化无需回滚') }
  if($t.Contains('未使用 `force`、未改写既有提交历史')){ $bad2.Add($f.Name+':笼统force表述') }
}
Add-Result "452 全文无互斥/可执行 force 指引（独立扫描）" ($bad2.Count -eq 0) ($bad2 -join '; ')

# 11 工作区
$dirty = ((& $Git -C $Repo status --porcelain -- docs) -join ';')
if($PreTag){
  Add-Result "PRE-TAG：docs 变更仅限 G22-452 / G22-452R-2" ($dirty -eq '' -or (($dirty -match 'docs/G22-452') -and ($dirty -notmatch 'G22-45[013-9]'))) "dirty=$dirty"
} else {
  Add-Result "POST-TAG：docs 工作区干净" ($dirty -eq '') "dirty=$dirty"
}

# 输出
$pass = @($R | Where-Object { $_.Ok }).Count
$fail = @($R | Where-Object { -not $_.Ok }).Count
$mode = if($PreTag){'PRE-TAG'}else{'POST-TAG'}
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('')
[void]$sb.AppendLine('==============================================================')
[void]$sb.AppendLine("G22-452R-2 SELFCHECK($mode)  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  HEAD=$head")
[void]$sb.AppendLine('==============================================================')
foreach($r in $R){
  $m = if($r.Ok){'PASS'}else{'FAIL'}
  [void]$sb.AppendLine(("{0,-5} {1,-66} {2}" -f $m,$r.Name,$r.Detail))
}
[void]$sb.AppendLine('--------------------------------------------------------------')
[void]$sb.AppendLine("SELFCHECK RESULT($mode)  PASS=$pass  FAIL=$fail  exit=$(if($fail -eq 0){0}else{1})")
[void]$sb.AppendLine('--------------------------------------------------------------')
$text = $sb.ToString()
Write-Host $text
if(-not $NoLog){ [IO.File]::AppendAllText($log,$text,(New-Object System.Text.UTF8Encoding($false))) }
if($fail -eq 0){ exit 0 } else { exit 1 }
