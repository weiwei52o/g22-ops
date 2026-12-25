# G22-364 沙箱测试台（自断言）：每个用例不仅跑脚本，还自动判定退出码、最终状态、临时件残留
# 退出码：0=全部用例 PASS / 1=存在 FAIL
# 用法：pwsh -NoProfile -File run_sandbox_tests.ps1 [-Log <path>]
[CmdletBinding()]
param([string]$Log = '')
$ErrorActionPreference = 'Stop'
$pkg = $PSScriptRoot
$sbBase = Join-Path $env:TEMP 'g22-364_sandbox'
$prod = 'D:\G22_CENTER\01_Server\Production\_master'

$H = @{
    npcinfo_rel = 'updates\data\local\xml\npcinfo.china.txt'
    files_rel = 'Launcher\files.txt'
    sig_rel = 'Launcher\files.txt.sig'
    npcinfo_before = '06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0'
    npcinfo_after = 'C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59'
    files_before = 'EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885'
    files_after = '7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA'
    sig_before = '3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B'
    sig_after = '4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9'
}

if ($Log -eq '') { $Log = Join-Path $pkg 'SANDBOX-TESTS.log' }
if (Test-Path -LiteralPath $Log) { Remove-Item -LiteralPath $Log -Force }
function LogLine($s) { $s | Tee-Object -FilePath $Log -Append | Write-Host }
function Get-Sha([string]$p) { if (-not (Test-Path -LiteralPath $p)) { return 'MISSING' }; (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToUpperInvariant() }

$results = New-Object System.Collections.Generic.List[object]

function New-Sandbox {
    param([string]$Name)
    $root = Join-Path $sbBase $Name
    if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
    New-Item -ItemType Directory -Force -Path (Join-Path $root 'root\Launcher') | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $root 'root\updates\data\local\xml') | Out-Null
    Copy-Item -LiteralPath (Join-Path $pkg 'payload_rollback\files.txt.BEFORE') -Destination (Join-Path $root ('root\' + $H.files_rel)) -Force
    Copy-Item -LiteralPath (Join-Path $pkg 'payload_rollback\files.txt.sig.BEFORE') -Destination (Join-Path $root ('root\' + $H.sig_rel)) -Force
    Copy-Item -LiteralPath (Join-Path $pkg 'payload_rollback\npcinfo.china.txt.BEFORE') -Destination (Join-Path $root ('root\' + $H.npcinfo_rel)) -Force
    Set-Content -LiteralPath (Join-Path $root 'root\Launcher\version.txt') -Value '1.5.99' -NoNewline -Encoding ascii
    # 沙箱专用暂存与回滚源（独立副本，便于做“暂存被改坏”的负例）
    Copy-Item -LiteralPath (Join-Path $pkg 'payload') -Destination (Join-Path $root 'staged') -Recurse -Force
    Copy-Item -LiteralPath (Join-Path $pkg 'payload_rollback') -Destination (Join-Path $root 'rollback') -Recurse -Force
    return $root
}

function Invoke-Step {
    param([string]$Root, [string]$Script, [string[]]$Extra)
    $a = @('-NoProfile', '-File', (Join-Path $pkg $Script), '-Root', (Join-Path $Root 'root'))
    if ($Script -eq 'apply.ps1') { $a += @('-Staged', (Join-Path $Root 'staged')) }
    if ($Script -eq 'rollback.ps1') { $a += @('-RollbackSource', (Join-Path $Root 'rollback')) }
    $a += $Extra
    $out = & pwsh @a 2>&1
    return [pscustomobject]@{ Exit = $LASTEXITCODE; Out = ($out -join "`n") }
}

function Count-Temp {
    param([string]$Root)
    $n = @(Get-ChildItem -LiteralPath (Join-Path $Root 'root') -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like '*__g22tmp*' -or $_.Name -like '*__g22rb*' }).Count
    return $n
}

function Assert-Case {
    param([string]$Id, [string]$Desc, [int]$ExpectExit, [hashtable]$ExpectState, [string]$Root, [object]$Run, [bool]$ExpectNoTemp = $true)
    $fails = New-Object System.Collections.Generic.List[string]
    if ($Run.Exit -ne $ExpectExit) { $fails.Add("退出码 $($Run.Exit) != 期望 $ExpectExit") }
    foreach ($k in $ExpectState.Keys) {
        $rel = $H[$k + '_rel']; $want = $H[$k + '_' + $ExpectState[$k]]
        $got = Get-Sha (Join-Path $Root ('root\' + $rel))
        if ($got -ne $want) { $fails.Add("$k 状态 $got != $want") }
    }
    if ($ExpectNoTemp) { $t = Count-Temp $Root; if ($t -ne 0) { $fails.Add("残留临时件 $t 个") } }

    $pass = ($fails.Count -eq 0)
    LogLine ("[{0}] {1} {2}" -f $(if ($pass) { 'PASS' } else { 'FAIL' }), $Id, $Desc)
    LogLine ("      exit={0} (期望 {1})" -f $Run.Exit, $ExpectExit)
    foreach ($line in ($Run.Out -split "`n")) { if ($line.Trim() -ne '') { LogLine ("      | " + $line.TrimEnd()) } }
    if (-not $pass) { foreach ($f in $fails) { LogLine ("      !! " + $f) } }
    $results.Add([pscustomobject]@{ Id = $Id; Pass = $pass; Fails = ($fails -join '; ') })
    return $pass
}

LogLine "=== G22-364 沙箱测试 ==="
LogLine ("time   : {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
LogLine ("pkg    : {0}" -f $pkg)
LogLine ("sandbox: {0}" -f $sbBase)

# --- T01 DryRun：零写入 ---
$r = New-Sandbox 'T01'; $run = Invoke-Step $r 'apply.ps1' @()
Assert-Case 'T01' 'apply DryRun 预检通过且零写入' 0 @{ npcinfo = 'before'; files = 'before'; sig = 'before' } $r $run | Out-Null

# --- T02 正常提交：3 项全部 AFTER ---
$r = New-Sandbox 'T02'; $run = Invoke-Step $r 'apply.ps1' @('-Commit')
Assert-Case 'T02' 'apply -Commit 三项写入并达 AFTER' 0 @{ npcinfo = 'after'; files = 'after'; sig = 'after' } $r $run | Out-Null

# --- T03 幂等：重复提交全跳过 ---
$run2 = Invoke-Step $r 'apply.ps1' @('-Commit')
Assert-Case 'T03' '重复 apply -Commit 幂等（ALREADY_AFTER）' 0 @{ npcinfo = 'after'; files = 'after'; sig = 'after' } $r $run2 | Out-Null

# --- T04 回滚正常：三项回 BEFORE ---
$run = Invoke-Step $r 'rollback.ps1' @('-Commit')
Assert-Case 'T04' 'rollback -Commit 三项回 BEFORE' 0 @{ npcinfo = 'before'; files = 'before'; sig = 'before' } $r $run | Out-Null

# --- T05 回滚幂等 ---
$run = Invoke-Step $r 'rollback.ps1' @('-Commit')
Assert-Case 'T05' '重复 rollback 幂等（ALREADY_BEFORE）' 0 @{ npcinfo = 'before'; files = 'before'; sig = 'before' } $r $run | Out-Null

# --- T06 预检：暂存缺件 → 退出 1，零写入 ---
$r = New-Sandbox 'T06'; Remove-Item -LiteralPath (Join-Path $r 'staged\npcinfo.china.txt') -Force
$run = Invoke-Step $r 'apply.ps1' @('-Commit')
Assert-Case 'T06' '暂存缺件 → 预检失败退出 1，零写入' 1 @{ npcinfo = 'before'; files = 'before'; sig = 'before' } $r $run | Out-Null

# --- T07 预检：暂存哈希被改坏 → 退出 1，零写入 ---
$r = New-Sandbox 'T07'; $f = Join-Path $r 'staged\files.txt'; $b = [IO.File]::ReadAllBytes($f); $b[10] = $b[10] -bxor 0xFF; [IO.File]::WriteAllBytes($f, $b)
$run = Invoke-Step $r 'apply.ps1' @('-Commit')
Assert-Case 'T07' '暂存哈希不符 → 预检失败退出 1，零写入' 1 @{ npcinfo = 'before'; files = 'before'; sig = 'before' } $r $run | Out-Null

# --- T08 预检：目标第三种状态 → 退出 1，零写入 ---
$r = New-Sandbox 'T08'; $f = Join-Path $r ('root\' + $H.files_rel); $b = [IO.File]::ReadAllBytes($f); $b[20] = $b[20] -bxor 0xFF; [IO.File]::WriteAllBytes($f, $b)
$run = Invoke-Step $r 'apply.ps1' @('-Commit')
Assert-Case 'T08' '目标第三种哈希 → 预检失败退出 1，零写入' 1 @{} $r $run | Out-Null

# --- T09 预检：version.txt 不匹配 → 退出 1 ---
$r = New-Sandbox 'T09'; Set-Content -LiteralPath (Join-Path $r 'root\Launcher\version.txt') -Value '1.5.98' -NoNewline -Encoding ascii
$run = Invoke-Step $r 'apply.ps1' @('-Commit')
Assert-Case 'T09' 'version.txt 不符 → 预检失败退出 1' 1 @{ npcinfo = 'before'; files = 'before'; sig = 'before' } $r $run | Out-Null

# --- T10 故障注入：第 2 项（files.txt）被占用 → 停止，第 3 项绝不写入 ---
$r = New-Sandbox 'T10'
$lockPath = Join-Path $r ('root\' + $H.files_rel)
$fs = [IO.File]::Open($lockPath, 'Open', 'Read', 'Read')   # 只允许别人读，禁止写/替换
$run = Invoke-Step $r 'apply.ps1' @('-Commit')
$fs.Close(); $fs.Dispose()
Assert-Case 'T10' '第2项复制异常 → 立即停止，第3项未写入' 5 @{ npcinfo = 'after'; files = 'before'; sig = 'before' } $r $run | Out-Null

# --- T11 故障注入：第 1 项被占用 → 退出 3，后续保持原状 ---
$r = New-Sandbox 'T11'
$fs = [IO.File]::Open((Join-Path $r ('root\' + $H.npcinfo_rel)), 'Open', 'Read', 'Read')
$run = Invoke-Step $r 'apply.ps1' @('-Commit')
$fs.Close(); $fs.Dispose()
Assert-Case 'T11' '第1项异常 → 退出 3，第2/3项未写入' 3 @{ npcinfo = 'before'; files = 'before'; sig = 'before' } $r $run | Out-Null

# --- T12 回滚故障注入：回滚第 2 项被占用 → 停止，第 3 项（npcinfo）不回滚 ---
$r = New-Sandbox 'T12'; Invoke-Step $r 'apply.ps1' @('-Commit') | Out-Null
$fs = [IO.File]::Open((Join-Path $r ('root\' + $H.files_rel)), 'Open', 'Read', 'Read')
$run = Invoke-Step $r 'rollback.ps1' @('-Commit')
$fs.Close(); $fs.Dispose()
Assert-Case 'T12' '回滚第2项异常 → 停止，npcinfo 保持 AFTER' 5 @{ npcinfo = 'after'; files = 'after'; sig = 'before' } $r $run | Out-Null

# --- T13 回滚预检：回滚件被改坏 → 退出 1，零写入 ---
$r = New-Sandbox 'T13'; Invoke-Step $r 'apply.ps1' @('-Commit') | Out-Null
$f = Join-Path $r 'rollback\files.txt.BEFORE'; $b = [IO.File]::ReadAllBytes($f); $b[30] = $b[30] -bxor 0xFF; [IO.File]::WriteAllBytes($f, $b)
$run = Invoke-Step $r 'rollback.ps1' @('-Commit')
Assert-Case 'T13' '回滚件哈希不符 → 退出 1，三项保持 AFTER' 1 @{ npcinfo = 'after'; files = 'after'; sig = 'after' } $r $run | Out-Null

# --- T14 守卫：正式前缀路径 + -NoAtomic 必须拒绝（使用不存在的假路径，绝不写生产） ---
$fake = 'D:\G22_CENTER\01_Server\Production\_master_g22-364_guardtest'
$out14 = & pwsh -NoProfile -File (Join-Path $pkg 'apply.ps1') -Root $fake -Staged (Join-Path $pkg 'payload') -Commit -NoAtomic 2>&1
$e14 = $LASTEXITCODE
$gOK = ($e14 -ne 0 -and (($out14 -join "`n") -match 'NoAtomic'))
LogLine ("[{0}] T14 正式前缀路径 -NoAtomic 被拒绝（exit={1}）" -f $(if ($gOK) { 'PASS' } else { 'FAIL' }), $e14)
foreach ($line in ($out14 -split "`n")) { if ($line.Trim() -ne '') { LogLine ("      | " + $line.Trim()) } }
$results.Add([pscustomobject]@{ Id = 'T14'; Pass = $gOK; Fails = $(if ($gOK) { '' } else { '-NoAtomic 未被拒绝' }) })

# --- T15 守卫：正式前缀路径 DryRun 打印 [守卫]，且因 root 不存在预检失败退出 1（零写入） ---
$out15 = & pwsh -NoProfile -File (Join-Path $pkg 'apply.ps1') -Root $fake -Staged (Join-Path $pkg 'payload') 2>&1
$e15 = $LASTEXITCODE
$gOK = ($e15 -eq 1 -and (($out15 -join "`n") -match '\[守卫\]') -and (($out15 -join "`n") -match '预检失败'))
LogLine ("[{0}] T15 正式前缀路径 DryRun 打印 [守卫] 并预检失败退出 1（exit={1}）" -f $(if ($gOK) { 'PASS' } else { 'FAIL' }), $e15)
foreach ($line in ($out15 -split "`n")) { if ($line.Trim() -ne '') { LogLine ("      | " + $line.Trim()) } }
$results.Add([pscustomobject]@{ Id = 'T15'; Pass = $gOK; Fails = $(if ($gOK) { '' } else { '守卫缺失或退出码异常' }) })

# --- T16 负例自检：故意给错期望，断言必须报 FAIL ---
$global:_negativeDetected = $false
$prev = $results.Count
$r = New-Sandbox 'T16'; $run = Invoke-Step $r 'apply.ps1' @()
$negPass = Assert-Case 'NEG-01' '故意错误期望（exit 期望 9）应被判 FAIL' 9 @{} $r $run
$negOK = -not $negPass
LogLine ("[{0}] T16 负例自检：断言确实能报 FAIL" -f $(if ($negOK) { 'PASS' } else { 'FAIL' }))
$results.Add([pscustomobject]@{ Id = 'T16'; Pass = $negOK; Fails = $(if ($negOK) { '' } else { '断言对错误退出码未报 FAIL' }) })

# --- 汇总 ---
$real = @($results | Where-Object { $_.Id -notlike 'NEG-*' }); $failCount = @($real | Where-Object { -not $_.Pass }).Count
LogLine "--- 汇总 ---"
LogLine ("用例数 = {0}   PASS = {1}   FAIL = {2}" -f $real.Count, ($real.Count - $failCount), $failCount)
foreach ($x in $real) { if (-not $x.Pass) { LogLine ("  FAIL {0}: {1}" -f $x.Id, $x.Fails) } }
LogLine ("LOG: {0}" -f $Log)
if ($failCount -gt 0) { exit 1 } else { Write-Host "SANDBOX ALL PASS ($($real.Count) cases + 1 negative self-test)"; exit 0 }
