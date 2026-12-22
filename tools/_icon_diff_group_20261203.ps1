$ErrorActionPreference='Continue'
$FILES='D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
$CLIENT='D:\MabinogiPotato'
$UPD='D:\g22\_newshop\server\wwwroot\web\updates'
$lines=[IO.File]::ReadAllLines($FILES,[Text.Encoding]::UTF8) | Where-Object { $_ -and -not $_.StartsWith('#') }
$bad=@()
foreach($ln in $lines){
  $p=$ln.Split('|'); $rel=$p[0]
  if($rel -notlike 'data/gfx/gui/pet/pet_rebirth_icon_*'){ continue }
  $src=Join-Path $CLIENT ($rel.Replace('/','\'))
  if(-not (Test-Path -LiteralPath $src)){ continue }
  $h=(Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash.ToLower()
  $mLen=(Get-Item -LiteralPath $src).Length
  if($h -ne $p[2]){
    $id=[int64][regex]::Match($rel,'pet_rebirth_icon_(\d+)\.dds').Groups[1].Value
    $bad += [pscustomobject]@{ id=$id; rel=$rel; mlen=[int64]$p[1]; msha=$p[2]; master=$h; masterLen=$mLen }
  }
}
$bad = $bad | Sort-Object id
Write-Output ("受影响图标数: " + $bad.Count)
Write-Output ("清单侧 sha 种类: " + (($bad.msha | Select-Object -Unique).Count))
Write-Output ("母本侧 sha 种类: " + (($bad.master | Select-Object -Unique).Count))
Write-Output ("清单侧体积: " + (($bad | Group-Object mlen | ForEach-Object { "$($_.Name)B x $($_.Count)" }) -join ' , '))
Write-Output ("母本侧体积: " + (($bad | Group-Object masterLen | ForEach-Object { "$($_.Name)B x $($_.Count)" }) -join ' , '))
Write-Output '--- 分段 ---'
$buckets=@{}
foreach($i in $bad){
  if($i.id -ge 33000 -and $i.id -le 33199){ $k='33000-33101 普通/带职宠' }
  elseif($i.id -ge 490000 -and $i.id -lt 500000){ $k='490xxx 特殊宠' }
  elseif($i.id -ge 730000){ $k='7302xx' }
  elseif($i.id -ge 270000 -and $i.id -lt 280000){ $k='2708xx/2709xx/2714xx' }
  elseif($i.id -ge 200000 -and $i.id -lt 202000){ $k='2000xx/2013xx' }
  else { $k='其他' }
  if(-not $buckets.ContainsKey($k)){ $buckets[$k]=@() }
  $buckets[$k] += $i.id
}
foreach($k in ($buckets.Keys | Sort-Object)){
  Write-Output ("[" + $k + "] " + $buckets[$k].Count + " 个: " + ($buckets[$k] -join ','))
}
Write-Output '--- updates 实存 ---'
$exist=0
foreach($b in $bad){
  $p2=Join-Path $UPD ($b.rel.Replace('/','\'))
  if(Test-Path -LiteralPath $p2){ $exist=$exist+1 }
}
Write-Output ("updates 实存: " + $exist + " / " + $bad.Count)
Write-Output '--- 清单侧 sha 频次 ---'
$bad | Group-Object msha | Sort-Object Count -Descending | ForEach-Object { Write-Output ("  " + $_.Name.Substring(0,12) + "  x" + $_.Count) }
