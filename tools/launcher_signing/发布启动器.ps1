# -*- coding: utf-8 -*-
# G22 启动器发布流水线（2026-12-12，REV191 教训固化）
#
# 为什么要有这个脚本：
#   启动器读清单走 DlGate（dl.ashx），它只认 _master 树：
#     Launcher/*            -> _master\Launcher        （正式）
#     Launcher/*  dev通道   -> _master\Launcher_dev    （dbo.g22_dl.dev_channel=1 的码走这里）
#     updates/*             -> _master\updates（不存在再回落到正式）
#   wwwroot\web 与 D:\g20s2\web 里的同名文件只是直链副本，不参与更新判定。
#   只改 web 不改 _master\Launcher_dev，就会出现"推送成功但玩家端还是旧版"。
#
# 默认只做体检+计划（DryRun），加 -Apply 才真正落盘。
#
# 用法：
#   pwsh -File 发布启动器.ps1 -Exe D:\g22\_launcher_fix_20261212\out\G22Launcher.exe -Version 1.5.72
#   pwsh -File 发布启动器.ps1 -Exe <...> -Version 1.5.72 -PadTo 4501504 -Apply
#
# 参数说明：
#   -Exe      新启动器 exe（未补长原件也可以，脚本会按 -PadTo 生成补长副本）
#   -Version  新版本号，写进两棵树的 version.txt
#   -PadTo    补长目标字节数。必须 >= 原件且 > 线上旧件体积（自更新拒绝降级），建议 4096 对齐
#   -Apply    真正写盘（默认只打计划）

param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$Version,
    [long]$PadTo = 0,
    [switch]$Apply
)
# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'


$ErrorActionPreference = 'Stop'
$MASTER   = 'D:\g22\_newshop\server\_master'
$SIGN     = Join-Path $PSScriptRoot '签名更新清单.ps1'
$STAMP    = Get-Date -Format 'yyyyMMdd_HHmmss'

function Say($s) { Write-Host $s }

if (-not (Test-Path -LiteralPath $Exe)) { throw "exe 不存在: $Exe" }
if (-not (Test-Path -LiteralPath $SIGN)) { throw "签名脚本缺失: $SIGN" }

# ---------- 1. 体积与补长 ----------
$srcLen  = (Get-Item -LiteralPath $Exe).Length
$srcHead = [IO.File]::ReadAllBytes($Exe)[0..1]
if (-not ($srcHead[0] -eq 0x4D -and $srcHead[1] -eq 0x5A)) { throw "不是 PE 文件（缺 MZ 头）: $Exe" }

$live = @(
    "$MASTER\updates\G22Launcher.exe",
    "$MASTER\updates\root\G22Launcher.exe"
) | Where-Object { Test-Path -LiteralPath $_ } | ForEach-Object { (Get-Item -LiteralPath $_).Length } | Measure-Object -Maximum
$liveMax = if ($live) { [long]$live.Maximum } else { 0 }

Say "源 exe      : $Exe  ($srcLen B)"
Say "线上旧件最大: $liveMax B"

if ($PadTo -gt 0) {
    if ($PadTo -lt $srcLen) { throw "PadTo($PadTo) 不能小于源体积($srcLen)" }
    $work = Join-Path $env:TEMP ("G22Launcher_pad_" + $STAMP + ".exe")
    $bytes = [IO.File]::ReadAllBytes($Exe)
    $buf = New-Object byte[] $PadTo
    [Array]::Copy($bytes, $buf, $bytes.Length)
    [IO.File]::WriteAllBytes($work, $buf)
    Say "补长副本    : $work  ($((Get-Item $work).Length) B)"
} else {
    if ($srcLen -le $liveMax) {
        Write-Warning "未指定 -PadTo，且源体积($srcLen) <= 线上旧件($liveMax)：自更新会按降级拒绝覆盖，玩家端到不了新版。"
    }
    $work = $Exe
}

$size = (Get-Item -LiteralPath $work).Length
$sha  = (Get-FileHash -LiteralPath $work -Algorithm SHA256).Hash.ToLowerInvariant()
Say "发布体积/sha: $size B / $sha"

# 自更新降级保护：pending 体积必须 > 线上旧件，否则 ApplySelfUpdate 直接丢弃 pending。
# 例外：体积相同且内容哈希与线上完全一致 = 幂等重发，允许通过（不会真改任何东西）。
if ($size -lt $liveMax) {
    throw "发布体积($size) 小于线上旧件($liveMax)：ApplySelfUpdate 会按降级拒绝，必须补长到更大"
} elseif ($size -eq $liveMax) {
    [string[]]$liveSha = @(
        "$MASTER\updates\G22Launcher.exe",
        "$MASTER\updates\root\G22Launcher.exe"
    ) | Where-Object { Test-Path -LiteralPath $_ } | ForEach-Object { (Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash.ToLowerInvariant() } | Select-Object -Unique
    if (-not (@($liveSha).Count -eq 1 -and @($liveSha)[0] -eq $sha)) {
        throw "发布体积($size) 与线上旧件相同但内容不同：启动器会判定为无需更新（或按降级拒绝）。请把 -PadTo 再加大（建议 +4096 对齐）"
    }
    Say "体积与内容同线上一致 = 幂等重发，放行"
}

# ---------- 2. 计划：哪些文件要落 ----------
$exeTargets = @(
    "$MASTER\updates\G22Launcher.exe",
    "$MASTER\updates\root\G22Launcher.exe",
    "$MASTER\wwwroot_placeholder"   # 占位，后面过滤
) | Where-Object { $_ -notmatch 'placeholder' }

$webRoots = @('D:\g22\_newshop\server\wwwroot\web', 'D:\g20s2\web') | Where-Object { Test-Path -LiteralPath $_ }
foreach ($w in $webRoots) {
    $exeTargets += (Join-Path $w 'G22Launcher.exe')
    $exeTargets += (Join-Path $w 'updates\G22Launcher.exe')
    $exeTargets += (Join-Path $w 'updates\root\G22Launcher.exe')
}

$manifestDirs = @("$MASTER\Launcher", "$MASTER\Launcher_dev") | Where-Object { Test-Path -LiteralPath $_ }

Say ""
Say "== 计划 =="
Say "exe 落点 $($exeTargets.Count) 处："
$exeTargets | ForEach-Object { Say "  $_" }
Say "清单/版本目录 $($manifestDirs.Count) 处："
$manifestDirs | ForEach-Object { Say "  $_\files.txt | files.boot.txt | version.txt" }

# ---------- 3. dev 通道提醒 ----------
$sqlcmd = Get-Command sqlcmd -ErrorAction SilentlyContinue
if ($sqlcmd) {
    try {
        $rows = & sqlcmd -S 127.0.0.1,1433 -U sa -P $g22SqlPwd -d mabinogi -C -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST(code AS varchar(40)), CAST(name AS varchar(40)) FROM dbo.g22_dl WHERE dev_channel=1" 2>&1
        $devRows = $rows | Where-Object { $_ -match '\S' }
        if ($devRows) {
            Say ""
            Say "注意：以下授权码在 dev 通道，读的是 _master\Launcher_dev（本脚本两棵都写，所以不会漏）："
            $devRows | ForEach-Object { Say "  $_" }
        }
    } catch { Say "（查 dev_channel 失败，忽略：$($_.Exception.Message)）" }
}

if (-not $Apply) {
    Say ""
    Say "DryRun：未改任何文件。确认无误后加 -Apply 执行。"
    return
}

# ---------- 4. 落盘：exe ----------
$sameFileSkip = 0
foreach ($t in $exeTargets) {
    $dir = Split-Path -Parent $t
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    if (Test-Path -LiteralPath $t) {
        # 同目录同体积同哈希就跳过（含硬链接/已是最新的情况）
        if ((Get-Item -LiteralPath $t).Length -eq $size -and
            (Get-FileHash -LiteralPath $t -Algorithm SHA256).Hash.ToLowerInvariant() -eq $sha) {
            $sameFileSkip++
            continue
        }
        Copy-Item -LiteralPath $t -Destination "$t.bak_pub_$STAMP" -Force -ErrorAction SilentlyContinue
    }
    try { Copy-Item -LiteralPath $work -Destination $t -Force }
    catch { Write-Warning "写失败（可能是硬链接自指）: $t -> $($_.Exception.Message)" }
}
Say "exe 落盘完成，跳过已是最新 $sameFileSkip 处"

# ---------- 5. 落盘：清单 + 版本 + 签名 ----------
# 原则：只改 launcher 那两行的 size|sha，其余字节（换行风格 LF/CRLF、BOM、结尾空行）原样保留，
#       否则清单会整体漂移（177,661 -> 179,302 那种 LF 全变 CRLF 的坑）。
$verText = $Version.Trim()
foreach ($d in $manifestDirs) {
    foreach ($name in @('files.txt', 'files.boot.txt')) {
        $mf = Join-Path $d $name
        if (-not (Test-Path -LiteralPath $mf)) { continue }
        Copy-Item -LiteralPath $mf -Destination "$mf.bak_pub_$STAMP" -Force

        $rawBytes = [IO.File]::ReadAllBytes($mf)
        $hasBom = ($rawBytes.Length -ge 3 -and $rawBytes[0] -eq 0xEF -and $rawBytes[1] -eq 0xBB -and $rawBytes[2] -eq 0xBF)
        $raw = [IO.File]::ReadAllText($mf)

        $evaluator = {
            param($m)
            $path = $m.Groups[1].Value + 'G22Launcher.exe'
            return "$path|$size|$sha"
        }
        $pattern = '(?m)^((?:root/)?)G22Launcher\.exe\|[^\r\n]*'
        if (-not [regex]::IsMatch($raw, $pattern)) { Say "清单无 launcher 行，跳过: $mf"; continue }
        $new = [regex]::Replace($raw, $pattern, $evaluator)

        # 内容没变也要重签一次：manifest 被回档/被别处改过时，旧 sig 会对不上
        if ($new -ne $raw) { [IO.File]::WriteAllText($mf, $new, (New-Object Text.UTF8Encoding($hasBom))) }
        Say "清单已更新: $mf$(if ($new -eq $raw) { ' （内容已一致，仅重签）' } else { '' })"
        & $SIGN -Manifest $mf -Version $verText -Write | Select-Object -Last 3 | ForEach-Object { Say "  $_" }
    }

    $vf = Join-Path $d 'version.txt'
    $tail = ''
    $vBom = $false
    if (Test-Path -LiteralPath $vf) {
        Copy-Item -LiteralPath $vf -Destination "$vf.bak_pub_$STAMP" -Force
        $vb = [IO.File]::ReadAllBytes($vf)
        $vBom = ($vb.Length -ge 3 -and $vb[0] -eq 0xEF -and $vb[1] -eq 0xBB -and $vb[2] -eq 0xBF)
        $vtxt = [IO.File]::ReadAllText($vf)
        if ($vtxt.EndsWith("`r`n")) { $tail = "`r`n" } elseif ($vtxt.EndsWith("`n")) { $tail = "`n" }
    }
    [IO.File]::WriteAllText($vf, ($verText + $tail), (New-Object Text.UTF8Encoding($vBom)))
    Say "版本已写: $vf => $verText （BOM=$vBom，结尾=$(if($tail -eq "`r`n"){'CRLF'}elseif($tail -eq "`n"){'LF'}else{'无'})）"
}

# ---------- 6. 收尾自检 ----------
Say ""
Say "== 自检 =="
foreach ($d in $manifestDirs) {
    $mf = Join-Path $d 'files.txt'
    if (Test-Path -LiteralPath $mf) {
        $hit = Select-String -LiteralPath $mf -Pattern 'G22Launcher\.exe\|' | ForEach-Object { $_.Line }
        Say "  $d"
        $hit | ForEach-Object { Say "    $_" }
        Say "    version = $((Get-Content -LiteralPath (Join-Path $d 'version.txt') -Raw).Trim())"
    }
}
Say ""
Say "发布完成。请跑一次真实客户端看 launcher.log 里这两行确认："
Say "  version remote=<新版本> local=<本地>"
Say "  sync: G22Launcher.exe local=<体积> want=$size"