$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$src   = 'D:\g22\_newshop\server\wwwroot\web\updates'
$mf    = 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
$out   = 'D:\g22\_dist\20261203'
$stamp = '20261203'
New-Item -ItemType Directory -Force -Path $out | Out-Null

$items = @()
foreach ($ln in (Get-Content -LiteralPath $mf -Encoding utf8)) {
    if ($ln -match '^#' -or $ln.Trim().Length -eq 0) { continue }
    $p = $ln -split '\|'
    if ($p[0] -like 'root/*') { continue }
    $items += [pscustomobject]@{ Rel = $p[0]; Size = [int64]$p[1] }
}

$ver = (Get-Content -LiteralPath 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt' -Raw).Trim()
$limit = [int64]3400 * 1024 * 1024
$part = 1
$cum = [int64]0
$zip = $null
$results = @()

function NewPart([int]$n) {
    $path = Join-Path $out ("G22客户端_{0}.part{1}.zip" -f '20261203', $n)
    $fs = [IO.File]::Open($path, [IO.FileMode]::Create, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    $za = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create, $false)
    return @{ Path = $path; Stream = $fs; Zip = $za }
}

$readme = @"
幽幽服 G22 客户端 离线安装包（$stamp，清单版本 $ver）

怎么装（三步）：
1. 把下载到的所有 part 压缩包放在同一个文件夹里（比如 D:\G22下载）。
2. 全选右键解压，解压到同一个目标文件夹，例如 D:\G22（不要每个包单独建子文件夹）。
   解压后 D:\G22 里应该能看到 Client.exe、package 文件夹、data 文件夹。
3. 把 G22Launcher.exe 放进 D:\G22，双击它。启动器会自动校验，正常情况下不需要再下载任何东西，
   校验完点“开始”即可进游戏。

提示：
- 三个包分别对应不同文件，缺一个会校验失败。
- 如果启动器提示缺文件，让它自己补下载即可（只补缺的那几个，不会重下 10GB）。
- 解压建议用 7-Zip / WinRAR / Windows 自带解压，别用手机解压。
"@
$readmePath = Join-Path $out '安装说明.txt'
[IO.File]::WriteAllText($readmePath, $readme, (New-Object Text.UTF8Encoding($false)))

$cur = NewPart 1
[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($cur.Zip, $readmePath, '安装说明.txt', [IO.Compression.CompressionLevel]::NoCompression) | Out-Null

$n = 0
foreach ($it in $items) {
    if ($cum + $it.Size -gt $limit -and $cum -gt 0) {
        $cur.Zip.Dispose(); $cur.Stream.Dispose()
        $results += $cur.Path
        $part++
        $cur = NewPart $part
        $cum = [int64]0
    }
    $abs = Join-Path $src ($it.Rel -replace '/', '\')
    if (-not (Test-Path -LiteralPath $abs)) { throw "缺文件: $abs" }
    $entry = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($cur.Zip, $abs, $it.Rel, [IO.Compression.CompressionLevel]::NoCompression)
    $cum += $it.Size
    $n++
    if ($n % 200 -eq 0) { Write-Host ("  已写入 {0} 个文件，当前分卷 {1}，累计 {2} GB" -f $n, $part, [math]::Round($cum/1GB,2)) }
}
$cur.Zip.Dispose(); $cur.Stream.Dispose()
$results += $cur.Path

$sums = @()
foreach ($f in $results) {
    $h = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLower()
    $size = (Get-Item -LiteralPath $f).Length
    $sums += ("{0}  {1}  ({2} 字节)" -f $h, (Split-Path $f -Leaf), $size)
}
$sumText = "幽幽服客户端 $stamp 分卷校验`r`n`r`n" + ($sums -join "`r`n") + "`r`n"
[IO.File]::WriteAllText((Join-Path $out 'SHA256SUMS.txt'), $sumText, (New-Object Text.UTF8Encoding($false)))

Write-Host ''
Write-Host "打包完成：$($results.Count) 个分卷，共 $n 个文件"
foreach ($f in $results) { Write-Host ("  {0}  {1} GB" -f (Split-Path $f -Leaf), [math]::Round((Get-Item -LiteralPath $f).Length/1GB,2)) }
