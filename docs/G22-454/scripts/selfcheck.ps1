# G22-454 selfcheck.ps1  对 check.ps1 的覆盖性与交付一致性复核（只读）
param(
  [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-454'
)
$ErrorActionPreference = 'Stop'

function ReadUtf8([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return '' }
  return [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
}
function ReadUtf8Lines([string]$Path) {
  $t = ReadUtf8 -Path $Path
  if ([string]::IsNullOrEmpty($t)) { return @() }
  return @($t -split "`r?`n" | Where-Object { $_ -match '\S' })
}

$fail = 0; $pass = 0; $i = 0
function Assert([string]$name, [bool]$ok, [string]$detail = '') {
  $script:i++
  if ($ok) { $script:pass++; "[{0:00}] PASS  {1}  {2}" -f $script:i, $name, $detail }
  else { $script:fail++; "[{0:00}] FAIL  {1}  {2}" -f $script:i, $name, $detail }
}

"=== G22-454 SELFCHECK RUN ==="
"TIME = " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')
"ROOT = $Root"
""

# 1. check.ps1 存在与断言量
$check = Join-Path $Root 'scripts\check.ps1'
Assert 'check.ps1 存在' (Test-Path -LiteralPath $check) ''
$ck = ReadUtf8 -Path $check
$ckAssert = ([regex]::Matches($ck, 'Assert ')).Count
Assert 'check.ps1 断言数 >= 30' ($ckAssert -ge 30) ("asserts=" + $ckAssert)

# 2. 核心断言簇覆盖
$must = @('Production 顶层=71','Production 根 BAT=20','E07 仓库比对','Junction','NOT TESTED','恢复需求','保护文件','SHA256SUMS')
$miss = @($must | Where-Object { $ck -notmatch [regex]::Escape($_) })
Assert 'check.ps1 覆盖核心断言簇' ($miss.Count -eq 0) ("miss=" + ($miss -join ','))

# 3. 文档交叉引用闭合
$docs = @('REPORT.md','STARTUP_DEPENDENCY.md','RECOVERY_SOURCES.md','FIX_PLAN.md','ROLLBACK.md')
$allText = (@($docs | ForEach-Object { ReadUtf8 -Path (Join-Path $Root $_) }) -join "`n")
$refs = @('BAT_INVENTORY.csv','E01_prod_root_71.txt','E12_runtime_state.txt','SHA256SUMS.txt')
$rMiss = @($refs | Where-Object { $allText -notmatch [regex]::Escape($_) })
Assert '文档引用的交付件均被提及' ($rMiss.Count -eq 0) ("miss=" + ($rMiss -join ','))

# 4. 不得出现越界完成宣称
$banned = @('已恢复 20 支','已执行 BAT','已启动服务','已启停')
$hit = @($banned | Where-Object { $allText -match [regex]::Escape($_) })
Assert '文档无越界完成宣称' ($hit.Count -eq 0) ("hit=" + ($hit -join ','))

# 5. PASS 不得用于运行类判定
$rep = ReadUtf8 -Path (Join-Path $Root 'REPORT.md')
$badPass = @([regex]::Matches($rep, '(?m)^.{0,60}PASS.{0,60}$') | Where-Object { $_.Value -match '启动|登录|游玩|运行' })
Assert 'PASS 未用于运行类判定' ($badPass.Count -eq 0) ("hits=" + $badPass.Count)

# 6. CHECK.log 结构
$log = Join-Path $Root 'CHECK.log'
Assert 'CHECK.log 存在' (Test-Path -LiteralPath $log) ''
$logText = ReadUtf8 -Path $log
Assert 'CHECK.log 含 CHECK RUN 段' ($logText -match 'G22-454 CHECK RUN') ''
Assert 'CHECK.log 含 EXIT_CODE' ($logText -match 'EXIT_CODE') ''
Assert 'CHECK.log 含 SELFCHECK 段' ($logText -match 'G22-454 SELFCHECK RUN') ''

# 7. SHA256SUMS 覆盖面
$sumFile = Join-Path $Root 'SHA256SUMS.txt'
$listed = @()
foreach ($l in (ReadUtf8Lines -Path $sumFile)) {
  $sp = $l.IndexOf('  ')
  if ($sp -ge 0) { $listed += $l.Substring($sp + 2).Trim() }
}
$files = @(Get-ChildItem -LiteralPath $Root -Recurse -File -Force | Where-Object { $_.Name -notin @('CHECK.log','SHA256SUMS.txt') } | ForEach-Object { $_.FullName.Substring($Root.Length + 1) })
$notListed = @($files | Where-Object { $_ -notin $listed })
Assert 'SHA256SUMS 覆盖全部交付文件' ($notListed.Count -eq 0) ("notListed=" + ($notListed -join ','))
Assert 'SHA256SUMS 无幽灵条目' ((@($listed | Where-Object { $_ -notin $files })).Count -eq 0) ''

# 8. 证据非空
$empty = @(Get-ChildItem -LiteralPath (Join-Path $Root 'evidence') -File | Where-Object { $_.Length -lt 20 })
Assert '证据文件均非空' ($empty.Count -eq 0) ("empty=" + ($empty.Name -join ','))

# 9. 运行态仍为 0
$psPat = 'GameServer|LoginServer2|Coordinator|Auction|XMLDB|MabiMessengerServer|Authenticator_Console|redis-server|MabinogiCashShop|ClientD'
$proc = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match $psPat })
Assert '服务进程仍为 0' ($proc.Count -eq 0) ("count=" + $proc.Count)

# 10. 生产零写入旁证
$prod = 'D:\G22_CENTER\01_Server\Production'
$today = (Get-Date).Date
$touched = @(Get-ChildItem -LiteralPath $prod -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $today })
Assert 'Production 今日零文件改写' ($touched.Count -eq 0) ("touched=" + ($touched.Name -join ','))
Assert 'Production 顶层仍 71 项' ((@(Get-ChildItem -LiteralPath $prod -Force)).Count -eq 71) ''

# 11. 跨文档关键数字一致
$dep = ReadUtf8 -Path (Join-Path $Root 'STARTUP_DEPENDENCY.md')
$numOk = (($rep -match '71 项') -and ($dep -match '71 项') -and ($rep -match '20 支') -and ($dep -match '20 支'))
Assert 'REPORT/DEPENDENCY 关键数字一致' $numOk ''

""
"SUMMARY: PASS=$pass FAIL=$fail TOTAL=$i"
if ($fail -eq 0) { "SELFCHECK RESULT = PASS" } else { "SELFCHECK RESULT = FAIL" }
exit $(if ($fail -eq 0) { 0 } else { 1 })
