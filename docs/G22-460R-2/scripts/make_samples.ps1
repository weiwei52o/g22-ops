# G22-460R-2 回归测试样本生成器（只写 460R-2\tests 目录，绝不写生产目录）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-2')
$ErrorActionPreference = 'Stop'
$s = Join-Path $Root 'tests\samples'
New-Item -ItemType Directory -Path $s -Force | Out-Null

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$utf8Bom = New-Object System.Text.UTF8Encoding($true)

# A：单节点、单属性；&quot; 实体转义；期望 onuse_client=1 / onuse=0
$A = @'
<?xml version="1.0" encoding="utf-8"?>
<Items>
<Mabi_Item ID="900001" Text_Name1="A样本" XML="&lt;xml onuse_client=&quot;prepareskill(50003)&quot; /&gt;" />
</Items>
'@

# B：同一行两个节点（第二个是纯 onuse），用来证明"按节点计数"而不是"按行只匹配一次"
$B = @'
<?xml version="1.0" encoding="utf-8"?>
<Items>
<Mabi_Item ID="900002" XML="&lt;xml onuse_client=&quot;prepareskill(50003)&quot; /&gt;" /><Mabi_Item ID="900003" XML="&lt;xml onuse=&quot;sample_b&quot; /&gt;" />
</Items>
'@

# C：&quot; 转义正常计数；同时放一条含 onuse_client 字样的注释做诱饵，注释不得计入
$C = @'
<?xml version="1.0" encoding="utf-8"?>
<Items>
<!-- decoy: onuse_client="prepareskill(99999)" 这行在注释里，不应计入 -->
<Mabi_Item ID="900004" XML="&lt;xml onuse_client=&quot;prepareskill(50003)&quot; /&gt;" />
</Items>
'@

# D：UTF-8 BOM + 文件内声明 encoding="utf-16"（与生产 itemdb 同款错配），仍应正确解码计数
$D = @'
<?xml version="1.0" encoding="utf-16"?>
<Items>
<Mabi_Item ID="900005" XML="&lt;xml onuse_client=&quot;prepareskill(50003)&quot; /&gt;" />
</Items>
'@

# F：FoodEffectXML 后缀诱饵——本轮真实抓到的缺陷（XML=" 会误命中 FoodEffectXML="）
$F = @'
<?xml version="1.0" encoding="utf-8"?>
<Items>
<Mabi_Item ID="900006" FoodEffectXML="&lt;xml onuse=&quot;food_only&quot; /&gt;" />
<Mabi_Item ID="900007" XML="&lt;xml onuse_client=&quot;prepareskill(50003)&quot; /&gt;" />
</Items>
'@

[System.IO.File]::WriteAllText((Join-Path $s 'A_single_node_single_attr.xml'), $A, $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $s 'B_two_nodes_one_line.xml'), $B, $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $s 'C_entity_escape_decoy_comment.xml'), $C, $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $s 'D_utf8_bom_utf16_decl.xml'), $D, $utf8Bom)
[System.IO.File]::WriteAllText((Join-Path $s 'F_foodeffectxml_suffix.xml'), $F, $utf8NoBom)

# E：人为制造统计差异的注入结果（只有 onuse_client 一个字段不一致），门禁必须 FAIL
$prodSha = (Get-FileHash -LiteralPath 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\itemdb.xml' -Algorithm SHA256).Hash
$E = [ordered]@{
    input     = 'INJECTED: 人工构造的不一致样本（非真实统计结果）'
    sha256    = $prodSha
    generated = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    methods   = [ordered]@{
        M3 = [ordered]@{ name = 'M3_node_split_entity_decode'; nodes = 40402; nodes_with_xml = 18500; onuse_client = 1049; onuse = 0 }
        M4 = [ordered]@{ name = 'M4_xmlreader_dom'; nodes = 40402; nodes_with_xml = 18500; onuse_client = 1048; onuse = 0 }
    }
    consistent = $true
    verdict    = 'INJECTED_MISMATCH'
}
[System.IO.File]::WriteAllText((Join-Path $s 'E_injected_mismatch.json'), ($E | ConvertTo-Json -Depth 6), $utf8NoBom)

Write-Output '样本已生成:'
Get-ChildItem -LiteralPath $s -File | ForEach-Object { '  ' + $_.Name + '  ' + $_.Length + ' B' }
foreach ($f in (Get-ChildItem -LiteralPath $s -File)) {
    $head = [System.IO.File]::ReadAllBytes($f.FullName)[0..2]
    Write-Output ('  ' + $f.Name + ' 头3字节=' + (($head | ForEach-Object { $_.ToString('X2') }) -join ' '))
}
exit 0
