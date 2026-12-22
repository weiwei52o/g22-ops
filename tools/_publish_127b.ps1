$ErrorActionPreference='Stop'
$upd='D:\g22\_newshop\server\wwwroot\web\updates'
$man='D:\g22\_newshop\server\wwwroot\web\Launcher'
# 撤回 force_self_update：新版体积已大于 1.2.76，靠体积+版本号就够，不必牺牲防降级
Copy-Item -LiteralPath 'D:\_backups\20261203_launcher_127\updates_server.txt' -Destination "$upd\server.txt" -Force
$st="$upd\server.txt"
$ssize=(Get-Item -LiteralPath $st).Length
$ssha=(Get-FileHash -LiteralPath $st -Algorithm SHA256).Hash.ToLower()
$data=[IO.File]::ReadAllText("$man\files.txt",[Text.Encoding]::UTF8)
$lines=$data -split "`r`n"
$out=@()
foreach($l in $lines){
  if($l -match '^server\.txt\|\d+\|[0-9a-fA-F]{64}\r?$'){ $out += ("server.txt|$ssize|$ssha") }
  else { $out += $l }
}
[IO.File]::WriteAllText("$man\files.txt",($out -join "`r`n"),(New-Object Text.UTF8Encoding($false)))
& 'D:\g22\_tools\launcher_signing\签名更新清单.ps1' -Manifest "$man\files.txt" -Version '1.2.77' -Write 2>&1 | Select-Object -Last 3
Write-Output ("server.txt=$ssize sha=$ssha")
$s=Invoke-WebRequest 'http://rd.343499.xyz:18085/updates/server.txt' -UseBasicParsing
Write-Output ('线上 server.txt 含force=' + ($s.Content -match 'force_self_update'))
Write-Output ('线上 server.txt 长度=' + $s.RawContentLength)
