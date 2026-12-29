# G22-460R-1 门禁自检：33 项（S 结构 / H 清单 / P 生产零变更 / C 补正口径）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-1')
$ErrorActionPreference = 'Stop'

$script:pass = 0
$script:fail = 0
$script:fails = @()

function Get-HashOf([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Get-LenOf([string]$p) { (Get-Item -LiteralPath $p).Length }
function Raw([string]$p) { Get-Content -LiteralPath $p -Raw -Encoding UTF8 }
function Has([string]$p, [string]$pat) { if (-not (Test-Path -LiteralPath $p)) { return $false }; return ((Raw $p) -match [regex]::Escape($pat)) }
function T([string]$id, [string]$desc, [scriptblock]$test) {
    $ok = $false; $err = ''
    try { $ok = [bool](& $test) } catch { $ok = $false; $err = $_.Exception.Message }
    if ($ok) { $script:pass++; Write-Output ("  [PASS] {0}  {1}" -f $id, $desc) }
    else { $script:fail++; $script:fails += "$id $desc"; Write-Output ("  [FAIL] {0}  {1}" -f $id, $desc); if ($err) { Write-Output ("         ERR: " + $err) } }
}

$evs = @(
    'E02_ORIGINAL_ERROR.txt', 'E02R_xml_stats_corrected.txt',
    'E12_expire_scope.txt', 'E13_price_currency_scope.txt', 'E14_id_mapping.txt'
)
$scs = @('xml_stats.ps1', 'collect_corrections.ps1', 'make_manifest.ps1', 'check.ps1', 'selfcheck.ps1', 'run_check.ps1')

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

Write-Output '=== G22-460R-1 CHECK ==='
Write-Output ("Root = " + $Root)
Write-Output ("UTC  = " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
Write-Output ''
Write-Output '[S] 交付物结构与脚本数量一致性'

T 'S-01' 'REPORT.md 存在且 >= 6000 B' { (Get-LenOf "$Root\REPORT.md") -ge 6000 }
T 'S-02' 'CORRECTION_LOG.md 存在且 >= 5000 B' { (Get-LenOf "$Root\CORRECTION_LOG.md") -ge 5000 }
T 'S-03' 'ROLLBACK.md 存在且 >= 2500 B' { (Get-LenOf "$Root\ROLLBACK.md") -ge 2500 }
T 'S-04' 'evidence 5 件齐全' {
    $n = 0; foreach ($e in $evs) { if (Test-Path -LiteralPath "$Root\evidence\$e") { $n++ } }
    $n -eq 5
}
T 'S-05' 'scripts 6 件齐全（含 xml_stats 与 collect_corrections）' {
    $n = 0; foreach ($s in $scs) { if (Test-Path -LiteralPath "$Root\scripts\$s") { $n++ } }
    $n -eq 6
}
T 'S-06' '脚本数量动态一致：scripts\*.ps1 条数 == manifest S 行条数，且逐行文件存在' {
    $rows = Import-Csv -LiteralPath "$Root\EVIDENCE_MANIFEST.csv"
    $srows = @($rows | Where-Object { $_.id -like 'S-*' })
    $actual = @(Get-ChildItem -LiteralPath "$Root\scripts" -Filter *.ps1 -File)
    $exists = $true
    foreach ($r in $srows) { if (-not (Test-Path -LiteralPath $r.path)) { $exists = $false; break } }
    ($actual.Count -eq $srows.Count) -and $exists -and ($actual.Count -ge 1)
}

Write-Output ''
Write-Output '[H] 清单与哈希'

T 'H-07' 'EVIDENCE_MANIFEST.csv >= 14 数据行' { (Import-Csv -LiteralPath "$Root\EVIDENCE_MANIFEST.csv").Count -ge 14 }
T 'H-08' 'SHA256SUMS.txt >= 14 行' {
    @(Get-Content -LiteralPath "$Root\SHA256SUMS.txt" | Where-Object { $_ -match '^[0-9A-Fa-f]{64} ' }).Count -ge 14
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
Write-Output '[P] 生产零变更（P-11..P-19 逐项复检）'
foreach ($b in $B) {
    $item = $b
    T $item.id ("{0} 哈希未变" -f $item.name) {
        (Test-Path -LiteralPath $item.path) -and ((Get-HashOf $item.path) -eq $item.hash)
    }
}

Write-Output ''
Write-Output '[C] 补正口径与一致性'

T 'C-20' 'CORRECTION_LOG 含 C1..C4 四章' {
    $f = "$Root\CORRECTION_LOG.md"
    (Has $f '## C1') -and (Has $f '## C2') -and (Has $f '## C3') -and (Has $f '## C4')
}
T 'C-21' 'CORRECTION_LOG 保留 460 错误原文引用（不删历史）' {
    Has "$Root\CORRECTION_LOG.md" '全库 onuse_client= 出现次数: 0'
}
T 'C-22' 'E02R 含四方法 + 1049 + 错误口径 0' {
    $f = "$Root\evidence\E02R_xml_stats_corrected.txt"
    $n = ([regex]::Matches((Raw $f), '1049')).Count
    (Has $f '方法 1') -and (Has $f '方法 2') -and (Has $f '方法 3') -and (Has $f '方法 4') -and ($n -ge 3) -and (Has $f '&quot;')
}
T 'C-23' 'E02 原始错误副本存在且保留错误的 0' {
    $f = "$Root\evidence\E02_ORIGINAL_ERROR.txt"
    (Has $f 'onuse_client=') -and (Has $f '出现次数: 0')
}
T 'C-24' 'ROLLBACK 统一 P-11..P-19 且不含 P-01..P-08' {
    $f = "$Root\ROLLBACK.md"
    (Has $f 'P-11') -and (Has $f 'P-19') -and (-not (Has $f 'P-01')) -and (-not (Has $f 'P-08'))
}
T 'C-25' 'ROLLBACK 声明无生产回滚 + 产物清理方式' {
    (Has "$Root\ROLLBACK.md" '不需要生产回滚') -and (Has "$Root\ROLLBACK.md" '清理方式')
}
T 'C-26' 'REPORT 期限三层口径、不出现确定性「永久」' {
    $f = "$Root\REPORT.md"
    (Has $f '无显式 expire') -and (Has $f 'Category 含 expiring') -and (Has $f 'BLOCKED') -and (-not (Has $f '永久'))
}
T 'C-27' 'REPORT 价格降级为候选区间、货币未确认、无最终定价字样' {
    $f = "$Root\REPORT.md"
    (Has $f '候选讨论区间') -and (Has $f '货币单位') -and (-not (Has $f '最终定价')) -and (-not (Has $f '已批准售价'))
}
T 'C-28' 'REPORT 保留 460 提交与 tag（325efdd / g22-460-final）' {
    $f = "$Root\REPORT.md"
    (Has $f '325efdd19ccf34f483d8d89ce0bb71fd48ec6f9d') -and (Has $f 'g22-460-final')
}
T 'C-29' 'REPORT 标 NOT TESTED 且不把静态写成实机 PASS' {
    $f = "$Root\REPORT.md"
    (Has $f 'NOT TESTED') -and (-not (Has $f '实机验证通过'))
}
T 'C-30' 'REPORT 写明停止点（不进入 G22-461）' { Has "$Root\REPORT.md" '不进入 G22-461' }
T 'C-31' 'E12 三层分离且含 expiring 令牌事实' {
    $f = "$Root\evidence\E12_expire_scope.txt"
    (Has $f '层 1') -and (Has $f '层 2') -and (Has $f '层 4') -and (Has $f 'expiring') -and (Has $f 'BLOCKED')
}
T 'C-32' 'E13 含货币未确认、候选区间、官方锚点' {
    $f = "$Root\evidence\E13_price_currency_scope.txt"
    (Has $f '货币') -and (Has $f '候选讨论区间') -and (Has $f '锚点') -and (Has $f 'BLK-01')
}
T 'C-33' 'E14 编号映射含 S-06 与 P-11..P-19' {
    $f = "$Root\evidence\E14_id_mapping.txt"
    (Has $f 'S-06') -and (Has $f 'P-11') -and (Has $f 'P-19')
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
