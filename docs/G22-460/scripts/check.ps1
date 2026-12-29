# G22-460 门禁自检：31 项（S 结构 / H 清单 / P 生产零变更 / C 口径）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460')
$ErrorActionPreference = 'Stop'

$script:pass = 0
$script:fail = 0
$script:fails = @()

function Get-HashOf([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Get-LenOf([string]$p) { (Get-Item -LiteralPath $p).Length }
function Has([string]$p, [string]$pat) {
    if (-not (Test-Path -LiteralPath $p)) { return $false }
    return ((Get-Content -LiteralPath $p -Raw -Encoding UTF8) -match [regex]::Escape($pat))
}
function T([string]$id, [string]$desc, [scriptblock]$test) {
    $ok = $false
    $err = ''
    try { $ok = [bool](& $test) } catch { $ok = $false; $err = $_.Exception.Message }
    if ($ok) {
        $script:pass++
        Write-Output ("  [PASS] {0}  {1}" -f $id, $desc)
    } else {
        $script:fail++
        $script:fails += "$id $desc"
        Write-Output ("  [FAIL] {0}  {1}" -f $id, $desc)
        if ($err) { Write-Output ("         ERR: " + $err) }
    }
}

$docs = @('REPORT.md', 'ITEM_COMPARISON.md', 'BLOCKER_MATRIX.md', 'ROLLBACK.md')
$evs = @(
    'E01_env_and_hashes.txt', 'E02_itemdb_nodes.txt', 'E03_baseline_compare.txt',
    'E04_shop_entries.txt', 'E05_price_matrix.txt', 'E06_official_scripts.txt',
    'E07_client_text.txt', 'E08_459_inherited.txt', 'E09_duplicate_matrix.txt',
    'E10_npc_and_shop.txt'
)
$scs = @('collect_evidence.ps1', 'check.ps1', 'selfcheck.ps1', 'run_check.ps1')

$P = 'D:\G22_CENTER\01_Server\Production'
$B = @(
    @{ id = 'P-11'; name = 'itemdb.xml(现役 ch1)'; path = "$P\GameServer64_ch1\data\db\itemdb.xml"; hash = '94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021' },
    @{ id = 'P-12'; name = 'NPC.xml(现役 ch1)'; path = "$P\GameServer64_ch1\data\db\NPC.xml"; hash = '456B33A6B0D96EAFB55F3AB4BA596EB3F56F34F9970BB3C84EC58A08F796B5EE' },
    @{ id = 'P-13'; name = 'NPCScriptLink_KOR.xml'; path = "$P\GameServer64_ch1\data\db\NPCScriptLink_KOR.xml"; hash = '771C96F1DE77098E447048EB0AE18FE2181EF2D0E37EB9B0D4EE8F902D65C444' },
    @{ id = 'P-14'; name = 'youyou.mint'; path = "$P\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint"; hash = '91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF' },
    @{ id = 'P-15'; name = 'shangdian.mint'; path = "$P\GameServer64_ch1\data\script\Zhengzong\shangdian.mint"; hash = '7F5E94AE6FE8E4CE2C7F8B2AF76ABED55ACF6A81F4D02D21E83F6082C7127DBB' },
    @{ id = 'P-16'; name = 'ItemDB.china.txt(客户端)'; path = 'D:\G22_CENTER\02_Client\Client\data\local\xml\ItemDB.china.txt'; hash = '7446FC66497856BAC162B6E7A9FF42C8E97670444712439069DDFD6D089BE926' },
    @{ id = 'P-17'; name = 'shangdian.mint(data_2025原版)'; path = "$P\LoginServer64\data_2025原版\script\Zhengzong\shangdian.mint"; hash = 'BE8664E44D2C8B951E9932247397D47C19C034FAADBBBC2251FB39C0FFFF528B' },
    @{ id = 'P-18'; name = 'StandardD64.dll(ch1)'; path = "$P\GameServer64_ch1\StandardD64.dll"; hash = 'FBE931A1AC3601E4A7A7510BEEBF3DA1AFF8DEB1A3C2A35086147DE4BDB7C035' },
    @{ id = 'P-19'; name = 'Client.exe'; path = 'D:\G22_CENTER\02_Client\Client\Client.exe'; hash = '188BFB0C197B2A0D6D01572C79CE0F0B926088F70CB26E405006824507F4ED70' }
)

Write-Output '=== G22-460 CHECK ==='
Write-Output ("Root = " + $Root)
Write-Output ("UTC  = " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
Write-Output ''
Write-Output '[S] 交付物结构'

T 'S-01' 'REPORT.md 存在且 >= 8000 B' { (Get-LenOf "$Root\REPORT.md") -ge 8000 }
T 'S-02' 'ITEM_COMPARISON.md 存在且 >= 4000 B' { (Get-LenOf "$Root\ITEM_COMPARISON.md") -ge 4000 }
T 'S-03' 'BLOCKER_MATRIX.md 存在且 >= 3000 B' { (Get-LenOf "$Root\BLOCKER_MATRIX.md") -ge 3000 }
T 'S-04' 'ROLLBACK.md 存在且 >= 1500 B' { (Get-LenOf "$Root\ROLLBACK.md") -ge 1500 }
T 'S-05' 'evidence 10 件齐全' {
    $n = 0; foreach ($e in $evs) { if (Test-Path -LiteralPath "$Root\evidence\$e") { $n++ } }
    $n -eq 10
}
T 'S-06' 'scripts 4 件齐全' {
    $n = 0; foreach ($s in $scs) { if (Test-Path -LiteralPath "$Root\scripts\$s") { $n++ } }
    $n -eq 4
}

Write-Output ''
Write-Output '[H] 清单与哈希'

T 'H-07' 'EVIDENCE_MANIFEST.csv >= 18 数据行' {
    $c = (Import-Csv -LiteralPath "$Root\EVIDENCE_MANIFEST.csv").Count; $c -ge 18
}
T 'H-08' 'SHA256SUMS.txt >= 20 行' {
    @(Get-Content -LiteralPath "$Root\SHA256SUMS.txt" | Where-Object { $_ -match '^[0-9A-Fa-f]{64} ' }).Count -ge 20
}
T 'H-09' 'manifest 内每个 sha256 与文件实算一致' {
    $ok = $true
    foreach ($r in (Import-Csv -LiteralPath "$Root\EVIDENCE_MANIFEST.csv")) {
        if (-not (Test-Path -LiteralPath $r.path)) { $ok = $false; break }
        if ((Get-HashOf $r.path) -ne $r.sha256) { $ok = $false; break }
    }
    $ok
}
T 'H-10' 'SUMS 内每个 sha256 与文件实算一致' {
    $ok = $true
    foreach ($line in (Get-Content -LiteralPath "$Root\SHA256SUMS.txt")) {
        if ($line -notmatch '^([0-9A-Fa-f]{64})  (.+)$') { continue }
        $h = $Matches[1]; $p = $Matches[2].Trim()
        if (-not (Test-Path -LiteralPath $p)) { $ok = $false; break }
        if ((Get-HashOf $p) -ne $h) { $ok = $false; break }
    }
    $ok
}

Write-Output ''
Write-Output '[P] 生产零变更（基线哈希逐项复检）'
foreach ($b in $B) {
    $item = $b
    T $item.id ("{0} 哈希未变" -f $item.name) {
        (Test-Path -LiteralPath $item.path) -and ((Get-HashOf $item.path) -eq $item.hash)
    }
}

Write-Output ''
Write-Output '[C] 口径与内容'

T 'C-20' 'REPORT 含三问直答（Q1/Q2/Q3）' {
    (Has "$Root\REPORT.md" '三个问题的直接回答') -and (Has "$Root\REPORT.md" 'Q1：') -and (Has "$Root\REPORT.md" 'Q2：') -and (Has "$Root\REPORT.md" 'Q3：')
}
T 'C-21' 'REPORT 含四组价格区间（单张/小包/优质/整箱）' {
    (Has "$Root\REPORT.md" '400–500') -and (Has "$Root\REPORT.md" '3500–5000') -and (Has "$Root\REPORT.md" '5000–8000') -and (Has "$Root\REPORT.md" '300000–500000')
}
T 'C-22' 'REPORT 分层 A/B/C 且 C 类标 NOT TESTED、不写 PASS' {
    (Has "$Root\REPORT.md" 'C 实机验证') -and (Has "$Root\REPORT.md" 'NOT TESTED') -and (-not (Has "$Root\REPORT.md" '实机验证通过'))
}
T 'C-23' 'REPORT 标明 40000019 为技能F级激活币' {
    (Has "$Root\REPORT.md" '40000019') -and (Has "$Root\REPORT.md" 'Skill Rank F Activation Coin')
}
T 'C-24' 'ITEM_COMPARISON 覆盖 7 个 ID' {
    $f = "$Root\ITEM_COMPARISON.md"
    (Has $f '85033') -and (Has $f '85034') -and (Has $f '85101') -and (Has $f '63027') -and (Has $f '85533') -and (Has $f '85534') -and (Has $f '63736')
}
T 'C-25' 'ITEM_COMPARISON 含不可写结论段（防冒认）' {
    (Has "$Root\ITEM_COMPARISON.md" '不可写（本轮明确不写）') -and (Has "$Root\ITEM_COMPARISON.md" 'NOT TESTED')
}
T 'C-26' 'BLOCKER_MATRIX 含 BLK-01..BLK-12' {
    $ok = $true
    for ($i = 1; $i -le 12; $i++) {
        $k = 'BLK-{0:D2}' -f $i
        if (-not (Has "$Root\BLOCKER_MATRIX.md" $k)) { $ok = $false; break }
    }
    $ok
}
T 'C-27' 'ROLLBACK 声明无生产回滚 + 产物清理方式' {
    (Has "$Root\ROLLBACK.md" '不需要生产回滚') -and (Has "$Root\ROLLBACK.md" '调查产物的清理方式')
}
T 'C-28' 'E02/E03 四件原文与三基线对照' {
    $e2 = "$Root\evidence\E02_itemdb_nodes.txt"; $e3 = "$Root\evidence\E03_baseline_compare.txt"
    $n = ([regex]::Matches((Get-Content -LiteralPath $e2 -Raw -Encoding UTF8), [regex]::Escape('prepareskill(50003)'))).Count
    (Has $e2 '85033') -and (Has $e2 '85034') -and (Has $e2 '85101') -and (Has $e2 '63027') -and ($n -ge 4) -and (Has $e3 '85033') -and (Has $e3 '85101')
}
T 'C-29' 'E04/E07 商城条目与客户端文本证据' {
    $e4 = "$Root\evidence\E04_shop_entries.txt"; $e7 = "$Root\evidence\E07_client_text.txt"
    (Has $e4 'youyou.mint') -and (Has $e4 'shangdian.mint') -and (Has $e4 '40000019') -and (Has $e7 '40316')
}
T 'C-30' 'E05/E06 价格矩阵与官方脚本证据' {
    $e5 = "$Root\evidence\E05_price_matrix.txt"; $e6 = "$Root\evidence\E06_official_scripts.txt"
    (Has $e5 'warp_scroll') -and (Has $e5 '86') -and (Has $e5 '333') -and (Has $e6 'pierrick') -and (Has $e6 '10080')
}
T 'C-31' 'E08/E09/E10 承接证据、引用矩阵、NPC 落位' {
    $e8 = "$Root\evidence\E08_459_inherited.txt"; $e9 = "$Root\evidence\E09_duplicate_matrix.txt"; $e10 = "$Root\evidence\E10_npc_and_shop.txt"
    (Has $e8 '50003') -and (Has $e9 '0 命中') -and (Has $e10 '_shangdian01')
}

Write-Output ''
Write-Output ("SUMMARY PASS={0} FAIL={1} TOTAL={2}" -f $script:pass, $script:fail, ($script:pass + $script:fail))
if ($script:fail -gt 0) {
    Write-Output 'FAILED ITEMS:'
    $script:fails | ForEach-Object { Write-Output ('  - ' + $_) }
    Write-Output 'CHECK RESULT: FAIL'
    exit 1
} else {
    Write-Output 'CHECK RESULT: PASS'
    exit 0
}
