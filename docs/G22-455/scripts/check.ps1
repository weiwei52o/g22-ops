# G22-455 check.ps1  只读断言（不写 Production、不启停服务、不执行任何 BAT）
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-455',
    [string]$Prod = 'D:\G22_CENTER\01_Server\Production'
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
function Sha([string]$p) { if (Test-Path -LiteralPath $p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash } else { 'MISSING' } }

$fail = 0; $pass = 0; $i = 0
function Assert([string]$name, [bool]$ok, [string]$detail = '') {
    $script:i++
    if ($ok) { $script:pass++; "[{0:00}] PASS  {1}  {2}" -f $script:i, $name, $detail }
    else { $script:fail++; "[{0:00}] FAIL  {1}  {2}" -f $script:i, $name, $detail }
}

"=== G22-455 CHECK RUN ==="
"TIME   = " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')
"USER   = $env:USERDOMAIN\$env:USERNAME"
"ADMIN  = " + ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
"ROOT   = $Root"
"PROD   = $Prod"
"PSVERSION = " + $PSVersionTable.PSVersion.ToString()
""

$ch1 = Join-Path $Prod 'GameServer64_ch1'
$db = Join-Path $ch1 'data\db'
$youyou = Join-Path $ch1 'data\script\Zhengzong\enternpc\youyou.mint'
$youyouHouse = Join-Path $Prod 'GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint'
$youyouNew = 'D:\g22\_newshop\server\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint'
$shangdian = Join-Path $ch1 'data\script\Zhengzong\shangdian.mint'
$npcXml = Join-Path $db 'NPC.xml'
$npcInfo = Join-Path $db 'NpcInfo.xml'
$cliNp = 'D:\G22_CENTER\02_Client\Client\data\local\xml\npcinfo.china.txt'

# --- 1 文档 5 件 ---
foreach ($d in @('REPORT.md', 'SHOP_STATE.md', 'ISSUES.md', 'FIX_PLAN.md', 'ROLLBACK.md')) {
    Assert "doc:$d" (Test-Path -LiteralPath (Join-Path $Root $d)) ''
}

# --- 2 证据 14 件 ---
$ev = @('E01_env_boundary.txt', 'E02_source_additemex.csv', 'E03_current_additemex.csv', 'E04_item_reconcile.csv',
    'E05_itemdb_namekey.csv', 'E06_shop_summary.txt', 'E07_price_sanity.csv', 'E08_youyou_mint_dump.txt',
    'E09_youyou_original_1512B.txt', 'E10_enter_residue.txt', 'E11_npc_appearance.txt', 'E12_script_source.txt',
    'E13_files_hashes.txt', 'E14_backup_inventory.txt')
$evMiss = @($ev | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Root "evidence\$_")) })
Assert 'evidence:14件齐全' ($evMiss.Count -eq 0) ("missing=" + ($evMiss -join ','))
$evEmpty = @($ev | Where-Object { $p = Join-Path $Root "evidence\$_"; (Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p).Length -lt 20) })
Assert 'evidence:均非空' ($evEmpty.Count -eq 0) ("empty=" + ($evEmpty -join ','))

# --- 3 商品对账数字 ---
$src = @(Import-Csv -LiteralPath (Join-Path $Root 'evidence\E02_source_additemex.csv'))
$cur = @(Import-Csv -LiteralPath (Join-Path $Root 'evidence\E03_current_additemex.csv'))
$rec = @(Import-Csv -LiteralPath (Join-Path $Root 'evidence\E04_item_reconcile.csv'))
Assert 'E02 源 AddItemEx 行数=62' ($src.Count -eq 62) ("rows=" + $src.Count)
Assert 'E02 生效=60 注释=2' ((@($src | Where-Object { $_.Active -eq 'True' })).Count -eq 60 -and (@($src | Where-Object { $_.Active -ne 'True' })).Count -eq 2) ''
Assert 'E03 现役行数=75 全部生效' (($cur.Count -eq 75) -and (@($cur | Where-Object { $_.Active -eq 'True' }).Count -eq 75)) ("rows=" + $cur.Count)
Assert 'E04 MATCH=59' ((@($rec | Where-Object { $_.Status -eq 'MATCH' })).Count -eq 59) ''
Assert 'E04 ONLY_IN_SHOP=16' ((@($rec | Where-Object { $_.Status -eq 'ONLY_IN_SHOP' })).Count -eq 16) ''
Assert 'E04 MISSING_IN_SHOP=1 且为 40000019' (((@($rec | Where-Object { $_.Status -eq 'MISSING_IN_SHOP' })).Count -eq 1) -and ((@($rec | Where-Object { $_.Status -eq 'MISSING_IN_SHOP' }))[0].ItemId -eq '40000019')) ''
Assert 'E04 COMMENTED_BOTH=2' ((@($rec | Where-Object { $_.Status -eq 'COMMENTED_BOTH' })).Count -eq 2) ''
Assert 'E03 16 件便民品在 [0]/[1]' ((@($cur | Where-Object { $_.Tab -in '[0]药水与恢复', '[1]便利与材料' })).Count -eq 16) ''

# --- 4 现役脚本身份（三处同哈希）---
$hY = Sha $youyou
Assert 'youyou.mint sha=8FC4DABA…FFCF2' ($hY -eq '8FC4DABAF3D5F507F7D43A09535681BC7D2821D32E9C79B5BED8BDCB878FFCF2') ("sha=" + $hY)
Assert 'youyou.mint 13896B / 150 行' (((Get-Item -LiteralPath $youyou).Length -eq 13896) -and ((@([IO.File]::ReadAllLines($youyou, [Text.Encoding]::Unicode))).Count -eq 150)) ''
Assert 'youyou.mint ch1=house=_newshop 三处同哈希' ((Sha $youyouHouse) -eq $hY -and (Sha $youyouNew) -eq $hY) ''
$yb = [IO.File]::ReadAllBytes($youyou)
Assert 'youyou.mint UTF-16LE BOM(FF FE)' (($yb[0] -eq 0xFF) -and ($yb[1] -eq 0xFE)) ''

# --- 5 「进入回忆」入口静态已删 ---
$ytxt = [IO.File]::ReadAllText($youyou, [Text.Encoding]::Unicode)
Assert '@enter 命中=0' (-not $ytxt.Contains('@enter')) ''
Assert 'player.Move( 命中=0' (-not $ytxt.Contains('player.Move(')) ''
Assert '进入回忆 按钮命中=0' (-not $ytxt.Contains("title='进入回忆'")) ''
Assert 'OnTalk 仅 @shop/@bye 两按钮' ((($ytxt -match "keyword='@shop'") -and ($ytxt -match "keyword='@bye'") -and ([regex]::Matches($ytxt, "keyword='")).Count -eq 2)) ''
$e09 = ReadUtf8 -Path (Join-Path $Root 'evidence\E09_youyou_original_1512B.txt')
Assert 'E09 历史原版保留 @enter 与 Move(4038' (($e09 -match '@enter') -and ($e09 -match 'player\.Move\(4038, 4653, 3599\)')) ''
Assert 'E10 记录现役 0 / 原版有' ((ReadUtf8 (Join-Path $Root 'evidence\E10_enter_residue.txt')) -match '命中 = 0') ''

# --- 6 商店结构 ---
Assert 'AddTab 4 个' (([regex]::Matches($ytxt, 'npcshop\.AddTab\(')).Count -eq 4) ''
Assert 'AddItemEx 75 行' (([regex]::Matches($ytxt, 'npcshop\.AddItemEx\(')).Count -eq 75) ''
Assert 'CreateShop(`Shop_youyou`, true) 存在' ($ytxt.Contains('me.CreateShop(`Shop_youyou`, true)')) ''
Assert 'OpenNPCShop(me) 存在于 @shop 分支' ($ytxt.Contains('player.OpenNPCShop(me)')) ''
Assert '无 stock/limit/currency 参数' (-not ($ytxt -match 'stock:|limit:|currency:')) ''

# --- 7 NPC 外观与名称 ---
$npcLines = [IO.File]::ReadAllLines($npcXml, [Text.Encoding]::Unicode)
$youBlock = @()
for ($k = 0; $k -lt $npcLines.Count; $k++) {
    if ($npcLines[$k] -match '<npc name="_youyou">') { $youBlock = @($npcLines[$k..($k + 12)]); break }
}
$youText = $youBlock -join "`n"
Assert '_youyou race=10001' ($youText -match 'race="10001"') ''
Assert '_youyou 不含娜儿族 race' (-not ($youText -match 'Nao_')) ''
Assert '_youyou region=14' ($youText -match 'region="14"') ''
Assert '_youyou 三件外观道具在位' (($youText -match '2200418') -and ($youText -match '2400190') -and ($youText -match '2120300')) ''
$ni = ReadUtf8 -Path $npcInfo
Assert 'NpcInfo 7348 LocalName=幽幽（字面量）' ($ni -match 'NpcInfo ID="7348"[^>]*LocalName="幽幽"') ''
Assert 'NpcInfo 7300/7301/7302 仍指 10034（娜儿键）' (([regex]::Matches($ni, 'NpcInfo ID="730[012]"[^>]*_LT\[xml\.npcinfo\.10034\]')).Count -eq 3) ''
$npTxt = ReadUtf8 -Path $cliNp
Assert '客户端 npcinfo 表无「幽幽」键' (-not $npTxt.Contains('幽幽')) ''
Assert '客户端 10034=娜儿 / 10033=内文 存在' (($npTxt -match '10034\s*娜儿') -and ($npTxt -match '10033\s*内文')) ''

# --- 8 shangdian.mint 版本与加载归属 ---
$sd1 = Sha $shangdian
Assert 'shangdian.mint 现役 sha=7F5E94AE…127DBB' ($sd1 -eq '7F5E94AE6FE8E4CE2C7F8B2AF76ABED55ACF6A81F4D02D21E83F6082C7127DBB') ("sha=" + $sd1)
$sdCopies = @(
    (Join-Path $Prod 'GameServer64_house\data\script\Zhengzong\shangdian.mint'),
    (Join-Path $Prod 'Coordinator64\data\script\Zhengzong\shangdian.mint'),
    (Join-Path $Prod 'AuctionServer\data\script\Zhengzong\shangdian.mint'))
$sdBad = @($sdCopies | Where-Object { (Sha $_) -ne $sd1 })
Assert 'shangdian.mint 四份 GameServer/Coord/Auction 同哈希' ($sdBad.Count -eq 0) ("diff=" + ($sdBad -join ','))
$sdLogin = Join-Path $Prod 'LoginServer64\data\script\Zhengzong\shangdian.mint'
Assert 'LoginServer 副本为另一版本（320 条，非现役）' (((Sha $sdLogin) -ne $sd1) -and ((Get-Item -LiteralPath $sdLogin).Length -eq 71768)) ''
$link = ReadUtf8 -Path (Join-Path $db 'NPCScriptLink_KOR.xml')
Assert 'NPCScriptLink 绑定 shangdian01-03 与 youyou' ((($link -match 'name="shangdian01"') -and ($link -match 'name="shangdian03"') -and ($link -match 'name="youyou" script="data/script/Zhengzong/enternpc/youyou.mint"'))) ''
Assert 'E12 记录 Shop_youyou 在 data\db 中 0 命中' ((ReadUtf8 (Join-Path $Root 'evidence\E12_script_source.txt')) -match 'none（0 命中）') ''

# --- 9 价格与套利 ---
$pr = @(Import-Csv -LiteralPath (Join-Path $Root 'evidence\E07_price_sanity.csv'))
Assert 'E07 套利项=0' ((@($pr | Where-Object { $_.Arbitrage -eq 'YES' })).Count -eq 0) ''
Assert 'E07 20 亿档=3 条' ((@($pr | Where-Object { $_.NearInt32Max -eq 'YES' })).Count -eq 3) ''

# --- 10 运行态：未启停 ---
$psPat = 'GameServer|LoginServer2|Coordinator|Auction|XMLDB|MabiMessengerServer|Authenticator_Console|redis-server|MabinogiCashShop'
$proc = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match $psPat })
Assert '服务进程数=0（未启停）' ($proc.Count -eq 0) ("count=" + $proc.Count)
$ports = @(11000, 11001, 11002, 11020, 11021, 21000, 21001, 12000, 12001)
$listen = @($ports | Where-Object { Get-NetTCPConnection -LocalPort $_ -State Listen -ErrorAction SilentlyContinue })
Assert '9 端口全 CLOSED' ($listen.Count -eq 0) ("listening=" + ($listen -join ','))
$cloud = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'ecloud|CloudSync|189cloud' })
Assert '天翼云盘进程=0' ($cloud.Count -eq 0) ("count=" + $cloud.Count)

# --- 11 生产零写入 ---
$today = (Get-Date).Date
$touched = @(Get-ChildItem -LiteralPath $Prod -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $today })
Assert 'Production 今日零文件改写' ($touched.Count -eq 0) ("touched=" + (($touched | Select-Object -First 5 | ForEach-Object { $_.Name }) -join ','))
Assert 'Production 顶层仍 71 项' ((@(Get-ChildItem -LiteralPath $Prod -Force)).Count -eq 71) ''

# --- 12 保护文件 5 项 ---
$prot = @{
    'D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md'                     = '8E1433EA23B65209'
    'D:\g20s2\docs\G20魔改知识档案.md'                                        = '0017942113058555'
    'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'                = '38AA6F43C65744B2'
    'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1'             = '2C1990F8F3CE3753'
    'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1'                = 'F0683B94596997B2'
}
$protBad = @()
foreach ($k in $prot.Keys) {
    if (-not (Test-Path -LiteralPath $k)) { $protBad += "$k(MISSING)"; continue }
    $ph = (Get-FileHash -LiteralPath $k -Algorithm SHA256).Hash.Substring(0, 16)
    if ($ph -ne $prot[$k]) { $protBad += "$k($ph)" }
}
Assert '保护文件 5 项哈希未变' ($protBad.Count -eq 0) ("diff=" + ($protBad -join ','))

# --- 13 文档口径 ---
$rep = ReadUtf8 -Path (Join-Path $Root 'REPORT.md')
Assert 'REPORT 含 NOT TESTED' ($rep -match 'NOT TESTED') ''
Assert 'REPORT 含 BLOCKED' ($rep -match 'BLOCKED') ''
Assert 'REPORT 声明生产零写入' ($rep -match '生产零写入|今日零文件改写') ''
$badPass = @(($rep -split "`r?`n") | Where-Object { ($_ -match 'PASS') -and ($_ -match '打开|购买|扣款|成交') -and ($_ -notmatch 'NOT TESTED') })
Assert 'REPORT 未把运行类写成 PASS' ($badPass.Count -eq 0) ("hits=" + $badPass.Count)
$iss = ReadUtf8 -Path (Join-Path $Root 'ISSUES.md')
Assert 'ISSUES 含 I-01..I-10' ((($iss -match 'I-01') -and ($iss -match 'I-10'))) ''
Assert 'ISSUES 区分 FAIL/BLOCKED/NOT TESTED' (($iss -match 'FAIL') -and ($iss -match 'BLOCKED') -and ($iss -match 'NOT TESTED')) ''
$fix = ReadUtf8 -Path (Join-Path $Root 'FIX_PLAN.md')
Assert 'FIX_PLAN 全部 NOT IMPLEMENTED' (($fix -match 'NOT IMPLEMENTED') -and ($fix -match '待授权|待拍板')) ''
$rb = ReadUtf8 -Path (Join-Path $Root 'ROLLBACK.md')
Assert 'ROLLBACK 禁用 force/reset --hard' (($rb -match 'push --force') -and ($rb -match 'reset --hard')) ''
Assert 'ROLLBACK 声明新 tag 收口且不移既有 tag' (($rb -match 'g22-455-final') -and ($rb -match '不移动任何既有 tag')) ''
$shop = ReadUtf8 -Path (Join-Path $Root 'SHOP_STATE.md')
Assert 'SHOP_STATE 含 75 行表与 62 行表' (($shop -match '现役 75 条逐项核对表') -and ($shop -match '源脚本 62 条逐项核对表')) ''
Assert 'SHOP_STATE 含 40000019 缺口结论' ($shop -match '40000019') ''

# --- 14 Git 工作区 ---
$git = 'C:\Program Files\Git\cmd\git.exe'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$status = @(& $git -C $repo status --porcelain 2>$null)
$prodStaged = @($status | Where-Object { $_ -match '01_Server|Production' })
Assert '仓库无 Production 相关改动' ($prodStaged.Count -eq 0) ("hits=" + ($prodStaged -join ' | '))
$wt = @($status | Where-Object { $_ -match '^\?\?' -and $_ -match 'watch_ch01' })
Assert '历史未跟踪件保持未跟踪' ($wt.Count -eq 1) ("hits=" + $wt.Count)

# --- 15 SHA256SUMS ---
$sumFile = Join-Path $Root 'SHA256SUMS.txt'
$bad = @()
if (Test-Path -LiteralPath $sumFile) {
    foreach ($line in (ReadUtf8Lines -Path $sumFile)) {
        $sp = $line.IndexOf('  ')
        if ($sp -lt 0) { $bad += "BADLINE:$line"; continue }
        $hash = $line.Substring(0, $sp).Trim()
        $rel = $line.Substring($sp + 2).Trim()
        $fp = Join-Path $Root $rel
        if (-not (Test-Path -LiteralPath $fp)) { $bad += "$rel(MISSING)"; continue }
        if ((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -ne $hash) { $bad += $rel }
    }
    Assert 'SHA256SUMS 全部 MATCH' ($bad.Count -eq 0) ("bad=" + ($bad -join ','))
} else {
    Assert 'SHA256SUMS 全部 MATCH' $false 'file missing'
}

""
"SUMMARY: PASS=$pass FAIL=$fail TOTAL=$i"
if ($fail -eq 0) { "CHECK RESULT = PASS" } else { "CHECK RESULT = FAIL" }
exit $(if ($fail -eq 0) { 0 } else { 1 })
