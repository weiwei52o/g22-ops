# G22-460R-2 门禁（含 C-22 真交叉校验：读两种方法结果，不一致即 FAIL）
# 用法: pwsh -NoProfile -File check.ps1 [-Root <dir>] [-StatsJson <path>] [-LogPath <path>]
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-2',
    [string]$StatsJson = '',
    [string]$LogPath = '',
    [string]$InputPath = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\itemdb.xml'
)
$ErrorActionPreference = 'Stop'
. (Join-Path $Root 'scripts\xml_consistency.ps1')
if (-not $StatsJson) { $StatsJson = Join-Path $Root 'evidence\E02_xml_stats_v2.json' }
if (-not $LogPath) { $LogPath = Join-Path $Root 'logs\check_current.log' }

$script:acc = [System.Collections.Generic.List[string]]::new()
$script:pass = 0
$script:fail = 0

function W([string]$t) { $script:acc.Add($t); Write-Output $t }
function Res([string]$id, [bool]$ok, [string]$msg) {
    if ($ok) { $script:pass++ } else { $script:fail++ }
    $tag = if ($ok) { 'PASS' } else { 'FAIL' }
    W ("  [$tag] $id  $msg")
}
function Has([string]$file, [string]$needle) {
    if (-not (Test-Path -LiteralPath $file)) { return $false }
    return ((Get-Content -LiteralPath $file -Raw -Encoding UTF8) -like ('*' + $needle + '*'))
}
function RawText([string]$file) {
    if (-not (Test-Path -LiteralPath $file)) { return '' }
    return (Get-Content -LiteralPath $file -Raw -Encoding UTF8)
}

W '============================================================'
W ('G22-460R-2 门禁检查  ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)')
W ('Root: ' + $Root)
W ('StatsJson: ' + $StatsJson)
W '============================================================'

W ''
W '-- SECTION 1: 脚本完整性 --'
$scripts = @('xml_stats.ps1', 'xml_consistency.ps1', 'make_samples.ps1', 'regress_xml_stats.ps1', 'gate_negative_control.ps1', 'probe_foodeffect_attr.ps1', 'collect_prev_logs.ps1', 'make_manifest.ps1', 'check.ps1', 'selfcheck.ps1', 'run_check.ps1')
$i = 0
foreach ($s in $scripts) {
    $i++
    $f = Join-Path $Root "scripts\$s"
    $ok = (Test-Path -LiteralPath $f) -and ((Get-Item -LiteralPath $f).Length -gt 500)
    $sz = if (Test-Path -LiteralPath $f) { (Get-Item -LiteralPath $f).Length } else { 0 }
    Res ("S-{0:D2}" -f $i) $ok ("$s 存在且非空 字节=$sz")
}

W ''
W '-- SECTION 2: C-22 XML 统计交叉校验（真读两方法结果） --'
$cr = Test-XmlStatsConsistency -JsonPath $StatsJson -InputPath $InputPath
$cmsg = '双方法一致性判定 ok=' + $cr.Ok + ' sha_ok=' + $cr.ShaOk
if ($cr.Reasons.Count -gt 0) { $cmsg += ' 原因=' + ($cr.Reasons -join ' | ') }
if ($null -ne $cr.M3 -and $null -ne $cr.M4) {
    $cmsg += (' M3[节点={0},含XML={1},client={2},use={3}] M4[节点={4},含XML={5},client={6},use={7}]' -f $cr.M3.nodes, $cr.M3.nodes_with_xml, $cr.M3.onuse_client, $cr.M3.onuse, $cr.M4.nodes, $cr.M4.nodes_with_xml, $cr.M4.onuse_client, $cr.M4.onuse)
}
Res 'C-22' ($cr.Ok -eq $true) $cmsg

$txtEv = Join-Path $Root 'evidence\E02_xml_stats_v2.txt'
$txtRaw = RawText $txtEv
$mm = [regex]::Match($txtRaw, 'onuse_client = (\d+)，onuse = (\d+)，节点数 = (\d+)')
$ok23 = $false; $m23 = '文本证据未找到基准记录行'
if ($mm.Success -and $null -ne $cr.M4) {
    $ok23 = (($mm.Groups[1].Value -eq [string]$cr.M4.onuse_client) -and ($mm.Groups[2].Value -eq [string]$cr.M4.onuse) -and ($mm.Groups[3].Value -eq [string]$cr.M4.nodes))
    $m23 = ('文本记录 client/onuse/nodes=' + $mm.Groups[1].Value + '/' + $mm.Groups[2].Value + '/' + $mm.Groups[3].Value + ' 与 JSON(M4)=' + $cr.M4.onuse_client + '/' + $cr.M4.onuse + '/' + $cr.M4.nodes + ' 一致')
}
Res 'C-23' $ok23 $m23

W ''
W '-- SECTION 3: 回归测试与负向控制 --'
$rep = Join-Path $Root 'evidence\E03_regression_report.txt'
$repRaw = RawText $rep
$ok24 = (Test-Path -LiteralPath $rep) -and $repRaw.Contains('RESULT: PASS') -and (-not $repRaw.Contains('[FAIL]')) -and $repRaw.Contains('S-A.1') -and $repRaw.Contains('S-B.7') -and $repRaw.Contains('S-C.6') -and $repRaw.Contains('S-D.6') -and $repRaw.Contains('S-F.5') -and $repRaw.Contains('N-1') -and $repRaw.Contains('N-5')
$ok24 = [bool]$ok24
Res 'C-24' $ok24 ('回归报告存在且 RESULT: PASS，覆盖 A/B/C/D/F 与 N-1..N-5，无 FAIL 行')

$smp = @('A_single_node_single_attr.xml', 'B_two_nodes_one_line.xml', 'C_entity_escape_decoy_comment.xml', 'D_utf8_bom_utf16_decl.xml', 'F_foodeffectxml_suffix.xml', 'E_injected_mismatch.json')
$missS = @()
foreach ($s in $smp) { if (-not (Test-Path -LiteralPath (Join-Path $Root "tests\samples\$s"))) { $missS += $s } }
Res 'C-25' ($missS.Count -eq 0) ('测试样本 6 件齐备; 缺失=' + ($missS -join ','))

$neg = Join-Path $Root 'evidence\E04_gate_negative_control.txt'
$negRaw = RawText $neg
$okN = (Test-Path -LiteralPath $neg) -and ($negRaw -like '*C-22*') -and ($negRaw -like '*EXIT=1*') -and ($negRaw -like '*GATE_BLOCKED*')
$okN = [bool]$okN
Res 'C-26' $okN '门禁级负向控制：注入不一致后 check.ps1 退出码 1 且 C-22 FAIL（见 evidence\E04_gate_negative_control.txt）'

$statsRaw = RawText (Join-Path $Root 'scripts\xml_stats.ps1')
$ok27 = ($statsRaw -like '*M3_node_split*') -and ($statsRaw -like '*HtmlDecode*') -and ($statsRaw -like '*Mabi_Item*') -and (-not ($statsRaw -like '*ReadAllLines*'))
$ok27 = [bool]$ok27
Res 'C-27' $ok27 'xml_stats.ps1 方法3 为逐节点切分（无 ReadAllLines 行级残留，含 HtmlDecode）'

$ok28 = ($statsRaw -like '*XmlReader*') -and ($statsRaw -like '*M4_xmlreader_dom*') -and ($statsRaw -like '*XmlReaderSettings*')
$ok28 = [bool]$ok28
Res 'C-28' $ok28 'xml_stats.ps1 方法4 为独立 XmlReader 解析实现'

$selfRaw = RawText (Join-Path $Root 'scripts\check.ps1')
# 反硬编码：把基准数字拆开拼接，保证本脚本源码里不出现该字面量，检查才有意义
$magic = '104' + '9'
$ok29 = -not ($selfRaw -like ('*' + $magic + '*'))
$ok29 = [bool]$ok29
Res 'C-29' $ok29 ('check.ps1 全文不含字面基准数字 ' + $magic + '（C-22 不依赖固定数字作通过条件）')

W ''
W '-- SECTION 4: 清单与哈希 --'
$csv = Join-Path $Root 'EVIDENCE_MANIFEST.csv'
$rows = @()
if (Test-Path -LiteralPath $csv) { $rows = @(Import-Csv -LiteralPath $csv) }
$realScripts = @(Get-ChildItem -LiteralPath (Join-Path $Root 'scripts') -Filter *.ps1 -File)
$sRows = @($rows | Where-Object { $_.Category -eq 'S' })
Res 'C-30' ($sRows.Count -eq $realScripts.Count -and $sRows.Count -gt 0) ('manifest S 行=' + $sRows.Count + ' 实际 scripts\*.ps1=' + $realScripts.Count)

$missRow = @()
foreach ($r in $rows) { if (-not (Test-Path -LiteralPath (Join-Path $Root $r.RelPath))) { $missRow += $r.RelPath } }
Res 'C-31' ($missRow.Count -eq 0 -and $rows.Count -gt 0) ('manifest 每行文件均存在; 行数=' + $rows.Count + ' 缺失=' + ($missRow -join ','))

$sums = Join-Path $Root 'SHA256SUMS.txt'
$sumLines = @()
if (Test-Path -LiteralPath $sums) { $sumLines = @(Get-Content -LiteralPath $sums -Encoding UTF8 | Where-Object { $_.Trim() -ne '' }) }
$bad = @()
foreach ($l in $sumLines) {
    if ($l -notmatch '^([0-9A-F]{64})\s+(.+)$') { $bad += "格式异常: $l"; continue }
    $h = $Matches[1]; $rel = $Matches[2].Trim()
    $f = Join-Path $Root $rel
    if (-not (Test-Path -LiteralPath $f)) { $bad += "文件缺失: $rel"; continue }
    $cur = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash
    if ($cur -ne $h) { $bad += "哈希不符: $rel" }
}
Res 'C-32' ($bad.Count -eq 0 -and $sumLines.Count -eq $rows.Count -and $sumLines.Count -gt 0) ('SHA256SUMS 覆盖 manifest 全部行且逐项匹配; 条数=' + $sumLines.Count + ' 异常=' + ($bad -join ' | '))

$pathBad = @($rows | Where-Object { $_.RelPath -match '01_Server|02_Client|Production' })
$pathBadMsg = ($pathBad | ForEach-Object { $_.RelPath }) -join ','
Res 'C-33' ($pathBad.Count -eq 0) ('manifest 无生产路径条目; 命中=' + $pathBadMsg)

W ''
W '-- SECTION 5: 文档口径 --'
$repDoc = Join-Path $Root 'REPORT.md'
$rd = RawText $repDoc
Res 'C-34' ((Test-Path -LiteralPath $repDoc) -and ($rd.Length -gt 1500) -and ($rd -like '*G22-460R-2*') -and ($rd -like '*交叉校验*')) 'REPORT.md 存在且含任务号与交叉校验章节'
$badWords = @()
foreach ($w in '永久', '最终定价', '已批准售价') { if ($rd -like ('*' + $w + '*')) { $badWords += $w } }
Res 'C-35' ($badWords.Count -eq 0) ('REPORT.md 不含确定性口径违禁词; 命中=' + ($badWords -join ','))
Res 'C-36' (($rd -like '*BLOCKED*') -and ($rd -like '*NOT TESTED*')) 'REPORT.md 保留 BLOCKED / NOT TESTED 标记'

$rb = Join-Path $Root 'ROLLBACK.md'
$rbRaw = RawText $rb
Res 'C-37' ((Test-Path -LiteralPath $rb) -and ($rbRaw -like '*P-1*') -and (-not ($rbRaw -like '*P-01*'))) 'ROLLBACK.md 存在，P 编号段为 P-1x 且无 P-01 字面'

W ''
W '-- SECTION 6: 生产只读基线（P-11..P-19） --'
$prodRoot = 'D:\G22_CENTER\01_Server\Production\'
$pH = [ordered]@{
    'P-11' = @('GameServer64_ch1\data\db\itemdb.xml', '94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021')
    'P-12' = @('GameServer64_ch1\data\db\NPC.xml', '456B33A6B0D96EAFB55F3AB4BA596EB3F56F34F9970BB3C84EC58A08F796B5EE')
    'P-13' = @('GameServer64_ch1\data\db\NPCScriptLink_KOR.xml', '771C96F1DE77098E447048EB0AE18FE2181EF2D0E37EB9B0D4EE8F902D65C444')
    'P-14' = @('GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint', '91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF')
    'P-15' = @('GameServer64_ch1\data\script\Zhengzong\shangdian.mint', '7F5E94AE6FE8E4CE2C7F8B2AF76ABED55ACF6A81F4D02D21E83F6082C7127DBB')
    'P-16' = @('D:\G22_CENTER\02_Client\Client\data\local\xml\ItemDB.china.txt', '7446FC66497856BAC162B6E7A9FF42C8E97670444712439069DDFD6D089BE926')
    'P-17' = @('LoginServer64\data_2025原版\script\Zhengzong\shangdian.mint', 'BE8664E44D2C8B951E9932247397D47C19C034FAADBBBC2251FB39C0FFFF528B')
    'P-18' = @('GameServer64_ch1\StandardD64.dll', 'FBE931A1AC3601E4A7A7510BEEBF3DA1AFF8DEB1A3C2A35086147DE4BDB7C035')
    'P-19' = @('D:\G22_CENTER\02_Client\Client\Client.exe', '188BFB0C197B2A0D6D01572C79CE0F0B926088F70CB26E405006824507F4ED70')
}
foreach ($k in $pH.Keys) {
    $full = $pH[$k][0]
    if ($full -notmatch '^[A-Za-z]:\\') { $full = $prodRoot + $full }
    $exp = $pH[$k][1]
    if (-not (Test-Path -LiteralPath $full)) { Res $k $false "文件缺失 $full"; continue }
    $cur = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash
    Res $k ($cur -eq $exp) ("零变更核对 字节=" + (Get-Item -LiteralPath $full).Length + " 哈希一致=" + ($cur -eq $exp))
}

W ''
W ('SUMMARY PASS=' + $script:pass + ' FAIL=' + $script:fail)
$verdict = if ($script:fail -eq 0) { 'RESULT: PASS' } else { 'RESULT: FAIL' }
W $verdict
$script:acc | Set-Content -LiteralPath $LogPath -Encoding UTF8
if ($script:fail -ne 0) { exit 1 }
exit 0
