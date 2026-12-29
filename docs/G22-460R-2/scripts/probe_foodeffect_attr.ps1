# G22-460R-2 取证脚本：确认 FoodEffectXML 后缀误命中的规模（只读生产 itemdb）
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-2',
    [string]$InputPath = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\itemdb.xml'
)
$ErrorActionPreference = 'Stop'
$q = [char]34
$raw = [System.IO.File]::ReadAllText($InputPath, [System.Text.Encoding]::UTF8)
$acc = [System.Collections.Generic.List[string]]::new()
$acc.Add('G22-460R-2 E05 属性名误命中取证（只读）')
$acc.Add('输入: ' + $InputPath)
$acc.Add('输入 SHA256: ' + (Get-FileHash -LiteralPath $InputPath -Algorithm SHA256).Hash)
$acc.Add('')
$nodes = [regex]::Matches($raw, '(?s)<Mabi_Item\b[^>]*?/>')
$acc.Add('节点数(<Mabi_Item ... />): ' + $nodes.Count)
$acc.Add('字面 XML= 出现次数: ' + ([regex]::Matches($raw, 'XML=')).Count)
$acc.Add('字面 XML="": ' + ([regex]::Matches($raw, 'XML=' + $q + $q)).Count)

$names = @{}
foreach ($m in $nodes) {
    foreach ($a in [regex]::Matches($m.Value, '([A-Za-z0-9_\-]+)=' + $q)) {
        $n = $a.Groups[1].Value
        if ($names.ContainsKey($n)) { $names[$n]++ } else { $names[$n] = 1 }
    }
}
$acc.Add('')
$acc.Add('--- 含 XML 字样的属性名 ---')
foreach ($k in ($names.Keys | Sort-Object)) { if ($k -match 'XML') { $acc.Add('  ' + $k + ' = ' + $names[$k]) } }

# 两种属性正则的节点命中数
$bad = 0; $good = 0
foreach ($m in $nodes) {
    if ([regex]::IsMatch($m.Value, 'XML=' + $q)) { $bad++ }
    if ([regex]::IsMatch($m.Value, '[ \t]XML=' + $q)) { $good++ }
}
$acc.Add('')
$acc.Add('--- 属性正则节点命中数对比 ---')
$acc.Add('  无边界  XML="..." 命中节点: ' + $bad + '  （会把 FoodEffectXML 当 XML）')
$acc.Add('  有边界  [ \t]XML="..." 命中节点: ' + $good)
$acc.Add('  差值: ' + ($bad - $good) + '  <- 460R-2 首版方法3 多算的节点数来源')
$acc.Add('')
$acc.Add('--- XmlReader 独立口径（含非空 XML 属性的节点数） ---')
$sr = New-Object System.IO.StreamReader($InputPath, [System.Text.Encoding]::UTF8)
$st = New-Object System.Xml.XmlReaderSettings
$st.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
$rd = [System.Xml.XmlReader]::Create($sr, $st)
$cnt = 0
while ($rd.Read()) {
    if ($rd.NodeType -ne 'Element' -or $rd.Name -ne 'Mabi_Item') { continue }
    $v = $rd.GetAttribute('XML')
    if ($v) { $cnt++ }
}
$rd.Dispose(); $sr.Dispose()
$acc.Add('  非空 XML 属性节点数: ' + $cnt)
$out = Join-Path $Root 'evidence\E05_foodeffect_attr_probe.txt'
$acc | Set-Content -LiteralPath $out -Encoding UTF8
$acc | ForEach-Object { Write-Output $_ }
exit 0
