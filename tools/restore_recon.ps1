$ErrorActionPreference = 'Stop'
$off  = 'D:\MabinogiG22\G22\G22'
$root = 'D:\g22\_newshop\server'
$cmp  = Join-Path $off 'GameServer64_ch1'

$paths = @()
foreach ($f in @('GameServer64_ch1.size_diff.txt','GameServer64_ch1.hash_diff.txt')) {
  $lines = Get-Content (Join-Path 'D:\g22\_logs\official_cmp' $f)
  foreach ($l in $lines) { $paths += ($l -split "`t")[0] }
}
$excl = @('^ServerInfo\.ini$','^__ServerInfo\.ini$','^UserNofify','^cache\\','serial\.key$','\.dll$')
$keep = @()
foreach ($p in $paths) {
  $drop = $false
  foreach ($e in $excl) { if ($p -match $e) { $drop = $true } }
  if (-not $drop) { $keep += $p }
}
'差异文件总数      : ' + $paths.Count
'需还原文件数(净值): ' + $keep.Count
'被排除的          :'
foreach ($p in $paths) { foreach ($e in $excl) { if ($p -match $e) { '   ' + $p; break } } }

$comps = @('GameServer64_ch1','LoginServer64','Coordinator64','NpcClient_ch1','AuctionServer','DB_XMLServer')
$dupe = @{}
foreach ($c in $comps) { $dupe[$c] = 0 }
$onlyGS = @()
foreach ($p in $keep) {
  $found = 0
  foreach ($c in $comps) {
    $t = Join-Path (Join-Path $root $c) $p
    if (Test-Path $t) { $dupe[$c]++; $found++ }
  }
  if ($found -eq 1) { $onlyGS += $p }
}
'--- 同一文件在各组件里的副本数量 ---'
foreach ($c in $comps) { '{0,-18} {1}' -f $c, $dupe[$c] }
'仅存在于频道服的: ' + $onlyGS.Count
if ($onlyGS.Count -gt 0) { $onlyGS | Select-Object -First 12 | ForEach-Object { '   ' + $_ } }
