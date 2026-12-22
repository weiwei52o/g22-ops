$ErrorActionPreference = 'Stop'
Push-Location 'D:\g22\_launcher_src6'
& 'D:\g22\_tools\dotnet-sdk\dotnet.exe' build -c Release --nologo 2>&1 | Select-Object -Last 4 | ForEach-Object { Write-Output ('  ' + $_) }
Pop-Location
$exe = 'D:\g22\_launcher_src6\bin\Release\net40\G20Launcher.exe'
$target = 4190003
$len = (Get-Item $exe).Length
Write-Output ('  编译产物: ' + $len)
if ($len -lt $target) {
    $pad = $target - $len
    $bytes = [System.IO.File]::ReadAllBytes($exe)
    $sb = New-Object System.Text.StringBuilder
    $sb.Append('[G22Launcher-pad]') | Out-Null
    while ($sb.Length -lt $pad) { $sb.Append('G22Launcher-pad-') | Out-Null }
    $pb = [System.Text.Encoding]::ASCII.GetBytes($sb.ToString().Substring(0, $pad))
    [System.IO.File]::WriteAllBytes($exe, ($bytes + $pb))
}
$len2 = (Get-Item $exe).Length
$sha = (Get-FileHash $exe -Algorithm SHA256).Hash.ToLower()
Write-Output ('  填充后: ' + $len2 + '  sha=' + $sha)

$up = 'D:\g22\_newshop\server\wwwroot\web\updates'
Copy-Item -LiteralPath $exe -Destination (Join-Path $up 'G22Launcher.exe') -Force
Copy-Item -LiteralPath $exe -Destination (Join-Path $up 'root\G22Launcher.exe') -Force

$d = 'D:\g22\_newshop\server\wwwroot\web\Launcher'
$stamp = (Get-Date).ToString('yyyyMMdd_HHmmss')
Copy-Item (Join-Path $d 'files.txt') (Join-Path $d ('files.txt.bak_no1200b_' + $stamp))
Copy-Item (Join-Path $d 'files.txt.sig') (Join-Path $d ('files.txt.sig.bak_no1200b_' + $stamp))
Copy-Item (Join-Path $d 'version.txt') (Join-Path $d ('version.txt.bak_no1200b_' + $stamp))

$oldNew = 4190002
$f = Join-Path $d 'files.txt'
$raw = [System.IO.File]::ReadAllText($f, [System.Text.UTF8Encoding]::new($false))
$raw = [regex]::Replace($raw, 'G22Launcher\.exe\|' + $oldNew + '\|[0-9a-f]{64}', ('G22Launcher.exe|' + $len2 + '|' + $sha))
$raw = [regex]::Replace($raw, 'root/G22Launcher\.exe\|' + $oldNew + '\|[0-9a-f]{64}', ('root/G22Launcher.exe|' + $len2 + '|' + $sha))
[System.IO.File]::WriteAllText($f, $raw, [System.Text.UTF8Encoding]::new($false))
[System.IO.File]::WriteAllText((Join-Path $d 'version.txt'), '1.2.81', [System.Text.UTF8Encoding]::new($false))
& 'D:\g22\_tools\launcher_signing\签名更新清单.ps1' -Manifest $f -Version '1.2.81' -Write 2>&1 | Select-Object -Last 5 | ForEach-Object { Write-Output ('  ' + $_) }
Write-Output ('  files.txt=' + (Get-Item $f).Length + ' sig=' + (Get-Item (Join-Path $d 'files.txt.sig')).Length)
