# G22-384 自检 CHECK_384.ps1（只读；校验交付件存在性与关键数字可复算）
$ErrorActionPreference = 'Stop'
$Out = '<DEPLOY>\G22-384'
$Ev = Join-Path $Out 'EVIDENCE'
$C1 = '<SERVER>\GameServer64_ch1\data'
$prod = '<SERVER>\wwwroot\web\gm'
$rows = New-Object System.Collections.Generic.List[string]
$fail = 0; $n = 0
function Chk($ok, $msg) { $script:n++; $script:rows.Add(('  {0,2}. {1}  {2}' -f $script:n, $(if ($ok) { 'PASS' } else { 'FAIL' }), $msg)); if (-not $ok) { $script:fail++ } }

$rows.Add("G22-384 自检  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  根=$Out")
$rows.Add('---- A. 交付文档（1-5）----')
foreach ($f in 'REPORT_384.md', 'INVENTORY.md', 'MATRIX.md', 'GAPS.md', 'ISSUES.md', 'ROADMAP.md') {
  $p = Join-Path $Out $f
  Chk ((Test-Path -LiteralPath $p) -and (Get-Item -LiteralPath $p).Length -gt 1500) "交付文档存在且非空 $f"
}
$rows.Add('---- B. 证据文件（6-14）----')
foreach ($pat in '00-census-summary_*', '01-missing-mint-refs_*', '02-script-diff-ch1-vs-house_*', '03-dungeon-db-vs-script_*',
  '06-item-name-keys-missing_*', '07-items-without-name_*', '08-quest-keys-missing_*', '10-missing-mint-attribution_*', '11-quest-dangling-authoritative_*') {
  $c = @(Get-ChildItem $Ev -Filter $pat -ErrorAction SilentlyContinue)
  Chk ($c.Count -ge 1) "证据存在 $pat"
}
$rows.Add('---- C. 关键数字可复算（15-20）----')
$mint = (Get-ChildItem (Join-Path $C1 'script') -Recurse -File -Filter *.mint).Count
Chk ($mint -eq 8610) "ch1 mint 数 = 8610（实际 $mint）"
$dbx = (Get-ChildItem (Join-Path $C1 'db') -Recurse -File -Filter *.xml | Where-Object { $_.Name -notmatch '\.bak' }).Count
Chk ($dbx -eq 11961) "db XML 数 = 11961（实际 $dbx）"
$t3 = [IO.File]::ReadAllText((Join-Path $C1 'db\DungeonDB3.xml'))
$idx = @{}; Get-ChildItem (Join-Path $C1 'script') -Recurse -File -Filter *.mint | ForEach-Object { $idx[$_.Name.ToLower()] = 1 }
$sc = [regex]::Matches($t3, '(?m)<dungeon\b[^>]*\bscript="([^"]+)"') | ForEach-Object { $_.Groups[1].Value }
$uniq = @($sc | Sort-Object -Unique); $miss = @($uniq | Where-Object { -not $idx.ContainsKey($_.ToLower()) })
Chk ($sc.Count -eq 679 -and $uniq.Count -eq 648 -and $miss.Count -eq 5) ("DungeonDB3 引用 679/去重 648/缺 5（实际 {0}/{1}/{2}）" -f $sc.Count, $uniq.Count, $miss.Count)
$mm = Get-ChildItem $Ev -Filter '01-missing-mint-refs_*' | Sort-Object LastWriteTime | Select-Object -Last 1
$mmRows = @(Get-Content $mm.FullName).Count - 1
Chk ($mmRows -eq 76) "缺失 mint 目标行数 = 76（实际 $mmRows）"
$q = Get-ChildItem $Ev -Filter '11-quest-dangling-authoritative_*' | Sort-Object LastWriteTime | Select-Object -Last 1
$qRows = @(Get-Content $q.FullName).Count - 1
Chk ($qRows -eq 0) "权威口径任务悬空 = 0（实际 $qRows）"
$h383 = @{ 'default.aspx' = '5FB3E284D1E174CD9C698F5ED7FC15410BCFB1E844943074082C82683F96FE45'; 'dl.aspx' = '7F25F14A43696CA18DBCF6C9250887F275F3737C394A3BC7BCD140BA0C1939CD'; 'dlzip.aspx' = 'A170C51DA620D71046C42015778400164860D1F17C61EC35E5D7259269AE6FD' }
$h383['dlzip.aspx'] = 'A170C51DA620D71046C42015778400164860D1F17C61EC353E5D7259269AE6FD'
$okAll = $true
foreach ($k in $h383.Keys) { if ((Get-FileHash (Join-Path $prod $k) -Algorithm SHA256).Hash -ne $h383[$k]) { $okAll = $false } }
Chk $okAll 'G22-383 三页哈希未变（普查未改生产）'
$rows.Add('')
$rows.Add("CHECK 384 结论：FAIL=$fail  通过=$($n-$fail)/$n")
$txt = $rows -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Out 'CHECK_384.txt'), $txt, (New-Object Text.UTF8Encoding($false)))
[IO.File]::WriteAllText((Join-Path $Ev '12-check384.txt'), $txt, (New-Object Text.UTF8Encoding($false)))
$txt
exit $(if ($fail -gt 0) { 1 } else { 0 })
