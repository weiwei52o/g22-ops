$ErrorActionPreference='Stop'
$dir='D:\g22\_newshop\server\wwwroot\web\Launcher'
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'
# 1) 备份当前（无 pack 行）清单与签名
Copy-Item -LiteralPath "$dir\files.txt" -Destination "$dir\files.txt.bak_nopack_$stamp" -Force
Copy-Item -LiteralPath "$dir\files.txt.sig" -Destination "$dir\files.txt.sig.bak_nopack_$stamp" -Force
Copy-Item -LiteralPath "$dir\version.txt" -Destination "$dir\version.txt.bak_nopack_$stamp" -Force
# 2) 还原带 470_SQ.pack 行的清单
Copy-Item -LiteralPath "$dir\files.txt.bak_packline_20261203_195755" -Destination "$dir\files.txt" -Force
# 3) 版本 1.2.87
Set-Content -LiteralPath "$dir\version.txt" -Value '1.2.87' -Encoding UTF8 -NoNewline
# 4) 重签
& (Get-Command pwsh).Source -NoProfile -File 'D:\g22\_tools\launcher_signing\签名更新清单.ps1' -Manifest "$dir\files.txt" -Version '1.2.87' -Write
# 5) 复核
$f=Get-Item -LiteralPath "$dir\files.txt"
Write-Output ('files.txt ' + $f.Length + 'B 行数=' + (Get-Content -LiteralPath "$dir\files.txt").Count)
Write-Output ('含 470_SQ.pack 行: ' + ((Get-Content -LiteralPath "$dir\files.txt" | Where-Object { $_ -match 'package/470_SQ.pack' }) -ne $null))
Write-Output ('版本: ' + (Get-Content -LiteralPath "$dir\version.txt"))
Write-Output ('sig ' + (Get-Item -LiteralPath "$dir\files.txt.sig").Length + 'B')
