# G22-460R-2 回归测试：A/B/C/D/F 正向样本 + 负向控制（人为不一致/缺字段/哈希不符/文件缺失）
# 只读写 460R-2 目录，不触碰生产目录
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-2')
$ErrorActionPreference = 'Stop'
. (Join-Path $Root 'scripts\xml_consistency.ps1')

$acc = [System.Collections.Generic.List[string]]::new()
$fails = [System.Collections.Generic.List[string]]::new()
function Line([string]$t) { $script:acc.Add($t); Write-Output $t }
function Judge([string]$id, [bool]$ok, [string]$detail) {
    $tag = if ($ok) { 'PASS' } else { 'FAIL' }
    Line ("  [{0}] {1}  {2}" -f $tag, $id, $detail)
    if (-not $ok) { $script:fails.Add("$id $detail") }
}

$samples = Join-Path $Root 'tests\samples'
$cases = @(
    @{ n = 'A'; file = 'A_single_node_single_attr.xml';        nodes = 1; wx = 1; c = 1; p = 0; d = '单节点单属性 + &quot; 实体' },
    @{ n = 'B'; file = 'B_two_nodes_one_line.xml';             nodes = 2; wx = 2; c = 1; p = 1; d = '同一行两个节点（按行计数会漏第 2 个）' },
    @{ n = 'C'; file = 'C_entity_escape_decoy_comment.xml';    nodes = 1; wx = 1; c = 1; p = 0; d = '&quot; 正常计数 + 注释内诱饵不计' },
    @{ n = 'D'; file = 'D_utf8_bom_utf16_decl.xml';            nodes = 1; wx = 1; c = 1; p = 0; d = 'UTF-8 BOM + encoding="utf-16" 错配声明' },
    @{ n = 'F'; file = 'F_foodeffectxml_suffix.xml';           nodes = 2; wx = 1; c = 1; p = 0; d = 'FoodEffectXML 后缀诱饵（本轮真实缺陷）' }
)

Line 'G22-460R-2 回归测试报告（A~D/F 正向样本 + 负向控制）'
Line ('执行时间: ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)')
Line '原则: 原始证据与生产文件只读；样本仅位于 460R-2\tests\samples；失败记录不删除、不改写成 PASS'
Line ''
Line '一、正向样本（方法3 与 方法4 必须四维度一致且等于期望值）'
foreach ($cs in $cases) {
    $p = Join-Path $samples $cs.file
    if (-not (Test-Path -LiteralPath $p)) { Judge ('S-' + $cs.n) $false '样本文件缺失'; continue }
    $tag = 'sample_' + $cs.n
    $out = & pwsh -NoProfile -File (Join-Path $Root 'scripts\xml_stats.ps1') -Root $Root -InputPath $p -Tag $tag 2>&1
    $code = $LASTEXITCODE
    $jsonPath = Join-Path $Root ("evidence\E02_xml_stats_v2_$tag.json")
    $txtPath = Join-Path $Root ("evidence\E02_xml_stats_v2_$tag.txt")
    Line ("-- 样本 {0}（{1}）脚本退出码={2}" -f $cs.n, $cs.d, $code)
    if (-not (Test-Path -LiteralPath $jsonPath)) { Judge ('S-' + $cs.n) $false '统计结果未生成'; continue }
    $j = Get-Content -LiteralPath $jsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
    Judge ("S-$($cs.n).1") ($j.consistent -eq $true) ("M3/M4 一致=" + $j.consistent + " verdict=" + $j.verdict)
    Judge ("S-$($cs.n).2") ($j.methods.M3.nodes -eq $cs.nodes) ("M3 节点数=" + $j.methods.M3.nodes + " 期望=" + $cs.nodes)
    Judge ("S-$($cs.n).3") ($j.methods.M4.nodes -eq $cs.nodes) ("M4 节点数=" + $j.methods.M4.nodes + " 期望=" + $cs.nodes)
    Judge ("S-$($cs.n).4") ($j.methods.M3.nodes_with_xml -eq $cs.wx) ("M3 含XML属性=" + $j.methods.M3.nodes_with_xml + " 期望=" + $cs.wx)
    Judge ("S-$($cs.n).5") ($j.methods.M4.nodes_with_xml -eq $cs.wx) ("M4 含XML属性=" + $j.methods.M4.nodes_with_xml + " 期望=" + $cs.wx)
    Judge ("S-$($cs.n).6") ($j.methods.M3.onuse_client -eq $cs.c -and $j.methods.M4.onuse_client -eq $cs.c) ("onuse_client M3=" + $j.methods.M3.onuse_client + " M4=" + $j.methods.M4.onuse_client + " 期望=" + $cs.c)
    Judge ("S-$($cs.n).7") ($j.methods.M3.onuse -eq $cs.p -and $j.methods.M4.onuse -eq $cs.p) ("onuse M3=" + $j.methods.M3.onuse + " M4=" + $j.methods.M4.onuse + " 期望=" + $cs.p)
    if ($code -ne 0) { Judge ('S-' + $cs.n + '.exit') $false ("样本统计退出码非 0: " + $code) }
}

Line ''
Line '二、生产原始证据复算（不得修改原始证据）'
$prod = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\itemdb.xml'
$r = Test-XmlStatsConsistency -JsonPath (Join-Path $Root 'evidence\E02_xml_stats_v2.json') -InputPath $prod
Judge 'P-1' ($r.Ok -eq $true) ('主统计结果与生产 itemdb 哈希一致且双方法一致; sha_ok=' + $r.ShaOk + ' 原因=' + ($r.Reasons -join ';'))

Line ''
Line '三、负向控制（必须判不通过）'
$tmp = Join-Path $Root 'tests\tmp'
New-Item -ItemType Directory -Path $tmp -Force | Out-Null

# N1：人为把 M4.onuse_client 改小 1
$n1 = Join-Path $tmp 'N1_mismatch.json'
$r1 = Test-XmlStatsConsistency -JsonPath (Join-Path $samples 'E_injected_mismatch.json')
Judge 'N-1' ($r1.Ok -eq $false) ('注入不一致 -> ok=' + $r1.Ok + ' 原因=' + ($r1.Reasons -join ';'))

# N2：缺字段（删除 M4.onuse）
$obj = Get-Content -LiteralPath (Join-Path $Root 'evidence\E02_xml_stats_v2.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$m4 = [ordered]@{ name = $obj.methods.M4.name; nodes = $obj.methods.M4.nodes; nodes_with_xml = $obj.methods.M4.nodes_with_xml; onuse_client = $obj.methods.M4.onuse_client; onuse = $null }
$obj.methods.M4 = $m4
$obj | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $n1 -Encoding UTF8
$r2 = Test-XmlStatsConsistency -JsonPath $n1
Judge 'N-2' ($r2.Ok -eq $false) ('缺 onuse 字段 -> ok=' + $r2.Ok + ' 原因=' + ($r2.Reasons -join ';'))

# N3：结果数值一致但输入哈希不符（拿旧/别的文件冒充）
$n2 = Join-Path $tmp 'N3_bad_sha.json'
$obj2 = Get-Content -LiteralPath (Join-Path $Root 'evidence\E02_xml_stats_v2.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$obj2.sha256 = '0000000000000000000000000000000000000000000000000000000000000000'
$obj2 | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $n2 -Encoding UTF8
$r3 = Test-XmlStatsConsistency -JsonPath $n2 -InputPath $prod
Judge 'N-3' ($r3.Ok -eq $false) ('输入哈希不符 -> ok=' + $r3.Ok + ' 原因=' + ($r3.Reasons -join ';'))

# N4：结果文件不存在
$r4 = Test-XmlStatsConsistency -JsonPath (Join-Path $tmp 'NOT_EXIST.json')
Judge 'N-4' ($r4.Ok -eq $false) ('结果文件缺失 -> ok=' + $r4.Ok + ' 原因=' + ($r4.Reasons -join ';'))

# N5：JSON 解析异常
$n3 = Join-Path $tmp 'N5_broken.json'
Set-Content -LiteralPath $n3 -Value '{ "methods": { "M3": ' -Encoding UTF8
$r5 = Test-XmlStatsConsistency -JsonPath $n3
Judge 'N-5' ($r5.Ok -eq $false) ('解析异常 -> ok=' + $r5.Ok + ' 原因=' + ($r5.Reasons -join ';'))

Line ''
$passCnt = ($acc | Where-Object { $_ -match '\[PASS\]' }).Count
$failCnt = ($acc | Where-Object { $_ -match '\[FAIL\]' }).Count
Line ("汇总: PASS=$passCnt FAIL=$failCnt")
$verdict = if ($failCnt -eq 0) { 'RESULT: PASS' } else { 'RESULT: FAIL' }
Line $verdict
$acc | Set-Content -LiteralPath (Join-Path $Root 'evidence\E03_regression_report.txt') -Encoding UTF8
if ($failCnt -ne 0) { exit 1 }
exit 0
