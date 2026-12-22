$ErrorActionPreference='Continue'
$off  = 'D:\MabinogiG22\G22\G22'
$root = 'D:\g22\_newshop\server'
$src  = Join-Path $off 'GameServer64_ch1'

$paths = @()
foreach ($f in @('GameServer64_ch1.size_diff.txt','GameServer64_ch1.hash_diff.txt')) {
  foreach ($l in (Get-Content (Join-Path 'D:\g22\_logs\official_cmp' $f))) { $paths += ($l -split "`t")[0] }
}
$excl = @('^ServerInfo\.ini$','^__ServerInfo\.ini$','^UserNofify','^cache\\','serial\.key$','\.dll$')
$keep = @(); foreach ($p in $paths) { $d=$false; foreach($e in $excl){ if($p -match $e){$d=$true} }; if(-not $d){$keep+=$p} }

$comps = @('GameServer64_ch1','LoginServer64','Coordinator64','NpcClient_ch1','AuctionServer')
$mismatch = 0; $checked = 0
foreach ($p in $keep) {
  $sh = (Get-FileHash (Join-Path $src $p) -Algorithm SHA256).Hash
  foreach ($c in $comps) {
    $d = Join-Path (Join-Path $root $c) $p
    if (Test-Path $d) {
      $checked++
      if ((Get-FileHash $d -Algorithm SHA256).Hash -ne $sh) { $mismatch++; 'MISMATCH ' + $c + ' ' + $p }
    }
  }
}
'指纹一致的组件副本: ' + ($checked - $mismatch) + ' / ' + $checked

'--- XML 合法性检查 ---'
$xmlBad = 0
foreach ($p in $keep) {
  if ($p -match '\.xml$') {
    $d = Join-Path (Join-Path $root 'GameServer64_ch1') $p
    try { [xml]$null = [IO.File]::ReadAllText($d) } catch { $xmlBad++; 'XML坏的: ' + $p + ' :: ' + $_.Exception.Message }
  }
}
'XML 坏文件数: ' + $xmlBad

'--- 还原后关键计数 ---'
$gs = Join-Path $root 'GameServer64_ch1'
function Cnt($f,$pat){ ([regex]::Matches([IO.File]::ReadAllText($f),$pat)).Count }
'itemdb 道具   : ' + (Cnt (Join-Path $gs 'data\db\itemdb.xml') '<Mabi_Item\b')
'monster 怪物   : ' + (Cnt (Join-Path $gs 'data\db\monster.xml') '<Monster\b')
'NPC 布点      : ' + (Cnt (Join-Path $gs 'data\db\NPC.xml') '<npc\b')
'副本定义      : ' + (Cnt (Join-Path $gs 'data\db\DungeonDB3.xml') '<dungeon\b')

'--- 副本脚本覆盖度 ---'
$dO = Get-ChildItem (Join-Path $src 'data\script\dungeon2') -File | Measure-Object | Select-Object -ExpandProperty Count
$dU = Get-ChildItem (Join-Path $gs 'data\script\dungeon2') -File | Measure-Object | Select-Object -ExpandProperty Count
'official dungeon2 脚本数: ' + $dO + '   我们: ' + $dU
$oName = Get-ChildItem (Join-Path $src 'data\script\dungeon2') -File -Name
$uName = Get-ChildItem (Join-Path $gs 'data\script\dungeon2') -File -Name
$miss = $oName | Where-Object { $_ -notin $uName }
'我们缺的副本脚本数: ' + $miss.Count
$miss | Select-Object -First 10 | ForEach-Object { '   miss ' + $_ }
