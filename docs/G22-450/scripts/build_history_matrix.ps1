<# G22-450 build_history_matrix.ps1 (只读) #>
$ErrorActionPreference='Stop'
$D='D:\G22_CENTER\07_Deploy\G22-450'
$P='D:\G22_CENTER\01_Server\Production'
$sources=[ordered]@{
  S2_REPO        = 'D:\G22_CENTER\04_Repository\g22-ops\server_root'
  S3_G22330BAK   = 'D:\G22_CENTER\08_Original_Backups\G22-330_repo_server_root_before\server_root'
  S4_PREMIG      = 'D:\G22_CENTER\08_Original_Backups\pre_migration_configs'
  S5_YD_BACKUP   = 'D:\G22_CENTER\01_Server\Server_Backups\_backups\unlink_server_yd_20261206_2125'
}
$names = (Get-ChildItem -LiteralPath $P -File -Filter *.bat | ForEach-Object Name) + '10_频道进度监视.bat'
# 云索引尺寸（12-23 16:01）
$cloud=@{}
foreach($r in (Import-Csv -LiteralPath "$D\evidence\E02_cloud_root_index_47.csv" -Encoding UTF8)){ $cloud[(Split-Path $r.CloudPath -Leaf)]=[int64]$r.CloudSize_20261223_1601 }
$rows=@()
foreach($n in ($names | Select-Object -Unique | Sort-Object)){
  $prodPath=Join-Path $P $n
  $prodHash=''; $prodBytes=''
  if(Test-Path -LiteralPath $prodPath){ $prodHash=(Get-FileHash -LiteralPath $prodPath -Algorithm SHA256).Hash; $prodBytes=(Get-Item -LiteralPath $prodPath).Length }
  $o=[ordered]@{ Name=$n; ProdBytes=$prodBytes; ProdSHA256=$prodHash; CloudIndexed=$cloud.ContainsKey($n); CloudSize=$cloud[$n] }
  foreach($k in $sources.Keys){
    $root=$sources[$k]
    $hit=$null
    if(Test-Path -LiteralPath $root){ $hit=Get-ChildItem -LiteralPath $root -Recurse -File -Filter $n -ErrorAction SilentlyContinue | Select-Object -First 1 }
    if($hit){ $h=(Get-FileHash -LiteralPath $hit.FullName -Algorithm SHA256).Hash
      $o["$k" + '_Path']=$hit.FullName.Replace('D:\G22_CENTER','.')
      $o["$k" + '_Bytes']=$hit.Length
      $o["$k" + '_Same']=if($prodHash -and $h -eq $prodHash){'SAME'}else{'DIFF'}
    } else { $o["$k" + '_Path']=''; $o["$k" + '_Bytes']=''; $o["$k" + '_Same']='ABSENT' }
  }
  $rows += [pscustomobject]$o
}
$rows | Export-Csv -LiteralPath "$D\evidence\E04_history_matrix.csv" -NoTypeInformation -Encoding UTF8
"rows=$($rows.Count)"
$rows | ForEach-Object { "{0,-34} prod={1,6} cloud={2,6} S2={3} S3={4} S4={5} S5={6}" -f $_.Name,$_.ProdBytes,$_.CloudSize,$_.S2_REPO_Same,$_.S3_G22330BAK_Same,$_.S4_PREMIG_Same,$_.S5_YD_BACKUP_Same }