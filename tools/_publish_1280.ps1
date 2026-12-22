$ErrorActionPreference = 'Stop'
$src = 'D:\g22\_launcher_src6\bin\Release\net40\G20Launcher.exe'
$up = 'D:\g22\_newshop\server\wwwroot\web\updates'
Copy-Item -LiteralPath $src -Destination (Join-Path $up 'G22Launcher.exe') -Force
Copy-Item -LiteralPath $src -Destination (Join-Path $up 'root\G22Launcher.exe') -Force

$d = 'D:\g22\_newshop\server\wwwroot\web\Launcher'
$stamp = (Get-Date).ToString('yyyyMMdd_HHmmss')
Copy-Item (Join-Path $d 'files.txt') (Join-Path $d ('files.txt.bak_no1200_' + $stamp))
Copy-Item (Join-Path $d 'files.txt.sig') (Join-Path $d ('files.txt.sig.bak_no1200_' + $stamp))
Copy-Item (Join-Path $d 'version.txt') (Join-Path $d ('version.txt.bak_no1200_' + $stamp))

$newLen = 4190002
$newSha = 'ebd8bb278a3137c0d592ebadbe9612a0e6e6421d17cdd30bb4b2c2c2cba0146b'
$old = 'G22Launcher.exe|4190001|7b7d366a769d271749ab68d8e4efecf102e105455d26746dd4dec24d87313a0e'
$oldRoot = 'root/G22Launcher.exe|4190001|7b7d366a769d271749ab68d8e4efecf102e105455d26746dd4dec24d87313a0e'
$f = Join-Path $d 'files.txt'
$raw = [System.IO.File]::ReadAllText($f, [System.Text.UTF8Encoding]::new($false))
$raw = $raw.Replace($old, ('G22Launcher.exe|' + $newLen + '|' + $newSha)).Replace($oldRoot, ('root/G22Launcher.exe|' + $newLen + '|' + $newSha))
[System.IO.File]::WriteAllText($f, $raw, [System.Text.UTF8Encoding]::new($false))
[System.IO.File]::WriteAllText((Join-Path $d 'version.txt'), '1.2.80', [System.Text.UTF8Encoding]::new($false))

& 'D:\g22\_tools\launcher_signing\签名更新清单.ps1' -Manifest $f -Version '1.2.80' -Write 2>&1 | ForEach-Object { Write-Output ('  ' + $_) }

Write-Output ('  新 files.txt=' + (Get-Item $f).Length + '  sig=' + (Get-Item (Join-Path $d 'files.txt.sig')).Length)
