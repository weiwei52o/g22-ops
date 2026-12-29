# G22-455 selfcheck.ps1  对 check.ps1 的覆盖性与交付一致性复核（只读）
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-455'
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

"=== G22-455 SELFCHECK RUN ==="
"TIME = " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')
"ROOT = $Root"
""

$check = Join-Path $Root 'scripts\check.ps1'
Assert 'check.ps1 存在' (Test-Path -LiteralPath $check) ''
$ck = ReadUtf8 -Path $check
$ckAssert = ([regex]::Matches($ck, '(?m)^\s*Assert ')).Count
Assert 'check.ps1 断言数 >= 45' ($ckAssert -ge 45) ("asserts=" + $ckAssert)

$must = @('E02 源 AddItemEx 行数=62', 'ONLY_IN_SHOP=16', 'MISSING_IN_SHOP=1', 'youyou.mint sha=8FC4DABA', '@enter 命中=0',
    'race=10001', '10034', 'Shop_youyou', 'SHA256SUMS', '服务进程数=0', 'Production 今日零文件改写', '保护文件')
$miss = @($must | Where-Object { $ck -notmatch [regex]::Escape($_) })
Assert 'check.ps1 覆盖核心断言簇' ($miss.Count -eq 0) ("miss=" + ($miss -join ','))

# 文档交叉引用闭合
$docs = @('REPORT.md', 'SHOP_STATE.md', 'ISSUES.md', 'FIX_PLAN.md', 'ROLLBACK.md')
$allText = (@($docs | ForEach-Object { ReadUtf8 -Path (Join-Path $Root $_) }) -join "`n")
$refs = @('E02_source_additemex.csv', 'E04_item_reconcile.csv', 'E10_enter_residue.txt', 'E14_backup_inventory.txt', 'SHA256SUMS.txt', 'CHECK.log', 'g22-455-final')
$rMiss = @($refs | Where-Object { $allText -notmatch [regex]::Escape($_) })
Assert '文档引用的交付件均被提及' ($rMiss.Count -eq 0) ("miss=" + ($rMiss -join ','))

# 不得出现越界完成宣称
$banned = @('已恢复上架', '已执行 BAT', '已启动服务', '已启停', '购买成功 PASS', '已写入生产')
$hit = @($banned | Where-Object { $allText -match [regex]::Escape($_) })
Assert '文档无越界完成宣称' ($hit.Count -eq 0) ("hit=" + ($hit -join ','))

# PASS 不得用于运行类判定
$rep = ReadUtf8 -Path (Join-Path $Root 'REPORT.md')
$badPass = @(($rep -split "`r?`n") | Where-Object { ($_ -match 'PASS') -and ($_ -match '打开|登录|游玩|购买|扣款|成交') -and ($_ -notmatch 'NOT TESTED') })
Assert 'PASS 未用于运行类判定' ($badPass.Count -eq 0) ("hits=" + $badPass.Count)

# 五份文档数字口径一致
$shop = ReadUtf8 -Path (Join-Path $Root 'SHOP_STATE.md')
$iss = ReadUtf8 -Path (Join-Path $Root 'ISSUES.md')
$numOk = (($rep -match '75') -and ($rep -match '62') -and ($rep -match '59') -and ($rep -match '16') -and
    ($shop -match '75') -and ($shop -match '62') -and ($iss -match '16'))
Assert '五份文档关键数字口径一致' $numOk ''

# CHECK.log 结构
$log = Join-Path $Root 'CHECK.log'
Assert 'CHECK.log 存在' (Test-Path -LiteralPath $log) ''
$logText = ReadUtf8 -Path $log
Assert 'CHECK.log 含 CHECK RUN 段' ($logText -match 'G22-455 CHECK RUN') ''
Assert 'CHECK.log 含 SELFCHECK 段' ($logText -match 'G22-455 SELFCHECK RUN') ''
Assert 'CHECK.log 含 EXIT_CODE' ($logText -match 'EXIT_CODE') ''
Assert 'CHECK.log 含 HEAD/提交锚点' ($logText -match 'HEAD') ''

# SHA256SUMS 覆盖面
$sumFile = Join-Path $Root 'SHA256SUMS.txt'
$listed = @()
foreach ($l in (ReadUtf8Lines -Path $sumFile)) {
    $sp = $l.IndexOf('  ')
    if ($sp -ge 0) { $listed += ($l.Substring($sp + 2).Trim() -replace '/', '\') }
}
$files = @(Get-ChildItem -LiteralPath $Root -Recurse -File -Force | Where-Object { $_.Name -notin @('CHECK.log', 'SHA256SUMS.txt') } | ForEach-Object { $_.FullName.Substring($Root.Length + 1) })
$notListed = @($files | Where-Object { $_ -notin $listed })
Assert 'SHA256SUMS 覆盖全部交付文件' ($notListed.Count -eq 0) ("notListed=" + ($notListed -join ','))
Assert 'SHA256SUMS 无幽灵条目' ((@($listed | Where-Object { $_ -notin $files })).Count -eq 0) ''

# 证据非空 & 数量
$evFiles = @(Get-ChildItem -LiteralPath (Join-Path $Root 'evidence') -File)
Assert '证据文件数=14' ($evFiles.Count -eq 14) ("count=" + $evFiles.Count)
Assert '证据文件均非空' ((@($evFiles | Where-Object { $_.Length -lt 20 })).Count -eq 0) ''

# 运行态仍为 0
$psPat = 'GameServer|LoginServer2|Coordinator|Auction|XMLDB|MabiMessengerServer|Authenticator_Console|redis-server|MabinogiCashShop'
$proc = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match $psPat })
Assert '服务进程仍为 0' ($proc.Count -eq 0) ("count=" + $proc.Count)

# 生产零写入旁证
$prod = 'D:\G22_CENTER\01_Server\Production'
$today = (Get-Date).Date
$touched = @(Get-ChildItem -LiteralPath $prod -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $today })
Assert 'Production 今日零文件改写' ($touched.Count -eq 0) ("touched=" + $touched.Count)
Assert 'Production 顶层仍 71 项' ((@(Get-ChildItem -LiteralPath $prod -Force)).Count -eq 71) ''

# 脚本齐全
foreach ($s in @('analyze_shop.ps1', 'collect_evidence.ps1', 'gen_shop_state.ps1', 'check.ps1', 'selfcheck.ps1', 'regen_sha256.ps1')) {
    Assert "script:$s" (Test-Path -LiteralPath (Join-Path $Root "scripts\$s")) ''
}

""
"SUMMARY: PASS=$pass FAIL=$fail TOTAL=$i"
if ($fail -eq 0) { "SELFCHECK RESULT = PASS" } else { "SELFCHECK RESULT = FAIL" }
exit $(if ($fail -eq 0) { 0 } else { 1 })
