# G22-367 只读：生成三通道对照表（CHANNEL-FILES.csv / CHANNEL-DIFF.csv / DEPLOY-PREFLIGHT.csv）
# 不写任何生产文件，只在本目录产出 CSV。
[CmdletBinding()]
param(
    [string]$Master = 'D:\G22_CENTER\01_Server\Production\_master',
    [string]$Deploy364 = 'D:\G22_CENTER\07_Deploy\G22-364'
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'TextShape367.ps1')
function Get-Sha([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToUpperInvariant() }
$channels = 'Launcher', 'Launcher_dev', 'Launcher_pub'

# ---------- 1 CHANNEL-FILES.csv ----------
$rows = New-Object System.Collections.Generic.List[object]
foreach ($ch in $channels) {
    foreach ($n in 'files.txt', 'files.txt.sig', 'version.txt', 'cleanup.txt', 'cleanup.txt.sig', 'removed.txt', 'files.boot.txt', 'files.boot.txt.sig') {
        $p = Join-Path $Master "$ch\$n"
        if (-not (Test-Path -LiteralPath $p)) {
            $rows.Add([pscustomobject]@{ channel = $ch; file = $n; exists = $false; bytes = ''; sha256 = ''; mtime = ''; encoding = ''; trusted = ''; lines = ''; note = 'MISSING' })
            continue
        }
        $fi = Get-Item -LiteralPath $p
        $s = Get-TextShape367 -Path $p
        $rows.Add([pscustomobject]@{
            channel = $ch; file = $n; exists = $true; bytes = $fi.Length; sha256 = (Get-Sha $p)
            mtime = $fi.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'); encoding = $s.Encoding
            trusted = $s.Trusted; lines = $(if ($null -eq $s.Lines) { 'n/a' } else { $s.Lines }); note = $s.Note
        })
    }
}
$rows | Export-Csv -LiteralPath (Join-Path $PSScriptRoot 'CHANNEL-FILES.csv') -NoTypeInformation -Encoding utf8

# ---------- 2 CHANNEL-DIFF.csv ----------
$map = @{}
foreach ($ch in $channels) {
    $mp = Join-Path $Master "$ch\files.txt"
    $map[$ch] = @{}
    foreach ($ln in [IO.File]::ReadAllLines($mp)) {
        $t = $ln.Trim()
        if ($t -eq '' -or $t.StartsWith('#')) { continue }
        $parts = $t.Split('|')
        if ($parts.Count -lt 3) { continue }
        $map[$ch][$parts[0]] = ($parts[1] + '|' + $parts[2].ToUpperInvariant())
    }
}
$allKeys = New-Object 'System.Collections.Generic.SortedSet[string]'
foreach ($ch in $channels) { foreach ($k in $map[$ch].Keys) { [void]$allKeys.Add($k) } }
$diffRows = New-Object System.Collections.Generic.List[object]
foreach ($k in $allKeys) {
    $vL = if ($map['Launcher'].ContainsKey($k)) { $map['Launcher'][$k] } else { '-' }
    $vD = if ($map['Launcher_dev'].ContainsKey($k)) { $map['Launcher_dev'][$k] } else { '-' }
    $vP = if ($map['Launcher_pub'].ContainsKey($k)) { $map['Launcher_pub'][$k] } else { '-' }
    $kind = ''
    if ($vL -eq $vD -and $vD -eq $vP) { $kind = 'ALL_SAME' }
    elseif ($vL -eq $vD) { $kind = 'PUB_DIFF' }
    elseif ($vL -eq $vP) { $kind = 'DEV_DIFF' }
    elseif ($vD -eq $vP) { $kind = 'LAUNCHER_DIFF' }
    else { $kind = 'ALL_DIFF' }
    if ($vL -eq '-') { $kind = 'NOT_IN_LAUNCHER' }
    elseif ($vD -eq '-' -and $vP -eq '-') { $kind = 'ONLY_LAUNCHER' }
    elseif ($vD -eq '-') { $kind = 'NOT_IN_DEV' }
    elseif ($vP -eq '-') { $kind = 'NOT_IN_PUB' }
    $diffRows.Add([pscustomobject]@{ rel = $k; Launcher = $vL; Launcher_dev = $vD; Launcher_pub = $vP; diff_kind = $kind })
}
$diffRows | Export-Csv -LiteralPath (Join-Path $PSScriptRoot 'CHANNEL-DIFF.csv') -NoTypeInformation -Encoding utf8
$stat = $diffRows | Group-Object diff_kind | ForEach-Object { "$($_.Name)=$($_.Count)" }
"CHANNEL-DIFF.csv 行数=$($diffRows.Count)  分类: $($stat -join '  ')"

# ---------- 3 DEPLOY-PREFLIGHT.csv ----------
$pf = New-Object System.Collections.Generic.List[object]
$items = @(
    @{ t = 'payload'; n = 'files.txt'; e = 177797; h = '7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA' }
    @{ t = 'payload'; n = 'files.txt.sig'; e = 344; h = '4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9' }
    @{ t = 'payload'; n = 'npcinfo.china.txt'; e = 71648; h = 'C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59' }
    @{ t = 'payload_rollback'; n = 'files.txt.BEFORE'; e = 177797; h = 'EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885' }
    @{ t = 'payload_rollback'; n = 'files.txt.sig.BEFORE'; e = 344; h = '3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B' }
    @{ t = 'payload_rollback'; n = 'npcinfo.china.txt.BEFORE'; e = 71648; h = '06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0' }
    @{ t = ''; n = 'apply.ps1'; e = 8874; h = 'ECF772843032DC5969D790F2C098EE040078EE0A74F31BC0EAC402B93D2D3FE0' }
    @{ t = ''; n = 'rollback.ps1'; e = 6437; h = '704D7E6DDDDF220327BA81E5BB820C11D8B7F99B5CD2DFAF11666A9815BA7DF6' }
    @{ t = ''; n = 'verify.ps1'; e = 5192; h = '3B0AD4B11ED7A494A9657958ABB9BC367A3AD8500FCA3B3E66F34BE55DC75EF0' }
    @{ t = ''; n = 'run_sandbox_tests.ps1'; e = 12172; h = 'E20CE8DFA7A1B8D773EC99EC2A4D83CEAD72117C9CD28FA5D88E84E1B52C12E3' }
    @{ t = 'work'; n = 'check_manifest.ps1'; e = 1953; h = '32687682B0D46C9C6CE23D881DF2F683E22707870608204C1AA209C6D32717D2' }
)
foreach ($it in $items) {
    $p = if ($it.t -eq '') { Join-Path $Deploy364 $it.n } else { Join-Path (Join-Path $Deploy364 $it.t) $it.n }
    $act = if (Test-Path -LiteralPath $p) { (Get-Item -LiteralPath $p).Length } else { '' }
    $actH = if (Test-Path -LiteralPath $p) { Get-Sha $p } else { '' }
    $pf.Add([pscustomobject]@{ item = $(if ($it.t) { "$($it.t)/$($it.n)" } else { $it.n }); exp_bytes = $it.e; act_bytes = $act; exp_sha256 = $it.h; act_sha256 = $actH; match = ($act -eq $it.e -and $actH -eq $it.h) })
}
$pf | Export-Csv -LiteralPath (Join-Path $PSScriptRoot 'DEPLOY-PREFLIGHT.csv') -NoTypeInformation -Encoding utf8
"DEPLOY-PREFLIGHT.csv 行数=$($pf.Count)  全部匹配=$(($pf | Where-Object { -not $_.match }).Count -eq 0)"
