$ErrorActionPreference='Stop'
$manifest='D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
$verFile='D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'

Copy-Item -LiteralPath $manifest -Destination "$manifest.bak_packline_$stamp" -Force
Copy-Item -LiteralPath 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig' -Destination "D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig.bak_packline_$stamp" -Force

$lines=[IO.File]::ReadAllLines($manifest)
$keep=$lines | Where-Object { $_ -notmatch '^package/470_SQ\.pack\|' }
Write-Output ("原行数: " + $lines.Count + "  新行数: " + $keep.Count)
# 统一写成 UTF-8 无 BOM + CRLF
$enc=New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText($manifest, (($keep -join "`r`n") + "`r`n"), $enc)
Write-Output ("清单新大小: " + (Get-Item -LiteralPath $manifest).Length + "B")

[IO.File]::WriteAllText($verFile, '1.2.86', $enc)
Write-Output ('版本: ' + [IO.File]::ReadAllText($verFile))
