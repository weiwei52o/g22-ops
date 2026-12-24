# G22 服务端深度静态检查（只读，不修改任何文件）
# 用途：每次维护窗口前跑一遍，抓 BOM/编码、悬空道具引用、XML 解析、mint 结构粗检
# 退出码：0 = 无 P0 级问题；1 = 存在 P0 级问题（-Strict 时）；始终写报告
param(
  [string]$Server = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1',
  [string]$OutDir = 'D:\G22_CENTER\06_Documentation\G22-310\_deepcheck',
  [switch]$Strict
)
$ErrorActionPreference = 'Stop'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

function Read-TextSmart([string]$path) {
  $b = [IO.File]::ReadAllBytes($path)
  $r = $null
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { $r = @{ Text = [Text.Encoding]::Unicode.GetString($b); Bom = 'FFFE'; Enc = 'UTF-16LE' } }
  elseif ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { $r = @{ Text = [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3); Bom = 'EFBBBF'; Enc = 'UTF-8' } }
  else { $r = @{ Text = [Text.Encoding]::UTF8.GetString($b); Bom = 'none'; Enc = 'UTF-8(no BOM)' } }
  $r.Text = $r.Text.TrimStart([char]0xFEFF)
  return $r
}

$findings = New-Object System.Collections.Generic.List[object]
function Add-Finding($level, $kind, $path, $detail) {
  $findings.Add([pscustomobject]@{ 级别 = $level; 类别 = $kind; 文件 = $path; 详情 = $detail })
}

Write-Host "== [1/5] itemdb 道具 id 索引 =="
$itemdb = Join-Path $Server 'data\db\itemdb.xml'
$it = Read-TextSmart $itemdb
$itemIds = New-Object 'System.Collections.Generic.HashSet[int]'
foreach ($m in [regex]::Matches($it.Text, '<Mabi_Item\s+ID="(\d+)"')) { [void]$itemIds.Add([int]$m.Groups[1].Value) }
Write-Host ("itemdb 道具数 = {0}" -f $itemIds.Count)

Write-Host "== [2/5] mint 文件编码/BOM 检查 =="
$scriptRoot = Join-Path $Server 'data\script'
$mints = Get-ChildItem -LiteralPath $scriptRoot -Recurse -File -Filter *.mint -ErrorAction SilentlyContinue
Write-Host ("mint 文件数 = {0}" -f $mints.Count)
$badBom = New-Object System.Collections.Generic.List[object]
foreach ($f in $mints) {
  $h = Read-TextSmart $f.FullName
  if ($h.Bom -ne 'FFFE') {
    $hasNonAscii = [regex]::IsMatch($h.Text, '[^\x00-\x7F]')
    if ($hasNonAscii) {
      $badBom.Add([pscustomobject]@{ 文件 = $f.FullName; BOM = $h.Bom; 编码 = $h.Enc; 大小 = $f.Length })
      Add-Finding 'P1' '编码' $f.FullName ("含非 ASCII 字符但 BOM={0}（编码={1}）：服务端 mint 中文/韩文字符串字面量在该形态下可能编译失败，参见 BUG-20261224-003" -f $h.Bom, $h.Enc)
    }
  }
}

Write-Host "== [3/5] mint 道具引用悬空扫描 =="
$dangling = New-Object System.Collections.Generic.List[object]
$callCount = 0
foreach ($f in $mints) {
  $h = Read-TextSmart $f.FullName
  $txt = $h.Text
  # 只统计 AddItem / AddItemEx / AddItemWithEffect / rewardItem / giveitem 一类接收者附近的 id:
  foreach ($m in [regex]::Matches($txt, '(?i)(AddItem\w*|rewardItem\d|GiveItem\w*)\s*[=\(]?\s*[`"'']?[^`"'';\r\n]{0,80}?\bid:(\d+)')) {
    $callCount++
    $id = [int]$m.Groups[2].Value
    if (-not $itemIds.Contains($id)) {
      $line = ($txt.Substring(0, $m.Index) -split "`n").Count
      $dangling.Add([pscustomobject]@{ 文件 = $f.FullName; 行 = $line; 道具id = $id; 接收者 = $m.Groups[1].Value })
    }
  }
}
$danglingFiles = @($dangling | Group-Object 文件)
Write-Host ("道具发放引用 = {0}，悬空行 = {1}，悬空唯一文件 = {2}" -f $callCount, $dangling.Count, $danglingFiles.Count)

# 统计口径（G22-312 修正）：悬空数一律以「行」为准，文件数以唯一物理路径为准；
# 目录标签只做多值标注（同一文件可能同时命中 \Korea\ 与 \Event\），不得再用目录聚合计数。
$dirTags = 'Korea','Event','Zhengzong','dungeon2','FieldQuest','NPC','Variable','Item','quest','G21','G22'
$danglingByFile = foreach ($g in ($danglingFiles | Sort-Object Count -Descending)) {
  $tags = @($dirTags | Where-Object { $g.Name -like ('*\' + $_ + '\*') })
  [pscustomobject]@{
    文件       = $g.Name
    文件名     = Split-Path $g.Name -Leaf
    目录标签   = ($tags -join '|')
    悬空行数   = $g.Count
    唯一道具id = (@($g.Group.道具id | Sort-Object -Unique) -join ',')
  }
}

Write-Host "== [4/5] 关键 db XML 解析检查 =="
$coreXml = @('itemdb.xml','monster.xml','NPC.xml','Race.xml','DungeonDB2.xml','RandomItemSet.xml','PropDB.xml','RegionProperty.xml','RegionGraph.xml')
foreach ($name in $coreXml) {
  $p = Join-Path (Join-Path $Server 'data\db') $name
  if (-not (Test-Path -LiteralPath $p)) { Add-Finding 'P0' '缺失' $p '关键 db 文件不存在'; continue }
  $txt = (Read-TextSmart $p).Text
  # 本库多数 XML 头部声明 encoding="UTF-16" 而实际存储为 UTF-8，XmlDocument.Load 会因声明不符报错；
  # 因此剥掉声明后按文本解析，只校验良构性。
  $body = [regex]::Replace($txt, '^\s*<\?xml[^>]*\?>', '')
  try {
    $x = New-Object System.Xml.XmlDocument
    $x.LoadXml($body)
  } catch {
    Add-Finding 'P0' 'XML' $p ('良构性检查失败: ' + $_.Exception.Message.Split("`n")[0])
  }
}

Write-Host "== [5/5] mint 结构与括号平衡（粗检） =="
$struct = New-Object System.Collections.Generic.List[object]
foreach ($f in $mints) {
  $t = (Read-TextSmart $f.FullName).Text
  $open = ([regex]::Matches($t, '\{')).Count; $close = ([regex]::Matches($t, '\}')).Count
  if ($open -ne $close) {
    $struct.Add([pscustomobject]@{ 文件 = $f.FullName; 左花括号 = $open; 右花括号 = $close })
    Add-Finding 'P2' '结构' $f.FullName ("花括号计数不平衡 {0} / {1}（含字符串/注释内括号，属提示而非结论，需人工看）" -f $open, $close)
  }
}

$csv = Join-Path $OutDir ("deepcheck_{0}.csv" -f $stamp)
$findings | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding UTF8
$badBom | Export-Csv -LiteralPath (Join-Path $OutDir ("badbom_{0}.csv" -f $stamp)) -NoTypeInformation -Encoding UTF8
$dangling | Export-Csv -LiteralPath (Join-Path $OutDir ("dangling_{0}.csv" -f $stamp)) -NoTypeInformation -Encoding UTF8
$danglingByFile | Export-Csv -LiteralPath (Join-Path $OutDir ("dangling_by_file_{0}.csv" -f $stamp)) -NoTypeInformation -Encoding UTF8
$struct | Export-Csv -LiteralPath (Join-Path $OutDir ("struct_{0}.csv" -f $stamp)) -NoTypeInformation -Encoding UTF8

$p0 = ($findings | Where-Object { $_.级别 -eq 'P0' }).Count
$p1 = ($findings | Where-Object { $_.级别 -eq 'P1' }).Count
Write-Host ""
Write-Host ("汇总: mint={0} 道具引用={1} 悬空行={2} 悬空唯一文件={3} BOM异常={4} 结构异常={5} → P0={6} P1={7}" -f $mints.Count, $callCount, $dangling.Count, $danglingFiles.Count, $badBom.Count, $struct.Count, $p0, $p1)
Write-Host ("报告: {0}" -f $csv)
if ($Strict -and $p0 -gt 0) { exit 1 }
exit 0
