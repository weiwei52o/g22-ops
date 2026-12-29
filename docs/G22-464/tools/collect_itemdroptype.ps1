# G22-464 collect_itemdroptype : 单表只读评估证据（不改表、不同步）
$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$ev   = 'D:\G22_CENTER\07_Deploy\G22-464\evidence'

function LoadDrop([string]$p) {
  $x = New-Object Xml.XmlDocument
  $x.Load($p)
  $map = @{}
  $attrCount = @{}
  foreach ($n in $x.SelectNodes('/ItemDropTypeList/ItemDropTypeList/ItemDropType')) {
    $id = $n.GetAttribute('TypeID')
    $d = @{}
    foreach ($a in $n.Attributes) {
      $d[$a.Name] = $a.Value
      if (-not $attrCount.ContainsKey($a.Name)) { $attrCount[$a.Name] = 0 }
      $attrCount[$a.Name]++
    }
    $map[$id] = $d
  }
  return @{ map = $map; attrCount = $attrCount }
}

$targets = @(
  @{ tag='Coordinator64'; path="$prod\Coordinator64\data\db\ItemDropType.xml" },
  @{ tag='AuctionServer'; path="$prod\AuctionServer\data\db\ItemDropType.xml" },
  @{ tag='GameServer64_ch1'; path="$prod\GameServer64_ch1\data\db\ItemDropType.xml" },
  @{ tag='GameServer64_house'; path="$prod\GameServer64_house\data\db\ItemDropType.xml" },
  @{ tag='NpcClient_ch1'; path="$prod\NpcClient_ch1\data\db\ItemDropType.xml" },
  @{ tag='LoginServer64'; path="$prod\LoginServer64\data\db\ItemDropType.xml" }
)

$inst = @()
foreach ($t in $targets) {
  $f = Get-Item -LiteralPath $t.path
  $inst += [pscustomobject]@{
    process = $t.tag
    path = $t.path.Replace($prod,'')
    bytes = $f.Length
    mtime = $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $t.path).Hash
  }
}
$inst | Export-Csv -Path "$ev\ITEMDROPTYPE_INSTANCES.csv" -NoTypeInformation -Encoding UTF8

$c = LoadDrop "$prod\Coordinator64\data\db\ItemDropType.xml"
$g = LoadDrop "$prod\GameServer64_ch1\data\db\ItemDropType.xml"
$l = LoadDrop "$prod\LoginServer64\data\db\ItemDropType.xml"

$onlyC = @($c.map.Keys | Where-Object { -not $g.map.ContainsKey($_) } | Sort-Object { [int]$_ })
$onlyG = @($g.map.Keys | Where-Object { -not $c.map.ContainsKey($_) } | Sort-Object { [int]$_ })
$attrDiff = @{}
$diffIds = @()
$samples = @()
foreach ($id in ($c.map.Keys | Sort-Object { [int]$_ })) {
  if (-not $g.map.ContainsKey($id)) { continue }
  $a = $c.map[$id]; $b = $g.map[$id]
  $keys = @{}
  foreach ($k in $a.Keys) { $keys[$k] = 1 }
  foreach ($k in $b.Keys) { $keys[$k] = 1 }
  $hit = @()
  foreach ($k in $keys.Keys) {
    $av = if ($a.ContainsKey($k)) { $a[$k] } else { $null }
    $bv = if ($b.ContainsKey($k)) { $b[$k] } else { $null }
    if ($av -ne $bv) { $hit += $k; if (-not $attrDiff.ContainsKey($k)) { $attrDiff[$k] = 0 }; $attrDiff[$k]++ }
  }
  if ($hit.Count -gt 0) {
    $diffIds += ($id + ':' + ($hit -join '/'))
    if ($samples.Count -lt 4) {
      $samples += "TypeID=$id"
      foreach ($k in $hit) {
        $av = if ($a.ContainsKey($k)) { $a[$k] } else { '<缺>' }
        $bv = if ($b.ContainsKey($k)) { $b[$k] } else { '<缺>' }
        $samples += ("  {0}`n    Coordinator: {1}`n    GameServer : {2}" -f $k, $av, $bv)
      }
    }
  }
}

$lines = @()
$lines += "# ItemDropType.xml 三版对照（只读）"
$lines += "生成时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
$lines += ""
$lines += "## 行集与字段"
$lines += "Coordinator64 : 行数=$($c.map.Count)  属性计数=" + (($c.attrCount.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' ')
$lines += "GameServer64  : 行数=$($g.map.Count)  属性计数=" + (($g.attrCount.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' ')
$lines += "LoginServer64 : 行数=$($l.map.Count)  属性计数=" + (($l.attrCount.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' ')
$lines += ""
$lines += "仅 Coordinator 有的 TypeID: $($onlyC.Count) $(if($onlyC.Count -gt 0){'-> ' + ($onlyC -join ',')})"
$lines += "仅 GameServer 有的 TypeID: $($onlyG.Count) $(if($onlyG.Count -gt 0){'-> ' + ($onlyG -join ',')})"
$lines += "同 TypeID 但属性取值不同: $($diffIds.Count) 条"
$lines += "差异属性分布: " + (($attrDiff.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' ')
$lines += ""
$lines += "## 差异样本（前 4 个 TypeID）"
$lines += $samples
$lines += ""
$lines += "## 说明"
$lines += "行集相同、字段集合相同，差异集中在 Drop3/Drop3Rate 等掉落内容与概率取值；本文件仅为字段级对照，不构成同步决定。"
[IO.File]::WriteAllLines("$ev\ITEMDROPTYPE_DIFF_SUMMARY.txt", $lines, (New-Object Text.UTF8Encoding($false)))
$lines | Select-Object -First 20 | ForEach-Object { Write-Host $_ }
