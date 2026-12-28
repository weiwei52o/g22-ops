# G22-452R selfcheck.ps1 —— 独立复算（不采信 check.ps1 的任何结论）
# 用法：pwsh -File selfcheck.ps1 [-NoLog] [-PreTag]
param([switch]$NoLog,[switch]$PreTag)
$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent $PSScriptRoot
$P452 = 'D:\G22_CENTER\07_Deploy\G22-452'
$Repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$Git  = 'C:\Program Files\Git\cmd\git.exe'
$ProdRoot = 'D:\G22_CENTER\01_Server\Production'
$log  = Join-Path $Root 'CHECK.log'

$R = New-Object System.Collections.Generic.List[object]
function Add-Result([string]$name,[bool]$ok,[string]$detail){ $R.Add([pscustomobject]@{ Name=$name; Ok=$ok; Detail=$detail }) }
function Sha([string]$p){ return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Get-Text([string]$p){ if(Test-Path -LiteralPath $p){ return [IO.File]::ReadAllText($p,[Text.Encoding]::UTF8) } else { return '' } }

# 1) SHA256SUMS 全量重算
$sumPath = Join-Path $Root 'SHA256SUMS.txt'
$entries = @(Get-Content -LiteralPath $sumPath -Encoding UTF8 | Where-Object { $_ -and -not $_.StartsWith('#') })
$bad = New-Object System.Collections.Generic.List[string]
foreach($line in $entries){
  $h = $line.Substring(0,64); $rel = $line.Substring(66); $p = Join-Path $Root $rel
  if(-not (Test-Path -LiteralPath $p)){ $bad.Add("缺失:$rel"); continue }
  if((Sha $p) -ne $h){ $bad.Add("哈希不符:$rel") }
}
Add-Result "SHA256SUMS 全量重算 MATCH（$($entries.Count) 条）" ($bad.Count -eq 0) ($bad -join '; ')

# 2) docs 镜像与本地逐项一致（以清单为准；排除 CHECK.log 与提交后新增 E05）
$docs = Join-Path $Repo 'docs\G22-452R'
$mism = New-Object System.Collections.Generic.List[string]
$cmp = 0
foreach($line in $entries){
  $rel = $line.Substring(66); $p = Join-Path $Root $rel; $q = Join-Path $docs $rel
  $cmp++
  if(-not (Test-Path -LiteralPath $q)){ $mism.Add("缺镜像:$rel"); continue }
  if((Sha $q) -ne (Sha $p)){ $mism.Add("不一致:$rel") }
}
Add-Result "docs/G22-452R 与本地逐项一致（$cmp 项）" ($mism.Count -eq 0) ($mism -join '; ')

# 3) 三份 G22-452 文档的"改后"哈希 = DOC_ERRATA 登记值
$err = Get-Text (Join-Path $Root 'DOC_ERRATA_R1.md')
$pairs = @(
  @('REPORT.md','93A65936F9EED8D9E8816F2B6BC07D74D4551840532EA3B05243D79BD07F2C29','CB9ED75EAEB9EA5557FFCFE6E0974547749728BF6D693201B44EEB5972C2E578'),
  @('ROLLBACK.md','82BBC5C9D3805F0C36B4C48A9CF61419E3DBD798CA50C3D7196DCC2DBC646772','9A69980ADCBFB17C57FC91372E3CB529D8D5011A3D5888F0B099A692E3C1D111'),
  @('CLOUD_UNBIND_PLAN.md','A2B081F12142C789EBF6E35A38E5D41F14356FF67ABC258CAB55DDA8D295B70C','72826E45C740412FCF4B21AF2BB95557E640AC60C090939FFE039A8689E4584F')
)
foreach($t in $pairs){
  $after = Sha (Join-Path $P452 $t[0])
  $before = Sha (Join-Path (Join-Path $Root 'work\before') $t[0])
  $ok = ($after -eq $t[1]) -and ($before -eq $t[2]) -and $err.Contains($t[1]) -and $err.Contains($t[2])
  Add-Result ("三份文档改前/改后哈希独立复算: " + $t[0]) $ok "after=$($after.Substring(0,8))… before=$($before.Substring(0,8))…"
}

# 4) G22-452 清单与新哈希一致（三份文档）
$sm452 = Get-Text (Join-Path $P452 'SHA256SUMS.txt')
$ok452 = $true
foreach($t in $pairs){ if(-not $sm452.Contains($t[1])){ $ok452 = $false } }
Add-Result "452 SHA256SUMS 已收录三份文档新哈希" $ok452 ''

# 5) C1→C2 差异仅 CHECK.log（提交链事实）
$diff = (& $Git -C $Repo diff --name-only 43e083c ed2b067) -join ','
Add-Result "C1→C2 差异仅 docs/G22-452/CHECK.log" ($diff.Trim() -eq 'docs/G22-452/CHECK.log') "diff=$diff"

# 6) 旧 tag 未移动 / 新 tag 现状
$tag452 = (& $Git -C $Repo rev-parse 'g22-452-final^{commit}').Trim()
Add-Result "旧 tag g22-452-final 仍 = ed2b067（未被覆盖）" ($tag452 -eq 'ed2b067183ccf69538bfb55b0adf412f5bafc2f7') "tag=$tag452"
$head = (& $Git -C $Repo rev-parse HEAD).Trim()
$r1 = ""
try { $r1 = (& $Git -C $Repo rev-parse -q --verify 'g22-452-final-r1^{commit}').Trim() } catch { $r1 = "" }
if($PreTag){
  Add-Result "PRE-TAG：新 tag 尚未创建（预期为空）" ([string]::IsNullOrEmpty($r1)) "r1='$r1'"
} else {
  Add-Result "新 tag g22-452-final-r1 指向 HEAD" (($r1 -ne '') -and ($r1 -eq $head)) "r1=$r1 HEAD=$head"
}

# 7) 三端（PRE-TAG 只核 main；POST 核 main + tag）
$om = (& $Git -C $Repo ls-remote origin refs/heads/main).Split("`t")[0]
$gm = (& $Git -C $Repo -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 ls-remote github refs/heads/main).Split("`t")[0]
if($PreTag){
  Add-Result "PRE-TAG：HEAD = origin/main" ($head -eq $om) "HEAD=$head origin=$om"
  Add-Result "PRE-TAG：HEAD = github/main" ($head -eq $gm) "HEAD=$head github=$gm"
} else {
  $ot = (& $Git -C $Repo ls-remote origin 'refs/tags/g22-452-final-r1').Split("`t")[0]
  $gt = (& $Git -C $Repo -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 ls-remote github 'refs/tags/g22-452-final-r1').Split("`t")[0]
  Add-Result "三端 main 一致" (($head -eq $om) -and ($head -eq $gm)) "HEAD=$head origin=$om github=$gm"
  Add-Result "双端 tag g22-452-final-r1 = HEAD" (($ot -eq $head) -and ($gt -eq $head)) "origin=$ot github=$gt"
}

# 8) 生产只读态（独立采一遍）
Add-Result "Production 顶层仍 71" (@(Get-ChildItem -LiteralPath $ProdRoot -Force).Count -eq 71) ''
$acl = Get-Acl -LiteralPath $ProdRoot
$inh = ($acl.Access | Where-Object { -not $_.IsInherited }).Count
Add-Result "Production 根未断链（显式 ACE = 0）" (($acl.AreAccessRulesProtected -eq $false) -and ($inh -eq 0) -and ($acl.Access.Count -eq 8)) "protected=$($acl.AreAccessRulesProtected) explicit=$inh total=$($acl.Access.Count)"
$achk = @(
  @('GameServer64_ch1','Log'),
  @('GameServer64_ch1','cache'),
  @('GameServer64_house','Log'),
  @('LoginServer64','Log')
)
foreach($a in $achk){
  $p = Join-Path (Join-Path $ProdRoot $a[0]) $a[1]
  $x = (Get-Acl -LiteralPath $p).Access | Where-Object { -not $_.IsInherited }
  Add-Result ("ACL 抽样未变（无显式 ACE）: $($a[0])\$($a[1])") (@($x).Count -eq 0) "explicit=$(@($x).Count)"
}

# 9) 保护资产
$guard = @(
  @('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md', 751193, '8E1433EA'),
  @('D:\g20s2\docs\G20魔改知识档案.md', 2414466, '00179421'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1', 8786, '38AA6F43'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1', 9122, '2C1990F8'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1', 2741, 'F0683B94')
)
foreach($g in $guard){
  $ok = (Test-Path -LiteralPath $g[0]) -and ((Get-Item -LiteralPath $g[0]).Length -eq $g[1]) -and ((Sha $g[0]).StartsWith($g[2]))
  Add-Result ("保护文件独立复算 MATCH: " + (Split-Path $g[0] -Leaf)) $ok ''
}
foreach($pair in @(@('server新商城.part01.rar',3221225472), @('server新商城.part02.rar',3221225472), @('server新商城.part03.rar',2468225796))){
  $p = "D:\G22_ORIGINAL_ARCHIVE\Server\" + $pair[0]
  Add-Result ("RAR 母本存在且大小不变: " + $pair[0]) ((Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p).Length -eq $pair[1])) ''
}
$rec = Join-Path 'D:\G22_ARCHIVE_STAGING\G22-449\recovered' 'README.md'
Add-Result "G22-449 recovered 目录未被触碰（存在）" (Test-Path -LiteralPath 'D:\G22_ARCHIVE_STAGING\G22-449\recovered') ''

# 10) 云盘零操作
Add-Result "云盘客户端 0 进程" (@(Get-Process | Where-Object { $_.ProcessName -like 'ecloud*' }).Count -eq 0) ''
$db = 'C:\Users\youyou\AppData\Roaming\ecloud\syncdiskDatabase\syncdiskRepoDB.db'
Add-Result "云盘同步库哈希未变" ((Sha $db) -eq '5C60CA09F3184D530133E17F3C152DB84E0B0EE53E0198522DD8DA4BE85C00DD') ''

# 11) 文档口径再确认（独立读文件，不看 check 结论）
$rb = Get-Text (Join-Path $P452 'ROLLBACK.md'); $cb = Get-Text (Join-Path $P452 'CLOUD_UNBIND_PLAN.md'); $rp = Get-Text (Join-Path $P452 'REPORT.md')
Add-Result "452 ROLLBACK 无 tag -f / --force 可执行建议" ((-not $rb.Contains('git tag -f g22-452-final')) -and (-not $rb.Contains('--force）'))) ''
Add-Result "452 CLOUD 已条件化（含仅当/取消闸门）" ($cb.Contains('预期不会——仅当') -and $cb.Contains('以"取消"为唯一正确动作')) ''
Add-Result "452 REPORT 已标注 43e083c 为 selfcheck 写入时点" ($rp.Contains('selfcheck 的真实执行提交是 C1=`43e083c`')) ''

# 12) 工作区（docs 侧）
$dirty = (& $Git -C $Repo status --porcelain -- docs) -join ';'
if($PreTag){
  Add-Result "PRE-TAG：docs 变更仅限 G22-452/G22-452R（待提交）" ($dirty -eq '' -or ($dirty -match 'docs/G22-452' -and $dirty -notmatch 'G22-45[013-9]')) "dirty=$dirty"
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
[void]$sb.AppendLine("G22-452R SELFCHECK($mode)  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  HEAD=$head")
[void]$sb.AppendLine('==============================================================')
foreach($r in $R){
  $mark = if($r.Ok){'PASS'}else{'FAIL'}
  [void]$sb.AppendLine(("{0,-5} {1,-64} {2}" -f $mark, $r.Name, $r.Detail))
}
[void]$sb.AppendLine('--------------------------------------------------------------')
[void]$sb.AppendLine("SELFCHECK RESULT($mode)  PASS=$pass  FAIL=$fail  exit=$(if($fail -eq 0){0}else{1})")
[void]$sb.AppendLine('--------------------------------------------------------------')
$text = $sb.ToString()
Write-Host $text
if(-not $NoLog){ [IO.File]::AppendAllText($log, $text, (New-Object System.Text.UTF8Encoding($false))) }
if($fail -eq 0){ exit 0 } else { exit 1 }
