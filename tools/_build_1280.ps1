$ErrorActionPreference = 'Stop'
Push-Location 'D:\g22\_launcher_src6'
& 'D:\g22\_tools\dotnet-sdk\dotnet.exe' build -c Release --nologo 2>&1 | Select-Object -Last 6 | ForEach-Object { Write-Output ('  ' + $_) }
Pop-Location
$exe = 'D:\g22\_launcher_src6\bin\Release\net40\G20Launcher.exe'
$len = (Get-Item $exe).Length
Write-Output ('  编译产物: ' + $len)
$target = 4190002
if ($len -lt $target) {
    $pad = $target - $len
    $bytes = [System.IO.File]::ReadAllBytes($exe)
    $sb = New-Object System.Text.StringBuilder
    $sb.Append('[G22Launcher-pad]') | Out-Null
    while ($sb.Length -lt $pad) { $sb.Append('G22Launcher-pad-') | Out-Null }
    $s = $sb.ToString().Substring(0, $pad)
    $pb = [System.Text.Encoding]::ASCII.GetBytes($s)
    [System.IO.File]::WriteAllBytes($exe, ($bytes + $pb))
}
Write-Output ('  填充后: ' + (Get-Item $exe).Length)
Write-Output ('  sha256=' + (Get-FileHash $exe -Algorithm SHA256).Hash.ToLower())
