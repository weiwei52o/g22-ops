# G22-384 深层校验：物品/任务本地化键覆盖、NPC 脚本、副本入口覆盖、缺失 mint 归因
$ErrorActionPreference = 'Stop'
$C1 = '<SERVER>\GameServer64_ch1\data'
$HS = '<SERVER>\GameServer64_house\data'
$Ev = '<DEPLOY>\G22-384\EVIDENCE'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
function W($n, $t) { [IO.File]::WriteAllText((Join-Path $Ev $n), $t, (New-Object Text.UTF8Encoding($false))) }
function L($t) { Write-Host $t }

# ---------- 1. 物品本地化键 ----------
$itemTx = [IO.File]::ReadAllText((Join-Path $C1 'db\itemdb.xml'))
$items = [regex]::Matches($itemTx, '(?m)<Mabi_Item ID="(\d+)"')
L ("itemdb 条目(<Mabi_Item ID=>) = {0}" -f $items.Count)
$keyRx = [regex]'Text_Name1="_LT\[xml\.itemdb\.(\d+)\]"'
$nameKeys = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($m in [regex]::Matches($itemTx, '_LT\[xml\.itemdb\.(\d+)\]')) { $null = $nameKeys.Add($m.Groups[1].Value) }
$l10nKeys = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($m in [regex]::Matches([IO.File]::ReadAllText((Join-Path $C1 'local\xml\ItemDB.china.txt')), '(?m)^(\d+)\t')) { $null = $l10nKeys.Add($m.Groups[1].Value) }
L ("itemdb 引用键数 = {0}  ItemDB.china.txt 键数 = {1}" -f $nameKeys.Count, $l10nKeys.Count)
$missKey = @($nameKeys | Where-Object { -not $l10nKeys.Contains($_) })
L ("物品名键缺失(引用键不在中文表) = {0}" -f $missKey.Count)
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('缺失的xml.itemdb键')
$missKey | Sort-Object { [int]$_ } | ForEach-Object { $rows.Add($_) }
W "06-item-name-keys-missing_$stamp.txt" ($rows -join "`r`n")

# 按物品逐条统计：名称键缺失的物品 id
$itemBlocks = [regex]::Matches($itemTx, '(?s)<Mabi_Item ID="(\d+)".*?/>')
$badItems = New-Object System.Collections.Generic.List[string]
foreach ($b in $itemBlocks) {
  $mk = $keyRx.Match($b.Value)
  if (-not $mk.Success) { continue }
  $k = $mk.Groups[1].Value
  if (-not $l10nKeys.Contains($k)) { $badItems.Add(('{0} (key {1})' -f $b.Groups[1].Value, $k)) }
}
L ("名称键缺失的物品条目数 = {0} / {1}" -f $badItems.Count, $itemBlocks.Count)
W "07-items-without-name_$stamp.txt" (($badItems | Select-Object -First 3000) -join "`r`n")

# ---------- 2. 任务本地化键 ----------
$qKeyNeed = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($qd in @('GameQuest', 'Quest')) {
  foreach ($f in (Get-ChildItem (Join-Path $C1 ('db\' + $qd)) -Recurse -File -Filter *.xml -ErrorAction SilentlyContinue)) {
    $t = ''
    try { $t = [IO.File]::ReadAllText($f.FullName) } catch { continue }
    foreach ($m in [regex]::Matches($t, '_LT\[xml\.quest\.(\d+)\]')) { $null = $qKeyNeed.Add($m.Groups[1].Value) }
  }
}
$qL10n = @{}
foreach ($cand in @('local\xml\quest.china.txt', 'local\xml\Quest.china.txt', 'local\xml\quest.china.txt.bak')) {
  $fp = Join-Path $C1 $cand
  if (Test-Path -LiteralPath $fp) { $qL10n[$cand] = [IO.File]::ReadAllText($fp); break }
}
L ("任务引用键数 = {0}  本地化表候选 = {1}" -f $qKeyNeed.Count, (($qL10n.Keys) -join ','))
if ($qL10n.Count) {
  $txt = ($qL10n.Values)[0]
  $have = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($m in [regex]::Matches($txt, '(?m)^(\d+)\t')) { $null = $have.Add($m.Groups[1].Value) }
  $qMiss = @($qKeyNeed | Where-Object { -not $have.Contains($_) })
  L ("任务键缺失 = {0}（表内键 {1}）" -f $qMiss.Count, $have.Count)
  W "08-quest-keys-missing_$stamp.txt" ((($qMiss | Sort-Object { [int]$_ } | Select-Object -First 3000)) -join "`r`n")
}

# ---------- 3. NPC 计数与脚本引用 ----------
$npcTx = [IO.File]::ReadAllText((Join-Path $C1 'db\NPC.xml'))
$npcs = [regex]::Matches($npcTx, '(?m)<npc name="([^"]+)"')
L ("NPC 条目 = {0}" -f $npcs.Count)
$npcScriptRefs = [regex]::Matches($npcTx, '(?i)([A-Za-z0-9_\-\.\\/]+\.mint)')
L ("NPC.xml 内 .mint 引用 = {0}" -f $npcScriptRefs.Count)

# ---------- 4. 副本入口覆盖：脚本调用的副本名 vs DB 定义 ----------
$dbNames = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($db in @('DungeonDB.xml', 'DungeonDB2.xml', 'DungeonDB3.xml')) {
  $fp = Join-Path $C1 ('db\' + $db)
  if (-not (Test-Path -LiteralPath $fp)) { continue }
  foreach ($m in [regex]::Matches([IO.File]::ReadAllText($fp), '(?m)<dungeon\s+name="([^"]+)"')) { $null = $dbNames.Add($m.Groups[1].Value.ToLower()) }
}
if (Test-Path -LiteralPath (Join-Path $C1 'db\DungeonDB3.xml')) {
  foreach ($m in [regex]::Matches([IO.File]::ReadAllText((Join-Path $C1 'db\DungeonDB3.xml')), '(?m)<mission\s+name="([^"]+)"')) { $null = $dbNames.Add($m.Groups[1].Value.ToLower()) }
}
L ("DungeonDB 定义名集合 = {0}" -f $dbNames.Count)
$callRx = [regex]'(?i)(?:EnterDungeon|CreateDungeon|DungeonEnter|enter_dungeon)\s*\(\s*"([^"]+)"'
$calls = @{}; $callMissing = @{}
foreach ($f in (Get-ChildItem (Join-Path $C1 'script') -Recurse -File -Filter *.mint)) {
  $t = ''
  try { $t = [IO.File]::ReadAllText($f.FullName) } catch { continue }
  foreach ($m in $callRx.Matches($t)) {
    $n = $m.Groups[1].Value.ToLower()
    if ($calls.ContainsKey($n)) { $calls[$n]++ } else { $calls[$n] = 1 }
    if (-not $dbNames.Contains($n)) {
      if (-not $callMissing.ContainsKey($n)) { $callMissing[$n] = @{ n = 0; src = @() } }
      $callMissing[$n].n++
      if ($callMissing[$n].src.Count -lt 3 -and $callMissing[$n].src -notcontains $f.Name) { $callMissing[$n].src += $f.Name }
    }
  }
}
L ("脚本内副本召唤调用点 = {0}  不同副本名 = {1}  未在 DB 定义 = {2}" -f (($calls.Values | Measure-Object -Sum).Sum), $calls.Count, $callMissing.Count)
$r4 = New-Object System.Collections.Generic.List[string]
$r4.Add('未在 DungeonDB 定义的副本名,调用次数,来源')
foreach ($k in ($callMissing.Keys | Sort-Object { -$callMissing[$_].n })) { $r4.Add(('"{0}",{1},"{2}"' -f $k, $callMissing[$k].n, ($callMissing[$k].src -join ' | '))) }
W "09-dungeon-calls-missing-db_$stamp.txt" ($r4 -join "`r`n")

# ---------- 5. 缺失 mint 归因：house 是否存在 ----------
$idxHS = @{}
Get-ChildItem (Join-Path $HS 'script') -Recurse -File -Filter *.mint | ForEach-Object { $idxHS[$_.Name.ToLower()] = $_.FullName }
$mc = Get-ChildItem $Ev -Filter '01-missing-mint-refs_*.csv' | Sort-Object LastWriteTime | Select-Object -Last 1
$r5 = New-Object System.Collections.Generic.List[string]
$r5.Add('缺失mint,引用次数,house是否有同名文件,首引来源')
if ($mc) {
  $lines = Get-Content $mc.FullName | Select-Object -Skip 1
  foreach ($ln in $lines) {
    if ($ln -match '^"([^"]*)",(\d+),"([^"]*)","([^"]*)"$') {
      $name = $matches[1]; $cnt = $matches[2]; $src = $matches[3]; $raw = $matches[4]
      if (-not $name) { $r5.Add(('"(空/注释伪引用)",{0},"-","{1}"' -f $cnt, $src)); continue }
      $inHS = if ($idxHS.ContainsKey($name)) { 'YES' } else { 'NO' }
      $r5.Add(('"{0}",{1},"{2}","{3}"' -f $name, $cnt, $inHS, $src))
    }
  }
}
W "10-missing-mint-attribution_$stamp.txt" ($r5 -join "`r`n")
L "深层校验完成"
