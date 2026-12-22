$ErrorActionPreference='Stop'
$src='D:\g22\_launcher_src6\bin\Release\net40\G20Launcher.exe'
$upd='D:\g22\_newshop\server\wwwroot\web\updates'
$man='D:\g22\_newshop\server\wwwroot\web\Launcher'
$bak='D:\_backups\20261203_launcher_127'
New-Item -ItemType Directory -Force -Path $bak | Out-Null
Copy-Item -LiteralPath "$upd\G22Launcher.exe" -Destination "$bak\updates_G22Launcher.exe" -Force
Copy-Item -LiteralPath "$upd\server.txt" -Destination "$bak\updates_server.txt" -Force
Copy-Item -LiteralPath "$man\files.txt" -Destination "$bak\files.txt" -Force
Copy-Item -LiteralPath "$man\files.txt.sig" -Destination "$bak\files.txt.sig" -Force
Copy-Item -LiteralPath "$man\version.txt" -Destination "$bak\version.txt" -Force

# 1) server.txt 追加强制升级开关（GBK 写，保留原中文）
$gbk=[Text.Encoding]::GetEncoding(936)
$txt=[IO.File]::ReadAllText("$upd\server.txt",$gbk)
if($txt -notmatch 'force_self_update'){
  $txt = $txt.TrimEnd() + "`r`n`r`n; 1.2.77 体积比 1.2.76 小，这一轮强制自更新一次；玩家升到 1.2.77 后按文件版本号比对，不会再被降级`r`nforce_self_update=1`r`n"
  [IO.File]::WriteAllText("$upd\server.txt",$txt,$gbk)
  Write-Output 'server.txt 已追加 force_self_update=1'
} else { Write-Output 'server.txt 已有 force_self_update，跳过' }

# 2) 覆盖 exe
Copy-Item -LiteralPath $src -Destination "$upd\G22Launcher.exe" -Force
Copy-Item -LiteralPath $src -Destination "$upd\root\G22Launcher.exe" -Force

# 3) 改清单：exe 两条 + server.txt 一条
$size=(Get-Item -LiteralPath $src).Length
$sha=(Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash.ToLower()
$st="$( $upd )\server.txt"
$ssize=(Get-Item -LiteralPath $st).Length
$ssha=(Get-FileHash -LiteralPath $st -Algorithm SHA256).Hash.ToLower()
$data=[IO.File]::ReadAllText("$man\files.txt",[Text.Encoding]::UTF8)
$lines=$data -split "`r`n"
$out=@()
foreach($l in $lines){
  if($l -match '^(root/)?G22Launcher\.exe\|\d+\|[0-9a-fA-F]{64}\r?$'){ $out += ("$($matches[1])G22Launcher.exe|$size|$sha") }
  elseif($l -match '^server\.txt\|\d+\|[0-9a-fA-F]{64}\r?$'){ $out += ("server.txt|$ssize|$ssha") }
  else { $out += $l }
}
[IO.File]::WriteAllText("$man\files.txt",($out -join "`r`n"),(New-Object Text.UTF8Encoding($false)))
[IO.File]::WriteAllText("$man\version.txt",'1.2.77',(New-Object Text.UTF8Encoding($false)))
& 'D:\g22\_tools\launcher_signing\签名更新清单.ps1' -Manifest "$man\files.txt" -Version '1.2.77' -Write 2>&1 | Select-Object -Last 3

Write-Output ('exe=' + $size + ' sha=' + $sha)
Write-Output ('server.txt=' + $ssize + ' sha=' + $ssha)
$r=Invoke-WebRequest 'http://rd.343499.xyz:18085/Launcher/version.txt' -UseBasicParsing
Write-Output ('线上 version=' + $r.Content.Trim())
$h=Invoke-WebRequest 'http://rd.343499.xyz:18085/updates/G22Launcher.exe' -Method Head -UseBasicParsing
Write-Output ('线上 exe=' + $h.Headers['Content-Length'])
$s=Invoke-WebRequest 'http://rd.343499.xyz:18085/updates/server.txt' -UseBasicParsing
Write-Output ('线上 server.txt 含force=' + ($s.Content -match 'force_self_update'))
