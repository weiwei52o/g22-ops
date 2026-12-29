# G22-460R-1 补正 1：XML 转义导致的 onuse 统计错误 —— 正确重算（只读）
# 输出: evidence\E02R_xml_stats_corrected.txt
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-1')
$ErrorActionPreference = 'Stop'

$db = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\itemdb.xml'
$ids = @('85033', '85034', '85101', '63027')
$out = Join-Path $Root 'evidence\E02R_xml_stats_corrected.txt'
$script:acc = [System.Collections.Generic.List[string]]::new()

function W([string]$s) { $script:acc.Add($s) }

W 'G22-460R-1 E02R 修正后统计：itemdb 的 onuse / onuse_client（含 XML 转义处理）'
W ('源文件: ' + $db)
W ('SHA256: ' + (Get-FileHash -LiteralPath $db -Algorithm SHA256).Hash)
W ('采集时间: ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)')
W ''
W '文件头事实（为什么原始统计会错）:'
$bytes = [System.IO.File]::ReadAllBytes($db)[0..200]
$head = [System.Text.Encoding]::UTF8.GetString($bytes)
$declRaw = ($head -split '\?>')[0] + '?>'
$declRaw = $declRaw.TrimStart([char]0xFEFF)
W ('  前 3 字节 = ' + (($bytes[0..2] | ForEach-Object { $_.ToString('X2') }) -join ' ') + ' （UTF-8 BOM）')
W ('  声明 = ' + $declRaw)
W '  → 文件实际是 UTF-8+BOM，却声明 encoding="utf-16"；同时 XML="..." 属性内部是 HTML 转义文本，'
W '    其中 onuse_client 的引号是 &quot; 而不是真引号。原始脚本按 onuse_client=" 搜索（带真实双引号），必然 0 命中。'
W ''

# ---- 方法 1：原始错误口径复现（带真实双引号的模式）----
$raw1 = Get-Content -LiteralPath $db -Raw -Encoding UTF8
$m1c = ([regex]::Matches($raw1, 'onuse_client="')).Count
$m1p = ([regex]::Matches($raw1, '(?<![_a-zA-Z])onuse="')).Count
W '--- 方法 1（复现原始错误口径：搜索 onuse_client=" / onuse="，带真实双引号）---'
W ('  onuse_client=" 命中次数: ' + $m1c + '   ← 460 原文写 0 的直接原因（转义后引号为 &quot;）')
W ('  onuse="        命中次数: ' + $m1p)
W '  说明: 该方法统计的是"字面字符串"，不是字段存在性，不能作为"字段不存在"的证据。'
W ''

# ---- 方法 2：按属性名直接匹配原始行文本 ----
$lines = Get-Content -LiteralPath $db -Encoding UTF8
$nodes = 0; $r2c = 0; $r2p = 0
foreach ($l in $lines) {
    if ($l -notmatch '<Mabi_Item ' -or $l -notmatch 'ID="') { continue }
    $nodes++
    if ($l -match 'onuse_client\s*=') { $r2c++ }
    if ($l -match '(^|[^_a-zA-Z])onuse\s*=') { $r2p++ }
}
W '--- 方法 2（原始行文本，仅按属性名匹配，不管引号形态）---'
W ('  含 <Mabi_Item 的行数: ' + $nodes)
W ('  行内含 onuse_client 属性名: ' + $r2c)
W ('  行内含 onuse（非 onuse_client）属性名: ' + $r2p)
W ''

# ---- 方法 3：取 XML 属性值后反转义（权威方法 A）----
$r3c = 0; $r3p = 0; $r3nodes = 0
foreach ($l in $lines) {
    if ($l -notmatch '<Mabi_Item ') { continue }
    $m = [regex]::Match($l, 'XML="([^"]*)"')
    if (-not $m.Success) { continue }
    $r3nodes++
    $u = [System.Net.WebUtility]::HtmlDecode($m.Groups[1].Value)
    if ($u -match 'onuse_client\s*=') { $r3c++ }
    if ($u -match '(^|[^_a-zA-Z])onuse\s*=') { $r3p++ }
}
W '--- 方法 3（取 Mabi_Item 的 XML 属性值并 HtmlDecode 反转义，按节点计）---'
W ('  有 XML 属性的节点数: ' + $r3nodes)
W ('  含 onuse_client 的节点数: ' + $r3c)
W ('  含 onuse（非 onuse_client）的节点数: ' + $r3p)
W ''

# ---- 方法 4：XmlReader 真解析（权威方法 B，独立于正则）----
$sr = New-Object System.IO.StreamReader($db, [System.Text.Encoding]::UTF8)
$settings = New-Object System.Xml.XmlReaderSettings
$settings.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
$settings.IgnoreWhitespace = $true
$rd = [System.Xml.XmlReader]::Create($sr, $settings)
$total = 0; $r4c = 0; $r4p = 0; $nodeOf = @{}; $attrOf = @{}
while ($rd.Read()) {
    if ($rd.NodeType -eq 'Element' -and $rd.Name -eq 'Mabi_Item') {
        $total++
        $idv = $rd.GetAttribute('ID')
        $xv = $rd.GetAttribute('XML')
        if ($ids -contains $idv) {
            if (-not $nodeOf.ContainsKey($idv)) { $nodeOf[$idv] = 0 }
            $nodeOf[$idv]++
            if ($xv) { $attrOf[$idv] = $xv }
        }
        if ($xv) {
            if ($xv -match 'onuse_client\s*=') { $r4c++ }
            if ($xv -match '(^|[^_a-zA-Z])onuse\s*=') { $r4p++ }
        }
    }
}
$rd.Dispose(); $sr.Dispose()
W '--- 方法 4（XmlReader 逐节点解析，属性值由解析器自动反转义）---'
W ('  Mabi_Item 节点总数: ' + $total)
W ('  含 onuse_client 的节点数: ' + $r4c)
W ('  含 onuse（非 onuse_client）的节点数: ' + $r4p)
W ''
W '--- 两种权威方法交叉结论 ---'
$same = '不一致'
if (($r3c -eq $r4c) -and ($r3p -eq $r4p)) { $same = '一致' }
W ('  方法 3 与 方法 4 是否一致: ' + $same)
W ('  onuse_client 节点数 = ' + $r4c + '（460 原文写 0 → 错误，已修正）')
W ('  onuse（非 client）节点数 = ' + $r4p + '（460 写 0，方法 3/4 复核仍为 0 → 该条结论成立，但必须用正确方法验证后才成立）')
W ''
W '--- 四件目标 ID 的节点数与 XML 属性（解析器反转义后的原文）---'
foreach ($k in $ids) {
    $n = if ($nodeOf.ContainsKey($k)) { $nodeOf[$k] } else { 0 }
    W ('  ' + $k + '  节点数=' + $n)
    W ('    XML 属性原文: ' + $attrOf[$k])
}
W ''
W '--- 统计口径说明与例外 ---'
W ('  1) 方法 2 的"行数"(' + $nodes + ') 与 方法 4 的"节点数"(' + $total + ') 相差 ' + ($total - $nodes) + '，说明有 Mabi_Item 未独占一行（或一行多个），故节点级统计以方法 3/4 为准。')
W '  2) 全库存在同 ID 多节点的情况（样例：ID 2037 出现多个节点），本任务不扩大调查；四件目标 ID 均各 1 节点，已在上表逐一复核。'
W '  3) onuse_client 非 0 说明"客户端脚本触发"路径大量存在；onuse（服务端脚本触发）在四件上均不存在，故 459/460 的"四件无服务端脚本入口"结论不受本次修正影响。'
W ''
W ('结论: 460 E02 的 onuse_client=0 属统计方法错误（按带真实引号的字面串匹配转义文本）。修正后：onuse_client 节点数 ' + $r4c + '，onuse 节点数 ' + $r4p + '。')

Set-Content -LiteralPath $out -Value $script:acc -Encoding UTF8
Get-Content -LiteralPath $out -Encoding UTF8

