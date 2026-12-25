# G22-385 引用解析验证（只读生产 + 候选覆盖，不写生产）
# 目的：证明两条断链在候选下可解析，且全局缺失目标 76 -> 74；并证明"只为降数字"不成立（目标文件与目标函数真实存在）
$ErrorActionPreference = 'Stop'
$P   = '<CENTER>\01_Server\Production'
$C1  = Join-Path $P 'GameServer64_ch1\data'
$HS  = Join-Path $P 'GameServer64_house\data'
$Root= '<CENTER>\07_Deploy\G22-385'
$Ev  = Join-Path $Root 'EVIDENCE'
$ov  = @{}
foreach ($s in 'ch1','house') {
  $dir = if ($s -eq 'ch1') { Join-Path $C1 'script\dungeon2' } else { Join-Path $HS 'script\dungeon2' }
  foreach ($n in '794013_Final.mint','780406_G22_Clue_Tracking_2.mint') {
    $ov[(Join-Path $dir $n).ToLower()] = Join-Path $Root "payload\$s\$n"
  }
}
$idx = @{}
Get-ChildItem (Join-Path $C1 'script') -Recurse -File -Filter *.mint | ForEach-Object {
  $rel = $_.FullName.Substring((Join-Path $C1 'script').Length + 1).Replace('\','/').ToLower()
  $idx[$rel] = $_.FullName; $idx[$_.Name.ToLower()] = $_.FullName
}
$refRx = [regex]'(?i)([A-Za-z0-9_\-\.\\/]+\.mint)'
function Scan([bool]$useOverlay) {
  $miss = @{}; $files = 0; $refs = 0
  foreach ($dir in @((Join-Path $C1 'db'), (Join-Path $C1 'local'), (Join-Path $C1 'script'), (Join-Path $C1 'locale'))) {
    if (-not (Test-Path -LiteralPath $dir)) { continue }
    foreach ($f in (Get-ChildItem $dir -Recurse -File | Where-Object { $_.Extension -in '.xml','.txt','.mint' -and $_.Name -notmatch '\.bak' -and $_.Length -lt 60MB })) {
      $files++
      $path = $f.FullName
      if ($useOverlay -and $ov.ContainsKey($path.ToLower())) { $path = $ov[$path.ToLower()] }
      $txt = ''
      try { $txt = [IO.File]::ReadAllText($path) } catch { continue }
      foreach ($m in $refRx.Matches($txt)) {
        $refs++
        $raw  = $m.Groups[1].Value.Replace('\','/').ToLower()
        $norm = $raw -replace '^.*?(script/)',''
        $bn   = [IO.Path]::GetFileName($norm)
        if (-not ($idx.ContainsKey($norm) -or $idx.ContainsKey($bn))) { $miss[$bn] = 1 + $(if ($miss.ContainsKey($bn)) { $miss[$bn] } else { 0 }) }
      }
    }
  }
  return @{ miss = $miss; files = $files; refs = $refs }
}
$before = Scan $false
$after  = Scan $true
$out = New-Object System.Collections.Generic.List[string]
$out.Add("G22-385 引用解析验证  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$out.Add("扫描口径：与 G22-384 census 一致（ch1 树、db/local/script/locale、跳过 .bak 与 >60MB）")
$out.Add("")
$out.Add("候选前：文件=$($before.files) 引用点=$($before.refs) 缺失目标=$($before.miss.Count)")
$out.Add("候选后：文件=$($after.files) 引用点=$($after.refs) 缺失目标=$($after.miss.Count)")
$out.Add("差额=$($before.miss.Count - $after.miss.Count)（期望 2）")
$out.Add("")
$out.Add('消失的目标：')
foreach ($k in ($before.miss.Keys | Sort-Object)) { if (-not $after.miss.ContainsKey($k)) { $out.Add("  - $k  （候选前出现 $($before.miss[$k]) 次）") } }
$out.Add('新增的缺失目标（应为空）：')
$newMiss = @($after.miss.Keys | Where-Object { -not $before.miss.ContainsKey($_) })
if ($newMiss.Count -eq 0) { $out.Add('  （无）') } else { $newMiss | ForEach-Object { $out.Add("  + $_") } }
$out.Add("")
$out.Add('--- 目标真实性（证明不是为降数字而改名）---')
foreach ($t in '794003_GhostAtCastle.mint','794013_Final.mint','780406_G22_Clue_Tracking_2.mint') {
  $p1 = Join-Path $C1 "script\dungeon2\$t"; $p2 = Join-Path $HS "script\dungeon2\$t"
  $out.Add(("  {0}: ch1={1} ({2} B)  house={3} ({4} B)" -f $t,
    (Test-Path -LiteralPath $p1), $(if (Test-Path -LiteralPath $p1) { (Get-Item $p1).Length } else { 0 }),
    (Test-Path -LiteralPath $p2), $(if (Test-Path -LiteralPath $p2) { (Get-Item $p2).Length } else { 0 })))
}
$out.Add('--- 被引用函数在目标文件内的定义 ---')
$f13 = Join-Path $C1 'script\dungeon2\794013_Final.mint'
foreach ($fn in 'OnNpcDie','OnKillMonster','OnKillMonster2') {
  $hit = Select-String -LiteralPath $f13 -Pattern ("server\s+void\s+{0}\b" -f $fn)
  $out.Add(("  794013_Final.mint :: {0} 定义 -> {1}" -f $fn, $(if ($hit) { "存在 L$($hit[0].LineNumber)" } else { '缺失' })))
}
$f46 = Join-Path $C1 'script\dungeon2\780406_G22_Clue_Tracking_2.mint'
$hit = Select-String -LiteralPath $f46 -Pattern 'server\s+void\s+TracePlayer\b'
$out.Add(("  780406_G22_Clue_Tracking_2.mint :: TracePlayer 定义 -> {0}" -f $(if ($hit) { "存在 L$($hit[0].LineNumber)" } else { '缺失' })))
$out.Add('')
$out.Add('--- 候选内旧名残留 / 新名解析 ---')
foreach ($s in 'ch1','house') {
  foreach ($n in '794013_Final.mint','780406_G22_Clue_Tracking_2.mint') {
    $t = [IO.File]::ReadAllText((Join-Path $Root "payload\$s\$n"))
    $old1 = ([regex]::Matches($t,'(?<![0-9])794013_GhostAtCastle\.mint')).Count
    $old2 = ([regex]::Matches($t,'(?<![0-9])80406_G22_Clue_Tracking_2\.mint')).Count
    $new1 = ([regex]::Matches($t,'794013_Final\.mint')).Count
    $new2 = ([regex]::Matches($t,'780406_G22_Clue_Tracking_2\.mint')).Count
    $out.Add(("  [{0}] {1}: 旧名残留 794013_GhostAtCastle={2} 80406={3} ; 新名出现 794013_Final={4} 780406={5}" -f $s,$n,$old1,$old2,$new1,$new2))
  }
}
$verdict = if ($before.miss.Count -eq 76 -and $after.miss.Count -eq 74 -and $newMiss.Count -eq 0) { 'PASS' } else { 'FAIL' }
$out.Add('')
$out.Add("结论：$verdict")
$txt = $out -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Ev '02-resolve-after.txt'), $txt, (New-Object Text.UTF8Encoding($false)))
$txt
