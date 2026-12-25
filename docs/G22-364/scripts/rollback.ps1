# G22-364 分发双项修复包 —— 回滚脚本（默认 DryRun，必须 -Commit 才写入）
# 顺序与 apply 相反：sig -> files.txt -> npcinfo 实体
# 退出码：0=全部回到 BEFORE / 1=预检失败(零写入) / 2=有 UNKNOWN / 3=未写入任何项 / 5=部分已回滚
[CmdletBinding()]
param(
    [string]$Root = 'D:\G22_CENTER\01_Server\Production\_master',
    [string]$RollbackSource = '',
    [string]$BackupDir = '',
    [switch]$Commit,
    [switch]$NoAtomic
)
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($RollbackSource)) { $RollbackSource = Join-Path $PSScriptRoot 'payload_rollback' }

$Targets = @(
    [pscustomobject]@{ Id='sig'; Rel='Launcher\files.txt.sig'; Src='files.txt.sig.BEFORE';
        Bytes=[int64]344; Before='3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B';
        After='4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9' }
    [pscustomobject]@{ Id='files'; Rel='Launcher\files.txt'; Src='files.txt.BEFORE';
        Bytes=[int64]177797; Before='EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885';
        After='7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA' }
    [pscustomobject]@{ Id='npcinfo'; Rel='updates\data\local\xml\npcinfo.china.txt'; Src='npcinfo.china.txt.BEFORE';
        Bytes=[int64]71648; Before='06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0';
        After='C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59' }
)

function Get-Sha([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToUpperInvariant() }
$isSandbox = ($Root -like '*_sandbox*')
$prodRoots = @('D:\g22\_newshop\server', 'D:\G22_CENTER\01_Server\Production')
foreach ($pr in $prodRoots) { if ($Root.StartsWith($pr, [StringComparison]::OrdinalIgnoreCase)) { Write-Host ("[守卫] 目标根位于正式分发面：{0}" -f $pr); break } }
if ($NoAtomic -and -not $isSandbox) { throw "正式路径不允许 -NoAtomic：$Root" }

function Replace-Atomic {
    param([string]$Tmp, [string]$Target)
    $last = $null
    for ($i = 1; $i -le 3; $i++) {
        try {
            if (Test-Path -LiteralPath $Target) { [IO.File]::Replace($Tmp, $Target, [NullString]::Value) } else { [IO.File]::Move($Tmp, $Target, $true) }
            return
        } catch { $last = $_; Start-Sleep -Milliseconds 200 }
    }
    throw $last
}

Write-Host "== G22-364 rollback =="
Write-Host ("root    : {0}" -f $Root)
Write-Host ("source  : {0}" -f $RollbackSource)
Write-Host ("mode    : {0}" -f $(if ($Commit) { 'COMMIT' } else { 'DRYRUN' }))

$errs = New-Object System.Collections.Generic.List[string]
if (-not (Test-Path -LiteralPath $Root)) { $errs.Add("root 不存在: $Root") }
foreach ($t in $Targets) {
    $full = Join-Path $Root $t.Rel
    $src = Join-Path $RollbackSource $t.Src
    if (-not (Test-Path -LiteralPath $src)) { $errs.Add("回滚件缺失: $($t.Src)"); continue }
    if ((Get-Item -LiteralPath $src).Length -ne $t.Bytes) { $errs.Add("回滚件字节数不符: $($t.Src)") }
    if ((Get-Sha $src) -ne $t.Before) { $errs.Add("回滚件哈希不符: $($t.Src)") }
    if ((Test-Path -LiteralPath $full) -and ((Get-Sha $full) -notin @($t.Before, $t.After))) { $errs.Add("目标为第三种状态: $($t.Rel)") }
}
foreach ($e in $errs) { Write-Host ("[预检失败] " + $e) }
if ($errs.Count -gt 0) { Write-Host "未写入任何项，退出码 1"; exit 1 }

foreach ($t in $Targets) {
    $full = Join-Path $Root $t.Rel
    $h = if (Test-Path -LiteralPath $full) { Get-Sha $full } else { 'MISSING' }
    $s = if ($h -eq $t.Before) { 'ALREADY_BEFORE' } elseif ($h -eq $t.After) { 'AFTER' } else { $h }
    Write-Host ("  [{0,-7}] {1,-46} {2}" -f $t.Id, $t.Rel, $s)
}
if (-not $Commit) { Write-Host "[DRYRUN] 预检通过；未写入任何项。退出码 0"; exit 0 }

$status = @{}; foreach ($t in $Targets) { $status[$t.Id] = 'PENDING' }
$failed = $null
foreach ($t in $Targets) {
    $full = Join-Path $Root $t.Rel
    $src = Join-Path $RollbackSource $t.Src
    $tmp = $full + '.__g22rb'
    try {
        $h = if (Test-Path -LiteralPath $full) { Get-Sha $full } else { 'MISSING' }
        if ($h -eq $t.Before) { $status[$t.Id] = 'ALREADY_BEFORE'; Write-Host ("  [跳过] {0} 已是 BEFORE" -f $t.Rel); continue }
        if ($h -ne $t.After) { throw ("目标哈希非 AFTER 也非 BEFORE: " + $h) }
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
        Copy-Item -LiteralPath $src -Destination $tmp -Force
        if ((Get-Sha $tmp) -ne $t.Before) { throw "临时件哈希不符" }
        Replace-Atomic -Tmp $tmp -Target $full
        if ((Get-Sha $full) -ne $t.Before) { $status[$t.Id] = 'UNKNOWN'; throw "回滚后哈希异常" }
        $status[$t.Id] = 'DONE'
        Write-Host ("  [回滚] {0}" -f $t.Rel)
    } catch {
        if ($status[$t.Id] -ne 'UNKNOWN') { $status[$t.Id] = 'NOT_WRITTEN' }
        try {
            if (Test-Path -LiteralPath $full) {
                $h2 = Get-Sha $full
                if ($h2 -eq $t.Before) { $status[$t.Id] = 'DONE' } elseif ($h2 -eq $t.After) { $status[$t.Id] = 'NOT_WRITTEN' } else { $status[$t.Id] = 'UNKNOWN' }
            } else { $status[$t.Id] = 'UNKNOWN' }
        } catch { $status[$t.Id] = 'UNKNOWN' }
        if (Test-Path -LiteralPath $tmp) { try { Remove-Item -LiteralPath $tmp -Force } catch { } }
        $failed = $t.Id
        Write-Host ("  [异常] {0}: {1}" -f $t.Rel, $_.Exception.Message)
        Write-Host "  [停止] 后续项不再处理"
        break
    }
}
foreach ($t in $Targets) {
    if ($status[$t.Id] -eq 'PENDING') {
        $full = Join-Path $Root $t.Rel
        try { $h = if (Test-Path -LiteralPath $full) { Get-Sha $full } else { 'MISSING' }; if ($h -eq $t.After) { $status[$t.Id] = 'UNTOUCHED' } elseif ($h -eq $t.Before) { $status[$t.Id] = 'ALREADY_BEFORE' } else { $status[$t.Id] = 'UNKNOWN' } } catch { $status[$t.Id] = 'UNKNOWN' }
    }
}
Write-Host "--- 结果 ---"
foreach ($t in $Targets) { Write-Host ("  [{0,-7}] {1}" -f $t.Id, $status[$t.Id]) }
$codes = $status.Values
if ($codes -contains 'UNKNOWN') { Write-Host "退出码 2（存在 UNKNOWN）"; exit 2 }
if ($failed) {
    if (($codes | Where-Object { $_ -eq 'DONE' }).Count -gt 0) { Write-Host "退出码 5（部分已回滚后停止）"; exit 5 }
    Write-Host "退出码 3（异常后未写入任何项）"; exit 3
}
Write-Host "退出码 0（全部回到 BEFORE）"
exit 0
