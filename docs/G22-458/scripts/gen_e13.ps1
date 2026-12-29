# G22-458 E13 生成器：itemdb 重复 ID 与文本键→ID 双向映射（只读）
$ErrorActionPreference = 'Stop'
$db = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\itemdb.xml'
$out = 'D:\G22_CENTER\07_Deploy\G22-458\evidence\E13_itemdb_dup_and_keys.txt'
$t = [IO.File]::ReadAllText($db, [Text.Encoding]::UTF8)
$ms = [regex]::Matches($t, '<Mabi_Item ID="(\d+)"[^>]*?/>')

$sb = New-Object System.Collections.Generic.List[string]
$sb.Add('G22-458 E13 itemdb 重复 ID 统计与 文本键->ID 反向映射（只读）')
$sb.Add('来源 = ' + $db)
$sb.Add('文件 SIZE = ' + (Get-Item -LiteralPath $db).Length)
$sb.Add('Mabi_Item 节点总数 = ' + $ms.Count)

$cnt = @{}
foreach ($m in $ms) { $k = $m.Groups[1].Value; if ($cnt.ContainsKey($k)) { $cnt[$k]++ } else { $cnt[$k] = 1 } }
$sb.Add('独立 ID 数 = ' + $cnt.Count)
$dups = @($cnt.GetEnumerator() | Where-Object { $_.Value -gt 1 } | Sort-Object -Property Value -Descending)
$sb.Add('出现次数>1 的 ID 个数 = ' + $dups.Count)
$sb.Add('重复导致的多余节点数 = ' + ($ms.Count - $cnt.Count))
$sb.Add('')

$fam = @('63027','63038','63042','63072','63081','63294','63494','85025','85026','85033','85034','85101','85533','85534','85589','85597','85627','90600','95067')
$sb.Add('=== 一、蜜蜡翅膀家族 19 个 ID 的节点重复情况 ===')
foreach ($id in $fam) {
    $nodes = @($ms | Where-Object { $_.Groups[1].Value -eq $id })
    $sb.Add('ID=' + $id + '  节点数=' + $nodes.Count)
    if ($nodes.Count -gt 1) {
        foreach ($n in $nodes) {
            $v = $n.Groups[0].Value
            $loc = [regex]::Match($v, 'Locale="([^"]*)"').Groups[1].Value
            $k1 = [regex]::Match($v, 'Text_Name1="_LT\[([^\]]*)\]"').Groups[1].Value
            $af = [regex]::Match($v, 'Attr_ActionFlag="(\d*)"').Groups[1].Value
            $bm = [regex]::Match($v, 'Bundle_Max="(\d*)"').Groups[1].Value
            $xl = [regex]::Match($v, 'XML="([^"]*)"').Groups[1].Value
            $sb.Add('    Locale=' + $loc + '  Name1=' + $k1 + '  ActionFlag=' + $af + '  Bundle_Max=' + $bm + '  XML=' + $xl)
        }
    }
}

$sb.Add('')
$sb.Add('=== 二、家族内 名称键 与 描述键 的反向映射（键 -> 使用它的 ID）===')
$keys = @('18977','18988','18992','19022','19031','20456','45052','20457','20464','20465','26622','51526','26623','51527','35655','35923','38397','40312','60762','50871','49438','67819','1164')
foreach ($k in $keys) {
    $hit = @()
    foreach ($m in $ms) {
        if ($m.Groups[0].Value -match [regex]::Escape('xml.itemdb.' + $k + ']')) { $hit += $m.Groups[1].Value }
    }
    $sb.Add($k + "  ->  " + ($(if ($hit.Count -eq 0) { 'NO_REFERENCE' } else { ($hit -join ',') })))
}

$sb.Add('')
$sb.Add('=== 三、Category 含 beeswax_wings 的全部 ID（判据=路径族，非中文名）===')
$bw = @()
foreach ($m in $ms) {
    $v = $m.Groups[0].Value
    if ($v -match 'beeswax_wings') { $bw += $m.Groups[1].Value }
}
$bwU = @($bw | Select-Object -Unique | Sort-Object)
$sb.Add('命中 ID 数（去重） = ' + $bwU.Count)
$sb.Add(($bwU -join ', '))

$sb.Add('')
$sb.Add('=== 四、Category 含 dungeon_select 但含 beeswax_wings 的地下城族（补充：dungeon_select 全量计数）===')
$ds = @()
foreach ($m in $ms) { if ($m.Groups[0].Value -match 'dungeon_select') { $ds += $m.Groups[1].Value } }
$sb.Add('dungeon_select 类道具节点数 = ' + $ds.Count)

[IO.File]::WriteAllLines($out, $sb, (New-Object Text.UTF8Encoding($false)))
'WROTE ' + $out + '  LINES=' + $sb.Count
