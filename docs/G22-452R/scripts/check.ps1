# G22-452R check.ps1 —— 交付件与文档改准的断言门禁（只读）
# 用法：pwsh -File check.ps1 [-NoLog]
param([switch]$NoLog)
$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent $PSScriptRoot
$P452 = 'D:\G22_CENTER\07_Deploy\G22-452'
$Repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$Git  = 'C:\Program Files\Git\cmd\git.exe'
$ProdRoot = 'D:\G22_CENTER\01_Server\Production'
$log  = Join-Path $Root 'CHECK.log'

$R = New-Object System.Collections.Generic.List[object]
function Add-Result([string]$name,[bool]$ok,[string]$detail){
  $R.Add([pscustomobject]@{ Name=$name; Ok=$ok; Detail=$detail })
}
function Get-Text([string]$p){ if(Test-Path -LiteralPath $p){ return [IO.File]::ReadAllText($p,[Text.Encoding]::UTF8) } else { return '' } }
function Has([string]$text,[string]$needle){ return $text.Contains($needle) }

$rep   = Get-Text (Join-Path $Root 'REPORT.md')
$rec   = Get-Text (Join-Path $Root 'GIT_RECEIPT_R1.md')
$err   = Get-Text (Join-Path $Root 'DOC_ERRATA_R1.md')
$r452  = Get-Text (Join-Path $P452 'REPORT.md')
$rb452 = Get-Text (Join-Path $P452 'ROLLBACK.md')
$cb452 = Get-Text (Join-Path $P452 'CLOUD_UNBIND_PLAN.md')
$ck452 = Get-Text (Join-Path $P452 'CHECK.log')
$sm452 = Get-Text (Join-Path $P452 'SHA256SUMS.txt')

# --- 1 交付件存在性 ---
foreach($f in @('REPORT.md','GIT_RECEIPT_R1.md','DOC_ERRATA_R1.md','SHA256SUMS.txt',
                'evidence\E01_git_chain.txt','evidence\E02_remote_lsremote.txt','evidence\E03_github_api.txt','evidence\E04_doc_changes.txt',
                'scripts\check.ps1','scripts\selfcheck.ps1','scripts\verify_posttag.ps1','scripts\regen_sha256.ps1',
                'work\before\REPORT.md','work\before\ROLLBACK.md','work\before\CLOUD_UNBIND_PLAN.md')){
  $p = Join-Path $Root $f
  $ok = (Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p).Length -gt 200)
  Add-Result "交付件存在且>200B: $f" $ok $(if($ok){"$((Get-Item -LiteralPath $p).Length) B"}else{"MISSING/过小"})
}

# --- 2 G22-452 REPORT 口径改准 ---
Add-Result "452 REPORT 已删除旧表述「在最终提交上实测」" (-not (Has $r452 '在最终提交上实测')) ''
Add-Result "452 REPORT 明写 selfcheck 真实执行提交为 C1=43e083c" (Has $r452 'selfcheck 的真实执行提交是 C1=`43e083c`') ''
Add-Result "452 REPORT §8 标注 43e083c（C1）为写入日志时点" (Has $r452 '写入日志的那次执行于 `43e083c`（C1）') ''
Add-Result "452 REPORT 登记 tag 曾被 force 前移（方法瑕疵）" (Has $r452 '方法瑕疵') ''
Add-Result "452 REPORT 声明新 tag g22-452-final-r1 不用 force" ((Has $r452 'g22-452-final-r1') -and (Has $r452 '不使用 `--force`')) ''
Add-Result "452 REPORT 保留「不以 Everything up-to-date 作证据」纪律" (Has $r452 'Everything up-to-date') ''

# --- 3 G22-452 ROLLBACK 回滚建议已改 ---
Add-Result "452 ROLLBACK 不含 git tag -f 建议" (-not (Has $rb452 'git tag -f g22-452-final')) ''
Add-Result "452 ROLLBACK 不含「g22-452-final --force」可执行建议" (-not (Has $rb452 'g22-452-final --force')) ''
Add-Result "452 ROLLBACK 明确禁止 tag -f / push --force" ((Has $rb452 '禁止 `git tag -f`') -and (Has $rb452 '禁止 `git push --force`')) ''
Add-Result "452 ROLLBACK 回退方式改为 git revert" (Has $rb452 'git revert') ''

# --- 4 G22-452 CLOUD 结论收窄 ---
Add-Result "452 CLOUD §2 标题为「条件性判断，未经实测」" (Has $cb452 '条件性判断，未经实测') ''
Add-Result "452 CLOUD 标注解绑界面 NOT TESTED" (Has $cb452 'NOT TESTED') ''
Add-Result "452 CLOUD 每行含「仅当」成立条件" ((Has $cb452 '预期不会——仅当') -and (Has $cb452 '成立条件')) ''
Add-Result "452 CLOUD 已删除绝对化「**不会**（只要」表述" (-not (Has $cb452 '**不会**（只要')) ''
Add-Result "452 CLOUD 有「以取消为唯一正确动作」硬闸门" (Has $cb452 '以"取消"为唯一正确动作') ''
Add-Result "452 CLOUD 实测值 repoId=3350448 保留" (Has $cb452 'repoId=3350448') ''

# --- 5 G22-452 检查记录与清单同步 ---
Add-Result "452 CHECK.log 含 G22-452R 纠正段" (Has $ck452 'G22-452R') ''
Add-Result "452 SHA256SUMS 登记 REPORT 改后哈希 93A65936" (Has $sm452 '93A65936F9EED8D9E8816F2B6BC07D74D4551840532EA3B05243D79BD07F2C29') ''
Add-Result "452 SHA256SUMS 登记 ROLLBACK 改后哈希 82BBC5C9" (Has $sm452 '82BBC5C9D3805F0C36B4C48A9CF61419E3DBD798CA50C3D7196DCC2DBC646772') ''
Add-Result "452 SHA256SUMS 登记 CLOUD 改后哈希 A2B081F1" (Has $sm452 'A2B081F12142C789EBF6E35A38E5D41F14356FF67ABC258CAB55DDA8D295B70C') ''

# --- 6 G22-452R 自身文档口径 ---
Add-Result "452R REPORT 含提交链表（C1/C2/R1）" ((Has $rep '43e083c53011b2b054ff0e5675eb33b02979fc23') -and (Has $rep 'ed2b067183ccf69538bfb55b0adf412f5bafc2f7')) ''
Add-Result "452R REPORT 声明 POST-TAG VERIFY PASS" (Has $rep 'POST-TAG VERIFY PASS') ''
Add-Result "452R GIT_RECEIPT 声明新 tag 不可变且不使用 --force" ((Has $rec '不可变') -and (Has $rec '不使用 `--force`')) ''
Add-Result "452R GIT_RECEIPT 区分写入日志时点与引用核验时点" ((Has $rec '真实执行提交') -and (Has $rec '引用核验')) ''
Add-Result "452R DOC_ERRATA 记录三对前后哈希" ((Has $err 'CB9ED75E') -and (Has $err '93A65936') -and (Has $err '9A69980A') -and (Has $err '82BBC5C9') -and (Has $err '72826E45') -and (Has $err 'A2B081F1')) ''

# --- 7 SHA256SUMS 与文件一致（本目录）---
$sumPath = Join-Path $Root 'SHA256SUMS.txt'
$bad = New-Object System.Collections.Generic.List[string]
$cnt = 0
foreach($line in (Get-Content -LiteralPath $sumPath -Encoding UTF8)){
  if(-not $line -or $line.StartsWith('#')){ continue }
  $cnt++
  $h = $line.Substring(0,64); $rel = $line.Substring(66)
  $p = Join-Path $Root $rel
  if(-not (Test-Path -LiteralPath $p)){ $bad.Add("缺失:$rel"); continue }
  $ah = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  if($ah -ne $h){ $bad.Add("哈希不符:$rel") }
}
Add-Result "SHA256SUMS 逐项 MATCH（$cnt 条）" (($bad.Count -eq 0) -and ($cnt -ge 10)) ($bad -join '; ')

# --- 8 Git 现状 ---
$head = (& $Git -C $Repo rev-parse HEAD).Trim()
$om   = (& $Git -C $Repo ls-remote origin refs/heads/main).Split("`t")[0]
$gm   = (& $Git -C $Repo -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 ls-remote github refs/heads/main).Split("`t")[0]
Add-Result "HEAD = origin/main" ($head -eq $om) "HEAD=$head origin=$om"
Add-Result "HEAD = github/main" ($head -eq $gm) "HEAD=$head github=$gm"
$tag452 = (& $Git -C $Repo rev-parse 'g22-452-final^{commit}').Trim()
Add-Result "旧 tag g22-452-final 未移动 = ed2b067" ($tag452 -eq 'ed2b067183ccf69538bfb55b0adf412f5bafc2f7') "tag=$tag452"

# --- 9 生产只读态 ---
$prod = @(Get-ChildItem -LiteralPath $ProdRoot -Force)
Add-Result "Production 顶层仍 71" ($prod.Count -eq 71) "count=$($prod.Count)"
$acl = Get-Acl -LiteralPath $ProdRoot
$inheritedAll = $true
foreach($ace in $acl.Access){ if(-not $ace.IsInherited){ $inheritedAll = $false } }
Add-Result "Production 根仍为继承态（Protected=False、8 条 ACE 全继承）" (($acl.AreAccessRulesProtected -eq $false) -and ($acl.Access.Count -eq 8) -and $inheritedAll) "protected=$($acl.AreAccessRulesProtected) count=$($acl.Access.Count)"
foreach($pair in @(@('D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01.rar',3221225472),
                   @('D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part02.rar',3221225472),
                   @('D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part03.rar',2468225796))){
  $ok = (Test-Path -LiteralPath $pair[0]) -and ((Get-Item -LiteralPath $pair[0]).Length -eq $pair[1])
  Add-Result ("RAR 母本不变: " + (Split-Path $pair[0] -Leaf)) $ok "$($pair[1]) B"
}
$guard = @(
  @('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md', 751193, '8E1433EA'),
  @('D:\g20s2\docs\G20魔改知识档案.md', 2414466, '00179421'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1', 8786, '38AA6F43'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1', 9122, '2C1990F8'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1', 2741, 'F0683B94')
)
foreach($g in $guard){
  $ok = (Test-Path -LiteralPath $g[0]) -and ((Get-Item -LiteralPath $g[0]).Length -eq $g[1]) -and ((Get-FileHash -LiteralPath $g[0] -Algorithm SHA256).Hash.StartsWith($g[2]))
  Add-Result ("保护文件 MATCH: " + (Split-Path $g[0] -Leaf)) $ok "$($g[1]) B / $($g[2])…"
}

# --- 10 云盘零操作 ---
$ec = @(Get-Process | Where-Object { $_.ProcessName -like 'ecloud*' -or $_.ProcessName -like '*CloudDisk*' })
Add-Result "云盘客户端 0 进程" ($ec.Count -eq 0) "count=$($ec.Count)"
$db = 'C:\Users\youyou\AppData\Roaming\ecloud\syncdiskDatabase\syncdiskRepoDB.db'
$dbOk = (Test-Path -LiteralPath $db) -and ((Get-FileHash -LiteralPath $db -Algorithm SHA256).Hash -eq '5C60CA09F3184D530133E17F3C152DB84E0B0EE53E0198522DD8DA4BE85C00DD')
Add-Result "云盘同步库哈希未变（5C60CA09…C00DD）" $dbOk ''

# --- 输出 ---
$pass = @($R | Where-Object { $_.Ok }).Count
$fail = @($R | Where-Object { -not $_.Ok }).Count
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('')
[void]$sb.AppendLine('==============================================================')
[void]$sb.AppendLine("G22-452R CHECK  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  HEAD=$head  cwd=$Root")
[void]$sb.AppendLine('==============================================================')
foreach($r in $R){
  $mark = if($r.Ok){'PASS'}else{'FAIL'}
  [void]$sb.AppendLine(("{0,-5} {1,-64} {2}" -f $mark, $r.Name, $r.Detail))
}
[void]$sb.AppendLine('--------------------------------------------------------------')
[void]$sb.AppendLine("RESULT  PASS=$pass  FAIL=$fail  exit=$(if($fail -eq 0){0}else{1})")
[void]$sb.AppendLine('--------------------------------------------------------------')
$text = $sb.ToString()
Write-Host $text
if(-not $NoLog){ [IO.File]::AppendAllText($log, $text, (New-Object System.Text.UTF8Encoding($false))) }
if($fail -eq 0){ exit 0 } else { exit 1 }
