# G22 增量发布（2026-11-30 第二批）：只发登录补丁配置文件 ijlxx.ini
# 规则同 D:\g22\_tools\发布增量_20261130.ps1：清单 path|size|sha256、5 位码点排序、备份、bump 版本、RSA 双验签名
param([switch]$Write)
$ErrorActionPreference = 'Stop'

$CLIENT = 'D:\MabinogiPotato'
$WEB    = 'D:\g22\_newshop\server\wwwroot\web'
$FILES  = Join-Path $WEB 'Launcher\files.txt'
$VERF   = Join-Path $WEB 'Launcher\version.txt'
$UPD    = Join-Path $WEB 'updates'
$SIGNER = 'D:\g22\_tools\launcher_signing\签名更新清单.ps1'

# 本批只发这一个：登录补丁的开关配置（ijl11.dll 保持线上 286208 老版不动）
$TARGETS = @('ijlxx.ini')

$old = @([IO.File]::ReadAllLines($FILES, [Text.Encoding]::UTF8))
$header = @($old | Where-Object { $_.StartsWith('#') })
$body   = @($old | Where-Object { $_ -and -not $_.StartsWith('#') })
$map = @{}
foreach ($ln in $body) { $p = $ln.Split('|'); $map[$p[0]] = @{ Len = [int64]$p[1]; Hash = $p[2] } }
"现有条目: $($map.Count)"

$ts = Get-Date -Format 'yyyyMMdd_HHmmss'

$copied = 0; $bytes = [int64]0
foreach ($rel in $TARGETS) {
    $src = Join-Path $CLIENT ($rel.Replace('/', '\'))
    if (-not (Test-Path -LiteralPath $src)) { throw "源文件缺失: $src" }
    $len = (Get-Item -LiteralPath $src).Length
    $sha = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash.ToLower()
    $dst = Join-Path $UPD ($rel.Replace('/', '\'))
    $dd  = [IO.Path]::GetDirectoryName($dst)
    if (-not (Test-Path -LiteralPath $dd)) { New-Item -ItemType Directory -Force -Path $dd | Out-Null }
    if ($Write) {
        if (Test-Path -LiteralPath $dst) { Copy-Item -LiteralPath $dst -Destination ($dst + '.bak_incr_' + $ts) -Force }
        $tmp = $dst + '.stage_tmp'
        Copy-Item -LiteralPath $src -Destination $tmp -Force
        if ((Get-Item -LiteralPath $tmp).Length -ne $len) { throw "体积不符: $rel" }
        if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Force }
        Move-Item -LiteralPath $tmp -Destination $dst -Force
    }
    $state = if ($map.ContainsKey($rel)) {
        if ($map[$rel].Hash -eq $sha) { '不变' } else { '更新' }
    } else { '新增' }
    $map[$rel] = @{ Len = $len; Hash = $sha }
    $copied++; $bytes += $len
    "  [$state] $rel  $len  $($sha.Substring(0,12))"
}
"待发布 $copied 个 / $bytes B"

function Get-SortKey([string]$s) {
    $sb = New-Object Text.StringBuilder ($s.Length * 5)
    foreach ($ch in $s.ToCharArray()) { [void]$sb.Append(([int][char]$ch).ToString('D5')) }
    $sb.ToString()
}
$pairs = New-Object System.Collections.ArrayList
foreach ($k in $map.Keys) { [void]$pairs.Add([pscustomobject]@{ K = (Get-SortKey $k); V = ('{0}|{1}|{2}' -f $k, $map[$k].Len, $map[$k].Hash) }) }
$newArr = @(($pairs | Sort-Object K) | ForEach-Object { $_.V })

$newHeader = @(
    '# G22 客户端文件清单（2026-11-30 第二批：仅登录补丁 ini 开关收敛，# 条目 ' + $newArr.Count + ' 个）',
    '# G22 update manifest  format: relative_path|byte_size|sha256',
    '# 由 D:\g22\_tools\launcher_signing\签名更新清单.ps1 配套的增量发布生成，请勿手改',
    '# 生成时间: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'),
    '# ---------------------------------------------------------------'
)
$txt = ($newHeader -join "`r`n") + "`r`n" + (($newArr -join "`r`n")) + "`r`n"

$ver = ([IO.File]::ReadAllText($VERF, [Text.Encoding]::UTF8)).Trim()
$parts = $ver.Split('.'); $parts[$parts.Count - 1] = [string]([int]$parts[$parts.Count - 1] + 1)
$newVer = $parts -join '.'
"版本: $ver -> $newVer ; 条目: $($body.Count) -> $($newArr.Count)"

if (-not $Write) { '（预演，未写盘）'; return }

Copy-Item -LiteralPath $FILES ($FILES + '.bak_incr_' + $ts) -Force
[IO.File]::WriteAllText($FILES, $txt, (New-Object Text.UTF8Encoding($false)))
[IO.File]::WriteAllText($VERF, $newVer, (New-Object Text.UTF8Encoding($false)))
"files.txt 已写 $((Get-Item -LiteralPath $FILES).Length) B ; version.txt = $newVer"

& $SIGNER -Manifest $FILES -Version $newVer -Write
"完成 (备份后缀 $ts)"
