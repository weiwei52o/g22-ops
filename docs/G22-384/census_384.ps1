# G22-384 全项目功能缺口普查 —— 静态扫描引擎（只读）
# 输出：EVIDENCE\ 下的 CSV/TXT，不改任何生产文件、不启停服务、不碰数据库
$ErrorActionPreference = 'Stop'
$P   = '<SERVER>'
$C1  = Join-Path $P 'GameServer64_ch1\data'
$HS  = Join-Path $P 'GameServer64_house\data'
$Out = '<DEPLOY>\G22-384'
$Ev  = Join-Path $Out 'EVIDENCE'
$null = New-Item -ItemType Directory -Path $Ev -Force
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
function W($p, $t) { [IO.File]::WriteAllText($p, $t, (New-Object Text.UTF8Encoding($false))) }
$log = New-Object System.Collections.Generic.List[string]
function L($t) { $script:log.Add([string]$t); Write-Host $t }

# ---------- 1. mint 索引 ----------
function Get-MintIndex($root) {
  $h = @{}; $list = New-Object System.Collections.Generic.List[string]
  $base = Join-Path $root 'script'
  Get-ChildItem $base -Recurse -File -Filter *.mint | ForEach-Object {
    $rel = $_.FullName.Substring($base.Length + 1).Replace('\', '/').ToLower()
    $h[$rel] = $_.FullName
    $h[([IO.Path]::GetFileName($rel))] = $_.FullName
  }
  return $h
}
$idxC1 = Get-MintIndex $C1
$idxHS = Get-MintIndex $HS
L ("mint 索引: ch1 键={0}  house 键={1}" -f $idxC1.Count, $idxHS.Count)

# ---------- 2. 全量 .mint 引用扫描 ----------
$refRx = [regex]'(?i)([A-Za-z0-9_\-\.\\/]+\.mint)'
$missing = @{}   # 目标 -> @{count, sources(前3)}
$scanDirs = @((Join-Path $C1 'db'), (Join-Path $C1 'local'), (Join-Path $C1 'script'), (Join-Path $C1 'locale'))
$scanFiles = 0; $totalRefs = 0
foreach ($dir in $scanDirs) {
  if (-not (Test-Path -LiteralPath $dir)) { continue }
  foreach ($f in (Get-ChildItem $dir -Recurse -File | Where-Object { $_.Extension -in '.xml', '.txt', '.mint' -and $_.Name -notmatch '\.bak' -and $_.Length -lt 60MB })) {
    $scanFiles++
    $txt = ''
    try { $txt = [IO.File]::ReadAllText($f.FullName) } catch { continue }
    foreach ($m in $refRx.Matches($txt)) {
      $totalRefs++
      $raw = $m.Groups[1].Value.Replace('\', '/').ToLower()
      $norm = $raw -replace '^.*?(script/)', ''
      $ok = $idxC1.ContainsKey($norm) -or $idxC1.ContainsKey([IO.Path]::GetFileName($norm))
      if (-not $ok) {
        $k = [IO.Path]::GetFileName($norm)
        if (-not $missing.ContainsKey($k)) { $missing[$k] = @{ n = 0; src = New-Object System.Collections.Generic.List[string]; raw = $norm } }
        $missing[$k].n++
        if ($missing[$k].src.Count -lt 3 -and -not $missing[$k].src.Contains($f.Name)) { $missing[$k].src.Add($f.Name) }
      }
    }
  }
}
L ("引用扫描: 文件={0} 引用点={1} 缺失目标(=basename 不在 ch1 script 树)={2}" -f $scanFiles, $totalRefs, $missing.Count)
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('缺失mint目标(basename),引用次数,首次引用来源,示例路径')
foreach ($k in ($missing.Keys | Sort-Object { -$missing[$_].n })) {
  $rows.Add(('"{0}",{1},"{2}","{3}"' -f $k, $missing[$k].n, ($missing[$k].src -join ' | '), $missing[$k].raw))
}
W (Join-Path $Ev "01-missing-mint-refs_$stamp.csv") ($rows -join "`r`n")

# ---------- 3. ch1 / house 脚本差异 ----------
$setC1 = @{}; $setHS = @{}
Get-ChildItem (Join-Path $C1 'script') -Recurse -File -Filter *.mint | ForEach-Object { $setC1[$_.FullName.Substring((Join-Path $C1 'script').Length + 1).Replace('\', '/').ToLower()] = 1 }
Get-ChildItem (Join-Path $HS 'script') -Recurse -File -Filter *.mint | ForEach-Object { $setHS[$_.FullName.Substring((Join-Path $HS 'script').Length + 1).Replace('\', '/').ToLower()] = 1 }
$onlyC1 = @($setC1.Keys | Where-Object { -not $setHS.ContainsKey($_) })
$onlyHS = @($setHS.Keys | Where-Object { -not $setC1.ContainsKey($_) })
L ("脚本差异: 仅ch1={0}  仅house={1}" -f $onlyC1.Count, $onlyHS.Count)
$d = New-Object System.Collections.Generic.List[string]
$d.Add('# 仅存在于 ch1 的脚本'); $onlyC1 | Sort-Object | ForEach-Object { $d.Add($_) }
$d.Add(''); $d.Add('# 仅存在于 house 的脚本'); $onlyHS | Sort-Object | ForEach-Object { $d.Add($_) }
W (Join-Path $Ev "02-script-diff-ch1-vs-house_$stamp.txt") ($d -join "`r`n")

# ---------- 4. DungeonDB 条目 ↔ 副本脚本 ----------
$dunRows = New-Object System.Collections.Generic.List[string]
$dunRows.Add('DB文件,副本名(name),脚本是否存在(Dungeon/dungeon2),命中路径')
foreach ($db in @('DungeonDB.xml', 'DungeonDB2.xml', 'DungeonDB3.xml')) {
  $fp = Join-Path $C1 ('db\' + $db)
  if (-not (Test-Path -LiteralPath $fp)) { continue }
  $txt = [IO.File]::ReadAllText($fp)
  $names = [regex]::Matches($txt, '(?m)<dungeon\s+name="([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
  foreach ($n in $names) {
    $hit = @()
    foreach ($sd in @('Dungeon', 'dungeon2')) {
      $cand = Get-ChildItem (Join-Path $C1 ("script\$sd")) -Recurse -File -Filter ($n + '.mint') -ErrorAction SilentlyContinue
      if ($cand) { $hit += ($cand | ForEach-Object { $sd + '/' + $_.Name }) }
    }
    $dunRows.Add(('"{0}","{1}",{2},"{3}"' -f $db, $n, $(if ($hit.Count) { 'YES' } else { 'NO' }), ($hit -join ' | ')))
  }
  L ("{0}: 副本条目 {1}" -f $db, $names.Count)
}
W (Join-Path $Ev "03-dungeon-db-vs-script_$stamp.csv") ($dunRows -join "`r`n")

# ---------- 5. 任务链断点（引用不存在的 quest id）----------
$questIds = @{}
foreach ($qd in @('GameQuest', 'Quest')) {
  Get-ChildItem (Join-Path $C1 ('db\' + $qd)) -Recurse -File -Filter *.xml -ErrorAction SilentlyContinue |
  ForEach-Object { if ($_.BaseName -match '^(\d{6})') { $questIds[$matches[1]] = $_.FullName } }
}
L ("任务 id（按文件名前缀 6 位）= {0}" -f $questIds.Count)
$qrefRx = [regex]'(?i)(?:nextquest|questid|next_quest|quest)\s*[=:]\s*"?(\d{6})'
$badQ = @{}
foreach ($dir in @((Join-Path $C1 'db'), (Join-Path $C1 'script'))) {
  foreach ($f in (Get-ChildItem $dir -Recurse -File | Where-Object { $_.Extension -in '.xml', '.mint' -and $_.Name -notmatch '\.bak' -and $_.Length -lt 60MB })) {
    $txt = ''
    try { $txt = [IO.File]::ReadAllText($f.FullName) } catch { continue }
    foreach ($m in $qrefRx.Matches($txt)) {
      $id = $m.Groups[1].Value
      if (-not $questIds.ContainsKey($id)) {
        if (-not $badQ.ContainsKey($id)) { $badQ[$id] = @{ n = 0; src = @() } }
        $badQ[$id].n++
        if ($badQ[$id].src.Count -lt 3 -and $badQ[$id].src -notcontains $f.Name) { $badQ[$id].src += $f.Name }
      }
    }
  }
}
L ("任务引用悬空 id = {0}" -f $badQ.Count)
$qr = New-Object System.Collections.Generic.List[string]
$qr.Add('悬空questid,引用次数,来源')
foreach ($k in ($badQ.Keys | Sort-Object)) { $qr.Add(('"{0}",{1},"{2}"' -f $k, $badQ[$k].n, ($badQ[$k].src -join ' | '))) }
W (Join-Path $Ev "04-quest-dangling-refs_$stamp.csv") ($qr -join "`r`n")

# ---------- 6. 物品：itemdb 条目 + 本地化覆盖 ----------
$itemTx = [IO.File]::ReadAllText((Join-Path $C1 'db\itemdb.xml'))
$itemIds = [regex]::Matches($itemTx, '(?m)<Item\s+ID="(\d+)"') | ForEach-Object { $_.Groups[1].Value }
if ($itemIds.Count -eq 0) { $itemIds = [regex]::Matches($itemTx, '(?m)ID="(\d+)"') | ForEach-Object { $_.Groups[1].Value } }
$itemSet = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($i in $itemIds) { $null = $itemSet.Add($i) }
L ("itemdb 条目(ID 去重) = {0}  原始匹配={1}" -f $itemSet.Count, $itemIds.Count)
$l10nFp = Join-Path $C1 'local\xml\ItemDB.china.txt'
$l10nIds = New-Object 'System.Collections.Generic.HashSet[string]'
if (Test-Path -LiteralPath $l10nFp) {
  foreach ($m in [regex]::Matches([IO.File]::ReadAllText($l10nFp), '(?m)^\s*(\d{4,9})\s')) { $null = $l10nIds.Add($m.Groups[1].Value) }
  L ("ItemDB.china.txt 键数 = {0}" -f $l10nIds.Count)
  $noName = New-Object System.Collections.Generic.List[string]
  foreach ($i in $itemSet) { if (-not $l10nIds.Contains($i)) { $noName.Add($i) } }
  L ("itemdb 有定义但中文名缺失 = {0}" -f $noName.Count)
  W (Join-Path $Ev "05-item-no-l10n_$stamp.txt") (($noName | Sort-Object) -join "`r`n")
}

# ---------- 7. NPC.xml 条目与脚本引用 ----------
$npcTx = [IO.File]::ReadAllText((Join-Path $C1 'db\NPC.xml'))
$npcIds = [regex]::Matches($npcTx, '(?m)<NPC\s+ID="(\d+)"') | ForEach-Object { $_.Groups[1].Value }
if ($npcIds.Count -eq 0) { $npcIds = [regex]::Matches($npcTx, '(?m)ID="(\d+)"') | ForEach-Object { $_.Groups[1].Value } }
$npcSet = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($i in $npcIds) { $null = $npcSet.Add($i) }
L ("NPC.xml 条目(ID 去重) = {0}" -f $npcSet.Count)

# ---------- 8. 汇总 ----------
$sum = @(
  "G22-384 静态普查引擎输出  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')",
  "",
  "扫描根: $C1",
  "全量 .mint 引用扫描: 文件=$scanFiles 引用点=$totalRefs 缺失目标=$($missing.Count)",
  "脚本差异: 仅ch1=$($onlyC1.Count) 仅house=$($onlyHS.Count)",
  "itemdb 条目=$($itemSet.Count) 中文名缺失=$($noName.Count)",
  "NPC 条目=$($npcSet.Count)",
  "任务悬空引用=$($badQ.Count)",
  "",
  "--- 明细摘要 ---"
) + $log
W (Join-Path $Ev "00-census-summary_$stamp.txt") ($sum -join "`r`n")
L "完成。证据目录: $Ev"
