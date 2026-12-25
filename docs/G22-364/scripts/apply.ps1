# G22-364 分发双项修复包 —— 应用脚本（默认 DryRun，必须 -Commit 才写入）
# 目标（单一物理分发面，root 默认 _master；wwwroot\web\Launcher 与 updates 均为 Junction 指向此处）
#   1) updates\data\local\xml\npcinfo.china.txt        71648  06E8EFEC.. -> C9ACBFF1..   (R3-b 实体)
#   2) Launcher\files.txt                              177797 EB1B95FD.. -> 7B263966..  (R3-a 清单第 943 行)
#   3) Launcher\files.txt.sig                          344    3AE03D0C.. -> 4DD3B44F..  (R3-a 重签)
# 不修改 version.txt（启动器按清单逐条比体积/哈希，版本号不触发下载；见 REPORT §2）
# 退出码：0=全部成功 / 1=预检失败(零写入) / 2=有 UNKNOWN 状态 / 3=未写入任何项 / 4=异常后全部未变 / 5=部分已写入
[CmdletBinding()]
param(
    [string]$Root = 'D:\G22_CENTER\01_Server\Production\_master',
    [string]$Staged = '',
    [string]$BackupDir = '',
    [switch]$Commit,
    [switch]$NoAtomic
)
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($Staged)) { $Staged = Join-Path $PSScriptRoot 'payload' }

$GV = '1.5.99'
$Targets = @(
    [pscustomobject]@{ Id='npcinfo'; Rel='updates\data\local\xml\npcinfo.china.txt'; Staged='npcinfo.china.txt';
        Bytes=[int64]71648; Before='06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0';
        After='C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59' }
    [pscustomobject]@{ Id='files'; Rel='Launcher\files.txt'; Staged='files.txt';
        Bytes=[int64]177797; Before='EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885';
        After='7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA' }
    [pscustomobject]@{ Id='sig'; Rel='Launcher\files.txt.sig'; Staged='files.txt.sig';
        Bytes=[int64]344; Before='3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B';
        After='4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9' }
)

function Get-Sha([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToUpperInvariant() }
function Test-Sandbox { param([string]$r) return ($r -like '*_sandbox*') }

# ---------- G8 正式路径保护 ----------
$isSandbox = Test-Sandbox $Root
$prodRoots = @('D:\g22\_newshop\server', 'D:\G22_CENTER\01_Server\Production')
foreach ($pr in $prodRoots) {
    if ($Root.StartsWith($pr, [StringComparison]::OrdinalIgnoreCase)) {
        Write-Host ("[守卫] 目标根位于正式分发面：{0}" -f $pr)
        break
    }
}
if ($NoAtomic -and -not $isSandbox) {
    throw "正式路径不允许 -NoAtomic（原子替换必须保留）：$Root"
}

function Replace-Atomic {
    param([string]$Tmp, [string]$Target)
    $last = $null
    for ($i = 1; $i -le 3; $i++) {
        try {
            if (Test-Path -LiteralPath $Target) {
                [IO.File]::Replace($Tmp, $Target, [NullString]::Value)
            } else {
                [IO.File]::Move($Tmp, $Target, $true)
            }
            return
        } catch {
            $last = $_
            Start-Sleep -Milliseconds 200
        }
    }
    throw $last
}

Write-Host "== G22-364 apply =="
Write-Host ("root    : {0}" -f $Root)
Write-Host ("staged  : {0}" -f $Staged)
Write-Host ("mode    : {0}" -f $(if ($Commit) { 'COMMIT' } else { 'DRYRUN' }))
Write-Host ("sandbox : {0}   version.txt 期望 {1}" -f $isSandbox, $GV)

# ---------- 预检：零写入 ----------
$errs = New-Object System.Collections.Generic.List[string]
if (-not (Test-Path -LiteralPath $Root)) { $errs.Add("root 不存在: $Root") }
else {
    $vPath = Join-Path $Root 'Launcher\version.txt'
    if (-not (Test-Path -LiteralPath $vPath)) { $errs.Add("缺 version.txt: $vPath") }
    else {
        $v = ([IO.File]::ReadAllText($vPath)).Trim()
        if ($v -ne $GV) { $errs.Add("version.txt=$v 与预期 $GV 不符（本包不升版本，预检必须相同）") }
    }
}
foreach ($t in $Targets) {
    $full = Join-Path $Root $t.Rel
    $stg = Join-Path $Staged $t.Staged
    if (-not (Test-Path -LiteralPath $full)) { $errs.Add("目标缺失: $($t.Rel)"); continue }
    if (-not (Test-Path -LiteralPath $stg)) { $errs.Add("暂存缺失: $($t.Staged)"); continue }
    $fi = Get-Item -LiteralPath $full; $fs = Get-Item -LiteralPath $stg
    if ($fi.Length -ne $t.Bytes) { $errs.Add("目标字节数不符[$($t.Rel)] 期望 $($t.Bytes) 实际 $($fi.Length)") }
    if ($fs.Length -ne $t.Bytes) { $errs.Add("暂存字节数不符[$($t.Staged)] 期望 $($t.Bytes) 实际 $($fs.Length)") }
    $hb = Get-Sha $full; $ha = Get-Sha $stg
    if ($hb -ne $t.Before -and $hb -ne $t.After) { $errs.Add("目标哈希为第三种状态[$($t.Rel)] $hb") }
    if ($ha -ne $t.After) { $errs.Add("暂存哈希不符[$($t.Staged)] 期望 $($t.After) 实际 $ha") }
}
foreach ($e in $errs) { Write-Host ("[预检失败] " + $e) }
if ($errs.Count -gt 0) {
    if (-not $Commit) { Write-Host "[DRYRUN] 预检失败，未写入任何项，退出码 1"; exit 1 }
    Write-Host "[COMMIT] 预检失败，未写入任何项，退出码 1"; exit 1
}

# ---------- 计划 ----------
foreach ($t in $Targets) {
    $full = Join-Path $Root $t.Rel
    $hb = Get-Sha $full
    $state = if ($hb -eq $t.After) { 'ALREADY_AFTER' } else { 'BEFORE' }
    Write-Host ("  [{0,-7}] {1,-46} {2}" -f $t.Id, $t.Rel, $state)
}

if (-not $Commit) {
    Write-Host "[DRYRUN] 预检通过；未写入任何项。退出码 0"
    exit 0
}

if ([string]::IsNullOrWhiteSpace($BackupDir)) {
    $BackupDir = Join-Path $Root ("_backups\{0}_G22-364" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
}
New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
Write-Host ("backup  : {0}" -f $BackupDir)

# ---------- 执行 ----------
$status = @{}
foreach ($t in $Targets) { $status[$t.Id] = 'PENDING' }
$failed = $null

foreach ($t in $Targets) {
    $full = Join-Path $Root $t.Rel
    $stg = Join-Path $Staged $t.Staged
    $tmp = $full + '.__g22tmp'
    try {
        $hb = Get-Sha $full
        if ($hb -eq $t.After) { $status[$t.Id] = 'ALREADY_AFTER'; Write-Host ("  [跳过] {0} 已是 AFTER" -f $t.Rel); continue }
        if ($hb -ne $t.Before) { throw ("目标哈希非 BEFORE 也非 AFTER: " + $hb) }

        # 备份（失败即停）
        $bak = Join-Path $BackupDir ($t.Rel -replace '\\', '__')
        Copy-Item -LiteralPath $full -Destination $bak -Force
        $hBak = Get-Sha $bak
        if ($hBak -ne $t.Before) { throw ("备份哈希不符: " + $hBak) }

        # 暂存 -> 同目录临时件（不动目标）
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
        Copy-Item -LiteralPath $stg -Destination $tmp -Force
        $hTmp = Get-Sha $tmp
        if ($hTmp -ne $t.After) { throw ("临时件哈希不符: " + $hTmp) }
        if ((Get-Item -LiteralPath $tmp).Length -ne $t.Bytes) { throw "临时件字节数不符" }

        # 原子替换
        Replace-Atomic -Tmp $tmp -Target $full

        $hAfter = Get-Sha $full
        if ($hAfter -ne $t.After) {
            $status[$t.Id] = 'UNKNOWN'
            throw ("替换后哈希异常: " + $hAfter)
        }
        $status[$t.Id] = 'DONE'
        Write-Host ("  [写入] {0}" -f $t.Rel)
    } catch {
        if ($status[$t.Id] -ne 'UNKNOWN') { $status[$t.Id] = 'NOT_WRITTEN' }
        # 目标可能已变：读回判定
        try {
            if (Test-Path -LiteralPath $full) {
                $h = Get-Sha $full
                if ($h -eq $t.After) { $status[$t.Id] = 'DONE' }
                elseif ($h -eq $t.Before) { $status[$t.Id] = 'NOT_WRITTEN' }
                else { $status[$t.Id] = 'UNKNOWN' }
            } else { $status[$t.Id] = 'UNKNOWN' }
        } catch { $status[$t.Id] = 'UNKNOWN' }
        if (Test-Path -LiteralPath $tmp) { try { Remove-Item -LiteralPath $tmp -Force } catch { } }
        $failed = $t.Id
        Write-Host ("  [异常] {0}: {1}" -f $t.Rel, $_.Exception.Message)
        Write-Host ("  [停止] 后续项不再处理")
        break
    }
}

# 未处理项标记
foreach ($t in $Targets) {
    if ($status[$t.Id] -eq 'PENDING') {
        $full = Join-Path $Root $t.Rel
        try { $h = Get-Sha $full; if ($h -eq $t.Before) { $status[$t.Id] = 'UNTOUCHED' } elseif ($h -eq $t.After) { $status[$t.Id] = 'ALREADY_AFTER' } else { $status[$t.Id] = 'UNKNOWN' } }
        catch { $status[$t.Id] = 'UNKNOWN' }
    }
}

Write-Host "--- 结果 ---"
foreach ($t in $Targets) { Write-Host ("  [{0,-7}] {1}" -f $t.Id, $status[$t.Id]) }

$codes = $status.Values
if ($codes -contains 'UNKNOWN') { Write-Host "退出码 2（存在 UNKNOWN）"; exit 2 }
if ($failed) {
    if (($codes | Where-Object { $_ -eq 'DONE' }).Count -gt 0) { Write-Host "退出码 5（部分已写入后停止）"; exit 5 }
    Write-Host "退出码 3（异常后未写入任何项）"; exit 3
}
Write-Host "退出码 0（全部达到 AFTER）"
exit 0
