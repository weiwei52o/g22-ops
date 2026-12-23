$ErrorActionPreference = 'Stop'
$Prod = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data'
$StageRoot = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-289'
$stage = Join-Path $StageRoot 'stage'
$enc = New-Object System.Text.UnicodeEncoding($false, $true)
$report = New-Object System.Collections.Generic.List[string]
$bad = 0

function Stat([string]$p) {
    $b = [System.IO.File]::ReadAllBytes($p)
    $bom = ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE)
    $crlf = 0; $lf = 0
    for ($i = 0; $i -lt $b.Length - 1; $i += 2) {
        if ($b[$i] -eq 0x0A) { $lf++; if ($i -ge 2 -and $b[$i - 2] -eq 0x0D) { $crlf++ } }
    }
    return [pscustomobject]@{ Bom = $bom; Len = $b.Length; Lf = $lf; Crlf = $crlf }
}
function ReadLines([string]$p) {
    $t = [System.IO.File]::ReadAllText($p, (New-Object System.Text.UnicodeEncoding($false, $true)))
    return , ($t -split "`r`n")
}

$pairs = @()
foreach ($f in (Get-ChildItem "$Prod\script\dungeon2" -File | Where-Object { $_.Name -match '^(200000[1-7]|200200[1-7])' })) { $pairs += [pscustomobject]@{ O = $f.FullName; N = (Join-Path $stage $f.Name); Tag = 'mint' } }
foreach ($f in (Get-ChildItem "$Prod\db\GameQuest\ShadowMission" -File | Where-Object { $_.Name -match '^(200000[1-7]|200200[1-7])' })) { $pairs += [pscustomobject]@{ O = $f.FullName; N = (Join-Path $stage $f.Name); Tag = 'xml' } }
foreach ($n in @('daiyi2.mint', 'kanna4.mint')) { $pairs += [pscustomobject]@{ O = "$Prod\script\Zhengzong\enternpc\$n"; N = (Join-Path $stage $n); Tag = 'npc' } }

$report.Add('=== 1) 编码/换行一致性（原文 vs 新文）===')
foreach ($p in $pairs) {
    $a = Stat $p.O; $b = Stat $p.N
    $sameBom = ($a.Bom -eq $b.Bom -and $b.Bom)
    $sameCrlf = ($a.Crlf -eq $b.Crlf)
    $ok = $sameBom -and $sameCrlf
    if (-not $ok) { $bad++ }
    $report.Add(('  {0,-32} BOM {1}/{2}  CRLF {3}/{4}  字节 {5}->{6}  {7}' -f (Split-Path $p.N -Leaf), $a.Bom, $b.Bom, $a.Crlf, $b.Crlf, $a.Len, $b.Len, $(if ($ok) { 'PASS' } else { 'FAIL' })))
}

$report.Add('')
$report.Add('=== 2) 逐行差异（原文 vs 新文）===')
foreach ($p in $pairs) {
    $a = ReadLines $p.O
    $b = ReadLines $p.N
    $diffIdx = @(); $newLines = @()
    $min = [Math]::Min($a.Count, $b.Count)
    for ($i = 0; $i -lt $min; $i++) { if ($a[$i] -cne $b[$i]) { $diffIdx += ($i + 1); $newLines += $b[$i] } }
    $extra = $b.Count - $a.Count
    $ok = $true
    if ($p.Tag -ne 'npc') { if ($diffIdx.Count -ne 1 -or $extra -ne 0) { $ok = $false } }
    if (-not $ok) { $bad++ }
    $report.Add(('  [{0}] {1,-32} 行 {2}->{3} 变更={4} 追加={5} {6}' -f $p.Tag, (Split-Path $p.N -Leaf), $a.Count, $b.Count, ($diffIdx -join ','), $extra, $(if ($ok) { 'OK' } else { 'VIOLATION' })))
    foreach ($l in $newLines) { $report.Add(('       -> ' + $l.Trim())) }
    if ($p.Tag -eq 'npc') { for ($i = $min; $i -lt $b.Count; $i++) { $report.Add(('       ++ ' + $b[$i].Trim())) } }
}

$report.Add('')
$report.Add('=== 3) 关键内容定位 ===')
$need = @{
    '2000001DesertDragon.mint' = '触击水晶柱，魔化沙漠龙现身'
    '2002007Fiodhe.mint' = '触击水晶柱，链刃之魂的守卫现身'
    'daiyi2.mint' = '七头深渊族首领各据一方'
    'kanna4.mint' = '七种武艺各有其魂'
}
foreach ($k in ($need.Keys | Sort-Object)) {
    $t = [System.IO.File]::ReadAllText((Join-Path $stage $k), $enc)
    $has = $t.Contains($need[$k])
    if (-not $has) { $bad++ }
    $report.Add(('  {0,-32} 含"{1}" = {2}' -f $k, $need[$k], $has))
}
foreach ($t in @('触摸水晶柱召唤深渊族', '심연족 소환', '骑士团的圣杯」任务')) {
    $hit = 0
    foreach ($f in (Get-ChildItem $stage -File)) { if ([System.IO.File]::ReadAllText($f.FullName, $enc).Contains($t)) { $hit++ } }
    $report.Add(('  全目录残留 "{0}" = {1} 个文件' -f $t, $hit))
}

$report.Add('')
$report.Add('=== 4) XML 解析与 desc 值 ===')
foreach ($f in (Get-ChildItem $stage -File -Filter '*.xml')) {
    try {
        $doc = New-Object System.Xml.XmlDocument
        $doc.Load($f.FullName)
        $h = $doc.SelectSingleNode('/quest/header')
        $report.Add(('  {0,-30} name="{1}"  desc="{2}"' -f $f.Name, $h.GetAttribute('name'), $h.GetAttribute('desc')))
    }
    catch { $bad++; $report.Add(('  {0,-30} XML FAIL {1}' -f $f.Name, $_.Exception.Message)) }
}

$report.Add('')
$report.Add(('=== 汇总：异常计数 = {0} ===' -f $bad))
[System.IO.File]::WriteAllLines((Join-Path $StageRoot 'verify.log'), $report, (New-Object System.Text.UTF8Encoding($false)))
$report | ForEach-Object { $_ }
