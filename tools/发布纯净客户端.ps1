# ==========================================================
#  G22 发布纯净客户端（把 D:\g22\客户端_官方 发布成启动器可拉取的更新）
#  1) 按清单规则枚举母本 → 复制到 web\updates\<rel>
#  2) 重写 web\Launcher\files.txt（path|size|sha256）
#  3) 累积写 removed.txt（旧清单有、新清单没有的 = 软删清单）
#  4) 可选 -BumpVersion / -Sign（RSA 私钥同 G20 签名体系，canonical = G20S2-MANIFEST\n<ver>\n<sha256>）
#  用法：
#    pwsh -File 发布纯净客户端.ps1 -DryRun
#    pwsh -File 发布纯净客户端.ps1 -BumpVersion -Sign
# ==========================================================
param(
    [string]$ClientDir = 'D:\g22\客户端_官方',
    [string]$LiveWeb   = 'D:\g22\_newshop\server\wwwroot\web',
    [switch]$DryRun,
    [switch]$BumpVersion,
    [switch]$Sign,
    [string]$BaseUrl = 'http://127.0.0.1:18085'
)

$ErrorActionPreference = 'Stop'

$FILES = Join-Path $LiveWeb 'Launcher\files.txt'
$VERF  = Join-Path $LiveWeb 'Launcher\version.txt'
$REMOVED = Join-Path $LiveWeb 'Launcher\removed.txt'
$UPD   = Join-Path $LiveWeb 'updates'
$SIGNER = 'D:\g20s2\_tools\签名更新清单.ps1'

# 本地私有状态 / 运行日志，不参与分发
$SkipPatterns = @('*.bak*','*.orig','*.tmp','*.part','*.log','*.dmp','*patchlog*','*.old','*.pending','*.corrupt','*.bat','*.cmd','*.chunks')
$SkipNames = @('version.dat','va.dat','launcher.log','sync_last.txt','settings.dat','noadhook.txt','features.xml.compiled')

# 保留 root/ 前缀的启动器自管文件（服务端已有副本在 updates\root）
$KeepRootPrefix = @('server.txt')

function Get-Rel([string]$full){
    $rel = $full.Substring($ClientDir.Length).TrimStart('\').Replace('\','/')
    if ($KeepRootPrefix -contains $rel) { return 'root/' + $rel }
    return $rel
}

if (-not (Test-Path -LiteralPath $ClientDir)) { throw ('母本不存在: ' + $ClientDir) }

# ---- 读旧清单（用于 removed.txt 与差异统计）----
$oldLines = @()
if (Test-Path -LiteralPath $FILES) {
    $oldLines = @([IO.File]::ReadAllLines($FILES, [Text.Encoding]::UTF8) | Where-Object { $_ -and -not $_.StartsWith('#') })
}

# ---- 枚举母本 ----
$items = New-Object System.Collections.ArrayList
foreach ($f in (Get-ChildItem -LiteralPath $ClientDir -Recurse -File -ErrorAction SilentlyContinue)) {
    $name = $f.Name
    $skip = $false
    foreach ($n in $SkipNames) { if ($name -ieq $n) { $skip = $true; break } }
    if (-not $skip) { foreach ($p in $SkipPatterns) { if ($name -like $p) { $skip = $true; break } } }
    if ($skip) { continue }
    $rel = Get-Rel $f.FullName
    [void]$items.Add([pscustomobject]@{ Rel=$rel; Src=$f.FullName; Len=$f.Length })
}

# ---- 启动器自管文件：不在母本里，直接沿用站点现有副本，保证清单里始终有它们 --
foreach ($nm in $KeepRootPrefix) {
    $src = Join-Path (Join-Path $UPD 'root') $nm
    if (Test-Path -LiteralPath $src) {
        $fi = Get-Item -LiteralPath $src
        [void]$items.Add([pscustomobject]@{ Rel=('root/' + $nm); Src=$fi.FullName; Len=$fi.Length })
    } else { Write-Warning ('站点缺少启动器文件: ' + $src) }
}

# ---- 复制到站点 ----
$need = 0; $needBytes = [int64]0; $same = 0; $copied = 0; $copyBytes = [int64]0
$lines = New-Object System.Collections.ArrayList
foreach ($it in ($items | Sort-Object Rel)) {
    $dst = Join-Path $UPD ($it.Rel.Replace('/','\'))
    $dstExists = Test-Path -LiteralPath $dst
    $dl = if ($dstExists) { (Get-Item -LiteralPath $dst).Length } else { -1 }
    if ($dstExists -and $dl -eq $it.Len) {
        $same++
    } else {
        $need++; $needBytes += $it.Len
        if (-not $DryRun) {
            $d = [IO.Path]::GetDirectoryName($dst)
            if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
            $tmp = $dst + '.stage_tmp'
            Copy-Item -LiteralPath $it.Src -Destination $tmp -Force
            if ((Get-Item -LiteralPath $tmp).Length -ne $it.Len) { throw ('体积不符: ' + $it.Rel) }
            if ($dstExists) { Remove-Item -LiteralPath $dst -Force }
            Move-Item -LiteralPath $tmp -Destination $dst -Force
            $copied++; $copyBytes += $it.Len
        }
    }
    $h = (Get-FileHash -LiteralPath $it.Src -Algorithm SHA256).Hash.ToLower()
    [void]$lines.Add(('{0}|{1}|{2}' -f $it.Rel, $it.Len, $h))
}

'母本条目: ' + $items.Count + '  已在站点: ' + $same + '  待补: ' + $need + ' / ' + [math]::Round($needBytes/1MB,0) + ' MB'
if (-not $DryRun) { '本次复制: ' + $copied + ' 个 / ' + [math]::Round($copyBytes/1MB,0) + ' MB' }

# ---- 生成清单（稳定排序：逐字符 5 位码点）----
function Get-SortKey([string]$s){ $sb=New-Object Text.StringBuilder ($s.Length*5); foreach($ch in $s.ToCharArray()){ [void]$sb.Append(([int][char]$ch).ToString('D5')) }; $sb.ToString() }
$pairs = New-Object System.Collections.ArrayList
foreach ($ln in $lines.ToArray()) { [void]$pairs.Add([pscustomobject]@{K=(Get-SortKey $ln); V=$ln}) }
$newArr = @(($pairs | Sort-Object K) | ForEach-Object { $_.V })
$body = ($newArr -join "`r`n")

$totalBytes = ($items | Measure-Object Len -Sum).Sum
$header = @(
    '# G22 update manifest  format: relative_path|byte_size|sha256',
    '# 由 D:\g22\_tools\发布纯净客户端.ps1 自动生成，母本 = 官方客户端原样，请勿手改',
    ('# 生成时间: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')),
    ('# 条目 {0} 个 / 合计 {1} MB' -f $newArr.Count, [math]::Round($totalBytes/1MB,1)),
    '# ---------------------------------------------------------------'
)
$txt = ($header -join "`r`n") + "`r`n" + $body + "`r`n"

# ---- removed.txt：旧有新的没有 ----
$newSet = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($ln in $newArr) { [void]$newSet.Add($ln.Split('|')[0]) }
$rmArr = @($oldLines | Where-Object { -not $newSet.Contains(($_.Split('|')[0])) })
'旧清单条目: ' + $oldLines.Count + '  需软删: ' + $rmArr.Count

if ($DryRun) { '（预演，未写盘）'; return }

# ---- 落盘（带备份）----
$ts = Get-Date -Format 'yyyyMMdd_HHmmss'
if (Test-Path -LiteralPath $FILES) { Copy-Item $FILES ($FILES + '.bak_clean_' + $ts) -Force }
[IO.File]::WriteAllText($FILES, $txt, (New-Object Text.UTF8Encoding($false)))

$rmHeader = @(
    '# G22 removed manifest  format: relative_path|byte_size|sha256',
    '# 启动器会把这里列出的文件移进客户端 _g20_trash（软删，可恢复）',
    ('# 生成时间: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')),
    '# ---------------------------------------------------------------'
)
$rmTxt = ($rmHeader -join "`r`n") + "`r`n" + (($rmArr -join "`r`n")) + "`r`n"
if (Test-Path -LiteralPath $REMOVED) { Copy-Item $REMOVED ($REMOVED + '.bak_clean_' + $ts) -Force }
[IO.File]::WriteAllText($REMOVED, $rmTxt, (New-Object Text.UTF8Encoding($false)))
'files.txt 已写: ' + (Get-Item $FILES).Length + ' B, removed.txt: ' + (Get-Item $REMOVED).Length + ' B'

# ---- 版本号 ----
$ver = ([IO.File]::ReadAllText($VERF, [Text.Encoding]::UTF8)).Trim()
if ($BumpVersion) {
    $old = $ver; $parts = $ver.Split('.')
    $parts[$parts.Count-1] = [string]([int]$parts[$parts.Count-1] + 1)
    $ver = $parts -join '.'
    [IO.File]::WriteAllText($VERF, $ver, (New-Object Text.UTF8Encoding($false)))
    '版本: ' + $old + ' -> ' + $ver
} else { '版本不变: ' + $ver }

# ---- 签名 ----
if ($Sign) {
    & $SIGNER -Manifest $FILES -Version $ver -Write | Out-Host
    # 删除清单签名（若工具与私钥在）
    $REM = 'D:\g20s2\_tools\签名删除清单.ps1'
    if (Test-Path $REM) { & $REM -Manifest $REMOVED -Write | Out-Host }
}
'完成'

