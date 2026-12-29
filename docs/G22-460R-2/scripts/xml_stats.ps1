# G22-460R-2 修正版 XML 统计（方法 3 改为逐节点切分，方法 4 独立 XmlReader）
# 输出: evidence\E02_xml_stats_v2.txt + evidence\E02_xml_stats_v2.json
# 用法: pwsh -NoProfile -File xml_stats.ps1 [-Root <dir>] [-InputPath <xml>] [-Tag <后缀>]
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-2',
    [string]$InputPath = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\itemdb.xml',
    [string]$Tag = ''
)
$ErrorActionPreference = 'Stop'

# ---------- 通用工具 ----------
function Read-TextUtf8([string]$p) {
    # 用 StreamReader 按 UTF-8 读取：自动吃掉 BOM，并忽略文件内 encoding="utf-16" 的错误声明
    $sr = New-Object System.IO.StreamReader($p, [System.Text.Encoding]::UTF8, $true)
    try { return $sr.ReadToEnd() } finally { $sr.Dispose() }
}
function Get-FileSha([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Test-Field([string]$text, [string]$field) {
    if ($field -eq 'onuse_client') { return ($text -match 'onuse_client\s*=') }
    return ($text -match '(^|[^_a-zA-Z])onuse\s*=')
}

# ---------- 方法 3：逐节点切分 + 实体反转义 ----------
# 说明：以自闭合标签 <Mabi_Item ... /> 为节点边界做整文件匹配（(?s) 允许跨行），
#       再对每个节点的 XML="..." 属性做 HTML 反转义后判定。
#       不使用"按行 + 每行只取第一个匹配"的做法，避免一行多节点 / 节点跨行时漏计。
function Get-Method3([string]$path) {
    $raw = Read-TextUtf8 $path
    $nodeMatches = [regex]::Matches($raw, '(?s)<Mabi_Item\b[^>]*?/>')
    $nodes = $nodeMatches.Count
    $withAttr = 0
    $c = 0; $p = 0
    foreach ($m in $nodeMatches) {
        $nodeText = $m.Value
        # 属性名必须带前置空白，避免把 FoodEffectXML="..." 这类同后缀属性误当 XML="..."
        $am = [regex]::Match($nodeText, '[ \t]XML="([^"]*)"')
        if (-not $am.Success) { continue }
        $val = [System.Net.WebUtility]::HtmlDecode($am.Groups[1].Value)
        if ([string]::IsNullOrEmpty($val)) { continue }   # 与方法 4 同口径：空值不计入含 XML 节点数
        $withAttr++
        if (Test-Field $val 'onuse_client') { $c++ }
        if (Test-Field $val 'onuse') { $p++ }
    }
    return [pscustomobject]@{
        Method      = 'M3_node_split_entity_decode'
        Nodes       = $nodes
        NodesWithXml = $withAttr
        OnUseClient = $c
        OnUse       = $p
    }
}

# ---------- 方法 4：XmlReader 逐节点解析（独立实现） ----------
function Get-Method4([string]$path) {
    $sr = New-Object System.IO.StreamReader($path, [System.Text.Encoding]::UTF8)
    $st = New-Object System.Xml.XmlReaderSettings
    $st.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
    $st.IgnoreWhitespace = $true
    $rd = [System.Xml.XmlReader]::Create($sr, $st)
    $nodes = 0; $withAttr = 0; $c = 0; $p = 0
    try {
        while ($rd.Read()) {
            if ($rd.NodeType -ne 'Element' -or $rd.Name -ne 'Mabi_Item') { continue }
            $nodes++
            $xv = $rd.GetAttribute('XML')
            if (-not $xv) { continue }
            $withAttr++
            if (Test-Field $xv 'onuse_client') { $c++ }
            if (Test-Field $xv 'onuse') { $p++ }
        }
    } finally { $rd.Dispose(); $sr.Dispose() }
    return [pscustomobject]@{
        Method      = 'M4_xmlreader_dom'
        Nodes       = $nodes
        NodesWithXml = $withAttr
        OnUseClient = $c
        OnUse       = $p
    }
}

# ---------- 执行 ----------
if (-not (Test-Path -LiteralPath $InputPath)) { Write-Output "FATAL: 输入不存在 $InputPath"; exit 2 }
$sha = Get-FileSha $InputPath
$m3 = Get-Method3 $InputPath
$m4 = Get-Method4 $InputPath

$diffs = New-Object System.Collections.Generic.List[string]
if ($m3.Nodes -ne $m4.Nodes) { $diffs.Add("nodes: M3=$($m3.Nodes) M4=$($m4.Nodes)") }
if ($m3.NodesWithXml -ne $m4.NodesWithXml) { $diffs.Add("nodes_with_xml: M3=$($m3.NodesWithXml) M4=$($m4.NodesWithXml)") }
if ($m3.OnUseClient -ne $m4.OnUseClient) { $diffs.Add("onuse_client: M3=$($m3.OnUseClient) M4=$($m4.OnUseClient)") }
if ($m3.OnUse -ne $m4.OnUse) { $diffs.Add("onuse: M3=$($m3.OnUse) M4=$($m4.OnUse)") }

$suffix = if ($Tag) { "_$Tag" } else { '' }
$txt = Join-Path $Root "evidence\E02_xml_stats_v2$suffix.txt"
$jsn = Join-Path $Root "evidence\E02_xml_stats_v2$suffix.json"
$acc = [System.Collections.Generic.List[string]]::new()
$acc.Add('G22-460R-2 E02 XML 统计（方法 3 逐节点 / 方法 4 XmlReader，双方法交叉校验）')
$acc.Add('生成时间: ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)')
$acc.Add('输入文件: ' + $InputPath)
$acc.Add('输入 SHA256: ' + $sha)
$acc.Add('')
$acc.Add('--- 编码与转义处理说明 ---')
$fileLen = (Get-Item -LiteralPath $InputPath).Length
$take = [Math]::Min(199, $fileLen - 1)
$bytes = [System.IO.File]::ReadAllBytes($InputPath)[0..$take]
$acc.Add('  前 3 字节: ' + (($bytes[0..2] | ForEach-Object { $_.ToString('X2') }) -join ' '))
$acc.Add('  读取方式: StreamReader(UTF-8) 自动跳过 BOM；文件内 encoding 声明不参与解码（避免 utf-16 声明误导）')
$acc.Add('  属性值处理: XML="..." 内部为 HTML 转义文本，取属性值后 HtmlDecode 反转义再判定字段')
$acc.Add('')
$acc.Add('--- 方法 3: ' + $m3.Method + '（逐节点切分，允许节点跨行/一行多节点） ---')
$acc.Add('  节点数 = ' + $m3.Nodes + '    含 XML 属性节点数 = ' + $m3.NodesWithXml)
$acc.Add('  onuse_client = ' + $m3.OnUseClient)
$acc.Add('  onuse        = ' + $m3.OnUse)
$acc.Add('')
$acc.Add('--- 方法 4: ' + $m4.Method + '（XmlReader 独立解析） ---')
$acc.Add('  节点数 = ' + $m4.Nodes + '    含 XML 属性节点数 = ' + $m4.NodesWithXml)
$acc.Add('  onuse_client = ' + $m4.OnUseClient)
$acc.Add('  onuse        = ' + $m4.OnUse)
$acc.Add('')
$acc.Add('--- 交叉校验 ---')
if ($diffs.Count -eq 0) {
    $acc.Add('  M3 与 M4 四个维度全部一致: 节点数 / 含XML属性节点数 / onuse_client / onuse')
    $acc.Add('  VERDICT: CONSISTENT')
} else {
    foreach ($d in $diffs) { $acc.Add('  MISMATCH ' + $d) }
    $acc.Add('  VERDICT: MISMATCH')
}
$acc.Add('  本次基准记录: onuse_client = ' + $m4.OnUseClient + '，onuse = ' + $m4.OnUse + '，节点数 = ' + $m4.Nodes)
$acc.Add('  说明: 上述基准仅作记录，门禁 C-22 的通过条件是"两种方法逐字段一致 + 输入哈希匹配"，不是"等于某个数字"。')
Set-Content -LiteralPath $txt -Value $acc -Encoding UTF8

$obj = [ordered]@{
    input      = $InputPath
    sha256     = $sha
    generated  = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    methods    = [ordered]@{
        M3 = [ordered]@{ name = $m3.Method; nodes = $m3.Nodes; nodes_with_xml = $m3.NodesWithXml; onuse_client = $m3.OnUseClient; onuse = $m3.OnUse }
        M4 = [ordered]@{ name = $m4.Method; nodes = $m4.Nodes; nodes_with_xml = $m4.NodesWithXml; onuse_client = $m4.OnUseClient; onuse = $m4.OnUse }
    }
    fields     = [ordered]@{
        onuse_client = [ordered]@{ M3 = $m3.OnUseClient; M4 = $m4.OnUseClient; match = ($m3.OnUseClient -eq $m4.OnUseClient) }
        onuse        = [ordered]@{ M3 = $m3.OnUse; M4 = $m4.OnUse; match = ($m3.OnUse -eq $m4.OnUse) }
    }
    nodes_match = ($m3.Nodes -eq $m4.Nodes)
    nodes_with_xml_match = ($m3.NodesWithXml -eq $m4.NodesWithXml)
    consistent  = ($diffs.Count -eq 0)
    verdict     = if ($diffs.Count -eq 0) { 'CONSISTENT' } else { 'MISMATCH' }
}
$json = $obj | ConvertTo-Json -Depth 6
Set-Content -LiteralPath $jsn -Value $json -Encoding UTF8

$acc | ForEach-Object { Write-Output $_ }
if ($diffs.Count -ne 0) { Write-Output 'EXIT=1 (MISMATCH)'; exit 1 }
Write-Output 'EXIT=0 (CONSISTENT)'
exit 0
