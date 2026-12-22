$ErrorActionPreference='Stop'
$upd='D:\g22\_newshop\server\wwwroot\web\updates'
$man='D:\g22\_newshop\server\wwwroot\web\Launcher'
$st="$upd\server.txt"
$gbk=[Text.Encoding]::GetEncoding(936)
$txt=[IO.File]::ReadAllText($st,$gbk)
$lines=$txt -split "`r`n"
$keep=@()
foreach($l in $lines){
  if($l -match 'force_self_update'){ continue }
  if($l -match '1\.2\.77'){ continue }
  $keep += $l
}
while($keep.Count -gt 0 -and $keep[$keep.Count-1].Trim() -eq ''){ $keep=$keep[0..($keep.Count-2)] }
$new=($keep -join "`r`n") + "`r`n"
[IO.File]::WriteAllText($st,$new,$gbk)
$ssize=(Get-Item -LiteralPath $st).Length
$ssha=(Get-FileHash -LiteralPath $st -Algorithm SHA256).Hash.ToLower()
Write-Output ("server.txt=$ssize sha=$ssha (原始应为 720 / ee0cf5a8…)")
$data=[IO.File]::ReadAllText("$man\files.txt",[Text.Encoding]::UTF8)
$fl=$data -split "`r`n"
$out=@()
foreach($l in $fl){
  if($l -match '^server\.txt\|\d+\|[0-9a-fA-F]{64}\r?$'){ $out += ("server.txt|$ssize|$ssha") }
  else { $out += $l }
}
[IO.File]::WriteAllText("$man\files.txt",($out -join "`r`n"),(New-Object Text.UTF8Encoding($false)))
& 'D:\g22\_tools\launcher_signing\签名更新清单.ps1' -Manifest "$man\files.txt" -Version '1.2.77' -Write 2>&1 | Select-Object -Last 3
$s=Invoke-WebRequest 'http://rd.343499.xyz:18085/updates/server.txt' -UseBasicParsing
Write-Output ('线上 server.txt 长度=' + $s.RawContentLength + '  含force=' + ($s.Content -match 'force_self_update'))
