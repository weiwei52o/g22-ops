$ErrorActionPreference = 'Stop'
$off  = 'D:\MabinogiG22\G22\G22'
$root = 'D:\g22\_newshop\server'
$src  = Join-Path $off 'GameServer64_ch1'
$bk   = 'D:\g22\_logs\_restore_backup_20261127'
New-Item -ItemType Directory -Force -Path $bk | Out-Null

$paths = @()
foreach ($f in @('GameServer64_ch1.size_diff.txt','GameServer64_ch1.hash_diff.txt')) {
  foreach ($l in (Get-Content (Join-Path 'D:\g22\_logs\official_cmp' $f))) { $paths += ($l -split "`t")[0] }
}
$excl = @('^ServerInfo\.ini$','^__ServerInfo\.ini$','^UserNofify','^cache\\','serial\.key$','\.dll$')
$keep = @()
foreach ($p in $paths) { $d=$false; foreach ($e in $excl) { if ($p -match $e) { $d=$true } }; if (-not $d) { $keep += $p } }

# 先记录我方 itemdb 比官方多的道具（覆盖前）
$itOurs = Join-Path (Join-Path $root 'GameServer64_ch1') 'data\db\itemdb.xml'
$itOff  = Join-Path $src 'data\db\itemdb.xml'
$rxId = '<Mabi_Item\b[^>]*ID="([^"]+)"'
$idsO = @([regex]::Matches([IO.File]::ReadAllText($itOff),  $rxId)  | ForEach-Object { $_.Groups[1].Value })
$idsU = @([regex]::Matches([IO.File]::ReadAllText($itOurs), $rxId)  | ForEach-Object { $_.Groups[1].Value })
$extraIds = $idsU | Where-Object { $_ -notin $idsO }
$rep = New-Object System.Collections.Generic.List[string]
$rep.Add('我方 itemdb 比官方多出的道具 ID: ' + $extraIds.Count)
$tU = [IO.File]::ReadAllText($itOurs)
foreach ($id in $extraIds) {
  $m = [regex]::Match($tU, '<Mabi_Item\b[^>]*ID="' + $id + '"[^>]*>')
  $nm = if ($m.Success -and $m.Value -match 'Text_Name0="([^"]*)"') { $matches[1] } else { '?' }
  $rep.Add('   ' + $id + '  ' + $nm)
}
$rep | Set-Content 'D:\g22\_logs\_restore_backup_20261127\itemdb_extra_ids.txt' -Encoding UTF8

$comps = @('GameServer64_ch1','LoginServer64','Coordinator64','NpcClient_ch1','AuctionServer')
$done = 0; $skipNoSrc = @(); $fail = @()
$manifest = New-Object System.Collections.Generic.List[string]
$manifest.Add('comp,relpath,bytes_before,sha_before,bytes_after,sha_after')

foreach ($p in $keep) {
  $s = Join-Path $src $p
  if (-not (Test-Path $s)) { $skipNoSrc += $p; continue }
  $shaSrc = (Get-FileHash $s -Algorithm SHA256).Hash
  foreach ($c in $comps) {
    $d = Join-Path (Join-Path $root $c) $p
    if (-not (Test-Path $d)) { continue }
    try {
      $shaB = (Get-FileHash $d -Algorithm SHA256).Hash
      $lenB = (Get-Item $d).Length
      $bkt = Join-Path (Join-Path $bk $c) $p
      New-Item -ItemType Directory -Force -Path (Split-Path $bkt -Parent) | Out-Null
      Copy-Item $d $bkt -Force
      Copy-Item $s $d -Force
      $shaA = (Get-FileHash $d -Algorithm SHA256).Hash
      $manifest.Add(($c + ',' + $p + ',' + $lenB + ',' + $shaB + ',' + (Get-Item $d).Length + ',' + $shaA))
      $done++
    } catch { $fail += ($c + ' :: ' + $p + ' :: ' + $_.Exception.Message) }
  }
}
$manifest | Set-Content 'D:\g22\_logs\_restore_backup_20261127\manifest.csv' -Encoding UTF8

'还原写入次数(含各组件副本): ' + $done
'官方缺源文件而跳过     : ' + $skipNoSrc.Count
'失败                   : ' + $fail.Count
if ($skipNoSrc.Count) { $skipNoSrc | Select-Object -First 10 | ForEach-Object { '  skip ' + $_ } }
if ($fail.Count) { $fail | Select-Object -First 10 | ForEach-Object { '  fail ' + $_ } }
