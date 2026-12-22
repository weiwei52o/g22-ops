$ErrorActionPreference = 'Stop'
$exe = 'D:\g22\_launcher_src6\bin\Release\net40\G20Launcher.exe'
$target = 4448768
$ver = '1.4.3'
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

$pub = 'D:\g22\_newshop\server\wwwroot\web'
$mas = 'D:\g22\_newshop\server\_master'
foreach ($dst in @("$pub\updates\G22Launcher.exe", "$pub\updates\root\G22Launcher.exe", "$mas\updates\G22Launcher.exe", "$mas\updates\root\G22Launcher.exe")) {
    Copy-Item -LiteralPath $exe -Destination $dst -Force
}
Write-Output '  exe 已拷到公开面 + 母本'

$stamp = (Get-Date).ToString('yyyyMMdd_HHmmss')
foreach ($f in @("$pub\Launcher\files.txt", "$pub\Launcher\files.txt.sig", "$pub\Launcher\version.txt", "$mas\Launcher\files.txt", "$mas\Launcher\files.txt.sig", "$mas\Launcher\version.txt")) {
    if (Test-Path $f) { Copy-Item $f ($f + '.bak_143_' + $stamp) }
}

$enc = New-Object System.Text.UTF8Encoding($false)
$f1 = Join-Path $pub 'Launcher\files.txt'
$raw = [System.IO.File]::ReadAllText($f1, $enc)
$raw = [regex]::Replace($raw, 'G22Launcher\.exe\|[0-9]+\|[0-9a-f]{64}', ('G22Launcher.exe|' + $len2 + '|' + $sha))
[System.IO.File]::WriteAllText($f1, $raw, $enc)

$f2 = Join-Path $mas 'Launcher\files.txt'
$raw2 = [System.IO.File]::ReadAllText($f2, $enc)
$raw2 = [regex]::Replace($raw2, 'root/G22Launcher\.exe\|[0-9]+\|[0-9a-f]{64}', ('root/G22Launcher.exe|' + $len2 + '|' + $sha))
$raw2 = [regex]::Replace($raw2, '(?m)^G22Launcher\.exe\|[0-9]+\|[0-9a-f]{64}', ('G22Launcher.exe|' + $len2 + '|' + $sha))
# 不再下发 server.txt：每个玩家的 server.txt 里有自己的授权码，不能被覆盖
$raw2 = [regex]::Replace($raw2, '(?m)^server\.txt\|[0-9]+\|[0-9a-f]{64}\r?\n', '')
[System.IO.File]::WriteAllText($f2, $raw2, $enc)

[System.IO.File]::WriteAllText((Join-Path $pub 'Launcher\version.txt'), $ver, $enc)
[System.IO.File]::WriteAllText((Join-Path $mas 'Launcher\version.txt'), $ver, $enc)

foreach ($m in @($f1, $f2)) {
    & 'D:\g22\_tools\launcher_signing\签名更新清单.ps1' -Manifest $m -Version $ver -Write 2>&1 | Select-Object -Last 3 | ForEach-Object { Write-Output ('  ' + $_) }
}
Write-Output ('  公开 files.txt=' + (Get-Item $f1).Length + '  母本 files.txt=' + (Get-Item $f2).Length)
Write-Output ('  公开 version=' + (Get-Content (Join-Path $pub 'Launcher\version.txt')) + '  母本 version=' + (Get-Content (Join-Path $mas 'Launcher\version.txt')))
Write-Output ('  清单条数=' + ((Get-Content $f2) | Where-Object { $_ -notmatch '^#' -and $_.Trim().Length -gt 0 }).Count)

