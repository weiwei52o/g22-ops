$ErrorActionPreference='Continue'
$FILES='D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
$CLIENT='D:\MabinogiPotato'
$UPD='D:\g22\_newshop\server\wwwroot\web\updates'
$lines=[IO.File]::ReadAllLines($FILES,[Text.Encoding]::UTF8) | Where-Object { $_ -and -not $_.StartsWith('#') }
$mismatch=@(); $missing=@(); $ok=0; $skipped=0
foreach($ln in $lines){
  $p=$ln.Split('|'); $rel=$p[0]; $len=[int64]$p[1]; $sha=$p[2]
  if($rel.StartsWith('package/')){ $skipped++; continue }
  $src=Join-Path $CLIENT ($rel.Replace('/','\'))
  if(-not (Test-Path -LiteralPath $src)){ $missing+= $rel; continue }
  if((Get-Item -LiteralPath $src).Length -gt 20MB){ $skipped++; continue }
  $h=(Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash.ToLower()
  if($h -ne $sha){ $mismatch += ("{0}  master={1}B/{2}  manifest={3}B/{4}" -f $rel,(Get-Item -LiteralPath $src).Length,$h.Substring(0,12),$len,$sha.Substring(0,12)) } else { $ok++ }
}
Write-Output ("清单条目: " + $lines.Count + "  一致: " + $ok + "  不一致: " + $mismatch.Count + "  缺文件: " + $missing.Count + "  跳过(打包/大文件): " + $skipped)
if($mismatch.Count -gt 0){ Write-Output '--- 不一致明细 ---'; $mismatch | ForEach-Object { Write-Output ('  ' + $_) } }
if($missing.Count -gt 0){ Write-Output '--- 母本缺文件 ---'; $missing | Select-Object -First 30 | ForEach-Object { Write-Output ('  ' + $_) } }
