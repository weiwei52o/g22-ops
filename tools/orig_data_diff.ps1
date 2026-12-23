# 原版对照：把原版 server 包里的 GameServer64_ch1\data 清单与当前服务端 data 目录比对
# 输出: D:\G22_DIAG\orig_diff\  (missing.txt 原版有现在没有 / changed.txt 大小不同 / added.txt 现在多出来的)
param(
    [string]$Archive = 'D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01.rar',
    [string]$Prefix  = 'server\GameServer64_ch1\data\',
    [string]$Current = 'D:\g22\_newshop\server\GameServer64_ch1\data',
    [string]$OutDir  = 'D:\G22_DIAG\orig_diff'
)
$ErrorActionPreference = 'Stop'
$7z = 'D:\Tools\7-Zip\7z.exe'
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir | Out-Null }

Write-Host "读取原版清单..."
$raw = & $7z l $Archive -ba -slt -sccUTF-8 2>$null

$orig = @{}
$curPath = $null
$isFolder = $false
foreach ($line in $raw) {
    if ($line -like 'Path = *') { $curPath = $line.Substring(7).Trim(); $isFolder = $false }
    elseif ($line -like 'Folder = +*') { $isFolder = $true }
    elseif ($line -like 'Size = *' -and $curPath) {
        if (-not $isFolder -and $curPath.StartsWith($Prefix, [StringComparison]::OrdinalIgnoreCase)) {
            $rel = $curPath.Substring($Prefix.Length).Replace('/', '\')
            $orig[$rel] = [int64]$line.Substring(7).Trim()
        }
        $curPath = $null
    }
}
Write-Host "原版 data 文件数: $($orig.Count)"

Write-Host "扫描当前 data 目录..."
$cur = @{}
$base = (Resolve-Path $Current).Path
foreach ($f in Get-ChildItem $base -Recurse -File -ErrorAction SilentlyContinue) {
    $rel = $f.FullName.Substring($base.Length + 1)
    $cur[$rel] = $f.Length
}
Write-Host "当前 data 文件数: $($cur.Count)"

$missing = New-Object System.Collections.ArrayList
$changed = New-Object System.Collections.ArrayList
$added   = New-Object System.Collections.ArrayList

foreach ($k in $orig.Keys) {
    if (-not $cur.ContainsKey($k)) { [void]$missing.Add(("{0}`t{1}" -f $orig[$k], $k)) }
    elseif ($cur[$k] -ne $orig[$k]) { [void]$changed.Add(("{0}`t{1}`t{2}" -f $orig[$k], $cur[$k], $k)) }
}
foreach ($k in $cur.Keys) {
    if (-not $orig.ContainsKey($k)) { [void]$added.Add(("{0}`t{1}" -f $cur[$k], $k)) }
}

$missing | Sort-Object | Set-Content (Join-Path $OutDir 'missing.txt') -Encoding UTF8
$changed | Sort-Object | Set-Content (Join-Path $OutDir 'changed.txt') -Encoding UTF8
$added   | Sort-Object | Set-Content (Join-Path $OutDir 'added.txt')   -Encoding UTF8

"原版有/现在缺 : $($missing.Count)"
"两边都有、大小不同 : $($changed.Count)"
"现在多出来 : $($added.Count)"
"结果目录: $OutDir"